import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'cache_store.dart';

/// Carga un JSON del repositorio: primero GitHub, luego la última copia
/// descargada ([cacheKey]) y, si todo falla, la copia empaquetada en la app
/// ([assetPath]). Devuelve el resultado y si vino de la red.
///
/// Con [freshFor], una copia más reciente que eso se usa sin ir a internet.
///
/// Lo usan el catálogo de radios y la lista de emisoras retiradas.
Future<(T, bool)> loadJsonWithFallback<T>({
  required http.Client client,
  required AssetBundle bundle,
  required String url,
  required String assetPath,
  required CacheStore cache,
  required String cacheKey,
  required T Function(String body) parse,
  required bool Function(T value) isUsable,
  required DateTime Function() clock,
  Duration freshFor = Duration.zero,
}) async {
  final cached = await cache.read(cacheKey);
  if (cached != null && cached.isFresh(clock(), freshFor)) {
    final value = parse(cached.body);
    if (isUsable(value)) return (value, false);
  }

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
        await cache.write(cacheKey, body, savedAt: clock());
        return (value, true);
      }
    }
  } catch (_) {
    // Sin conexión o repositorio privado: se usa la copia local.
  }

  if (cached != null) {
    final value = parse(cached.body);
    if (isUsable(value)) return (value, false);
  }

  return (parse(await bundle.loadString(assetPath)), false);
}
