import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/security.dart';
import '../core/text_utils.dart';
import '../l10n/l10n.dart';
import '../models/radio_country.dart';
import '../models/station_blocklist.dart';
import '../models/station_model.dart';
import '../services/audio_handler.dart';
import '../services/deep_link_service.dart';
import '../services/device_service.dart';
import '../services/radio_api_service.dart';
import '../services/storage_service.dart';

/// Estado global de la app: país y catálogo, filtros, reproducción,
/// favoritos, temporizador y tema.
class RadioProvider extends ChangeNotifier {
  RadioProvider({
    required this._api,
    required StorageService storage,
    required RadioPlayer player,
    required this._device,
  }) : _storage = storage,
       _player = player,
       _countryChoice = storage.getRadioCountry(),
       _themeMode = storage.getThemeMode(),
       _favoriteIds = storage.getFavoriteIds().toList(),
       _favoriteSnapshots = storage.getFavoriteSnapshots(),
       _recentStations = storage.getRecentStations() {
    _subscriptions
      ..add(player.statusStream.listen(_onStatus))
      ..add(player.nowPlayingStream.listen(_onNowPlaying))
      ..add(player.errorStream.listen(_onPlayerError))
      ..add(
        player.skipStream.listen(
          (skip) => skip == RadioSkip.next ? playNext() : playPrevious(),
        ),
      );
  }

  final RadioApiService _api;
  final StorageService _storage;
  final RadioPlayer _player;
  final DeviceService _device;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  // ---------------------------------------------------------------------------
  // País de las radios
  // ---------------------------------------------------------------------------

  String? _countryChoice;
  String? _detectedCountry;
  String? _exploredCountry;
  List<RadioCountry> _countries = const [];
  bool _loadingCountries = false;
  Map<String, String> _countryNames = const {};

  /// País elegido por el usuario en Ajustes; `null` en modo automático.
  String? get countryChoice => _countryChoice;

  /// País donde está el teléfono (red móvil, chip o región del teléfono).
  String? get detectedCountry => _detectedCountry;

  /// País del usuario, con el que siempre abre la app.
  String get homeCountryCode =>
      _countryChoice ?? _detectedCountry ?? AppConstants.defaultCountryCode;

  /// País de las radios que se muestran: el del usuario o el que explora.
  String get countryCode => _exploredCountry ?? homeCountryCode;

  /// Se muestran las radios de todos los países juntos.
  bool get isWorldwide => countryCode == AppConstants.worldCode;

  /// Países con radios, de más a menos radios. Vacío hasta llamar a
  /// [loadCountries].
  List<RadioCountry> get countries => _countries;
  bool get isLoadingCountries => _loadingCountries;

  /// Nombre de un país en el idioma de la app («PE» → «Perú»).
  String countryName(String code) => code == AppConstants.worldCode
      ? appStrings.wholeWorld
      : _countryNames[code] ??
            _countries
                .where((country) => country.code == code)
                .firstOrNull
                ?.name ??
            code;

  /// «🇧🇴 Bolivia» si la radio es de otro país; `null` si es del país del
  /// usuario o no se sabe.
  String? foreignCountry(Station station) =>
      station.pais.isEmpty || station.pais == homeCountryCode
      ? null
      : '${countryFlag(station.pais)} ${countryName(station.pais)}';

  /// Carga los nombres de los países en [language] («es», «en», «pt»).
  Future<void> loadCountryNames(String language) async {
    final names = await _device.countryNames(language);
    if (names.isEmpty) return;
    _countryNames = names;
    notifyListeners();
  }

  /// Descarga la lista de países con radios (una vez por sesión, o de nuevo
  /// si la anterior falló).
  Future<void> loadCountries() async {
    if (_loadingCountries || _countries.isNotEmpty) return;
    _loadingCountries = true;
    notifyListeners();
    try {
      _countries = await _api.fetchCountries();
    } finally {
      _loadingCountries = false;
      notifyListeners();
    }
  }

