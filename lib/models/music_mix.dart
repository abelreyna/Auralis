import 'dart:convert';
import 'dart:ui';

/// Mix recomendado de `musica_peru.json`.
///
/// Si tiene [playlistId] se reproduce la playlist pública de YouTube sin gastar
/// cupo de la API. Si no, se arma con una búsqueda de [query].
class MusicMix {
  const MusicMix({
    required this.id,
    required this.title,
    required this.query,
    this.description = '',
    this.playlistId,
    this.color = const Color(0xFF8B5CF6),
  });

  factory MusicMix.fromJson(Map<String, dynamic> json) {
    String read(String key) => (json[key] ?? '').toString().trim();
    final playlistId = read('playlist_id');
    return MusicMix(
      id: read('id'),
      title: read('titulo'),
      description: read('descripcion'),
      query: read('consulta'),
      playlistId: playlistId.isEmpty ? null : playlistId,
      color: _parseColor(read('color')) ?? const Color(0xFF8B5CF6),
    );
  }

  final String id;
  final String title;
  final String description;

  /// Búsqueda de respaldo cuando no hay [playlistId].
  final String query;
  final String? playlistId;
  final Color color;

  bool get isValid =>
      id.isNotEmpty && title.isNotEmpty && (playlistId != null || query.isNotEmpty);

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
