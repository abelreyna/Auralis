import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/text_utils.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import '../widgets/country_picker.dart';
import '../widgets/genre_card.dart';
import '../widgets/glass.dart';
import '../widgets/search_field.dart';
import '../widgets/station_card.dart';
import '../widgets/station_filters.dart';
import '../widgets/station_owner.dart';
import '../widgets/stations_footer.dart';

/// Buscar radios por nombre, frecuencia, región y género. El buscador queda
/// arriba y, debajo, siguen a la vista los géneros, que filtran la lista.
/// Antes de buscar se ven las radios escuchadas hace poco. El catálogo
/// completo está en Inicio.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: context.read<RadioProvider>().query,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radio = context.read<RadioProvider>();

    // Si la búsqueda cambia desde otro lugar («Limpiar filtros»), se actualiza
    // el campo después del frame.
    _syncField(
      _controller,
      context.select<RadioProvider, String>((p) => p.query),
    );

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SearchField(
              controller: _controller,
              hint: l10n.stationSearchHint,
              onChanged: radio.setQuery,
              onClear: () => radio.setQuery(''),
              voicePrompt: l10n.voicePromptRadio,
            ),
          ),
        ),
        const Expanded(child: _RadioResults()),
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

/// Géneros de radio: cada uno muestra cuántas emisoras tiene y, al tocarlo,
/// deja en la lista solo las de ese género (la búsqueda sigue funcionando
/// dentro de él). Los que coinciden con la búsqueda pasan adelante.
List<Widget> _genreSlivers(BuildContext context, RadioProvider provider) {
  final genres = provider.genres;
  const country = CountryButton(keepQuery: true);
  if (genres.isEmpty) {
    return const [
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 12),
          child: Align(alignment: Alignment.centerRight, child: country),
        ),
      ),
    ];
  }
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
    SliverToBoxAdapter(
      child: SectionHeader(l10n.radioGenres, trailing: country),
    ),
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
    if (results.isEmpty && provider.isSearchingCatalog) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    // Tampoco está en el catálogo mundial: se puede pedir.
    final canSuggest =
        provider.isWorldwide &&
        provider.query.length >= 3 &&
        provider.selectedGenre == null;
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
      // Si no hay resultados va primero, para que no quede bajo la barra.
      if (results.isEmpty) ...[
        const SliverToBoxAdapter(child: SearchWorldCard()),
        SliverToBoxAdapter(
          child: canSuggest
              ? MessageView(
                  icon: Icons.search_off_rounded,
                  title: l10n.noResults,
                  message: l10n.suggestStationHint,
                  actionLabel: l10n.suggestStation,
                  onAction: () => openSupportMail(
                    context,
                    suggestStationMail(l10n, provider.query),
                  ),
                )
              : MessageView(
                  icon: Icons.search_off_rounded,
                  title: l10n.noResults,
                  message: l10n.noStationsMatch,
                  actionLabel: l10n.clearFilters,
                  onAction: provider.clearFilters,
                ),
        ),
      ] else ...[
        SliverList.builder(
          itemCount: results.length,
          itemBuilder: (context, index) =>
              StationCard(station: results[index], from: results),
        ),
        const SliverToBoxAdapter(child: SearchWorldCard()),
      ],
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
