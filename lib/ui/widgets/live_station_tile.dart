import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import 'glass.dart';
import 'station_logo.dart';

/// Cuadrícula de «Radios en Vivo»: tres filas que se desplazan en horizontal.
class LiveStationsGrid extends StatelessWidget {
  const LiveStationsGrid({super.key, required this.stations});

  final List<Station> stations;

  static const double tileWidth = 112;
  static const double tileHeight = 138;
  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    final rows = stations.length < 3 ? stations.length : 3;
    return SizedBox(
      height: rows * tileHeight + (rows - 1) * gap + 16,
      child: GridView.builder(
        scrollDirection: Axis.horizontal,
        // Margen para que el brillo de neón no se corte.
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        clipBehavior: Clip.none,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: rows,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          childAspectRatio: tileHeight / tileWidth,
        ),
        itemCount: stations.length,
        itemBuilder: (context, index) =>
            LiveStationTile(station: stations[index], from: stations),
      ),
    );
  }
}

/// Tarjeta de vidrio de una emisora con «● EN VIVO» y brillo de neón.
class LiveStationTile extends StatelessWidget {
  const LiveStationTile({super.key, required this.station, this.from});

  final Station station;

  /// La lista donde está, que recorren Anterior y Siguiente.
  final List<Station>? from;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final provider = context.read<RadioProvider>();
    final status = context.select<RadioProvider, PlaybackStatus?>(
      (p) => p.isCurrent(station) ? p.status : null,
    );
    final nowPlaying = context.select<RadioProvider, String?>(
      (p) => p.isCurrent(station) ? p.nowPlaying : null,
    );
    final isCurrent = status != null;

    // Todas brillan con el color de su género; la que suena, en rojo.
    final glow = isCurrent ? AppColors.live : AppColors.genre(station.genero);
    final subtitle =
        nowPlaying ??
        (station.subtitle.isEmpty
            ? genreLabel(context.l10n, station.genero)
            : station.subtitle);

    return Semantics(
      button: true,
      label: '${station.nombre}, $subtitle',
      excludeSemantics: true,
      child: GlassPanel(
        glow: glow,
        glowStrength: isCurrent ? 1 : 0.6,
        radius: 18,
        onTap: () => isCurrent
            ? provider.togglePlayPause()
            : provider.play(station, from: from),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Align(alignment: Alignment.centerRight, child: LiveBadge()),
              Expanded(
                child: Center(
                  child: StationLogo(
                    station: station,
                    size: 54,
                    borderRadius: 14,
                  ),
                ),
              ),
              Text(
                station.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: glass.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