  /// Cambia el país del usuario, que se recuerda al abrir la app; `null` usa
  /// el país del teléfono.
  Future<void> setCountry(String? code) async {
    final choice = code?.toUpperCase();
    if (choice == _countryChoice && _exploredCountry == null) return;
    final previous = countryCode;
    _countryChoice = choice;
    _exploredCountry = null;
    await _storage.saveRadioCountry(choice);
    if (choice == null) _detectedCountry ??= await _device.country();
    await _showCountry(previous);
  }

  /// Muestra las radios de otro país sin guardarlo: al abrir la app de nuevo
  /// se vuelve al país del usuario. `null` vuelve ya mismo. Con [keepQuery]
  /// repite allí la búsqueda que ya estaba escrita.
  Future<void> exploreCountry(String? code, {bool keepQuery = false}) async {
    final previous = countryCode;
    final explored = code?.toUpperCase();
    _exploredCountry = explored == homeCountryCode ? null : explored;
    await _showCountry(previous, keepQuery: keepQuery);
  }

  /// Repite la búsqueda escrita en las radios de todos los países.
  Future<void> searchWorldwide() =>
      exploreCountry(AppConstants.worldCode, keepQuery: true);

  /// Si el país cambió, quita los filtros y descarga sus radios.
  Future<void> _showCountry(String previous, {bool keepQuery = false}) async {
    if (countryCode == previous) {
      notifyListeners();
      return;
    }
    if (!keepQuery) _query = '';
    _region = null;
    _genre = null;
    _catalogLoaded = 0;
    _hasMoreStations = false;
    _setStations(const []);
    await loadStations();
  }

  // ---------------------------------------------------------------------------
  // Catálogo
  // ---------------------------------------------------------------------------

  List<Station> _stations = const [];
  Map<String, Station> _byId = const {};
  bool _isLoading = false;
  bool _radioBrowserAvailable = true;
  int _loadRequest = 0;
  int _catalogLoaded = 0;
  bool _hasMoreStations = false;
  bool _isLoadingMore = false;
  Timer? _searchTimer;

  /// Emisoras del catálogo del país que ya se descargaron, contando las
  /// repetidas (que en la lista salen una sola vez).
  int get catalogLoaded => _catalogLoaded;

  /// Emisoras que tiene el catálogo del país, o `null` si no se sabe.
  int? get catalogTotal => isWorldwide
      ? worldStationCount
      : _countries
            .where((country) => country.code == countryCode)
            .firstOrNull
            ?.stationCount;

  /// Emisoras de todos los países, o `null` si aún no se sabe.
  int? get worldStationCount => _countries.isEmpty
      ? null
      : _countries.fold<int>(0, (sum, c) => sum + c.stationCount);

  /// Quedan emisoras del país por descargar.
  bool get hasMoreStations => _hasMoreStations;
  bool get isLoadingMore => _isLoadingMore;

  List<Station> get stations => _stations;
  bool get isLoading => _isLoading;
  bool get hasStations => _stations.isNotEmpty;

  /// `false` si no se pudo consultar Radio Browser y solo se muestra el
  /// catálogo curado.
  bool get radioBrowserAvailable => _radioBrowserAvailable;

  List<Station> get featuredStations =>
      _stations.where((station) => station.esDestacada).toList();

  List<Station>? _liveStations;

  /// Emisoras de «Radios en Vivo»: destacadas, favoritas, el resto del
  /// catálogo curado y, si faltan, las más escuchadas del país, sin repetir.
  List<Station> get liveStations => _liveStations ??= _pickLiveStations();

  List<Station> _pickLiveStations() {
    // En «Todo el mundo», las más escuchadas, sin dar prioridad a un país.
    if (isWorldwide) return _stations.take(liveStationsLimit).toList();
    final seen = <String>{};
    return [
      ...featuredStations,
      ...favoriteStations,
      ..._stations.where((s) => s.source == StationSource.curated),
      ..._stations,
    ].where((station) => seen.add(station.id)).take(liveStationsLimit).toList();
  }

