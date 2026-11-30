import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import 'glass.dart';

/// Fila horizontal con los géneros de radio del país elegido.
class GenreCarousel extends StatelessWidget {
  const GenreCarousel({super.key, required this.genres});

  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // Margen para que el brillo de neón no se corte.
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        clipBehavior: Clip.none,
        itemCount: genres.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => GenreCard(genre: genres[index]),
      ),
    );
  }
}

/// Tarjeta de un género de radio con cuántas emisoras tiene. Al tocarla, la
/// lista de emisoras se queda solo con ese género; al tocarla otra vez, se
/// quita el filtro.
class GenreCard extends StatelessWidget {
  const GenreCard({super.key, required this.genre});

  final String genre;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final l10n = context.l10n;
    final provider = context.read<RadioProvider>();
    final selected =
        context.select<RadioProvider, bool>((p) => p.selectedGenre == genre);
    final count =
        context.select<RadioProvider, int>((p) => p.genreCounts[genre] ?? 0);
    final color = AppColors.genre(genre);
    final label = genreLabel(l10n, genre);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label, ${l10n.stationCount(count)}',
      excludeSemantics: true,
      child: SizedBox(
        width: 124,
        child: GlassPanel(
          radius: 20,
          glow: color,
          glowStrength: selected ? 1 : 0.35,
          onTap: () => provider.setGenre(genre),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(6),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color, Color.lerp(color, Colors.black, 0.55)!],
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        right: -10,
                        bottom: -12,
                        child: Icon(
                          genreIcon(genre),
                          size: 72,
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          label,
                          maxLines: 2,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            height: 1.1,
                          ),
                        ),
                      ),
                      if (selected)
                        const Positioned(
                          left: 8,
                          bottom: 8,
                          child: Icon(
                            Icons.check_circle_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Text(
                  l10n.stationCount(count),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ícono de cada género de radio (los géneros se guardan en español).
IconData genreIcon(String genre) => switch (genre) {
      'Noticias' => Icons.newspaper_rounded,
      'Deportes' => Icons.sports_soccer_rounded,
      'Religiosa' => Icons.church_rounded,
      'Cumbia' => Icons.celebration_rounded,
      'Salsa' => Icons.nightlife_rounded,
      'Folklore' => Icons.landscape_rounded,
      'Urbano' => Icons.headphones_rounded,
      'Baladas' => Icons.favorite_rounded,
      'Latina' => Icons.music_note_rounded,
      'Clásica' => Icons.piano_rounded,
      'Jazz' => Icons.queue_music_rounded,
      'Country' => Icons.cabin_rounded,
      'Electrónica' => Icons.graphic_eq_rounded,
      'Rock & Pop' => Icons.electric_bolt_rounded,
      _ => Icons.radio_rounded,
    };
