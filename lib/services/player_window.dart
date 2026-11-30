import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';

/// Ventana de Android del reproductor de música de YouTube: la ventana
/// flotante del sistema (picture-in-picture) y la pantalla bloqueada.
///
/// - **Ventana flotante:** mientras suena una canción, al salir de Auralis con
///   el botón de inicio o Recientes el video sigue a la vista en una ventanita
///   encima de las otras apps, con botones de anterior, pausa, siguiente y
///   bloquear.
/// - **Pantalla bloqueada:** la pantalla no se apaga sola y baja el brillo,
///   como un protector de pantalla, mientras el video sigue a la vista.
///
/// YouTube no permite que su reproductor suene oculto, así que con la pantalla
/// apagada (botón de encendido) la música se pausa. La radio no necesita nada
/// de esto: sigue en segundo plano con su notificación.
///
/// La parte nativa está en `MainActivity.kt`.
class PlayerWindow extends ChangeNotifier {
  PlayerWindow({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel(AppConstants.playerWindowChannelName) {
    _channel.setMethodCallHandler(_handle);
  }

  final MethodChannel _channel;

  /// Botón de la ventanita que tocó el usuario: `previous`, `toggle`, `next`
  /// o `lock`.
  void Function(String command)? onAction;

  bool _pipActive = false;
  ({bool enabled, bool playing, bool hasPrevious, bool hasNext})? _sentPip;
  ({bool keepOn, bool dim})? _sentScreensaver;

  /// `true` mientras la app se ve dentro de la ventanita.
  bool get pipActive => _pipActive;

  /// Activa la ventanita automática ([enabled]) y actualiza sus botones.
  Future<void> updatePip({
    required bool enabled,
    required bool playing,
    required bool hasPrevious,
    required bool hasNext,
  }) async {
    final state = (
      enabled: enabled,
      playing: playing,
      hasPrevious: hasPrevious,
      hasNext: hasNext,
    );
    if (state == _sentPip) return;
    _sentPip = state;
    await _invoke('updatePip', {
      'enabled': enabled,
      'playing': playing,
      'hasPrevious': hasPrevious,
      'hasNext': hasNext,
    });
  }

  /// Pantalla bloqueada: [keepOn] impide que la pantalla se apague sola y
  /// [dim] baja el brillo de la app.
  Future<void> updateScreensaver({
    required bool keepOn,
    required bool dim,
  }) async {
    final state = (keepOn: keepOn, dim: dim);
    if (state == _sentScreensaver) return;
    _sentScreensaver = state;
    await _invoke('screensaver', {'keepOn': keepOn, 'dim': dim});
  }

  Future<void> _invoke(String method, Map<String, Object> arguments) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Pruebas o plataformas sin la parte nativa.
    } on PlatformException {
      // El celular no admite la función.
    }
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'pipChanged':
        final active = call.arguments == true;
        if (active == _pipActive) return;
        _pipActive = active;
        notifyListeners();
      case 'action':
        final command = call.arguments;
        if (command is String) onAction?.call(command);
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    super.dispose();
  }
}