  static const int liveStationsLimit = 18;

  /// Muestra las radios del país actual. Si ya se habían descargado aparecen
  /// al instante desde la caché, y solo se busca en internet si esa copia es
  /// de hace horas. Si se cambia de país a mitad de la carga, gana la última.
  Future<void> loadStations() => _loadStations();

  /// Descarga las radios de nuevo (al deslizar la lista hacia abajo).
  Future<void> refreshStations() async {
    await (_loadStations(useCache: false), loadBlocklist()).wait;
  }

  StationBlocklist _blocklist = const StationBlocklist();

  /// Logos corregidos de las emisoras; las tarjetas se actualizan solas.
  Future<void> loadLogos() => _api.loadLogos();

  /// Carga las emisoras retiradas: primero las que ya se conocían y luego la
  /// lista al día. Ninguna se muestra ni se puede reproducir.
  Future<void> loadBlocklist() async {
    if (_blocklist.isEmpty) _applyBlocklist(await _api.cachedBlocklist());
    _applyBlocklist(await _api.loadBlocklist());
  }

  void _applyBlocklist(StationBlocklist blocklist) {
    if (blocklist.isEmpty && _blocklist.isEmpty) return;
    _blocklist = blocklist;
    _setStations(_stations);
    notifyListeners();
    final current = _current;
    if (current != null && blocklist.blocks(current)) unawaited(stop());
  }

  List<Station> _allowed(List<Station> stations) => _blocklist.isEmpty
      ? stations
      : stations.where((station) => !_blocklist.blocks(station)).toList();

  Future<void> _loadStations({bool useCache = true}) async {
    final request = ++_loadRequest;
    _isLoading = true;
    _isLoadingMore = false;
    notifyListeners();
    StationCatalog? shown;
    try {
      if (_countryChoice == null) _detectedCountry ??= await _device.country();
      if (useCache) {
        final cached = await _api.cachedCatalog(countryCode);
        if (request != _loadRequest) return;
        if (cached != null) {
          shown = cached.catalog;
          _showCatalog(shown);
          _isLoading = false;
          notifyListeners();
          await _playPending();
          if (request != _loadRequest) return;
          if (cached.isFresh) {
            _scheduleCatalogSearch(delay: Duration.zero);
            final updated = await _api.refreshCurated(countryCode);
            if (request != _loadRequest || updated == null) return;
            if (_catalogLoaded > shown.received) {
              // Se conservan las radios que el usuario cargó mientras tanto.
              final byId = {for (final s in updated.stations) s.id: s};
              _setStations([for (final s in _stations) byId[s.id] ?? s]);
            } else {
              _showCatalog(updated);
            }
            return;
          }
        }
      }
      final catalog = await _api.loadCatalog(countryCode: countryCode);
      if (request != _loadRequest) return;
      // Con la copia en pantalla, no se cambia por una lista incompleta ni
      // se quitan las radios que el usuario cargó mientras tanto.
      final keepShown =
          shown != null &&
          (!catalog.radioBrowserAvailable ||
              _isLoadingMore ||
              _catalogLoaded > shown.received);
      if (!keepShown) _showCatalog(catalog);
    } finally {
      if (request == _loadRequest) {
        _isLoading = false;
        notifyListeners();
      }
    }
    if (request != _loadRequest) return;
    // La lista nueva reemplazó lo que ya había encontrado la búsqueda.
    _scheduleCatalogSearch(delay: Duration.zero);
    await _playPending();
  }

  void _showCatalog(StationCatalog catalog) {
    _radioBrowserAvailable = catalog.radioBrowserAvailable;
    _catalogLoaded = catalog.received;
    _hasMoreStations = catalog.hasMore;
    _setStations(catalog.stations);
  }

