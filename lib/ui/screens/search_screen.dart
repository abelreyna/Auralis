import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/text_utils.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/music_mix.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/genre_card.dart';
import '../widgets/glass.dart';
import '../widgets/mix_card.dart';
import '../widgets/search_field.dart';
import '../widgets/segmented_pill.dart';
import '../widgets/song_tile.dart';
import '../widgets/station_card.dart';
import '../widgets/station_filters.dart';
import '../widgets/stations_footer.dart';

/// Buscar radios (nombre, frecuencia, región y género) o canciones en YouTube.
/// El buscador queda arriba y, debajo, siguen a la vista los géneros de radio
/// (en Radios) o los mixes recomendados (en Música). Un género filtra la lista
/// de emisoras; un mix abre su categoría, que tiene su propio buscador.
/// Antes de buscar se ve lo reciente: las radios escuchadas hace poco o las
/// últimas búsquedas de música. El catálogo completo está en Inicio.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _radioController = TextEditingController(
    text: context.read<RadioProvider>().query,
  );
  late final TextEditingController _musicController = TextEditingController(
    text: context.read<MusicProvider>().query,
  );

  @override
  void dispose() {
    _radioController.dispose();
    _musicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final isMusic = shell.mode == ContentMode.music;
    final l10n = context.l10n;

    // Si la búsqueda cambia desde otro lugar (Limpiar filtros, búsquedas
    // recientes de Inicio), se actualiza el campo después del frame.
    final radioQuery = context.select<RadioProvider, String>((p) => p.query);
    final musicQuery = context.select<MusicProvider, String>((p) => p.query);
    _syncField(_radioController, radioQuery);
    _syncField(_musicController, musicQuery);

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              children: [
                SegmentedPill<ContentMode>(
                  options: {
                    ContentMode.radios: l10n.modeRadios,
                    ContentMode.music: l10n.modeMusic,
                  },
                  selected: shell.mode,
                  onChanged: shell.setMode,
                ),
                const SizedBox(height: 12),
                isMusic
                    ? SearchField(
                        key: const ValueKey('music'),
                        controller: _musicController,
                        hint: l10n.songOrArtistHint,
                        onSubmitted: context.read<MusicProvider>().search,
                        onClear: context.read<MusicProvider>().clearSearch,
                        voicePrompt: l10n.voicePromptMusic,
                      )
                    : SearchField(
                        key: const ValueKey('radios'),
                        controller: _radioController,
                        hint: l10n.stationSearchHint,
                        onChanged: context.read<RadioProvider>().setQuery,
                        onClear: () =>
                            context.read<RadioProvider>().setQuery(''),
                        voicePrompt: l10n.voicePromptRadio,
                      ),
              ],
            ),
          ),
        ),
        Expanded(
          child: isMusic ? const _MusicResults() : const _RadioResults(),
        ),
      ],
    );
  }

  void _syncField(TextEditingController controller, String value) {
    if (controller.text.trim() == value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && controller.text.trim() != value) controller.text = value;
    });
  }
}

/// Espacio inferior: la barra de pestañas o el teclado, lo que sea mayor.
double _bottomSpace(BuildContext context) =>
    math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewInsetsOf(context).bottom,
    ) +
    16;

/// Recomendados: siguen a la vista mientras se busca. Las categorías que
/// coinciden con la búsqueda pasan adelante.
List<Widget> _recommendedSlivers(BuildContext context, String query) {
  final mixes = context.select<MusicProvider, List<MusicMix>>((p) => p.mixes);
  if (mixes.isEmpty) return const [];
  final terms = normalizeText(query)
      .split(RegExp(r'\s+'))
      .where((term) => term.length > 2)
      .toList();
  bool matches(MusicMix mix) {
    final text = normalizeText('${mix.title} ${mix.description}');
    return terms.any(text.contains);
  }

  final sorted = terms.isEmpty
      ? mixes
      : [...mixes.where(matches), ...mixes.where((mix) => !matches(mix))];
  return [
    SliverToBoxAdapter(child: SectionHeader(context.l10n.recommended)),
    SliverToBoxAdapter(child: MixCarousel(mixes: sorted)),
  ];
}

/// Géneros de radio: cada uno muestra cuántas emisoras tiene y, al tocarlo,
/// deja en la lista solo las de ese género (la búsqueda sigue funcionando
/// dentro de él). Los que coinciden con la búsqueda pasan adelante.
List<Widget> _genreSlivers(BuildContext context, RadioProvider provider) {
  final genres = provider.genres;
  if (genres.isEmpty) return const [];
  final l10n = context.l10n;
  final terms = normalizeText(provider.query)
      .split(RegExp(r'\s+'))
      .where((term) => term.length > 2)
      .toList();
  bool matches(String genre) {
    final text = normalizeText('${genreLabel(l10n, genre)} $genre');
    return terms.any(text.contains);
  }

  final sorted = terms.isEmpty
      ? genres
      : [...genres.where(matches), ...genres.where((genre) => !matches(genre))];
  return [
    SliverToBoxAdapter(child: SectionHeader(l10n.radioGenres)),
    SliverToBoxAdapter(child: GenreCarousel(genres: sorted)),
  ];
}

