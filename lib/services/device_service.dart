import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';

/// Datos del teléfono que da Android (`MainActivity.kt`): el país donde está,
/// los nombres de los países en cada idioma y el dictado por voz.
class DeviceService {
  const DeviceService();

  static const MethodChannel _app = MethodChannel(AppConstants.appChannelName);
  static const MethodChannel _voice = MethodChannel(
    AppConstants.voiceChannelName,
  );

  /// País donde está el teléfono, en código ISO («PE», «US»): primero el de
  /// la red móvil, luego el del chip y por último la región del teléfono. No
  /// usa el GPS ni pide permisos. `null` si no se sabe.
  Future<String?> country() async {
    String? code;
    try {
      code = await _app.invokeMethod<String>('deviceCountry');
    } on PlatformException {
      code = null;
    } on MissingPluginException {
      code = null;
    }
    code ??= PlatformDispatcher.instance.locale.countryCode;
    code = code?.trim().toUpperCase();
    return code != null && RegExp(r'^[A-Z]{2}$').hasMatch(code) ? code : null;
  }

  /// Cuándo se instaló la app (en milisegundos) y si después se actualizó.
  /// `null` si el teléfono no lo da.
  Future<({int installedAt, bool updated})?> installInfo() async {
    try {
      final info = await _app.invokeMapMethod<String, Object>('installInfo');
      final installedAt = info?['installedAt'];
      final updated = info?['updated'];
      if (installedAt is! int || updated is! bool) return null;
      return (installedAt: installedAt, updated: updated);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Nombres de todos los países en [language] («es», «en», «pt»), por código
  /// ISO. Vacío si el teléfono no los da (los nombres de Radio Browser quedan
  /// de respaldo).
  Future<Map<String, String>> countryNames(String language) async {
    try {
      final names = await _app.invokeMapMethod<String, String>('countryNames', {
        'language': language,
      });
      return names ?? const {};
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  /// El dictado por voz usa el reconocimiento de voz de Android, que muestra
  /// su propia ventana; la app no graba audio ni pide el micrófono.
  bool get supportsVoiceSearch =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Escucha lo que dice el usuario y devuelve el texto, o `null` si no dijo
  /// nada o canceló. Lanza [VoiceSearchUnavailable] si el teléfono no tiene
  /// reconocimiento de voz.
  Future<String?> listen({
    required String language,
    required String prompt,
  }) async {
    try {
      final text = await _voice.invokeMethod<String>('listen', {
        'language': language,
        'prompt': prompt,
      });
      final trimmed = text?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    } on PlatformException catch (error) {
      if (error.code == 'unavailable') throw const VoiceSearchUnavailable();
      return null;
    } on MissingPluginException {
      throw const VoiceSearchUnavailable();
    }
  }
}

class VoiceSearchUnavailable implements Exception {
  const VoiceSearchUnavailable();
}

/// Bandera de un país con emojis («PE» → 🇵🇪).
String countryFlag(String code) {
  if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(code)) return '🌐';
  return String.fromCharCodes(
    code.toUpperCase().codeUnits.map((unit) => 0x1F1E6 + unit - 0x41),
  );
}