  /// Reproduce la emisora del enlace con el que se abrió la app, si había.
  Future<void> _playPending() async {
    final pending = _pendingStationId;
    if (pending == null) return;
    _pendingStationId = null;
    await playStationById(pending);
  }

  void _setStations(List<Station> stations) {
    _stations = _allowed(stations);
    _byId = {for (final station in _stations) station.id: station};
    _liveStations = null;
    _filtered = null;
    _refreshFilterOptions();
  }

  /// Descarga la siguiente parte del catálogo del país. Devuelve `false` si no
  /// se pudo.
  Future<bool> loadMoreStations() async {
    if (!_hasMoreStations || _isLoadingMore || _isLoading) return true;
    final request = _loadRequest;
    _isLoadingMore = true;
    notifyListeners();
    final page = await _api.fetchRadioBrowserPage(
      countryCode,
      offset: _catalogLoaded,
    );
    // Se cambió de país o se recargó la lista mientras tanto.
    if (request != _loadRequest) return true;
    _isLoadingMore = false;
    if (page != null) {
      _catalogLoaded += page.received;
      _hasMoreStations = page.hasMore;
      _setStations(RadioApiService.mergeStations(_stations, page.stations));
    }
    notifyListeners();
    return page != null;
  }

  /// Busca también entre las emisoras del país que aún no se descargaron,
  /// cuando el usuario deja de escribir.
  void _scheduleCatalogSearch({
    Duration delay = const Duration(milliseconds: 600),
  }) {
    _searchTimer?.cancel();
    final search = ++_searchRequest;
    final needed = _hasMoreStations && _query.length >= 3;
    if (needed != _isSearching) {
      _isSearching = needed;
      notifyListeners();
    }
    if (!needed) return;
    _searchTimer = Timer(delay, () async {
      final request = _loadRequest;
      final found = await _api.searchByName(countryCode, _query);
      if (request == _loadRequest && found.isNotEmpty) {
        _setStations(RadioApiService.mergeStations(_stations, found));
      }
      if (search == _searchRequest) _isSearching = false;
      notifyListeners();
    });
  }

  int _searchRequest = 0;
  bool _isSearching = false;

  /// Todavía se está buscando en el catálogo completo: si aún no hay
  /// resultados, pueden llegar.
  bool get isSearchingCatalog =>
      _query.isNotEmpty && (_isSearching || (_isLoading && !hasStations));

  // ---------------------------------------------------------------------------
  // Buscador y filtros
  // ---------------------------------------------------------------------------

  String _query = '';
  String? _region;
  String? _genre;
  List<String> _regions = const [];
  List<String> _genres = const [];
  Map<String, int> _genreCounts = const {};

  String get query => _query;
  String? get selectedRegion => _region;
  String? get selectedGenre => _genre;

  /// Regiones presentes en el catálogo, en orden alfabético.
  List<String> get regions => _regions;

  /// Géneros presentes en el catálogo, en el orden de
  /// [AppConstants.genreOrder].
  List<String> get genres => _genres;

  /// Cuántas emisoras del país elegido tiene cada género.
  Map<String, int> get genreCounts => _genreCounts;

  bool get hasActiveFilters =>
      _query.isNotEmpty || _region != null || _genre != null;

  /// El último filtrado: la pantalla lo pide en cada cambio (por ejemplo, al
  /// llegar el nombre de una canción) y casi siempre es el mismo.
  ({String query, String? region, String? genre, List<Station> stations})?
  _filtered;

  /// Emisoras que cumplen la búsqueda y los filtros activos.
  List<Station> get filteredStations {
    if (!hasActiveFilters) return _stations;
    final saved = _filtered;
    if (saved != null &&
        saved.query == _query &&
        saved.region == _region &&
        saved.genre == _genre) {
      return saved.stations;
    }
    final stations = _filterStations();
    _filtered = (
      query: _query,
      region: _region,
      genre: _genre,
      stations: stations,
    );
    return stations;
  }

