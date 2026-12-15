import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/text_utils.dart';
import '../models/radio_country.dart';
import '../models/station_model.dart';
import 'remote_json_loader.dart';
import 'storage_service.dart';

/// Resultado de cargar el catálogo híbrido.
class StationCatalog {
  const StationCatalog({
    this.received = 0,
    this.hasMore = false,
    required this.stations,
    required this.curatedFromNetwork,
    required this.radioBrowserAvailable,
  });

  final List<Station> stations;

  /// Emisoras recibidas de Radio Browser, contando las repetidas.
  final int received;

  /// El país tiene más emisoras que las de esta descarga.
  final bool hasMore;

  /// `true` si el JSON curado se descargó de GitHub en esta carga (y no de la
  /// caché o de la copia empaquetada).
  final bool curatedFromNetwork;

  /// `false` si ningún servidor de Radio Browser respondió.
  final bool radioBrowserAvailable;
}

/// Una parte del catálogo de Radio Browser. `received` cuenta lo que envió el
/// servidor, incluidas las entradas inválidas, para saber dónde sigue la
/// siguiente parte.
typedef StationPage = ({List<Station> stations, int received, bool hasMore});

/// Servicio híbrido: combina el JSON curado de GitHub (radios del Perú) con
/// las emisoras de Radio Browser API del país elegido.
class RadioApiService {
  RadioApiService({
    required this._storage,
    http.Client? client,
    AssetBundle? bundle,
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _bundle = bundle ?? rootBundle,
       _clock = clock ?? DateTime.now;

  final StorageService _storage;
  final http.Client _client;
  final AssetBundle _bundle;
  final DateTime Function() _clock;

  static const Map<String, String> _headers = {
    'User-Agent': AppConstants.userAgent,
  };

  /// Descarga ambos catálogos en paralelo y los une. El curado solo se usa
  /// con las radios del Perú ([AppConstants.curatedCountryCode]).
  Future<StationCatalog> loadCatalog({
    String countryCode = AppConstants.defaultCountryCode,
  }) async {
    final curatedFuture = countryCode == AppConstants.curatedCountryCode
        ? _loadCurated()
        : Future.value((const <Station>[], false));
    final automatedFuture = fetchRadioBrowserPage(countryCode);
    final (curated, fromNetwork) = await curatedFuture;
    final automated = await automatedFuture;
    return StationCatalog(
      stations: mergeStations(curated, automated?.stations ?? const []),
      received: automated?.received ?? 0,
      hasMore: automated?.hasMore ?? false,
      curatedFromNetwork: fromNetwork,
      radioBrowserAvailable: automated != null,
    );
  }

  /// Catálogo curado: primero GitHub, luego la última copia descargada y, si
  /// todo falla, el JSON empaquetado en la app.
  Future<(List<Station>, bool)> _loadCurated() => loadJsonWithFallback(
    client: _client,
    bundle: _bundle,
    url: AppConstants.curatedJsonUrl,
    assetPath: AppConstants.curatedAssetPath,
    cached: _storage.getCuratedCache(),
    saveCache: _storage.saveCuratedCache,
    parse: parseCuratedJson,
    isUsable: (stations) => stations.isNotEmpty,
  );

  /// Emisoras de un país en Radio Browser ordenadas por popularidad, a partir
  /// de la posición [offset]. Devuelve `null` si ningún servidor respondió.
  Future<StationPage?> fetchRadioBrowserPage(
    String countryCode, {
    int offset = 0,
  }) => _searchStations(countryCode, AppConstants.radioBrowserLimit, {
    if (offset > 0) 'offset': '$offset',
  });

  /// Busca por nombre en todo el catálogo de un país, también entre las
  /// emisoras que aún no se descargaron.
  Future<List<Station>> searchByName(String countryCode, String name) async {
    final page = await _searchStations(
      countryCode,
      AppConstants.radioBrowserSearchLimit,
      {'name': name},
    );
    return page?.stations ?? const [];
  }

  /// Algunas emisoras de un país, al azar.
  Future<List<Station>> fetchRandomStations(String countryCode) async {
    final page = await _searchStations(countryCode, 5, {'order': 'random'});
    return page?.stations ?? const [];
  }

  Future<StationPage?> _searchStations(
    String countryCode,
    int limit,
    Map<String, String> extra,
  ) async {
    for (final host in AppConstants.radioBrowserHosts) {
      try {
        final uri = Uri.https(host, '/json/stations/search', {
          'countrycode': countryCode,
          'hidebroken': 'true',
          'order': 'clickcount',
          'reverse': 'true',
          'limit': '$limit',
          ...extra,
        });
        final response = await _client
            .get(uri, headers: _headers)
            .timeout(AppConstants.networkTimeout);
        if (response.statusCode == 200) {
          final body = utf8.decode(response.bodyBytes);
          final received = (jsonDecode(body) as List<dynamic>).length;
          return (
            stations: parseRadioBrowserJson(body),
            received: received,
            hasMore: received >= limit,
          );
        }
      } catch (_) {
        // Se prueba con el siguiente servidor espejo.
      }
    }
    return null;
  }

  /// Países con radios en Radio Browser, de más a menos radios. Se guardan una
  /// semana; sin conexión se usa la última lista guardada (o una vacía).
  Future<List<RadioCountry>> fetchCountries() async {
    final cache = _readCountriesCache();
    if (cache != null &&
        _clock().difference(cache.$1) < AppConstants.countriesCacheTtl) {
      return cache.$2;
    }
    for (final host in AppConstants.radioBrowserHosts) {
      try {
        final uri = Uri.https(host, '/json/countries', {
          'hidebroken': 'true',
          'order': 'stationcount',
          'reverse': 'true',
        });
        final response = await _client
            .get(uri, headers: _headers)
            .timeout(AppConstants.networkTimeout);
        if (response.statusCode != 200) continue;
        final countries = parseCountriesJson(utf8.decode(response.bodyBytes));
        if (countries.isEmpty) continue;
        await _storage.saveCountriesCache(
          jsonEncode({
            'saved': _clock().millisecondsSinceEpoch,
            'countries': [for (final country in countries) country.toJson()],
          }),
        );
        return countries;
      } catch (_) {
        // Se prueba con el siguiente servidor espejo.
      }
    }
    return cache?.$2 ?? const [];
  }

  (DateTime, List<RadioCountry>)? _readCountriesCache() {
    final raw = _storage.getCountriesCache();
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final countries = (json['countries'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(RadioCountry.fromJson)
          .where((country) => country.isValid)
          .toList();
      final saved = DateTime.fromMillisecondsSinceEpoch(json['saved'] as int);
      return countries.isEmpty ? null : (saved, countries);
    } catch (_) {
      return null;
    }
  }

  /// Países de `/json/countries` con al menos
  /// [AppConstants.radioBrowserMinStations] radios. Radio Browser repite
  /// algunos países con nombres distintos: se suman.
  static List<RadioCountry> parseCountriesJson(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return const [];
    }
    if (decoded is! List) return const [];
    final byCode = <String, RadioCountry>{};
    for (final country
        in decoded
            .whereType<Map<String, dynamic>>()
            .map(RadioCountry.fromRadioBrowser)
            .where((country) => country.isValid)) {
      final previous = byCode[country.code];
      byCode[country.code] = previous == null
          ? country
          : RadioCountry(
              code: country.code,
              name: previous.name,
              stationCount: previous.stationCount + country.stationCount,
            );
    }
    return byCode.values
        .where(
          (country) =>
              country.stationCount >= AppConstants.radioBrowserMinStations,
        )
        .toList()
      ..sort((a, b) => b.stationCount.compareTo(a.stationCount));
  }

  /// Busca una emisora concreta de Radio Browser por su ID (`rb_<uuid>`).
  /// Se usa cuando un enlace compartido apunta a una emisora que no está en
  /// la lista descargada.
  Future<Station?> fetchRadioBrowserStation(String stationId) async {
    if (!stationId.startsWith('rb_')) return null;
    final uuid = stationId.substring(3);
    for (final host in AppConstants.radioBrowserHosts) {
      try {
        final uri = Uri.https(host, '/json/stations/byuuid/$uuid');
        final response = await _client
            .get(uri, headers: _headers)
            .timeout(AppConstants.networkTimeout);
        if (response.statusCode == 200) {
          final stations = parseRadioBrowserJson(
            utf8.decode(response.bodyBytes),
          );
          return stations.isEmpty ? null : stations.first;
        }
      } catch (_) {
        // Se prueba con el siguiente servidor espejo.
      }
    }
    return null;
  }

  static List<Station> parseCuratedJson(String body) =>
      _parseList(body, Station.fromJson);

  static List<Station> parseRadioBrowserJson(String body) =>
      _parseList(body, Station.fromRadioBrowser);

  /// Decodifica una lista JSON de emisoras ignorando entradas inválidas. Un
  /// cuerpo mal formado devuelve una lista vacía en lugar de lanzar error.
  static List<Station> _parseList(
    String body,
    Station Function(Map<String, dynamic>) parse,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return const [];
    }
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(parse)
        .where((station) => station.isValid)
        .toList();
  }

  /// Une el catálogo curado con el automático. El curado tiene prioridad: se
  /// descartan las emisoras de Radio Browser que repiten una curada (mismo
  /// stream o mismo nombre en la misma región) y los duplicados internos de
  /// Radio Browser.
  static List<Station> mergeStations(
    List<Station> curated,
    List<Station> automated,
  ) {
    final result = <Station>[];
    final seenIds = <String>{};
    final seenStreams = <String>{};
    final seenNames = <String, Set<String>>{};

    bool isDuplicate(Station station) {
      if (seenIds.contains(station.id)) return true;
      if (seenStreams.contains(streamKey(station.urlStream))) return true;
      final name = nameKey(station.nombre);
      final regions = seenNames[name];
      if (name.isEmpty || regions == null) return false;
      return station.region.isEmpty ||
          regions.contains('') ||
          regions.contains(station.region);
    }

    void add(Station station) {
      result.add(station);
      seenIds.add(station.id);
      seenStreams.add(streamKey(station.urlStream));
      final name = nameKey(station.nombre);
      if (name.isNotEmpty) {
        seenNames.putIfAbsent(name, () => <String>{}).add(station.region);
      }
    }

    for (final station in curated) {
      if (!seenIds.contains(station.id)) add(station);
    }
    for (final station in automated) {
      if (!isDuplicate(station)) add(station);
    }
    return result;
  }

  /// Clave de comparación de una URL de stream: sin esquema, parámetros ni
  /// barra final.
  static String streamKey(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return url.trim().toLowerCase();
    var path = uri.path;
    while (path.endsWith('/') || path.endsWith(';')) {
      path = path.substring(0, path.length - 1);
    }
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.host.toLowerCase()}$port$path';
  }

  static const Set<String> _nameStopWords = {
    'radio',
    'fm',
    'am',
    'f',
    'm',
    'la',
    'el',
    'lima',
    'peru',
    'en',
    'vivo',
    'online',
    'de',
    'stereo',
    'estereo',
  };

  /// Frecuencias dentro de un nombre ya normalizado: "94.3", "620 am",
  /// "fm 95".
  static final RegExp _frequencyInName = RegExp(
    r'\b\d{2,4}[.,]\d{1,2}\b'
    r'|\b\d{2,4}\s*(?=(?:fm|am|mhz|khz)\b)'
    r'|\b(?:fm|am)\s*\d{2,4}\b',
  );

  /// Clave de comparación de un nombre: sin tildes, frecuencia, signos ni
  /// palabras genéricas ("Radio Corazón (94.3 FM Lima)" → "corazon"). Los
  /// demás números se conservan: "BBC Radio 1" y "BBC Radio 2" son distintas.
  static String nameKey(String name) {
    return normalizeText(name)
        .replaceAll(_frequencyInName, ' ')
        .split(RegExp(r'[^a-z0-9]+'))
        .where((word) => word.isNotEmpty && !_nameStopWords.contains(word))
        .join(' ');
  }
}
