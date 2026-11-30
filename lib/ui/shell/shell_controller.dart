import 'package:material_ui/material_ui.dart';

/// Pestañas de la barra inferior.
enum ShellTab { home, search, library, settings }

/// Qué muestran Inicio y Buscar: radios o música.
enum ContentMode { radios, music }

/// Pestaña activa, modo Radios/Música y páginas internas (como el detalle de
/// una playlist). Las páginas internas se abren en un navegador propio, debajo
/// del video de YouTube, para que el video siga a la vista.
class ShellController extends ChangeNotifier {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  ShellTab _tab = ShellTab.home;
  ContentMode _mode = ContentMode.radios;

  ShellTab get tab => _tab;
  ContentMode get mode => _mode;

  void selectTab(ShellTab tab) {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  void setMode(ContentMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
  }

  /// Abre [page] sobre las pestañas, con la barra inferior a la vista.
  Future<T?> push<T>(Widget page) => navigatorKey.currentState!.push(
    MaterialPageRoute<T>(builder: (_) => page),
  );
}