  List<Station> _filterStations() {
    final terms = normalizeText(_query)
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    return _stations.where((station) {
      if (_region != null && station.region != _region) return false;
      if (_genre != null && station.genero != _genre) return false;
      return terms.every(station.searchKey.contains);
    }).toList();
  }

  void setQuery(String value) {
    final trimmed = cleanExternalText(value, maxLength: 60);
    if (trimmed == _query) return;
    _query = trimmed;
    notifyListeners();
    _scheduleCatalogSearch();
  }

  /// Selecciona una región; volver a pulsar la misma la quita.
  void setRegion(String? region) {
    _region = region == _region ? null : region;
    notifyListeners();
  }

  /// Selecciona un género; volver a pulsar el mismo lo quita.
  void setGenre(String? genre) {
    _genre = genre == _genre ? null : genre;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _region = null;
    _genre = null;
    _isSearching = false;
    _searchTimer?.cancel();
    notifyListeners();
  }

  void _refreshFilterOptions() {
    // Las regiones de todos los países juntos serían miles.
    _regions = {
      for (final station in isWorldwide ? const <Station>[] : _stations)
        if (station.region.isNotEmpty) station.region,
    }.toList()..sort(compareNormalized);

    final counts = <String, int>{};
    for (final station in _stations) {
      counts[station.genero] = (counts[station.genero] ?? 0) + 1;
    }
    _genreCounts = counts;
    final present = counts.keys.toSet();
    final order = AppConstants.genreOrder;
    _genres = present.toList()
      ..sort((a, b) {
        final ia = order.indexOf(a);
        final ib = order.indexOf(b);
        if (ia == -1 && ib == -1) return compareNormalized(a, b);
        if (ia == -1) return 1;
        if (ib == -1) return -1;
        return ia.compareTo(ib);
      });

    if (_region != null && !_regions.contains(_region)) _region = null;
    if (_genre != null && !_genres.contains(_genre)) _genre = null;
  }

  // ---------------------------------------------------------------------------
  // Reproducción
  // ---------------------------------------------------------------------------

  Station? _current;
  PlaybackStatus _status = PlaybackStatus.idle;
  String? _nowPlaying;
  String? _errorMessage;
  String? _pendingStationId;

  Station? get currentStation => _current;
  PlaybackStatus get status => _status;
  bool get isPlaying => _status == PlaybackStatus.playing;

  /// Canción o programa en curso según los metadatos ICY de la emisora.
  String? get nowPlaying => _nowPlaying;

  /// Último error de reproducción, para mostrarlo en el reproductor.
  String? get errorMessage => _errorMessage;

  bool isCurrent(Station station) => _current?.id == station.id;

  /// Pone la radio que eligió el usuario. [from] es la lista donde la tocó:
  /// Anterior y Siguiente la recorren en ese orden.
  Future<void> play(Station station, {List<Station>? from}) async {
    _queue = from ?? const [];
    _jumps.clear();
    _retry = null;
    await _start(station);
  }

  Future<void> _start(Station station) async {
    if (_blocklist.blocks(station)) return;
    _current = station;
    _status = PlaybackStatus.loading;
    _nowPlaying = null;
    _errorMessage = null;
    _rememberRecent(station);
    notifyListeners();
    await _player.playStation(station, skipOnError: _retry != null);
  }

  /// Play/Pausa de la emisora actual. Si estaba en error, reintenta.
  Future<void> togglePlayPause() async {
    final station = _current;
    if (station == null) return;
    switch (_status) {
      case PlaybackStatus.playing:
      case PlaybackStatus.loading:
      case PlaybackStatus.reconnecting:
        _status = PlaybackStatus.paused;
        notifyListeners();
        await _player.pause();
      case PlaybackStatus.paused:
        await _player.resume();
      case PlaybackStatus.idle:
      case PlaybackStatus.error:
        await _start(station);
    }
  }

