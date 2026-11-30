import 'package:flutter/foundation.dart';

import '../services/storage_service.dart';

/// Bienvenida y recorrido guiado de la primera vez. El recorrido también se
/// puede pedir otra vez desde el manual de usuario.
class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider({required StorageService storage})
    : _storage = storage,
      _welcomeSeen = storage.getWelcomeSeen(),
      _tourSeen = storage.getTourSeen();

  final StorageService _storage;

  bool _welcomeSeen;
  bool _tourSeen;
  bool _tourRequested = false;

  bool get welcomeSeen => _welcomeSeen;
  bool get tourSeen => _tourSeen;

  /// Alguien pidió ver el recorrido (el manual o la bienvenida).
  bool get tourRequested => _tourRequested;

  Future<void> markWelcomeSeen() async {
    _welcomeSeen = true;
    await _storage.saveWelcomeSeen();
  }

  /// Se terminó o se omitió el recorrido.
  Future<void> markTourSeen() async {
    _tourSeen = true;
    _tourRequested = false;
    notifyListeners();
    await _storage.saveTourSeen();
  }

  void requestTour() {
    _tourRequested = true;
    notifyListeners();
  }

  /// El recorrido ya empezó.
  void tourStarted() => _tourRequested = false;
}
