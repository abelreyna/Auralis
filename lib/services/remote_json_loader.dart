import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';

/// Carga un JSON del repositorio con dos respaldos: primero GitHub, luego la
/// última copia descargada ([cached]) y, si todo falla, la copia empaquetada
/// en la app ([assetPath]). Devuelve el resultado y si vino de la red.
///
/// Lo usan el catálogo de radios y el de mixes de música.
Future<(T, bool)> loadJsonWithFallback<T>({
  required http.Client client,
  required AssetBundle bundle,
  required String url,
  required String assetPath,
  required String? cached,
  required Future<void> Function(String body) saveCache,
  required T Function(String body) parse,
  required bool Function(T value) isUsable,
}) async {
  try {
    final response = await client
        .get(
          Uri.parse(url),
          headers: const {'User-Agent': AppConstants.userAgent},
        )
        .timeout(AppConstants.networkTimeout);
    if (response.statusCode == 200) {
      final body = utf8.decode(response.bodyBytes);
      final value = parse(body);
      if (isUsable(value)) {
        await saveCache(body);
        return (value, true);
      }
    }
  } catch (_) {
    // Sin conexión o repositorio privado: se usa la copia local.
  }

  if (cached != null) {
    final value = parse(cached);
    if (isUsable(value)) return (value, false);
  }

  return (parse(await bundle.loadString(assetPath)), false);
}
