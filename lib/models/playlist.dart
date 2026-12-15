import '../core/security.dart';
import 'song.dart';

/// Playlist creada por el usuario. Se guarda solo en el teléfono.
class Playlist {
  const Playlist({required this.id, required this.name, this.songs = const []});

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final songs = json['canciones'];
    return Playlist(
      id: (json['id'] ?? '').toString(),
      name: cleanExternalText(
        (json['nombre'] ?? '').toString(),
        maxLength: maxNameLength,
      ),
      songs: songs is List
          ? songs
                .whereType<Map<String, dynamic>>()
                .map(Song.fromJson)
                .where((song) => song.isValid)
                .toList()
          : const [],
    );
  }

  static const int maxNameLength = 60;

  final String id;
  final String name;
  final List<Song> songs;

  bool contains(Song song) => songs.contains(song);

  Playlist copyWith({String? name, List<Song>? songs}) =>
      Playlist(id: id, name: name ?? this.name, songs: songs ?? this.songs);

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': name,
    'canciones': songs.map((song) => song.toJson()).toList(),
  };

  @override
  String toString() => 'Playlist($id, $name, ${songs.length} canciones)';
}
