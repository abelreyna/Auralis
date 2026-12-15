import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../services/storage_service.dart';

/// Bienvenida y recorrido guiado de la primera vez. El recorrido también se
/// puede pedir otra vez desde el manual de usuario.
class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider({required StorageService storage})
    : _storage = storage,
      _welcomeSeen = storage.getWelcomeSeen(),
      _tourVersionSeen = storage.getTourVersion();

  final StorageService _storage;

  bool _welcomeSeen;
  int _tourVersionSeen;
  bool _tourRequested = false;

  bool get welcomeSeen => _welcomeSeen;

  /// Ya vio el recorrido actual.
  bool get tourSeen => _tourVersionSeen >= AppConstants.tourVersion;

  /// Versión del recorrido que vio antes (0 si nunca lo vio). Si vio uno
  /// anterior, al actualizar la app solo le faltan los pasos nuevos.
  int get tourVersionSeen => _tourVersionSeen;

  /// Alguien pidió ver el recorrido (el manual o la bienvenida).
  bool get tourRequested => _tourRequested;

  Future<void> markWelcomeSeen() async {
    _welcomeSeen = true;
    await _storage.saveWelcomeSeen();
  }

  /// Se terminó o se omitió el recorrido.
  Future<void> markTourSeen() async {
    _tourVersionSeen = AppConstants.tourVersion;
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
