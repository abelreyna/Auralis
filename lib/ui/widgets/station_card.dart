import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import '../shell/shell_controller.dart';
import 'glass.dart';
import 'station_logo.dart';

/// Tarjeta de vidrio de cada emisora en la lista, con el brillo de su género.
class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.station, this.from});

  final Station station;

  /// La lista donde está, que recorren Anterior y Siguiente.
  final List<Station>? from;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    // Solo se reconstruye la tarjeta cuando cambia algo que le afecta.
    final provider = context.read<RadioProvider>();
    final isFavorite = context.select<RadioProvider, bool>(
      (p) => p.isFavorite(station),
    );
    final status = context.select<RadioProvider, PlaybackStatus?>(
      (p) => p.isCurrent(station) ? p.status : null,
    );
    final isCurrent = status != null;
    final country = context.select<RadioProvider, String?>(
      (p) => p.foreignCountry(station),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GlassPanel(
        radius: 18,
        glow: isCurrent ? AppColors.live : AppColors.genre(station.genero),
        glowStrength: isCurrent ? 1 : 0.4,
        onTap: () => isCurrent
            ? provider.togglePlayPause()
            : provider.play(station, from: from),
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
                      [
                        ?country,
                        station.subtitle,
                        genreLabel(context.l10n, station.genero),
                      ].where((part) => part.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: glass.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCurrent) _NowPlayingIndicator(status: status),
              IconButton(
                tooltip: isFavorite
                    ? context.l10n.removeFavorite
                    : context.l10n.addFavorite,
                onPressed: () => _toggleFavorite(context, provider),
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

extension on StationCard {
  /// Al agregar una favorita avisa dónde quedó, con un atajo a «Mis
  /// favoritos».
  Future<void> _toggleFavorite(
    BuildContext context,
    RadioProvider provider,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.addedToFavorites(station.nombre);
    final view = context.l10n.view;
    final shell = _shellOf(context);
    final added = !provider.isFavorite(station);
    await provider.toggleFavorite(station);
    if (!added || shell == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: view,
            onPressed: () => shell.selectTab(ShellTab.library),
          ),
        ),
      );
  }
}

/// Las tarjetas viven dentro de las pestañas; fuera de ellas no hay atajo.
ShellController? _shellOf(BuildContext context) {
  try {
    return context.read<ShellController>();
  } on ProviderNotFoundException {
    return null;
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
        PlaybackStatus.loading ||
        PlaybackStatus.reconnecting => const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
        PlaybackStatus.playing => const Icon(Icons.graphic_eq, color: color),
        PlaybackStatus.error => const Icon(Icons.error_outline, color: color),
        PlaybackStatus.paused ||
        PlaybackStatus.idle => const Icon(Icons.pause, color: color),
      },
    );
  }
}
