import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/onboarding_provider.dart';
import '../screens/home_screen.dart';
import '../screens/library_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/welcome_screen.dart';
import '../widgets/glass.dart';
import '../widgets/mini_player.dart';
import 'app_tour.dart';
import 'shell_controller.dart';

/// Estructura principal: pestañas, barra inferior de vidrio y mini reproductor.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final ShellController _shell = ShellController();
  late final OnboardingProvider _onboarding;
  bool _touring = false;
  final AppTourController _tour = AppTourController();
  late final _InnerNavigatorObserver _observer = _InnerNavigatorObserver(
    onChanged: _onInnerNavigation,
  );
  bool _innerCanPop = false;

  @override
  void initState() {
    super.initState();
    _onboarding = context.read<OnboardingProvider>()
      ..addListener(_onOnboardingChanged);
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
    // las novedades.
    if (mounted && !_onboarding.tourSeen) {
      await _runTour(newerThan: _onboarding.tourVersionSeen);
    }
  }

  void _onOnboardingChanged() {
    if (_onboarding.tourRequested && !_touring) unawaited(_runTour());
  }

  /// Recorrido guiado: empieza en Inicio con las radios a la vista. Con
  /// [newerThan], solo las novedades desde esa versión.
  Future<void> _runTour({int newerThan = 0}) async {
    if (_touring || !mounted) return;
    setState(() => _touring = true);
    _onboarding.tourStarted();
    _shell.selectTab(ShellTab.home);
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
    _onboarding.removeListener(_onOnboardingChanged);
    _tour.dispose();
    _shell.dispose();
    super.dispose();
  }

  void _onInnerNavigation() {
    final canPop = _shell.navigatorKey.currentState?.canPop() ?? false;
    if (canPop != _innerCanPop) setState(() => _innerCanPop = canPop);
  }

  void _handleBack() {
    // Durante el recorrido, Atrás lo cierra (como «Omitir»).
    if (_touring) return _tour.skip();
    _shell.navigatorKey.currentState?.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ShellController>.value(
      value: _shell,
      child: PopScope(
        canPop: !_innerCanPop && !_touring,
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
                child: Navigator(
                  key: _shell.navigatorKey,
                  observers: [_observer],
                  onGenerateRoute: (_) => PageRouteBuilder<void>(
                    pageBuilder: (_, _, _) => const _TabsView(),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: const _BottomChrome(),
        ),
      ),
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
                    (
                      ShellTab.library,
                      Icons.favorite_border_rounded,
                      Icons.favorite_rounded,
                      context.l10n.tabFavorites,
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