  /// Detiene el audio y oculta el mini reproductor.
  Future<void> stop() async {
    _retry = null;
    await _player.stopPlayback();
    _current = null;
    _status = PlaybackStatus.idle;
    _nowPlaying = null;
    _errorMessage = null;
    notifyListeners();
  }

  void _onStatus(PlaybackStatus status) {
    // Tras un error el reproductor pasa a "idle"; se conserva el error para
    // que el usuario vea qué ocurrió.
    if (_status == PlaybackStatus.error && status == PlaybackStatus.idle) {
      return;
    }
    // Mientras se conecta una emisora nueva el reproductor pasa un instante
    // por "idle" o "pausado" antes de empezar a sonar; se ignoran.
    if (_status == PlaybackStatus.loading &&
        (status == PlaybackStatus.idle || status == PlaybackStatus.paused)) {
      return;
    }
    if (status == _status) return;
    _status = status;
    if (status == PlaybackStatus.playing) {
      _errorMessage = null;
      // Ya suena: si se corta después, no se cambia de radio sola.
      _retry = null;
    }
    notifyListeners();
  }

  void _onNowPlaying(String? title) {
    if (title == _nowPlaying) return;
    _nowPlaying = title;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Anterior, siguiente y al azar
  // ---------------------------------------------------------------------------

  /// Radios que se prueban, contando la primera, si la que toca no conecta.
  static const int _skipAttempts = 3;

  /// Lista donde se eligió la radio que suena. Vacía si no salió de ninguna.
  List<Station> _queue = const [];

  /// Saltos al azar, para que Anterior vuelva a la radio de antes.
  final List<({String to, Station from, List<Station> queue})> _jumps = [];
  static const int _maxJumps = 50;

  /// Qué probar si la radio que se está abriendo no conecta, y cuántas veces.
  Future<bool> Function()? _retry;
  int _retriesLeft = 0;

  /// La lista que recorren Anterior y Siguiente: donde se eligió la radio o,
  /// si ya no está ahí, las radios del país que se muestra.
  List<Station> get _neighbours {
    final id = _current?.id;
    final queue = _allowed(_queue);
    return queue.length > 1 && queue.any((station) => station.id == id)
        ? queue
        : _stations;
  }

  /// Hay otras radios a las que pasar.
  bool get canSkip =>
      _current != null && (_stations.length > 1 || _queue.length > 1);

  /// La siguiente radio de la lista; después de la última, la primera. Con una
  /// radio sorpresa, otra sorpresa.
  Future<void> playNext() async {
    if (surpriseCountry != null && await playSurprise()) return;
    await _step(1);
  }

  /// La radio de antes si se llegó por azar; si no, la anterior de la lista.
  Future<void> playPrevious() async {
    final jump = _jumps.lastOrNull;
    if (jump == null || jump.to != _current?.id) return _step(-1);
    _jumps.removeLast();
    _queue = jump.queue;
    _retry = () => _move(-1);
    _retriesLeft = _skipAttempts - 1;
    await _start(jump.from);
  }

  /// Una radio cualquiera del país que se muestra.
  Future<void> playRandom() => _change(_jumpRandom);

  Future<void> _step(int direction) => _change(() => _move(direction));

  /// Cambia de radio con [change] y, si la nueva no conecta, lo repite.
  Future<bool> _change(Future<bool> Function() change) async {
    _retry = change;
    _retriesLeft = _skipAttempts - 1;
    final changed = await change();
    if (!changed) _retry = null;
    return changed;
  }

  Future<bool> _move(int direction) async {
    final list = _neighbours;
    final index = list.indexWhere((station) => station.id == _current?.id);
    if (_current == null || list.isEmpty || (index == 0 && list.length == 1)) {
      return false;
    }
    final target = index == -1
        ? (direction > 0 ? 0 : list.length - 1)
        : (index + direction) % list.length;
    unawaited(_start(list[target]));
    return true;
  }

  Future<bool> _jumpRandom() async {
    final others = [
      for (final station in _stations)
        if (station.id != _current?.id) station,
    ];
    if (others.isEmpty) return false;
    _jumpTo(others[_random.nextInt(others.length)]);
    return true;
  }

  void _jumpTo(Station station) {
    var from = _current;
    var queue = _queue;
    final last = _jumps.lastOrNull;
    if (last != null && last.to == from?.id && !isPlaying) {
      // Esa no llegó a sonar: Anterior vuelve a la de antes.
      _jumps.removeLast();
      from = last.from;
      queue = last.queue;
    }
    if (from != null) {
      _jumps.add((to: station.id, from: from, queue: queue));
      if (_jumps.length > _maxJumps) _jumps.removeAt(0);
    }
    unawaited(_start(station));
  }

  // ---------------------------------------------------------------------------
  // Radio sorpresa
  // ---------------------------------------------------------------------------

  final Random _random = Random();
  ({String stationId, String country})? _surprise;
  bool _isFindingSurprise = false;

  bool get isFindingSurprise => _isFindingSurprise;

  /// País de la radio sorpresa que está puesta, o `null` si no hay.
  String? get surpriseCountry =>
      _surprise != null && _surprise?.stationId == _current?.id
      ? _surprise?.country
      : null;

  /// Pone una radio al azar de cualquier parte del mundo. Primero se sortea el
  /// país: así salen también los que tienen pocas radios. Devuelve `false` si
  /// no se encontró ninguna.
  Future<bool> playSurprise() async {
    if (_isFindingSurprise) return true;
    return _change(_findSurprise);
  }

  Future<bool> _findSurprise() async {
    final before = _current?.id;
    final previous = _surprise?.country;
    _isFindingSurprise = true;
    notifyListeners();
    try {
      if (_countries.isEmpty) await loadCountries();
      final codes = [
        for (final country in _countries)
          if (country.code != previous) country.code,
      ]..shuffle(_random);
      for (final code in codes.take(_skipAttempts)) {
        final stations = _allowed(await _api.fetchRandomStations(code));
        // Mientras se buscaba, el usuario puso otra radio o la detuvo.
        if (_current?.id != before) return true;
        if (stations.isEmpty) continue;
        final station = stations.first;
        _surprise = (stationId: station.id, country: code);
        _isFindingSurprise = false;
        _jumpTo(station);
        return true;
      }
      return false;
    } finally {
      _isFindingSurprise = false;
      notifyListeners();
    }
  }

  Future<void> _onPlayerError(String message) async {
    final retry = _retry;
    if (retry != null) {
      // En el último intento, si tampoco conecta se avisa.
      if (--_retriesLeft <= 0) _retry = null;
      if (await retry()) return;
      // No hay otra: se quita la notificación, que esperaba una más.
      _retry = null;
      unawaited(_player.stopPlayback());
    }
    _status = PlaybackStatus.error;
    _errorMessage = message;
    _nowPlaying = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Temporizador de apagado
  // ---------------------------------------------------------------------------

  ValueListenable<Duration?> get sleepRemaining => _player.sleepRemaining;

  /// Programa el apagado automático; `null` lo cancela.
  void setSleepTimer(Duration? duration) {
    if (duration == null) {
      _player.cancelSleepTimer();
    } else {
      _player.setSleepTimer(duration);
    }
  }

  // ---------------------------------------------------------------------------
  // Favoritos
  // ---------------------------------------------------------------------------

  final List<String> _favoriteIds;
  final Map<String, Station> _favoriteSnapshots;

  /// Favoritos en el orden en que se guardaron. Si una emisora ya no está en
  /// el catálogo se usa la copia guardada en el dispositivo.
  List<Station> get favoriteStations => _allowed(savedFavorites);

  /// Todas las favoritas guardadas, también las retiradas, que no se muestran:
  /// si una vuelve a la app, sigue siendo favorita.
  List<Station> get savedFavorites => [
    for (final id in _favoriteIds) ?(_byId[id] ?? _favoriteSnapshots[id]),
  ];

  bool isFavorite(Station station) =>
      _favoriteSnapshots.containsKey(station.id) ||
      _favoriteIds.contains(station.id);

  Future<void> toggleFavorite(Station station) async {
    if (isFavorite(station)) {
      _favoriteIds.remove(station.id);
      _favoriteSnapshots.remove(station.id);
    } else {
      if (_favoriteIds.length >= AppConstants.maxFavorites) return;
      _favoriteIds.add(station.id);
      _favoriteSnapshots[station.id] = station;
    }
    _liveStations = null;
    notifyListeners();
    onLibraryChanged?.call();
    await _storage.saveFavorites(savedFavorites);
  }

  /// Avisa que el usuario cambió sus favoritas (para subirlas a su cuenta).
  VoidCallback? onLibraryChanged;

  /// Pone las favoritas que llegan de la cuenta (otro teléfono), sin volver
  /// a avisar con [onLibraryChanged].
  Future<void> replaceFavorites(List<Station> favorites) async {
    _favoriteIds
      ..clear()
      ..addAll(favorites.map((station) => station.id));
    _favoriteSnapshots
      ..clear()
      ..addAll({for (final station in favorites) station.id: station});
    _liveStations = null;
    notifyListeners();
    await _storage.saveFavorites(savedFavorites);
  }

  /// Quita de este teléfono lo que también está en la cuenta, al cerrar la
  /// sesión.
  Future<void> clearDeviceLibrary() => replaceFavorites(const []);

  // ---------------------------------------------------------------------------
  // Escuchadas hace poco
  // ---------------------------------------------------------------------------

  final List<Station> _recentStations;

  /// Para «Seguir escuchando»: la última radio, si ahora no suena ninguna.
  Station? get lastStation => _current == null && !_isFindingSurprise
      ? recentStations.firstOrNull
      : null;

  /// Las últimas radios que sonaron, la más reciente primero. Si la emisora
  /// sigue en el catálogo se usan sus datos al día.
  List<Station> get recentStations => _allowed([
    for (final station in _recentStations) _byId[station.id] ?? station,
  ]);

  void _rememberRecent(Station station) {
    _recentStations
      ..removeWhere((recent) => recent.id == station.id)
      ..insert(0, station);
    if (_recentStations.length > AppConstants.recentStationsLimit) {
      _recentStations.removeRange(
        AppConstants.recentStationsLimit,
        _recentStations.length,
      );
    }
    unawaited(_storage.saveRecentStations(_recentStations));
  }

  Future<void> clearRecentStations() async {
    _recentStations.clear();
    notifyListeners();
    await _storage.saveRecentStations(const []);
  }

  // ---------------------------------------------------------------------------
  // Enlaces profundos
  // ---------------------------------------------------------------------------

  /// Abre la emisora indicada en un enlace compartido y la reproduce.
  Future<void> handleDeepLink(Uri uri) async {
    final id = DeepLinkService.stationIdFrom(uri);
    if (id == null) return;
    if (_isLoading || !hasStations) {
      // El catálogo aún no está listo: se reproduce al terminar de cargar.
      _pendingStationId = id;
      return;
    }
    await playStationById(id);
  }

  Future<void> playStationById(String id) async {
    if (!isValidStationId(id)) return;
    if (_current?.id == id && _status != PlaybackStatus.error) return;
    final station =
        _byId[id] ??
        _favoriteSnapshots[id] ??
        await _api.fetchRadioBrowserStation(id);
    if (station == null || _blocklist.blocks(station)) {
      _errorMessage = appStrings.sharedStationUnavailable;
      notifyListeners();
      return;
    }
    await play(station);
  }

  // ---------------------------------------------------------------------------
  // Tema
  // ---------------------------------------------------------------------------

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
