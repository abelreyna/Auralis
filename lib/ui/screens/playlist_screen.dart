import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/playlist.dart';
import '../../providers/music_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';

enum _PlaylistAction { rename, delete }

/// Detalle de una playlist: reproducir, aleatorio, reordenar y quitar.
class PlaylistScreen extends StatelessWidget {
  const PlaylistScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final playlist = music.playlistById(playlistId);
    final glass = context.glass;

    if (playlist == null) {
      // Se eliminó: se vuelve atrás.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const AppBackground();
    }

    return AppBackground(
      child: Scaffold(
        appBar: AppBar(
          title: Text(playlist.name),
          actions: [
            PopupMenuButton<_PlaylistAction>(
              tooltip: 'Opciones de la playlist',
              onSelected: (action) => _onAction(context, playlist, action),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _PlaylistAction.rename,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Cambiar nombre'),
                  ),
                ),
                PopupMenuItem(
                  value: _PlaylistAction.delete,
                  child: ListTile(
                    leading: Icon(Icons.delete_outline_rounded),
                    title: Text('Eliminar playlist'),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: ReorderableListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 16,
          ),
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                PlaylistCover(playlist: playlist, size: 112),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        songCountLabel(playlist.songs.length),
                        style: TextStyle(color: glass.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.live,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: playlist.songs.isEmpty
                                ? null
                                : () => _play(music, playlist, shuffle: false),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Reproducir'),
                          ),
                          IconButton.outlined(
                            tooltip: 'Aleatorio',
                            onPressed: playlist.songs.isEmpty
                                ? null
                                : () => _play(music, playlist, shuffle: true),
                            icon: const Icon(Icons.shuffle_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          footer: playlist.songs.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        'Esta playlist está vacía. Busca canciones y toca «+» '
                        'para agregarlas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: glass.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          final shell = context.read<ShellController>();
                          shell.setMode(ContentMode.music);
                          shell.selectTab(ShellTab.search);
                        },
                        icon: const Icon(Icons.search_rounded),
                        label: const Text('Buscar canciones'),
                      ),
                    ],
                  ),
                )
              : null,
          itemCount: playlist.songs.length,
          onReorderItem: (oldIndex, newIndex) =>
              music.reorderPlaylist(playlist.id, oldIndex, newIndex),
          itemBuilder: (context, index) {
            final song = playlist.songs[index];
            return SongTile(
              key: ValueKey('${song.videoId}-$index'),
              song: song,
              showAddButton: false,
              onTap: () => music.playSongs(
                playlist.songs,
                start: index,
                title: playlist.name,
              ),
              trailing: IconButton(
                tooltip: 'Quitar de la playlist',
                onPressed: () => music.removeFromPlaylist(playlist.id, index),
                icon: Icon(Icons.remove_circle_outline_rounded,
                    color: glass.textSecondary),
              ),
            );
          },
        ),
      ),
    );
  }

  void _play(MusicProvider music, Playlist playlist, {required bool shuffle}) {
    if (music.shuffle != shuffle) music.toggleShuffle();
    music.playSongs(playlist.songs, title: playlist.name);
  }

  Future<void> _onAction(
    BuildContext context,
    Playlist playlist,
    _PlaylistAction action,
  ) async {
    final music = context.read<MusicProvider>();
    switch (action) {
      case _PlaylistAction.rename:
        final name = await showPlaylistNameDialog(
          context,
          initial: playlist.name,
          title: 'Cambiar nombre',
          action: 'Guardar',
        );
        if (name != null) await music.renamePlaylist(playlist.id, name);
      case _PlaylistAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('¿Eliminar playlist?'),
            content: Text(
              'Se eliminará «${playlist.name}» de este teléfono. Las canciones '
              'siguen en YouTube.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        );
        if (confirmed == true) await music.deletePlaylist(playlist.id);
    }
  }
}
