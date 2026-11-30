import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/song.dart';
import '../../providers/music_provider.dart';
import '../../services/youtube_api_service.dart';
import 'song_tile.dart';

/// Hoja para guardar [song] en una playlist existente o nueva.
Future<void> showAddToPlaylistSheet(BuildContext context, Song song) async {
  final music = context.read<MusicProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  // Se abre en el navegador principal para que quede encima del video y de
  // la barra inferior.
  final choice = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (sheetContext) => _PlaylistPicker(song: song),
  );
  if (choice == null || !context.mounted) return;

  final String playlistName;
  if (choice == _newPlaylist) {
    final name = await showPlaylistNameDialog(context);
    if (name == null) return;
    final playlist = await music.createPlaylist(name, firstSong: song);
    playlistName = playlist.name;
  } else {
    final added = await music.addToPlaylist(choice, song);
    playlistName = music.playlistById(choice)?.name ?? '';
    if (!added) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.alreadyInPlaylist(playlistName))),
      );
      return;
    }
  }
  messenger.showSnackBar(
    SnackBar(content: Text(l10n.addedToPlaylist(playlistName))),
  );
}

const String _newPlaylist = '__nueva__';

class _PlaylistPicker extends StatelessWidget {
  const _PlaylistPicker({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final playlists = context.watch<MusicProvider>().playlists;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                context.l10n.addToPlaylist,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                song.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: glass.textSecondary),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.live,
                foregroundColor: Colors.white,
                child: Icon(Icons.add_rounded),
              ),
              title: Text(context.l10n.newPlaylist),
              onTap: () => Navigator.of(context).pop(_newPlaylist),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final playlist in playlists)
                    ListTile(
                      leading: PlaylistCover(playlist: playlist, size: 44),
                      title: Text(playlist.name),
                      subtitle: Text(
                        context.l10n.songCount(playlist.songs.length),
                      ),
                      trailing: playlist.contains(song)
                          ? const Icon(
                              Icons.check_rounded,
                              color: AppColors.live,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(playlist.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pide el nombre de una playlist. Devuelve `null` si se cancela. Por
/// defecto el título es «Nueva playlist» y el botón, «Crear».
Future<String?> showPlaylistNameDialog(
  BuildContext context, {
  String initial = '',
  String? title,
  String? action,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _PlaylistNameDialog(
      initial: initial,
      title: title ?? context.l10n.newPlaylist,
      action: action ?? context.l10n.create,
    ),
  );
}

class _PlaylistNameDialog extends StatefulWidget {
  const _PlaylistNameDialog({
    required this.initial,
    required this.title,
    required this.action,
  });

  final String initial;
  final String title;
  final String action;

  @override
  State<_PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<_PlaylistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: context.l10n.playlistNameHint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}

/// «+ Playlist» con la radio: busca en YouTube la canción que suena y deja
/// elegir el resultado para guardarlo.
Future<void> showRadioSongSheet(BuildContext context, String nowPlaying) async {
  final song = await showModalBottomSheet<Song>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (sheetContext) => _RadioSongResults(query: nowPlaying),
  );
  if (song == null || !context.mounted) return;
  await showAddToPlaylistSheet(context, song);
}

class _RadioSongResults extends StatefulWidget {
  const _RadioSongResults({required this.query});

  final String query;

  @override
  State<_RadioSongResults> createState() => _RadioSongResultsState();
}

class _RadioSongResultsState extends State<_RadioSongResults> {
  late final Future<List<Song>> _results = context
      .read<MusicProvider>()
      .findSongs(widget.query);

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(
                context.l10n.playingOnRadio,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                context.l10n.chooseRadioSong(widget.query),
                style: TextStyle(color: glass.textSecondary),
              ),
            ),
            Flexible(
              child: FutureBuilder<List<Song>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final error = snapshot.error;
                  final songs = snapshot.data ?? const <Song>[];
                  if (error != null || songs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        error is YoutubeException
                            ? error.message
                            : context.l10n.songNotFoundOnYoutube,
                        style: TextStyle(color: glass.textSecondary),
                      ),
                    );
                  }
                  return ListView(
                    shrinkWrap: true,
                    children: [
                      for (final song in songs.take(5))
                        SongTile(
                          song: song,
                          showAddButton: false,
                          onTap: () => Navigator.of(context).pop(song),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
