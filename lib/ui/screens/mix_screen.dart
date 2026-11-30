import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/music_mix.dart';
import '../../models/song.dart';
import '../../providers/music_provider.dart';
import '../../services/youtube_api_service.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/mix_card.dart';
import '../widgets/song_tile.dart';

/// Canciones de un mix recomendado (cumbia, salsa, huaynos…). Salen de
/// playlists de canales oficiales y se muestran en un orden distinto cada vez
/// que se abre: lo que se ve es lo que suena.
class MixScreen extends StatefulWidget {
  const MixScreen({super.key, required this.mix});

  final MusicMix mix;

  @override
  State<MixScreen> createState() => _MixScreenState();
}

class _MixScreenState extends State<MixScreen> {
  List<Song>? _songs;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final music = context.read<MusicProvider>();
    List<Song>? songs;
    String? error;
    try {
      songs = music.shuffleForVariety(await music.mixSongs(widget.mix));
    } on YoutubeException catch (failure) {
      error = failure.message;
    }
    if (!mounted) return;
    setState(() {
      _songs = songs;
      _error = error;
      _loading = false;
    });
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _load();
  }

  /// Toca una canción o «Reproducir»: la cola sigue el orden de la lista.
  void _play(int start) {
    final music = context.read<MusicProvider>();
    final songs = _songs;
    if (songs == null || songs.isEmpty) {
      // Sin la lista (sin conexión con la API) suena una de sus playlists.
      music.playMix(widget.mix);
      return;
    }
    if (music.shuffle) music.toggleShuffle();
    music.playMixSongs(widget.mix, songs, start: start);
  }

  void _shuffleAndPlay() {
    final songs = _songs;
    if (songs == null || songs.isEmpty) return;
    setState(() => _songs = context.read<MusicProvider>().shuffleForVariety(songs));
    _play(0);
  }

  @override
  Widget build(BuildContext context) {
    final mix = widget.mix;
    final glass = context.glass;
    final songs = _songs ?? const <Song>[];
    final bottom = MediaQuery.paddingOf(context).bottom;

    return AppBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(mix.title)),
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 112,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: MixArtwork(mix: mix),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (mix.description.isNotEmpty)
                            Text(
                              mix.description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: glass.textPrimary),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            _loading
                                ? 'Cargando canciones…'
                                : '${songCountLabel(songs.length)} · '
                                    'orden nuevo cada vez',
                            style: TextStyle(
                              color: glass.textSecondary,
                              fontSize: 12.5,
                            ),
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
                                onPressed: _loading ? null : () => _play(0),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Reproducir'),
                              ),
                              IconButton.outlined(
                                tooltip: 'Mezclar y reproducir',
                                onPressed:
                                    songs.isEmpty ? null : _shuffleAndPlay,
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
            ),
            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (songs.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        _error ?? 'No se encontraron canciones para este mix.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: glass.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: songs.length,
                itemBuilder: (context, index) => SongTile(
                  key: ValueKey(songs[index].videoId),
                  song: songs[index],
                  onTap: () => _play(index),
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: bottom + 16)),
          ],
        ),
      ),
    );
  }
}
