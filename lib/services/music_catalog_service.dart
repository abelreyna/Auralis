import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/music_mix.dart';
import 'remote_json_loader.dart';
import 'storage_service.dart';

/// Mixes recomendados de `musica_peru.json`: se pueden cambiar en GitHub sin
/// publicar una actualización de la app.
class MusicCatalogService {
  MusicCatalogService({
    required this._storage,
    http.Client? client,
    AssetBundle? bundle,
    this._clock = DateTime.now,
  }) : _client = client ?? http.Client(),
       _bundle = bundle ?? rootBundle;

  final StorageService _storage;
  final http.Client _client;
  final AssetBundle _bundle;
  final DateTime Function() _clock;

  Future<List<MusicMix>> loadMixes() async {
    final (mixes, _) = await loadJsonWithFallback(
      client: _client,
      bundle: _bundle,
      url: AppConstants.musicCatalogUrl,
      assetPath: AppConstants.musicCatalogAssetPath,
      cache: _storage.cache,
      cacheKey: AppConstants.musicCatalogCacheKey,
      freshFor: AppConstants.catalogCacheTtl,
      clock: _clock,
      parse: parseMixesJson,
      isUsable: (mixes) => mixes.isNotEmpty,
    );
    return mixes;
  }
}
