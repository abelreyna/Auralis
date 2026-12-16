import 'package:material_ui/material_ui.dart';

/// Pestañas de la barra inferior.
enum ShellTab { home, search, library, settings }

/// Pestaña activa y páginas internas (como el manual), que se abren sobre las
/// pestañas con la barra inferior a la vista.
class ShellController extends ChangeNotifier {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  ShellTab _tab = ShellTab.home;

  ShellTab get tab => _tab;

  void selectTab(ShellTab tab) {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  /// Abre [page] sobre las pestañas, con la barra inferior a la vista.
  Future<T?> push<T>(Widget page) => navigatorKey.currentState!.push(
    MaterialPageRoute<T>(builder: (_) => page),
  );
}
