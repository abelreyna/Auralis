import 'dart:convert';
import 'dart:ui';

import '../core/security.dart';
import '../l10n/l10n.dart';

/// Mix recomendado de `musica_peru.json`: una categoría de música (cumbia,
/// salsa, huaynos…).
///
/// Sus canciones salen de [playlistIds]: playlists públicas de canales
/// oficiales de artistas y disqueras, cuyos videos casi siempre se pueden
/// reproducir fuera de YouTube. Se juntan y se mezclan en un orden distinto
/// cada vez. Si un mix no tiene playlists, se arma con una búsqueda de
/// [query].
///
/// El título y la descripción están en español; `traducciones` los da en los
/// otros idiomas de la app.
class MusicMix {
  const MusicMix({
    required this.id,
    required this._title,
    this.query = '',
    this._description = '',
    this.playlistIds = const [],
    this.color = const Color(0xFF8B5CF6),
    this.translations = const {},
  });

  factory MusicMix.fromJson(Map<String, dynamic> json) {
    String read(String key) => (json[key] ?? '').toString().trim();
    final ids = <String>[];
    void addId(Object? value) {
      final id = (value ?? '').toString().trim();
      if (isValidYoutubeId(id) && !ids.contains(id)) ids.add(id);
    }

    final sources = json['fuentes'];
    if (sources is List) sources.forEach(addId);
    // Formato anterior: una sola playlist.
    addId(json['playlist_id']);
    final translations = <String, ({String title, String description})>{};
    if (json['traducciones'] case final Map<String, dynamic> byLanguage) {
      for (final MapEntry(:key, :value) in byLanguage.entries) {
        if (value is! Map) continue;
        translations[key] = (
          title: (value['titulo'] ?? '').toString().trim(),
          description: (value['descripcion'] ?? '').toString().trim(),
        );
      }
    }
    return MusicMix(
      id: read('id'),
      title: read('titulo'),
      description: read('descripcion'),
      query: read('consulta'),
      playlistIds: List.unmodifiable(ids),
      color: _parseColor(read('color')) ?? const Color(0xFF8B5CF6),
      translations: Map.unmodifiable(translations),
    );
  }

  final String id;
  final String _title;
  final String _description;

  /// Título y descripción en otros idiomas («en», «pt»).
  final Map<String, ({String title, String description})> translations;

  /// Título en el idioma de la app.
  String get title => titleIn(appStrings.localeName);

  /// Descripción en el idioma de la app.
  String get description => descriptionIn(appStrings.localeName);

  String titleIn(String language) {
    final translated = translations[language]?.title ?? '';
    return translated.isEmpty ? _title : translated;
  }

  String descriptionIn(String language) {
    final translated = translations[language]?.description ?? '';
    return translated.isEmpty ? _description : translated;
  }

  /// Búsqueda de respaldo cuando no hay [playlistIds].
  final String query;

  /// Playlists de YouTube de las que salen las canciones.
  final List<String> playlistIds;
  final Color color;

  bool get isValid =>
      id.isNotEmpty &&
      _title.isNotEmpty &&
      (playlistIds.isNotEmpty || query.isNotEmpty);

  static Color? _parseColor(String hex) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (value == null || hex.replaceFirst('#', '').length != 6) return null;
    return Color(0xFF000000 | value);
  }
}

/// Lee `musica_peru.json` y descarta los mixes incompletos.
List<MusicMix> parseMixesJson(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(MusicMix.fromJson)
        .where((mix) => mix.isValid)
        .toList();
  } on FormatException {
    return const [];
  }
}
