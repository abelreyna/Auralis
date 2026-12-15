import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/music_provider.dart';
import '../../providers/onboarding_provider.dart';
import '../../services/player_window.dart';
import '../screens/home_screen.dart';
import '../screens/library_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/welcome_screen.dart';
import '../widgets/glass.dart';
import '../widgets/mini_player.dart';
import 'app_tour.dart';
import 'music_player_layer.dart';
import 'shell_controller.dart';

/// Estructura principal: pestañas, barra inferior de vidrio, mini reproductor
/// y la capa del video de YouTube, siempre por encima del contenido.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final ShellController _shell = ShellController();
  final PlayerWindow _window = PlayerWindow();
  late final MusicProvider _music;
  late final OnboardingProvider _onboarding;
  bool _touring = false;
  final AppTourController _tour = AppTourController();
  late final _InnerNavigatorObserver _observer = _InnerNavigatorObserver(
    onChanged: _onInnerNavigation,
  );
  bool _innerCanPop = false;
  bool _immersive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _music = context.read<MusicProvider>()..addListener(_syncWindow);
    _onboarding = context.read<OnboardingProvider>()
      ..addListener(_onOnboardingChanged);
    _window
      ..onAction = _onWindowAction
      ..addListener(_onPipChanged);
    _syncWindow();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startOnboarding());
  }

  /// La primera vez: la bienvenida (con «Continuar con Google» o «Ahora
  /// no») y después el recorrido por los botones.
  Future<void> _startOnboarding() async {
    if (!mounted) return;
    if (!_onboarding.welcomeSeen) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const WelcomeScreen(),
        ),
      );
      await _onboarding.markWelcomeSeen();
    }
    // Quien vio un recorrido anterior (antes de actualizar la app) ve solo
    // los pasos nuevos.
    if (mounted && !_onboarding.tourSeen) {
      await _runTour(newerThan: _onboarding.tourVersionSeen);
    }
  }

  void _onOnboardingChanged() {
    if (_onboarding.tourRequested && !_touring) unawaited(_runTour());
  }

  /// Recorrido guiado: empieza en Inicio con las radios a la vista. Con
  /// [newerThan], solo los pasos agregados después de esa versión.
  Future<void> _runTour({int newerThan = 0}) async {
    if (_touring || !mounted) return;
    setState(() => _touring = true);
    _onboarding.tourStarted();
    if (_music.expanded) _music.collapse();
    _shell
      ..selectTab(ShellTab.home)
      ..setMode(ContentMode.radios);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final account = context.read<AccountProvider>();
    await showAppTour(
      context,
      appTourSteps(
        context,
        hasAccount: account.isAvailable,
        signedIn: account.isSignedIn,
        newerThan: newerThan,
      ),
      controller: _tour,
    );
    if (mounted) setState(() => _touring = false);
    await _onboarding.markTourSeen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _music.removeListener(_syncWindow);
    _onboarding.removeListener(_onOnboardingChanged);
    _window.dispose();
    _tour.dispose();
    _setImmersive(false);
    _shell.dispose();
    super.dispose();
  }

  /// YouTube no permite que su reproductor suene oculto: se pausa cuando la
  /// app deja de verse (pantalla apagada, otra app encima o la ventanita
  /// cerrada). Dentro de la ventana flotante la app sigue a la vista
  /// (`inactive`), así que ahí la música continúa.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _music
        ..unlockScreen()
        ..pauseForBackground();
    }
  }

  /// Pasa el estado de la música a la ventana de Android:
  /// - la ventana flotante se abre sola al salir de la app solo mientras suena
  ///   una canción;
  /// - con la pantalla bloqueada, la pantalla no se apaga sola mientras suena
  ///   y se ocultan las barras del sistema; el brillo sigue siendo el del
  ///   celular.
  void _syncWindow() {
    final playing =
        _music.isActive &&
        (_music.status == MusicStatus.playing ||
            _music.status == MusicStatus.loading);
    _window.updatePip(
      enabled: playing,
      playing: playing,
      hasPrevious: _music.isActive && _music.hasPrevious,
      hasNext: _music.isActive && _music.hasNext,
    );
    final locked = _music.locked && !_window.pipActive;
    _window.updateScreensaver(keepOn: locked && playing);
    _setImmersive(locked);
  }

  void _setImmersive(bool value) {
    if (value == _immersive) return;
    _immersive = value;
    // Sin barras del sistema, como un protector de pantalla. Si el usuario
    // desliza desde el borde, reaparecen un momento.
    final mode = value
        ? SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)
        : SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.manual,
            overlays: SystemUiOverlay.values,
          );
    unawaited(mode.catchError((Object _) {}));
  }

  void _onWindowAction(String command) {
    switch (command) {
      case 'previous':
        if (_music.hasPrevious) _music.previous();
      case 'toggle':
        _music.togglePlayPause();
      case 'next':
        if (_music.hasNext) _music.next();
      case 'lock':
        _music.lockScreen();
    }
  }

  /// Al pasar a la ventanita se quita el bloqueo: el usuario salió de la app.
  void _onPipChanged() {
    if (_window.pipActive) _music.unlockScreen();
    setState(() {});
    _syncWindow();
  }

  void _onInnerNavigation() {
    final canPop = _shell.navigatorKey.currentState?.canPop() ?? false;
    if (canPop != _innerCanPop) setState(() => _innerCanPop = canPop);
  }

  void _handleBack() {
    // Durante el recorrido, Atrás lo cierra (como «Omitir»).
    if (_touring) return _tour.skip();
    final music = context.read<MusicProvider>();
    // Con la pantalla bloqueada, Atrás no hace nada: se desbloquea con el
    // candado.
    if (music.locked) return;
    if (music.expanded) {
      music.collapse();
    } else {
      _shell.navigatorKey.currentState?.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.select<MusicProvider, bool>((p) => p.expanded);
    final locked = context.select<MusicProvider, bool>((p) => p.locked);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ShellController>.value(value: _shell),
        ChangeNotifierProvider<PlayerWindow>.value(value: _window),
      ],
      child: PopScope(
        canPop: !expanded && !locked && !_innerCanPop && !_touring,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBack();
        },
        child: Scaffold(
          extendBody: true,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              const Positioned.fill(child: AppBackground()),
              Positioned.fill(
                child: _KeepFullSize(
                  keep: _window.pipActive,
                  child: Navigator(
                    key: _shell.navigatorKey,
                    observers: [_observer],
                    onGenerateRoute: (_) => PageRouteBuilder<void>(
                      pageBuilder: (_, _, _) => const _TabsView(),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: MusicPlayerLayer()),
            ],
          ),
          // Con el reproductor de música abierto, la pantalla bloqueada o
          // dentro de la ventana flotante, el video ocupa toda la pantalla.
          bottomNavigationBar: expanded || locked || _window.pipActive
              ? null
              : const _BottomChrome(),
        ),
      ),
    );
  }
}

