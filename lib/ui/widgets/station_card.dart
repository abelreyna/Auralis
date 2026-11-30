import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import 'glass.dart';
import 'station_logo.dart';

/// Tarjeta de vidrio de cada emisora en la lista.
class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    // Solo se reconstruye la tarjeta cuando cambia algo que le afecta.
    final provider = context.read<RadioProvider>();
    final isFavorite =
        context.select<RadioProvider, bool>((p) => p.isFavorite(station));
    final status = context.select<RadioProvider, PlaybackStatus?>(
        (p) => p.isCurrent(station) ? p.status : null);
    final isCurrent = status != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GlassPanel(
        radius: 18,
        glow: isCurrent ? AppColors.live : null,
        onTap: () =>
            isCurrent ? provider.togglePlayPause() : provider.play(station),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              StationLogo(station: station, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [station.subtitle, genreLabel(context.l10n, station.genero)]
                          .where((part) => part.isNotEmpty)
                          .join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: glass.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (isCurrent) _NowPlayingIndicator(status: status),
              IconButton(
                tooltip: isFavorite
                    ? context.l10n.removeFavorite
                    : context.l10n.addFavorite,
                onPressed: () => provider.toggleFavorite(station),
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? AppColors.live : glass.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowPlayingIndicator extends StatelessWidget {
  const _NowPlayingIndicator({required this.status});

  final PlaybackStatus status;

  @override
  Widget build(BuildContext context) {
    const color = AppColors.live;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: switch (status) {
        PlaybackStatus.loading => const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          ),
        PlaybackStatus.playing => const Icon(Icons.graphic_eq, color: color),
        PlaybackStatus.error => const Icon(Icons.error_outline, color: color),
        PlaybackStatus.paused || PlaybackStatus.idle =>
          const Icon(Icons.pause, color: color),
      },
    );
  }
}
