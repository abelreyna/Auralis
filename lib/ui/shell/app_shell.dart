import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/music_provider.dart';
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
  late final _InnerNavigatorObserver _observer =
      _InnerNavigatorObserver(onChanged: _onInnerNavigation);
  bool _innerCanPop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shell.dispose();
    super.dispose();
  }

  /// YouTube no permite que su reproductor suene en segundo plano.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      context.read<MusicProvider>().pauseForBackground();
    }
  }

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
    return ChangeNotifierProvider<ShellController>.value(
      value: _shell,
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
                child: Navigator(
                  key: _shell.navigatorKey,
                  observers: [_observer],
                  onGenerateRoute: (_) => PageRouteBuilder<void>(
                    pageBuilder: (_, _, _) => const _TabsView(),
                  ),
                ),
              ),
              const Positioned.fill(child: MusicPlayerLayer()),
            ],
          ),
          // Con el reproductor de música abierto, ocupa toda la pantalla.
          bottomNavigationBar: expanded ? null : const _BottomChrome(),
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
