import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';
import '../widgets/station_card.dart';
import 'playlist_screen.dart';

/// Mi Mix: playlists, radios favoritas e historial, todo guardado en el
/// teléfono.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final favorites = context.watch<RadioProvider>().favoriteStations;
    final shell = context.read<ShellController>();
    final glass = context.glass;
    final recent = music.recentSongs.take(10).toList();

    return ListView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Mi Mix',
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                GradientButton(
                  label: 'Nueva playlist',
                  compact: true,
                  onPressed: () => _createPlaylist(context),
                ),
              ],
            ),
          ),
        ),
        const SectionHeader('Playlists'),
        if (music.playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Aún no tienes playlists. Busca canciones y toca «+» para '
              'guardarlas.',
              style: TextStyle(color: glass.textSecondary),
            ),
          )
        else
          for (final playlist in music.playlists)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              leading: PlaylistCover(playlist: playlist, size: 56),
              title: Text(
                playlist.name,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                songCountLabel(playlist.songs.length),
                style: TextStyle(color: glass.textSecondary),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: glass.textSecondary),
              onTap: () => shell.push(PlaylistScreen(playlistId: playlist.id)),
            ),
        const SectionHeader('Radios favoritas'),
        if (favorites.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Aún no tienes favoritas. Toca el corazón de una emisora para '
              'tenerla siempre a mano.',
              style: TextStyle(color: glass.textSecondary),
            ),
          )
        else
          for (final station in favorites) StationCard(station: station),
        if (recent.isNotEmpty) ...[
          const SectionHeader('Escuchado recientemente'),
          for (var i = 0; i < recent.length; i++)
            SongTile(
              song: recent[i],
              onTap: () => music.playSongs(
                recent,
                start: i,
                title: 'Escuchado recientemente',
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _createPlaylist(BuildContext context) async {
    final music = context.read<MusicProvider>();
    final shell = context.read<ShellController>();
    final name = await showPlaylistNameDialog(context);
    if (name == null) return;
    final playlist = await music.createPlaylist(name);
    await shell.push(PlaylistScreen(playlistId: playlist.id));
  }
}
