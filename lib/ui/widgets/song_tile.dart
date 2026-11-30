import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/playlist.dart';
import '../../models/song.dart';
import '../../providers/music_provider.dart';
import 'add_to_playlist_sheet.dart';

/// Fila de una canción: miniatura, título, artista y duración.
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.trailing,
    this.showAddButton = true,
  });

  final Song song;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showAddButton;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final isCurrent = context.select<MusicProvider, bool>(
      (p) => p.current?.videoId == song.videoId,
    );
    final details = [
      song.artist,
      ?song.durationLabel,
    ].where((part) => part.isNotEmpty).join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        child: Row(
          children: [
            SongThumbnail(song: song, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCurrent ? glass.liveText : glass.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: glass.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
            if (isCurrent)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.graphic_eq_rounded, color: AppColors.live),
              ),
            if (showAddButton)
              IconButton(
                tooltip: context.l10n.addToPlaylist,
                onPressed: () => showAddToPlaylistSheet(context, song),
                icon: Icon(
                  Icons.playlist_add_rounded,
                  color: glass.textSecondary,
                ),
              ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Miniatura de YouTube recortada en cuadrado.
class SongThumbnail extends StatelessWidget {
  const SongThumbnail({super.key, required this.song, this.size = 52});

  final Song song;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final placeholder = ColoredBox(
      color: glass.glassFill,
      child: Icon(Icons.music_note_rounded, color: glass.textSecondary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.square(
        dimension: size,
        child: CachedNetworkImage(
          imageUrl: song.thumbnail,
          fit: BoxFit.cover,
          memCacheWidth: (size * pixelRatio * 1.4).round(),
          placeholder: (_, _) => placeholder,
          errorWidget: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}

/// Portada de una playlist: mosaico con las primeras cuatro miniaturas.
class PlaylistCover extends StatelessWidget {
  const PlaylistCover({super.key, required this.playlist, this.size = 64});

  final Playlist playlist;
  final double size;

  @override
  Widget build(BuildContext context) {
    final songs = playlist.songs.take(4).toList();
    final Widget content;
    if (songs.isEmpty) {
      content = const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: AppColors.playlistGradient),
        ),
        child: Center(
          child: Icon(Icons.queue_music_rounded, color: Colors.white),
        ),
      );
    } else if (songs.length < 4) {
      content = SongThumbnail(song: songs.first, size: size);
    } else {
      final half = size / 2;
      content = Wrap(children: [for (final song in songs) _square(song, half)]);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox.square(dimension: size, child: content),
    );
  }

  Widget _square(Song song, double side) => SizedBox.square(
    dimension: side,
    child: CachedNetworkImage(
      imageUrl: song.thumbnail,
      fit: BoxFit.cover,
      errorWidget: (_, _, _) => const ColoredBox(color: Colors.black26),
    ),
  );
}
