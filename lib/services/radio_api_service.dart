import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/text_utils.dart';
import '../core/constants.dart';
import '../core/security.dart';
import '../core/station_logos.dart';
import '../core/station_keys.dart';
import '../models/radio_country.dart';
import '../models/station_blocklist.dart';
import '../models/station_model.dart';
import 'cache_store.dart';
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

/// Los catálogos se leen en segundo plano a partir de este tamaño (en bytes),
/// para que la pantalla no se trabe mientras tanto.
const int _backgroundThreshold = 64 * 1024;

/// Lee una respuesta de Radio Browser. También devuelve el texto ya reducido
/// que se guarda en la caché (solo lo que usa la app: unas 4 veces menos).
(StationPage, String) _decodePage(Uint8List bytes, int limit) {
  final body = utf8.decode(bytes);
  final received = (jsonDecode(body) as List<dynamic>).length;
  final stations = RadioApiService.parseRadioBrowserJson(body);
  for (final station in stations) {
    station.prepare();
  }
  final page = (
    stations: stations,
    received: received,
    hasMore: received >= limit,
  );
  return (
    page,
    jsonEncode({
      'r': received,
      'm': page.hasMore,
      's': [for (final station in stations) station.toJson()],
    }),
  );
}

/// Lee una parte guardada en la caché; `null` si está dañada.
StationPage? _decodeCachedPage(String body) {
  try {
    if (jsonDecode(body) case {
      'r': final int received,
      'm': final bool hasMore,
      's': final List<dynamic> list,
    }) {
      final stations = list
          .whereType<Map<String, dynamic>>()
          .map(
            (json) =>
                Station.fromJson(json, source: StationSource.radioBrowser),
          )
          .where((station) => station.isValid)
          .toList();
      for (final station in stations) {
        station.prepare();
      }
      return (stations: stations, received: received, hasMore: hasMore);
    }
  } on FormatException {
    // Se descarga otra vez.
  }
  return null;
}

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

  CacheStore get _cache => _storage.cache;

  /// El último servidor que respondió va primero: si uno está caído no se
  /// vuelve a esperar por él en cada petición.
  final List<String> _hosts = [...AppConstants.radioBrowserHosts];

  void _preferHost(String host) {
    if (_hosts.first == host) return;
    _hosts
      ..remove(host)
      ..insert(0, host);
  }

  static const Map<String, String> _headers = {
    'User-Agent': AppConstants.userAgent,
  };

  /// Catálogo guardado de un país, sin usar internet, y si todavía es
  /// reciente. `null` si nunca se descargó.
  Future<({StationCatalog catalog, bool isFresh})?> cachedCatalog(
    String countryCode,
  ) async {
    final page = await _cachedPage(_pageKey(countryCode, 0));
    if (page == null || page.$1.stations.isEmpty) return null;
    var curated = const <Station>[];
    if (_usesCurated(countryCode)) {
      final entry = await _cache.read(AppConstants.curatedCacheKey);
      if (entry == null) return null;
      curated = parseCuratedJson(entry.body);
      if (curated.isEmpty) return null;
    }
    return (
      catalog: StationCatalog(
        stations: _mergeCatalog(countryCode, curated, page.$1.stations),
        received: page.$1.received,
        hasMore: page.$1.hasMore,
        curatedFromNetwork: false,
        radioBrowserAvailable: true,
      ),
      isFresh: page.$2,
    );
  }

  /// Vuelve a pedir la lista propia, que pesa poco, aunque el resto del
  /// catálogo guardado sea reciente: así los logos y señales corregidos llegan
  /// al abrir la app. `null` si no cambió.
  Future<StationCatalog?> refreshCurated(String countryCode) async {
    if (!_usesCurated(countryCode)) return null;
    final before = await _cache.read(AppConstants.curatedCacheKey);
    final (_, fromNetwork) = await _loadCurated();
    if (!fromNetwork) return null;
    final after = await _cache.read(AppConstants.curatedCacheKey);
    if (after == null || after.body == before?.body) return null;
    return (await cachedCatalog(countryCode))?.catalog;
  }

  static bool _usesCurated(String countryCode) =>
      countryCode == AppConstants.curatedCountryCode ||
      countryCode == AppConstants.worldCode;

  /// En «Todo el mundo» van primero las más escuchadas y las curadas del Perú
  /// quedan al final, para que también se encuentren al buscar.
  static List<Station> _mergeCatalog(
    String countryCode,
    List<Station> curated,
    List<Station> automated,
  ) => countryCode == AppConstants.worldCode
      ? mergeStations(const [], [...automated, ...curated])
      : mergeStations(curated, automated);

  static String _pageKey(String countryCode, int offset) =>
      'radios:1:$countryCode:$offset';

  /// Una parte guardada y si todavía es reciente.
  Future<(StationPage, bool)?> _cachedPage(
    String key, [
    Duration ttl = AppConstants.catalogCacheTtl,
  ]) async {
    final entry = await _cache.read(key);
    if (entry == null) return null;
    final body = entry.body;
    final page = body.length > _backgroundThreshold
        ? await Isolate.run(() => _decodeCachedPage(body))
        : _decodeCachedPage(body);
    return page == null ? null : (page, entry.isFresh(_clock(), ttl));
  }

  /// Descarga ambos catálogos en paralelo y los une. El curado solo se usa
  /// con las radios del Perú ([AppConstants.curatedCountryCode]).
  Future<StationCatalog> loadCatalog({
    String countryCode = AppConstants.defaultCountryCode,
  }) async {
    final curatedFuture = _usesCurated(countryCode)
        ? _loadCurated()
        : Future.value((const <Station>[], false));
    final automatedFuture = fetchRadioBrowserPage(countryCode);
    final (curated, fromNetwork) = await curatedFuture;
    final automated = await automatedFuture;
    return StationCatalog(
      stations: _mergeCatalog(
        countryCode,
        curated,
        automated?.stations ?? const [],
      ),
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
    cache: _cache,
    cacheKey: AppConstants.curatedCacheKey,
    clock: _clock,
    parse: parseCuratedJson,
    isUsable: (stations) => stations.isNotEmpty,
  );

  /// Emisoras retiradas que ya se conocían, sin usar internet: la última copia
  /// descargada o la incluida en la app.
  Future<StationBlocklist> cachedBlocklist() async {
    final entry = await _cache.read(AppConstants.blocklistCacheKey);
    final saved = entry == null ? null : StationBlocklist.parse(entry.body);
    if (saved != null) return saved;
    try {
      final body = await _bundle.loadString(AppConstants.blocklistAssetPath);
      return StationBlocklist.parse(body) ?? const StationBlocklist();
    } on Object {
      return const StationBlocklist();
    }
  }

  /// Emisoras retiradas, al día desde GitHub.
  Future<StationBlocklist> loadBlocklist() async {
    final (blocklist, _) = await loadJsonWithFallback(
      client: _client,
      bundle: _bundle,
      url: AppConstants.blocklistUrl,
      assetPath: AppConstants.blocklistAssetPath,
      cache: _cache,
      cacheKey: AppConstants.blocklistCacheKey,
      clock: _clock,
      parse: StationBlocklist.parse,
      isUsable: (value) => value != null,
    );
    return blocklist ?? const StationBlocklist();
  }

  /// Logos corregidos: primero los que ya están en el teléfono y después los de
  /// GitHub.
  Future<void> loadLogos() async {
    try {
      final entry = await _cache.read(AppConstants.logosCacheKey);
      final saved = StationLogos.parse(
        entry?.body ?? await _bundle.loadString(AppConstants.logosAssetPath),
      );
      if (saved.isNotEmpty) StationLogos.corrections.value = saved;
      final (logos, _) = await loadJsonWithFallback(
        client: _client,
        bundle: _bundle,
        url: AppConstants.logosUrl,
        assetPath: AppConstants.logosAssetPath,
        cache: _cache,
        cacheKey: AppConstants.logosCacheKey,
        clock: _clock,
        parse: StationLogos.parse,
        isUsable: (value) => value.isNotEmpty,
      );
      if (logos.isNotEmpty) StationLogos.corrections.value = logos;
    } on Object {
      // Sin la lista, cada radio muestra el logo de su catálogo.
    }
  }

  /// Emisoras de un país en Radio Browser ordenadas por popularidad, a partir
  /// de la posición [offset]. Devuelve `null` si ningún servidor respondió.
  Future<StationPage?> fetchRadioBrowserPage(
    String countryCode, {
    int offset = 0,
  }) async {
    final key = _pageKey(countryCode, offset);
    if (offset > 0) {
      final cached = await _cachedPage(key);
      if (cached != null && cached.$2) return cached.$1;
    }
    return _searchStations(countryCode, AppConstants.radioBrowserLimit, {
      if (offset > 0) 'offset': '$offset',
    }, cacheKey: key);
  }

  /// Busca por nombre en todo el catálogo de un país, también entre las
  /// emisoras que aún no se descargaron.
  Future<List<Station>> searchByName(String countryCode, String name) async {
    final query = cleanExternalText(name, maxLength: 60);
    if (query.isEmpty) return const [];
    final key = 'busqueda:1:$countryCode:${query.toLowerCase()}';
    final cached = await _cachedPage(key, AppConstants.stationSearchCacheTtl);
    if (cached != null && cached.$2) return cached.$1.stations;
    var page = await _searchStations(
      countryCode,
      AppConstants.radioBrowserSearchLimit,
      {'name': query},
      cacheKey: key,
    );
    // Radio Browser busca la frase exacta: «radio uyuni» no encuentra «Radio
    // Folklorica Uyuni». Se prueba con la palabra principal y la app filtra
    // después por todas.
    final word = _mainWord(query);
    if (page != null && page.received == 0 && word != null) {
      page = await _searchStations(
        countryCode,
        AppConstants.radioBrowserSearchLimit,
        {'name': word},
        cacheKey: key,
      );
    }
    return (page ?? cached?.$1)?.stations ?? const [];
  }

  /// La palabra más larga de una búsqueda de varias, sin las que llevan casi
  /// todas las radios. `null` si no hay otra que probar.
  static String? _mainWord(String query) {
    const common = {'radio', 'radios', 'fm', 'am', 'online', 'stereo'};
    final words = query
        .split(RegExp(r'\s+'))
        .where(
          (word) => word.length >= 3 && !common.contains(normalizeText(word)),
        )
        .toList();
    if (words.isEmpty) return null;
    final word = words.reduce((a, b) => b.length > a.length ? b : a);
    return word == query ? null : word;
  }

  /// Algunas emisoras de un país, al azar.
  Future<List<Station>> fetchRandomStations(String countryCode) async {
    final page = await _searchStations(countryCode, 5, {'order': 'random'});
    return page?.stations ?? const [];
  }

  Future<StationPage?> _searchStations(
    String countryCode,
    int limit,
    Map<String, String> extra, {
    String? cacheKey,
  }) async {
    for (final host in [..._hosts]) {
      try {
        final uri = Uri.https(host, '/json/stations/search', {
          if (countryCode != AppConstants.worldCode) 'countrycode': countryCode,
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
          final bytes = response.bodyBytes;
          final (page, encoded) = bytes.length > _backgroundThreshold
              ? await Isolate.run(() => _decodePage(bytes, limit))
              : _decodePage(bytes, limit);
          _preferHost(host);
          if (cacheKey != null && page.received > 0) {
            await _cache.write(cacheKey, encoded, savedAt: _clock());
          }
          return page;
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
    final cache = await _readCountriesCache();
    if (cache != null &&
        _clock().difference(cache.$1) < AppConstants.countriesCacheTtl) {
      return cache.$2;
    }
    for (final host in [..._hosts]) {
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
        _preferHost(host);
        await _cache.write(
          AppConstants.countriesCacheKey,
          jsonEncode([for (final country in countries) country.toJson()]),
          savedAt: _clock(),
        );
        return countries;
      } catch (_) {
        // Se prueba con el siguiente servidor espejo.
      }
    }
    return cache?.$2 ?? const [];
  }

  Future<(DateTime, List<RadioCountry>)?> _readCountriesCache() async {
    final entry = await _cache.read(AppConstants.countriesCacheKey);
    if (entry == null) return null;
    try {
      final countries = (jsonDecode(entry.body) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(RadioCountry.fromJson)
          .where((country) => country.isValid)
          .toList();
      return countries.isEmpty ? null : (entry.savedAt, countries);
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
    // El id viene de un enlace que puede escribir cualquiera.
    if (!stationId.startsWith('rb_') || !isValidStationId(stationId)) {
      return null;
    }
    final uuid = stationId.substring(3);
    for (final host in [..._hosts]) {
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
      _parseList(body, (json) => Station.fromJson({'pais': 'PE', ...json}));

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
    final seenNames = <String, List<Station>>{};

    bool isDuplicate(Station station) {
      if (seenIds.contains(station.id)) return true;
      if (seenStreams.contains(station.streamKey)) return true;
      final sameName = seenNames[station.nameKey];
      if (station.nameKey.isEmpty || sameName == null) return false;
      // Dos radios con el mismo nombre en países distintos no son la misma.
      return sameName.any(
        (other) =>
            (station.pais.isEmpty ||
                other.pais.isEmpty ||
                station.pais == other.pais) &&
            (station.region.isEmpty ||
                other.region.isEmpty ||
                station.region == other.region),
      );
    }

    void add(Station station) {
      result.add(station);
      seenIds.add(station.id);
      seenStreams.add(station.streamKey);
      final name = station.nameKey;
      if (name.isNotEmpty) {
        seenNames.putIfAbsent(name, () => <Station>[]).add(station);
      }
    }

    for (final station in curated) {
      if (!seenIds.contains(station.id)) add(station);
    }
    for (final station in automated) {
      // Ningún país llega a tantas: es un tope por si un servidor fallara.
      if (result.length >= AppConstants.maxStationsInMemory) break;
      if (!isDuplicate(station)) add(station);
    }
    return result;
  }

  static String streamKey(String url) => stationStreamKey(url);
  static String nameKey(String name) => stationNameKey(name);
}
