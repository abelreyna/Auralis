import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/music_provider.dart';
import '../../services/picture_in_picture.dart';
import '../screens/home_screen.dart';
import '../screens/library_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../widgets/glass.dart';
import '../widgets/mini_player.dart';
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
  final PictureInPicture _pip = PictureInPicture();
  late final MusicProvider _music;
  late final _InnerNavigatorObserver _observer =
      _InnerNavigatorObserver(onChanged: _onInnerNavigation);
  bool _innerCanPop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _music = context.read<MusicProvider>()..addListener(_syncPip);
    _pip
      ..onAction = _onPipAction
      ..addListener(_onPipChanged);
    _syncPip();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _music.removeListener(_syncPip);
    _pip.dispose();
    _shell.dispose();
    super.dispose();
  }

  /// YouTube no permite que su reproductor suene oculto: se pausa cuando la
  /// app deja de verse (pantalla apagada, otra app encima o la ventanita
  /// cerrada). Dentro de la ventana flotante la app sigue a la vista
  /// (`inactive`), así que ahí la música continúa.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      context.read<MusicProvider>().pauseForBackground();
    }
  }

  /// La ventana flotante se abre sola al salir de la app solo mientras suena
  /// una canción.
  void _syncPip() {
    final playing = _music.isActive &&
        (_music.status == MusicStatus.playing ||
            _music.status == MusicStatus.loading);
    _pip.update(
      enabled: playing,
      playing: playing,
      hasPrevious: _music.isActive && _music.hasPrevious,
      hasNext: _music.isActive && _music.hasNext,
    );
  }

  void _onPipAction(String command) {
    switch (command) {
      case 'previous':
        if (_music.hasPrevious) _music.previous();
      case 'toggle':
        _music.togglePlayPause();
      case 'next':
        if (_music.hasNext) _music.next();
    }
  }

  void _onPipChanged() => setState(() {});

  void _onInnerNavigation() {
    final canPop = _shell.navigatorKey.currentState?.canPop() ?? false;
    if (canPop != _innerCanPop) setState(() => _innerCanPop = canPop);
  }

  void _handleBack() {
    final music = context.read<MusicProvider>();
    if (music.expanded) {
      music.collapse();
    } else {
      _shell.navigatorKey.currentState?.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.select<MusicProvider, bool>((p) => p.expanded);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ShellController>.value(value: _shell),
        ChangeNotifierProvider<PictureInPicture>.value(value: _pip),
      ],
      child: PopScope(
        canPop: !expanded && !_innerCanPop,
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
                  keep: _pip.active,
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
          // Con el reproductor de música abierto o dentro de la ventana
          // flotante, el video ocupa toda la pantalla.
          bottomNavigationBar:
              expanded || _pip.active ? null : const _BottomChrome(),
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
                  for (final (tab, icon, selectedIcon, label) in const [
                    (ShellTab.home, Icons.home_outlined, Icons.home_rounded, 'Inicio'),
                    (ShellTab.search, Icons.search_rounded, Icons.search_rounded, 'Buscar'),
                    (ShellTab.library, Icons.library_music_outlined, Icons.library_music_rounded, 'Mi Mix'),
                    (ShellTab.settings, Icons.settings_outlined, Icons.settings_rounded, 'Ajustes'),
                  ])
                    Expanded(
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
