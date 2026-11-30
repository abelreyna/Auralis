import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/text_utils.dart';
import '../l10n/l10n.dart';
import '../models/song.dart';
import 'storage_service.dart';

enum YoutubeErrorKind { notConfigured, quotaExceeded, keyRejected, network }

/// Error de la API de YouTube con un mensaje listo para mostrar.
class YoutubeException implements Exception {
  const YoutubeException(this.kind);

  final YoutubeErrorKind kind;

  String get message => switch (kind) {
    YoutubeErrorKind.notConfigured => appStrings.youtubeNotConfigured,
    YoutubeErrorKind.quotaExceeded => appStrings.youtubeQuotaExceeded,
    YoutubeErrorKind.keyRejected => appStrings.youtubeKeyRejected,
    YoutubeErrorKind.network => appStrings.youtubeNetwork,
  };

  @override
  String toString() => 'YoutubeException($kind)';
}

/// Encabezados con los que la app se identifica ante Google para que acepte
/// una clave restringida a la app.
typedef IdentityHeaders = Future<Map<String, String>> Function();

/// Búsqueda de canciones y lectura de playlists con la API de datos de
/// YouTube v3.
///
/// El cupo gratuito es de 10 000 unidades al día para todos los usuarios: una
/// búsqueda cuesta 100 y leer una playlist o los datos de los videos, 1. Por
/// eso las respuestas se guardan en el teléfono ([AppConstants.youtubeSearchCacheTtl]).
///
/// Las búsquedas dan prioridad al país de las radios ([region]) y al idioma
/// de la app ([language]), y se descartan los videos bloqueados en ese país.
class YoutubeApiService {
  YoutubeApiService({
    required this._storage,
    http.Client? client,
    this._apiKey = AppConstants.youtubeApiKey,
    IdentityHeaders? identityHeaders,
    DateTime Function()? clock,
    String Function()? region,
    String Function()? language,
  }) : _client = client ?? http.Client(),
       _identityHeaders = identityHeaders ?? appIdentityHeaders,
       _clock = clock ?? DateTime.now,
       _region = region ?? (() => AppConstants.defaultCountryCode),
       _language = language ?? (() => 'es');

  final StorageService _storage;
  final http.Client _client;
  final String _apiKey;
  final IdentityHeaders _identityHeaders;
  final DateTime Function() _clock;
  final String Function() _region;
  final String Function() _language;

  /// País para el que se buscan y filtran los videos («PE», «US»).
  String get region => _region();

  Map<String, dynamic>? _cache;

  /// `false` si la app se compiló sin clave: no se puede buscar.
  bool get isConfigured => _apiKey.isNotEmpty;

  /// Canciones que coinciden con [query], solo videos de música que se pueden
  /// reproducir dentro de otras apps.
  Future<List<Song>> search(String query) async {
    final region = _region();
    final language = _language();
    final key = 's:$region:$language:${normalizeText(query)}';
    final cached = _readCache(key, AppConstants.youtubeSearchCacheTtl);
    if (cached != null) return cached;
    final params = {
      'part': 'id',
      'type': 'video',
      'q': query,
      'maxResults': '${AppConstants.youtubeSearchResults}',
      'videoCategoryId': '10',
      'videoEmbeddable': 'true',
      'videoSyndicated': 'true',
      'regionCode': region,
      'relevanceLanguage': language,
    };
    Map<String, dynamic> json;
    try {
      json = await _get('search', params);
    } on _InvalidRegion {
      // YouTube no tiene todos los países: se busca sin país.
      json = await _get('search', params..remove('regionCode'));
    }
    final ids = [
      for (final item in _items(json))
        if (item['id'] case {'videoId': final String id}) id,
    ];
    final songs = await _videos(ids, region);
    await _writeCache(key, songs);
    return songs;
  }

  /// Canciones de una playlist pública de YouTube (hasta 50).
  Future<List<Song>> playlistSongs(String playlistId) async {
    final region = _region();
    final key = 'p:$region:$playlistId';
    final cached = _readCache(key, AppConstants.youtubePlaylistCacheTtl);
    if (cached != null) return cached;
    final json = await _get('playlistItems', {
      'part': 'contentDetails',
      'playlistId': playlistId,
      'maxResults': '50',
    });
    final ids = [
      for (final item in _items(json))
        if (item['contentDetails'] case {'videoId': final String id}) id,
    ];
    final songs = await _videos(ids, region);
    await _writeCache(key, songs);
    return songs;
  }

  /// Datos y duración de cada video, en el mismo orden. Descarta los que no
  /// se pueden insertar en otras apps o están bloqueados en [region].
  Future<List<Song>> _videos(List<String> ids, String region) async {
    if (ids.isEmpty) return const [];
    final json = await _get('videos', {
      'part': 'snippet,contentDetails,status',
      'id': ids.join(','),
      'maxResults': '50',
    });
    final byId = <String, Song>{};
    for (final item in _items(json)) {
      final id = item['id'];
      final snippet = item['snippet'];
      if (id is! String || snippet is! Map<String, dynamic>) continue;
      final status = item['status'];
      if (status is Map && status['embeddable'] == false) continue;
      final details = item['contentDetails'];
      if (details is Map &&
          !_availableIn(details['regionRestriction'], region)) {
        continue;
      }
      byId[id] = Song(
        videoId: id,
        title: (snippet['title'] ?? '').toString(),
        artist: cleanChannelName((snippet['channelTitle'] ?? '').toString()),
        thumbnailUrl: _thumbnail(snippet['thumbnails']),
        duration: details is Map
            ? parseIsoDuration((details['duration'] ?? '').toString())
            : null,
      );
    }
    return [for (final id in ids) ?byId[id]];
  }

