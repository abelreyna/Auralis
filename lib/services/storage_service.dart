import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/station_model.dart';
import 'cache_store.dart';

/// Lectura y escritura de Favoritos y preferencias en la memoria
/// del dispositivo. No requiere inicio de sesión.
class StorageService {
  StorageService(this._prefs, {CacheStore? cache})
    : cache = cache ?? MemoryCacheStore();

  static Future<StorageService> create({CacheStore? cache}) async {
    final prefs = await SharedPreferences.getInstance();
    // Hasta la 2.0.1 las respuestas de internet se guardaban aquí, y había que
    // leerlas todas al abrir la app.
    for (final key in _oldCaches) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
    return StorageService(prefs, cache: cache);
  }

  final SharedPreferences _prefs;

  /// Respuestas de internet guardadas (catálogos, búsquedas).
  final CacheStore cache;

  static const List<String> _oldCaches = [
    'curated_catalog_cache',
    'countries_cache',
    'music_catalog_cache',
    'youtube_cache',
  ];

  static const String _kFavoriteIds = 'favorite_ids';
  static const String _kFavoriteSnapshots = 'favorite_snapshots';
  static const String _kThemeMode = 'theme_mode';
  static const String _kLanguage = 'language';
  static const String _kRadioCountry = 'radio_country';
  static const String _kRecentStations = 'recent_stations';
  static const String _kWelcomeSeen = 'welcome_seen';
  static const String _kTourSeen = 'tour_seen';
  static const String _kTourVersion = 'tour_version';
  static const String _kInstalledAt = 'installed_at';

  // ---------------------------------------------------------------------------
  // Favoritos
  // ---------------------------------------------------------------------------

  /// IDs de las emisoras favoritas, en el orden en que se agregaron.
  List<String> getFavoriteIds() => _prefs.getStringList(_kFavoriteIds) ?? [];

  /// Copia de los datos de cada favorito. Permite mostrarlos aunque la emisora
  /// ya no venga en el catálogo descargado (por ejemplo, sin conexión).
  Map<String, Station> getFavoriteSnapshots() {
    final raw = _prefs.getString(_kFavoriteSnapshots);
    if (raw == null) return {};
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final stations = list
          .whereType<Map<String, dynamic>>()
          .map(Station.fromJson)
          .where((station) => station.isValid);
      return {for (final station in stations) station.id: station};
    } on FormatException {
      return {};
    }
  }

  Future<void> saveFavorites(List<Station> favorites) async {
    await _prefs.setStringList(
      _kFavoriteIds,
      favorites.map((station) => station.id).toList(),
    );
    await _prefs.setString(
      _kFavoriteSnapshots,
      jsonEncode(favorites.map((station) => station.toJson()).toList()),
    );
  }

  // ---------------------------------------------------------------------------
  // Bienvenida y recorrido de la primera vez
  // ---------------------------------------------------------------------------

  /// Android guarda una copia de estos datos y los restaura al reinstalar la
  /// app o al cambiar de teléfono. Las favoritas deben volver, pero
  /// la bienvenida y el recorrido se muestran otra vez en cada instalación.
  ///
  /// [installedAt] es la fecha de esta instalación y [updated] dice si después
  /// se actualizó. Hasta la versión 2.0.0 (3) no se guardaba la fecha: si falta
  /// y la app no se ha actualizado, los datos vienen de la copia.
  Future<void> syncInstall({
    required int installedAt,
    required bool updated,
  }) async {
    final saved = _prefs.getInt(_kInstalledAt);
    if (saved == installedAt) return;
    if (saved != null || !updated) {
      await _prefs.remove(_kWelcomeSeen);
      await _prefs.remove(_kTourSeen);
      await _prefs.remove(_kTourVersion);
    }
    await _prefs.setInt(_kInstalledAt, installedAt);
  }

  bool getWelcomeSeen() => _prefs.getBool(_kWelcomeSeen) ?? false;

  Future<void> saveWelcomeSeen() => _prefs.setBool(_kWelcomeSeen, true);

  /// Versión del recorrido que ya vio el usuario, o 0 si nunca lo vio. La
  /// versión 2.0.0 (3) solo guardaba que lo había visto: eso es la versión 1.
  int getTourVersion() =>
      _prefs.getInt(_kTourVersion) ??
      ((_prefs.getBool(_kTourSeen) ?? false) ? 1 : 0);

  /// Ya vio el recorrido actual.
  bool getTourSeen() => getTourVersion() >= AppConstants.tourVersion;

  Future<void> saveTourSeen() =>
      _prefs.setInt(_kTourVersion, AppConstants.tourVersion);

  // ---------------------------------------------------------------------------
  // Tema
  // ---------------------------------------------------------------------------

  /// Sin elección guardada se usa el Modo Oscuro, el diseño principal.
  ThemeMode getThemeMode() {
    final value = _prefs.getString(_kThemeMode);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.dark,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(_kThemeMode, mode.name);

  // ---------------------------------------------------------------------------
  // Idioma y país de las radios (`null`: automático, según el teléfono)
  // ---------------------------------------------------------------------------

  String? getLanguage() => _prefs.getString(_kLanguage);

  Future<void> saveLanguage(String? code) => code == null
      ? _prefs.remove(_kLanguage)
      : _prefs.setString(_kLanguage, code);

  /// Código ISO de dos letras, como «PE» o «US».
  String? getRadioCountry() => _prefs.getString(_kRadioCountry);

  Future<void> saveRadioCountry(String? code) => code == null
      ? _prefs.remove(_kRadioCountry)
      : _prefs.setString(_kRadioCountry, code);

  // ---------------------------------------------------------------------------
  // Música de versiones anteriores
  // ---------------------------------------------------------------------------

  /// Hasta la 2.1.1 la app tenía música de YouTube. Sus datos se quedan en el
  /// teléfono, sin usarse, hasta que el usuario pide quitar lo suyo.
  static const List<String> _oldMusicKeys = [
    'playlists',
    'recent_songs',
    'recent_searches',
    'unplayable_songs',
    'youtube_searches',
  ];

  Future<void> removeOldMusic() async {
    for (final key in _oldMusicKeys) {
      await _prefs.remove(key);
    }
  }

  // ---------------------------------------------------------------------------
  // Radios escuchadas hace poco
  // ---------------------------------------------------------------------------

  /// Radios escuchadas hace poco, la última primero. Se guarda una copia de
  /// cada una para mostrarla aunque sea de otro país.
  List<Station> getRecentStations() => _readList(
    _kRecentStations,
    Station.fromJson,
  ).where((station) => station.isValid).toList();

  Future<void> saveRecentStations(List<Station> stations) => _prefs.setString(
    _kRecentStations,
    jsonEncode(stations.map((station) => station.toJson()).toList()),
  );

  List<T> _readList<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list.whereType<Map<String, dynamic>>().map(fromJson).toList();
    } on FormatException {
      return [];
    }
  }
}