class _RadioResults extends StatelessWidget {
  const _RadioResults();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        ..._genreSlivers(context, provider),
        const SliverToBoxAdapter(child: RegionFilter()),
        if (provider.hasActiveFilters)
          ..._matchSlivers(context, provider)
        else
          ..._recentSlivers(context, provider),
        SliverPadding(padding: EdgeInsets.only(bottom: _bottomSpace(context))),
      ],
    );
  }

  /// Las emisoras que coinciden con la búsqueda, el género y la región.
  List<Widget> _matchSlivers(BuildContext context, RadioProvider provider) {
    final l10n = context.l10n;
    final results = provider.filteredStations;
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          l10n.stationCount(results.length),
          trailing: TextButton(
            onPressed: provider.clearFilters,
            child: Text(l10n.clear),
          ),
        ),
      ),
      if (results.isEmpty)
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.search_off_rounded,
            title: l10n.noResults,
            message: l10n.noStationsMatch,
            actionLabel: l10n.clearFilters,
            onAction: provider.clearFilters,
          ),
        )
      else
        SliverList.builder(
          itemCount: results.length,
          itemBuilder: (context, index) => StationCard(station: results[index]),
        ),
      const SliverToBoxAdapter(child: StationsFooter()),
    ];
  }

  /// Antes de buscar: las radios escuchadas hace poco o, si aún no hay, una
  /// pista de qué se puede buscar.
  List<Widget> _recentSlivers(BuildContext context, RadioProvider provider) {
    final l10n = context.l10n;
    final recent = provider.recentStations;
    if (recent.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.radioSearchTip,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.glass.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          l10n.recentlyPlayed,
          trailing: TextButton(
            onPressed: provider.clearRecentStations,
            child: Text(l10n.clear),
          ),
        ),
      ),
      SliverList.builder(
        itemCount: recent.length,
        itemBuilder: (context, index) => StationCard(station: recent[index]),
      ),
    ];
  }
}

class _MusicResults extends StatelessWidget {
  const _MusicResults();

  /// Ideas para la primera búsqueda: artistas, que sirven en todos los
  /// idiomas.
  static const List<String> _suggestions = [
    'Grupo 5',
    'Shakira',
    'Bad Bunny',
    'Marc Anthony',
    'Romeo Santos',
    'Soda Stereo',
    'Karol G',
    'Eva Ayllón',
  ];

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final l10n = context.l10n;
    final glass = context.glass;

    final List<Widget> body;
    final error = music.searchError;
    if (!music.canSearch) {
      body = [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.music_off_rounded,
            title: l10n.searchUnavailable,
            message: l10n.searchUnavailableMessage,
          ),
        ),
      ];
    } else if (music.isSearching) {
      body = const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    } else if (error != null) {
      body = [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.cloud_off_rounded,
            title: l10n.searchFailed,
            message: error,
            actionLabel: l10n.retry,
            onAction: () => music.search(music.query),
          ),
        ),
      ];
    } else if (music.query.isEmpty) {
      final chips = music.recentSearches.isEmpty
          ? _suggestions
          : music.recentSearches;
      body = [
        SliverToBoxAdapter(
          child: SectionHeader(
            music.recentSearches.isEmpty ? l10n.tryWith : l10n.recentSearches,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final query in chips)
                  ActionChip(
                    label: Text(query),
                    onPressed: () => music.search(query),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.youtubeNote,
              textAlign: TextAlign.center,
              style: TextStyle(color: glass.textSecondary, fontSize: 12.5),
            ),
          ),
        ),
      ];
    } else if (music.results.isEmpty) {
      body = [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.search_off_rounded,
            title: l10n.noResults,
            message: l10n.noSongResults,
          ),
        ),
      ];
    } else {
      body = [
        SliverToBoxAdapter(child: SectionHeader(l10n.searchResults)),
        SliverList.builder(
          itemCount: music.results.length,
          itemBuilder: (context, index) => SongTile(
            song: music.results[index],
            onTap: () => music.playSongs(
              music.results,
              start: index,
              title: '«${music.query}»',
            ),
          ),
        ),
      ];
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        ..._recommendedSlivers(context, music.query),
        ...body,
        SliverPadding(padding: EdgeInsets.only(bottom: _bottomSpace(context))),
      ],
    );
  }
}