  /// `regionRestriction` de YouTube: lista de países donde se permite o
  /// donde se bloquea el video.
  static bool _availableIn(Object? restriction, String region) {
    if (restriction is! Map) return true;
    final allowed = restriction['allowed'];
    if (allowed is List && !allowed.contains(region)) return false;
    final blocked = restriction['blocked'];
    return !(blocked is List && blocked.contains(region));
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params,
  ) async {
    if (!isConfigured) {
      throw const YoutubeException(YoutubeErrorKind.notConfigured);
    }
    final uri = Uri.https(AppConstants.youtubeApiHost, '/youtube/v3/$path', {
      ...params,
      'key': _apiKey,
    });
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              ...await _identityHeaders(),
            },
          )
          .timeout(AppConstants.networkTimeout);
    } catch (_) {
      throw const YoutubeException(YoutubeErrorKind.network);
    }

    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (response.statusCode == 200 && body is Map<String, dynamic>) return body;

    const quotaReasons = {
      'quotaExceeded',
      'dailyLimitExceeded',
      'rateLimitExceeded',
      'userRateLimitExceeded',
    };
    final reasons = _errorReasons(body).toList();
    if (reasons.any(quotaReasons.contains)) {
      throw const YoutubeException(YoutubeErrorKind.quotaExceeded);
    }
    if (reasons.contains('invalidRegionCode')) throw const _InvalidRegion();
    if (response.statusCode == 400 || response.statusCode == 403) {
      throw const YoutubeException(YoutubeErrorKind.keyRejected);
    }
    throw const YoutubeException(YoutubeErrorKind.network);
  }

  static Iterable<Map<String, dynamic>> _items(Map<String, dynamic> json) {
    final items = json['items'];
    return items is List ? items.whereType<Map<String, dynamic>>() : const [];
  }

  static Iterable<String> _errorReasons(Object? body) sync* {
    if (body case {'error': {'errors': final List errors}}) {
      for (final error in errors) {
        if (error case {'reason': final String reason}) yield reason;
      }
    }
  }

  static String _thumbnail(Object? thumbnails) {
    if (thumbnails is! Map) return '';
    for (final size in const ['high', 'medium', 'default']) {
      if (thumbnails[size] case {'url': final String url}) return url;
    }
    return '';
  }

  // ---------------------------------------------------------------------------
  // Caché en el teléfono
  // ---------------------------------------------------------------------------

  Map<String, dynamic> get _entries {
    final cache = _cache;
    if (cache != null) return cache;
    Map<String, dynamic> loaded = {};
    final raw = _storage.getYoutubeCache();
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) loaded = decoded;
      } on FormatException {
        // Caché dañada: se empieza de cero.
      }
    }
    return _cache = loaded;
  }

  List<Song>? _readCache(String key, Duration ttl) {
    final entry = _entries[key];
    if (entry is! Map) return null;
    final savedAt = entry['t'];
    final songs = entry['canciones'];
    if (savedAt is! int || songs is! List) return null;
    final age = _clock().difference(
      DateTime.fromMillisecondsSinceEpoch(savedAt),
    );
    if (age > ttl) return null;
    return songs
        .whereType<Map<String, dynamic>>()
        .map(Song.fromJson)
        .where((song) => song.isValid)
        .toList();
  }

  Future<void> _writeCache(String key, List<Song> songs) async {
    final entries = _entries
      ..remove(key)
      ..[key] = {
        't': _clock().millisecondsSinceEpoch,
        'canciones': songs.map((song) => song.toJson()).toList(),
      };
    // Los mapas de Dart conservan el orden de inserción: se descartan las
    // entradas más antiguas.
    while (entries.length > AppConstants.youtubeCacheEntries) {
      entries.remove(entries.keys.first);
    }
    await _storage.saveYoutubeCache(jsonEncode(entries));
  }
}

/// YouTube no reconoce el país pedido (no tiene todos).
class _InvalidRegion implements Exception {
  const _InvalidRegion();
}

/// Convierte la duración ISO 8601 de YouTube ("PT1H2M3S") en [Duration].
Duration? parseIsoDuration(String value) {
  final match = RegExp(r'^P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$')
      .firstMatch(value);
  if (match == null || value == 'P' || value == 'PT') return null;
  int part(int group) => int.tryParse(match.group(group) ?? '') ?? 0;
  return Duration(
    days: part(1),
    hours: part(2),
    minutes: part(3),
    seconds: part(4),
  );
}

/// Encabezados de identidad de la app. Android envía el paquete y la huella
/// SHA-1 del certificado con que se firmó la app instalada (la de Play o la de
/// depuración), que es lo que Google compara con las restricciones de la
/// clave.
Future<Map<String, String>> appIdentityHeaders() async {
  final cached = _identityCache;
  if (cached != null) return cached;
  var headers = const <String, String>{};
  try {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final sha1 = await const MethodChannel(AppConstants.appChannelName)
            .invokeMethod<String>('signatureSha1');
        if (sha1 != null && sha1.isNotEmpty) {
          headers = {
            'X-Android-Package': AppConstants.androidPackageId,
            'X-Android-Cert': sha1,
          };
        }
      case TargetPlatform.iOS:
        headers = const {'X-Ios-Bundle-Identifier': AppConstants.iosBundleId};
      default:
        break;
    }
  } on PlatformException {
    // Sin huella la clave restringida rechazará la búsqueda, y se avisará.
  } on MissingPluginException {
    // Pruebas o plataformas sin el canal nativo.
  }
  return _identityCache = headers;
}

Map<String, String>? _identityCache;
