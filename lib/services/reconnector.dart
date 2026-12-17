import 'dart:async';

import 'package:flutter/foundation.dart';

/// Decide cuándo volver a conectar una radio que se cortó (cambio de wifi a
/// datos, un túnel, un reinicio de la emisora).
///
/// Solo actúa si la radio ya había sonado: si nunca conectó, lo más probable
/// es que la emisora esté caída y se avisa enseguida.
class Reconnector {
  Reconnector({required this._retry, required this._giveUp});

  /// Vuelve a pedir la transmisión.
  final VoidCallback _retry;

  /// Se acabaron los intentos.
  final VoidCallback _giveUp;

  /// Espera antes de cada intento: unos cinco minutos en
  /// total, y nunca más de diez segundos sin probar.
  @visibleForTesting
  static final List<int> delaysInSeconds = [
    1, 2, 4, 8, //
    for (var i = 0; i < 28; i++) 10,
  ];

  /// Sin recibir audio durante este tiempo, se da por cortada.
  static const Duration stallLimit = Duration(seconds: 12);

  /// Si vuelve a sonar este tiempo seguido, el siguiente corte empieza de
  /// cero. Así una emisora que se cae a cada rato no se reintenta sin fin.
  static const Duration stableAfter = Duration(seconds: 30);

  Timer? _retryTimer;
  Timer? _stallTimer;
  Timer? _stableTimer;
  int _attempts = 0;
  bool _heard = false;
  bool _active = false;

  /// La radio sonó en algún momento desde que se eligió.
  bool get heard => _heard;

  /// Se cortó y se está intentando recuperar.
  bool get isActive => _active;

  /// Está sonando.
  void playing() {
    _stallTimer?.cancel();
    _stallTimer = null;
    if (_heard && !_active) return;
    _retryTimer?.cancel();
    _heard = true;
    _active = false;
    _stableTimer?.cancel();
    _stableTimer = Timer(stableAfter, () => _attempts = 0);
  }

  /// Dejó de llegar audio, pero la conexión sigue abierta.
  void stalled() {
    if (!_heard || _active) return;
    _stallTimer ??= Timer(stallLimit, failed);
  }

  /// El usuario (o una llamada) la puso en pausa: no cuenta como corte.
  void pausedWhileWaiting() {
    _stallTimer?.cancel();
    _stallTimer = null;
  }

  /// Se cortó la conexión o falló un intento.
  void failed() {
    if (!_heard || (_retryTimer?.isActive ?? false)) return;
    _stallTimer?.cancel();
    _stallTimer = null;
    _stableTimer?.cancel();
    if (_attempts >= delaysInSeconds.length) {
      reset();
      _giveUp();
      return;
    }
    _active = true;
    final delay = Duration(seconds: delaysInSeconds[_attempts++]);
    _retryTimer = Timer(delay, _retry);
  }

  /// Otra emisora, pausa o detener: se olvida todo.
  void reset() {
    _retryTimer?.cancel();
    _stallTimer?.cancel();
    _stableTimer?.cancel();
    _stallTimer = null;
    _attempts = 0;
    _heard = false;
    _active = false;
  }
}
