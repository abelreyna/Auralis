import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/segmented_pill.dart';
import '../widgets/song_tile.dart';
import '../widgets/station_card.dart';
import 'playlist_screen.dart';

/// Tercera pestaña. En Radios es «Mis favoritos» (las radios con corazón); en
/// Música es «Mi Mix» (playlists e historial). Todo se guarda en el teléfono
/// y, con la cuenta de Google vinculada, también en la cuenta.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final l10n = context.l10n;
    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedPill<ContentMode>(
              options: {
                ContentMode.radios: l10n.modeRadios,
                ContentMode.music: l10n.modeMusic,
              },
              selected: shell.mode,
              onChanged: shell.setMode,
            ),
          ),
        ),
        Expanded(
          child: switch (shell.mode) {
            ContentMode.radios => const FavoritesView(),
            ContentMode.music => const _MiMixView(),
          },
        ),
      ],
    );
  }
}

/// Título grande de la pestaña, con una acción opcional a la derecha.
class _PageTitle extends StatelessWidget {
  const _PageTitle(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: context.glass.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Mis favoritos: las radios marcadas con el corazón, en el orden en que se
/// agregaron.
class FavoritesView extends StatelessWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<RadioProvider>().favoriteStations;
    final l10n = context.l10n;
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 16,
      ),
      children: [
        _PageTitle(l10n.myFavorites),
        if (favorites.isEmpty)
          MessageView(
            icon: Icons.favorite_border_rounded,
            title: l10n.noFavoritesTitle,
            message: l10n.noFavoritesYet,
            actionLabel: l10n.exploreRadios,
            onAction: () =>
                context.read<ShellController>().selectTab(ShellTab.home),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              l10n.stationCount(favorites.length),
              style: TextStyle(color: context.glass.textSecondary),
            ),
          ),
          for (final station in favorites) StationCard(station: station),
        ],
      ],
    );
  }
}

/// Mi Mix: playlists e historial de canciones.
class _MiMixView extends StatelessWidget {
  const _MiMixView();

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final shell = context.read<ShellController>();
    final glass = context.glass;
    final recent = music.recentSongs.take(10).toList();

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 16,
      ),
      children: [
        _PageTitle(
          context.l10n.tabLibrary,
          trailing: GradientButton(
            label: context.l10n.newPlaylist,
            compact: true,
            onPressed: () => _createPlaylist(context),
          ),
        ),
        SectionHeader(context.l10n.playlists),
        if (music.playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              context.l10n.noPlaylistsYet,
              style: TextStyle(color: glass.textSecondary),
            ),
          )
        else
          for (final playlist in music.playlists)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 4,
              ),
              leading: PlaylistCover(playlist: playlist, size: 56),
              title: Text(
                playlist.name,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                context.l10n.songCount(playlist.songs.length),
                style: TextStyle(color: glass.textSecondary),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: glass.textSecondary,
              ),
              onTap: () => shell.push(PlaylistScreen(playlistId: playlist.id)),
            ),
        if (recent.isNotEmpty) ...[
          SectionHeader(context.l10n.recentlyPlayed),
          for (var i = 0; i < recent.length; i++)
            SongTile(
              song: recent[i],
              onTap: () => music.playSongs(
                recent,
                start: i,
                title: context.l10n.recentlyPlayed,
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
