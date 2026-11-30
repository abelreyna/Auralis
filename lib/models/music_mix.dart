import 'dart:convert';
import 'dart:ui';

/// Mix recomendado de `musica_peru.json`: una categoría de música (cumbia,
/// salsa, huaynos…).
///
/// Sus canciones salen de [playlistIds]: playlists públicas de canales
/// oficiales de artistas y disqueras, cuyos videos casi siempre se pueden
/// reproducir fuera de YouTube. Se juntan y se mezclan en un orden distinto
/// cada vez. Si un mix no tiene playlists, se arma con una búsqueda de
/// [query].
class MusicMix {
  const MusicMix({
    required this.id,
    required this.title,
    this.query = '',
    this.description = '',
    this.playlistIds = const [],
    this.color = const Color(0xFF8B5CF6),
  });

  factory MusicMix.fromJson(Map<String, dynamic> json) {
    String read(String key) => (json[key] ?? '').toString().trim();
    final ids = <String>[];
    void addId(Object? value) {
      final id = (value ?? '').toString().trim();
      if (id.isNotEmpty && !ids.contains(id)) ids.add(id);
    }

    final sources = json['fuentes'];
    if (sources is List) sources.forEach(addId);
    // Formato anterior: una sola playlist.
    addId(json['playlist_id']);
    return MusicMix(
      id: read('id'),
      title: read('titulo'),
      description: read('descripcion'),
      query: read('consulta'),
      playlistIds: List.unmodifiable(ids),
      color: _parseColor(read('color')) ?? const Color(0xFF8B5CF6),
    );
  }

  final String id;
  final String title;
  final String description;

  /// Búsqueda de respaldo cuando no hay [playlistIds].
  final String query;

  /// Playlists de YouTube de las que salen las canciones.
  final List<String> playlistIds;
  final Color color;

  bool get isValid =>
      id.isNotEmpty &&
      title.isNotEmpty &&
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
