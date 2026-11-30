import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';

/// Ventana flotante del sistema (picture-in-picture) de Android para la
/// música de YouTube.
///
/// Mientras suena una canción, al salir de Auralis con el botón de inicio o
/// Recientes el video sigue a la vista en una ventanita encima de las otras
/// apps, con botones de anterior, pausa y siguiente. YouTube no permite que su
/// reproductor suene oculto, así que con la pantalla apagada o la ventanita
/// cerrada la música se pausa como antes. La radio no la necesita: sigue en
/// segundo plano con su notificación.
///
/// La parte nativa está en `MainActivity.kt`.
class PictureInPicture extends ChangeNotifier {
  PictureInPicture({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(AppConstants.pipChannelName) {
    _channel.setMethodCallHandler(_handle);
  }

  final MethodChannel _channel;

  /// Botón de la ventanita que tocó el usuario: `previous`, `toggle` o `next`.
  void Function(String command)? onAction;

  bool _active = false;
  ({bool enabled, bool playing, bool hasPrevious, bool hasNext})? _sent;

  /// `true` mientras la app se ve dentro de la ventanita.
  bool get active => _active;

  /// Activa la ventanita automática ([enabled]) y actualiza sus botones.
  Future<void> update({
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
    if (state == _sent) return;
    _sent = state;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('update', {
        'enabled': enabled,
        'playing': playing,
        'hasPrevious': hasPrevious,
        'hasNext': hasNext,
      });
    } on MissingPluginException {
      // Pruebas o plataformas sin la parte nativa.
    } on PlatformException {
      // El celular no admite la ventana flotante.
    }
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'changed':
        final active = call.arguments == true;
        if (active == _active) return;
        _active = active;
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