/// Mientras la app está en la ventana flotante ([keep]), las pestañas
/// conservan el último tamaño de pantalla completa, ocultas detrás del video,
/// en vez de reacomodarse a una ventanita de pocos centímetros. Al volver a la
/// app siguen igual que antes.
class _KeepFullSize extends StatefulWidget {
  const _KeepFullSize({required this.keep, required this.child});

  final bool keep;
  final Widget child;

  @override
  State<_KeepFullSize> createState() => _KeepFullSizeState();
}

class _KeepFullSizeState extends State<_KeepFullSize> {
  MediaQueryData? _fullMedia;
  Size? _fullSize;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!widget.keep) _fullMedia = media;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!widget.keep) _fullSize = constraints.biggest;
        final size = widget.keep ? _fullSize : null;
        // La estructura no cambia para que la navegación no se reinicie.
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: size?.width,
            maxWidth: size?.width,
            minHeight: size?.height,
            maxHeight: size?.height,
            child: MediaQuery(
              data: widget.keep ? (_fullMedia ?? media) : media,
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

class _InnerNavigatorObserver extends NavigatorObserver {
  _InnerNavigatorObserver({required this.onChanged});

  final VoidCallback onChanged;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => onChanged());

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => onChanged());

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => onChanged());
}

class _TabsView extends StatelessWidget {
  const _TabsView();

  @override
  Widget build(BuildContext context) {
    final tab = context.select<ShellController, ShellTab>((s) => s.tab);
    return Material(
      type: MaterialType.transparency,
      child: IndexedStack(
        index: tab.index,
        children: const [
          HomeScreen(),
          SearchScreen(),
          LibraryScreen(),
          SettingsScreen(),
        ],
      ),
    );
  }
}

/// Mini reproductor flotante y barra de pestañas.
class _BottomChrome extends StatelessWidget {
  const _BottomChrome();

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final glass = context.glass;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MiniPlayer(),
        GlassPanel(
          radius: 0,
          strong: true,
          blur: true,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (final (tab, icon, selectedIcon, label) in [
                    (
                      ShellTab.home,
                      Icons.home_outlined,
                      Icons.home_rounded,
                      context.l10n.tabHome,
                    ),
                    (
                      ShellTab.search,
                      Icons.search_rounded,
                      Icons.search_rounded,
                      context.l10n.tabSearch,
                    ),
                    // En Radios es «Favoritos»; en Música, «Mi Mix».
                    if (shell.mode == ContentMode.radios)
                      (
                        ShellTab.library,
                        Icons.favorite_border_rounded,
                        Icons.favorite_rounded,
                        context.l10n.tabFavorites,
                      )
                    else
                      (
                        ShellTab.library,
                        Icons.library_music_outlined,
                        Icons.library_music_rounded,
                        context.l10n.tabLibrary,
                      ),
                    (
                      ShellTab.settings,
                      Icons.settings_outlined,
                      Icons.settings_rounded,
                      context.l10n.tabSettings,
                    ),
                  ])
                    Expanded(
                      key: switch (tab) {
                        ShellTab.search => TourTargets.tabSearch,
                        ShellTab.library => TourTargets.tabLibrary,
                        ShellTab.settings => TourTargets.tabSettings,
                        ShellTab.home => null,
                      },
                      child: Semantics(
                        selected: shell.tab == tab,
                        button: true,
                        child: InkResponse(
                          onTap: () => shell.selectTab(tab),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                shell.tab == tab ? selectedIcon : icon,
                                color: shell.tab == tab
                                    ? glass.textPrimary
                                    : glass.textSecondary,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: shell.tab == tab
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: shell.tab == tab
                                      ? glass.textPrimary
                                      : glass.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
