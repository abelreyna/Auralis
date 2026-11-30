import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/glass.dart';
import '../widgets/segmented_pill.dart';
import '../widgets/song_tile.dart';
import '../widgets/station_card.dart';
import '../widgets/station_filters.dart';

/// Buscar radios (nombre, frecuencia, región y género) o canciones en YouTube.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _radioController =
      TextEditingController(text: context.read<RadioProvider>().query);
  late final TextEditingController _musicController =
      TextEditingController(text: context.read<MusicProvider>().query);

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
                  options: const {
                    ContentMode.radios: 'Radios',
                    ContentMode.music: 'Música',
                  },
                  selected: shell.mode,
                  onChanged: shell.setMode,
                ),
                const SizedBox(height: 12),
                isMusic
                    ? _SearchField(
                        key: const ValueKey('music'),
                        controller: _musicController,
                        hint: 'Canción o artista',
                        onSubmitted: context.read<MusicProvider>().search,
                        onClear: context.read<MusicProvider>().clearSearch,
                      )
                    : _SearchField(
                        key: const ValueKey('radios'),
                        controller: _radioController,
                        hint: 'Buscar por nombre o frecuencia',
                        onChanged: context.read<RadioProvider>().setQuery,
                        onClear: () => context.read<RadioProvider>().setQuery(''),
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

class _SearchField extends StatelessWidget {
  const _SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onClear,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onClear;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassPanel(
      radius: 16,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction:
            onSubmitted == null ? TextInputAction.done : TextInputAction.search,
        style: TextStyle(color: glass.textPrimary),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: glass.textSecondary),
          prefixIcon: Icon(Icons.search_rounded, color: glass.textSecondary),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Borrar búsqueda',
                    icon: Icon(Icons.close_rounded, color: glass.textSecondary),
                    onPressed: () {
                      controller.clear();
                      onClear();
                    },
                  ),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

/// Espacio inferior: la barra de pestañas o el teclado, lo que sea mayor.
double _bottomSpace(BuildContext context) => math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewInsetsOf(context).bottom,
    ) +
    16;

class _RadioResults extends StatelessWidget {
  const _RadioResults();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final results = provider.filteredStations;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const SliverToBoxAdapter(child: StationFilters()),
        SliverToBoxAdapter(
          child: SectionHeader(
            provider.hasActiveFilters
                ? '${results.length} ${results.length == 1 ? 'emisora' : 'emisoras'}'
                : 'Todas las emisoras',
          ),
        ),
        if (results.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Icons.search_off_rounded,
              title: 'Sin resultados',
              message: 'No hay emisoras que coincidan con tu búsqueda.',
              actionLabel: 'Limpiar filtros',
              onAction: provider.clearFilters,
            ),
          )
        else
          SliverList.builder(
            itemCount: results.length,
            itemBuilder: (context, index) => StationCard(station: results[index]),
          ),
        SliverPadding(padding: EdgeInsets.only(bottom: _bottomSpace(context))),
      ],
    );
  }
}

class _MusicResults extends StatelessWidget {
  const _MusicResults();

  /// Ideas para la primera búsqueda.
  static const List<String> _suggestions = [
    'Cumbia peruana',
    'Grupo 5',
    'Agua Marina',
    'Salsa',
    'Rock en español',
    'Eva Ayllón',
    'Huaynos',
    'Reggaetón',
  ];

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();

    if (!music.canSearch) {
      return const MessageView(
        icon: Icons.music_off_rounded,
        title: 'Búsqueda no disponible',
        message: 'Esta versión no tiene configurada la búsqueda de YouTube. '
            'Los mixes recomendados de Inicio sí suenan.',
      );
    }
    if (music.isSearching) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = music.searchError;
    if (error != null) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'No se pudo buscar',
        message: error,
        actionLabel: 'Reintentar',
        onAction: () => music.search(music.query),
      );
    }
    if (music.query.isEmpty) {
      final chips = music.recentSearches.isEmpty
          ? _suggestions
          : music.recentSearches;
      return ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: _bottomSpace(context)),
        children: [
          SectionHeader(
            music.recentSearches.isEmpty ? 'Prueba con' : 'Búsquedas recientes',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final query in chips)
                  ActionChip(label: Text(query), onPressed: () => music.search(query)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Las canciones vienen de YouTube y se ven en su reproductor. '
              'Al salir de la app siguen en una ventana flotante; con la '
              'pantalla apagada se pausan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.glass.textSecondary, fontSize: 12.5),
            ),
          ),
        ],
      );
    }
    if (music.results.isEmpty) {
      return const MessageView(
        icon: Icons.search_off_rounded,
        title: 'Sin resultados',
        message: 'Prueba con otro nombre de canción o artista.',
      );
    }
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(top: 8, bottom: _bottomSpace(context)),
      itemCount: music.results.length,
      itemBuilder: (context, index) => SongTile(
        song: music.results[index],
        onTap: () => music.playSongs(
          music.results,
          start: index,
          title: '«${music.query}»',
        ),
      ),
    );
  }
}
