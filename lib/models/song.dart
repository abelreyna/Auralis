import '../core/security.dart';

/// Canción de YouTube tal como la guarda la app (búsquedas, playlists e
/// historial). Solo se guarda el ID del video y los datos para mostrarla.
class Song {
  const Song({
    required this.videoId,
    required this.title,
    this.artist = '',
    this.thumbnailUrl = '',
    this.duration,
  });

  factory Song.fromJson(Map<String, dynamic> json) {
    final seconds = json['duracion_s'];
    return Song(
      videoId: (json['id'] ?? '').toString(),
      title: cleanExternalText(
        (json['titulo'] ?? '').toString(),
        maxLength: 200,
      ),
      artist: cleanExternalText((json['artista'] ?? '').toString()),
      thumbnailUrl: (json['miniatura'] ?? '').toString(),
      duration: seconds is int ? Duration(seconds: seconds) : null,
    );
  }

  final String videoId;
  final String title;

  /// Canal de YouTube, sin sufijos como « - Topic» o «VEVO».
  final String artist;
  final String thumbnailUrl;
  final Duration? duration;

  bool get isValid => isValidYoutubeId(videoId) && title.isNotEmpty;

  /// Miniatura del video, siempre de los servidores de YouTube; si no la
  /// envió se usa la de siempre.
  String get thumbnail => isYoutubeImageUrl(thumbnailUrl)
      ? thumbnailUrl
      : 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  /// Título sin «(Video Oficial)», «[Official Video]», «HD», etc.
  String get displayTitle => cleanVideoTitle(title);

  /// "3:16" o "1:02:05".
  String? get durationLabel {
    final d = duration;
    if (d == null || d == Duration.zero) return null;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
      return '${d.inHours}:$minutes:$seconds';
    }
    return '${d.inMinutes}:$seconds';
  }

  Map<String, dynamic> toJson() => {
    'id': videoId,
    'titulo': title,
    'artista': artist,
    'miniatura': thumbnailUrl,
    if (duration != null) 'duracion_s': duration!.inSeconds,
  };

  @override
  bool operator ==(Object other) => other is Song && other.videoId == videoId;

  @override
  int get hashCode => videoId.hashCode;

  @override
  String toString() => 'Song($videoId, $title)';
}

final RegExp _videoNoise = RegExp(
  r'\s*[\(\[]\s*(video\s*oficial|v[ií]deo\s*oficial|videoclip\s*oficial|'
  r'official\s*(music\s*)?video|official\s*audio|audio\s*oficial|audio|'
  r'lyric\s*video|lyrics?|letra|video\s*lyric|en\s*vivo|live|hd|hq|4k|'
  r'videoclip|visualizer|oficial|official)\s*[\)\]]',
  caseSensitive: false,
);

/// Quita del título de YouTube las etiquetas que no son parte de la canción.
String cleanVideoTitle(String title) {
  var clean = title.replaceAll(_videoNoise, '');
  // "Canción | Canal Oficial" → "Canción"
  final bar = clean.indexOf(' | ');
  if (bar > 0) clean = clean.substring(0, bar);
  clean = clean.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  return clean.isEmpty ? title.trim() : clean;
}

/// Quita del nombre del canal los sufijos automáticos de YouTube.
String cleanChannelName(String channel) => channel
    .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
    .replaceAll(RegExp(r'VEVO$'), '')
    .trim();
