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
  })  : _client = client ?? http.Client(),
        _bundle = bundle ?? rootBundle;

  final StorageService _storage;
  final http.Client _client;
  final AssetBundle _bundle;

  Future<List<MusicMix>> loadMixes() async {
    final (mixes, _) = await loadJsonWithFallback(
      client: _client,
      bundle: _bundle,
      url: AppConstants.musicCatalogUrl,
      assetPath: AppConstants.musicCatalogAssetPath,
      cached: _storage.getMusicCatalogCache(),
      saveCache: _storage.saveMusicCatalogCache,
      parse: parseMixesJson,
      isUsable: (mixes) => mixes.isNotEmpty,
    );
    return mixes;
  }
}
