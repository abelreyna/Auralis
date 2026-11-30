import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/text_utils.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/music_mix.dart';
import '../../models/song.dart';
import '../../providers/music_provider.dart';
import '../../services/youtube_api_service.dart';
import '../widgets/glass.dart';
import '../widgets/mix_card.dart';
import '../widgets/search_field.dart';
import '../widgets/song_tile.dart';

/// Canciones de un mix recomendado (cumbia, salsa, huaynos…). Salen de
/// playlists de canales oficiales y se muestran en un orden distinto cada vez
/// que se abre: lo que se ve es lo que suena. El buscador (también por voz)
/// filtra las canciones de esta categoría sin gastar cupo de YouTube.
class MixScreen extends StatefulWidget {
  const MixScreen({super.key, required this.mix});

  final MusicMix mix;

  @override
  State<MixScreen> createState() => _MixScreenState();
}

class _MixScreenState extends State<MixScreen> {
  final TextEditingController _filterController = TextEditingController();
  List<Song>? _songs;
  String? _error;
  bool _loading = true;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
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

  void _setFilter(String value) {
    final filter = value.trim();
    if (filter != _filter) setState(() => _filter = filter);
  }

  /// Canciones que coinciden con el buscador (título o artista).
  List<Song> get _visibleSongs {
    final songs = _songs ?? const <Song>[];
    final terms = normalizeText(_filter)
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    if (terms.isEmpty) return songs;
    return songs.where((song) {
      final text = normalizeText('${song.displayTitle} ${song.artist}');
      return terms.every(text.contains);
    }).toList();
  }

  /// Toca una canción o «Reproducir»: la cola sigue el orden de la lista que
  /// se ve (con el filtro, solo las canciones encontradas).
  void _play(int start) {
    final music = context.read<MusicProvider>();
    final songs = _visibleSongs;
    if (_songs == null || _songs!.isEmpty) {
      // Sin la lista (sin conexión con la API) suena una de sus playlists.
      music.playMix(widget.mix);
      return;
    }
    if (songs.isEmpty) return;
    if (music.shuffle) music.toggleShuffle();
    music.playMixSongs(widget.mix, songs, start: start);
  }

  void _shuffleAndPlay() {
    final songs = _songs;
    if (songs == null || songs.isEmpty) return;
    setState(
      () => _songs = context.read<MusicProvider>().shuffleForVariety(songs),
    );
    _play(0);
  }

  @override
  Widget build(BuildContext context) {
    final mix = widget.mix;
    final glass = context.glass;
    final l10n = context.l10n;
    final all = _songs ?? const <Song>[];
    final songs = _visibleSongs;
    final filtering = _filter.isNotEmpty;
    final bottom = MediaQuery.paddingOf(context).bottom;

    final String countLabel;
    if (_loading) {
      countLabel = l10n.loadingSongs;
    } else if (filtering) {
      countLabel = l10n.filteredSongCount(songs.length, all.length);
    } else {
      countLabel = '${l10n.songCount(all.length)} · ${l10n.newOrderEachTime}';
    }

    return AppBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(mix.title)),
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
                            countLabel,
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
                                onPressed:
                                    _loading || (filtering && songs.isEmpty)
                                    ? null
                                    : () => _play(0),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(l10n.play),
                              ),
                              IconButton.outlined(
                                tooltip: l10n.shuffleAndPlay,
                                onPressed: all.isEmpty || filtering
                                    ? null
                                    : _shuffleAndPlay,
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
            if (all.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SearchField(
                    controller: _filterController,
                    hint: l10n.searchInMix(mix.title),
                    onChanged: _setFilter,
                    onClear: () => _setFilter(''),
                    voicePrompt: l10n.voicePromptMusic,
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
            else if (all.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        _error ?? l10n.noMixSongs,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: glass.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              )
            else if (songs.isEmpty)
              SliverToBoxAdapter(
                child: MessageView(
                  icon: Icons.search_off_rounded,
                  title: l10n.noResults,
                  message: l10n.noMixMatches,
                  actionLabel: l10n.clearSearch,
                  onAction: () {
                    _filterController.clear();
                    _setFilter('');
                  },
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
