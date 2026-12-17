import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';
import '../../providers/radio_provider.dart';
import 'glass.dart';
import 'station_logo.dart';

/// «Seguir escuchando»: la última radio que sonó, a un toque. Desaparece
/// cuando hay una puesta, porque ya está en el mini reproductor.
class KeepListeningCard extends StatelessWidget {
  const KeepListeningCard({super.key});

  @override
  Widget build(BuildContext context) {
    final station = context.select<RadioProvider, Station?>(
      (p) => p.lastStation,
    );
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: station == null
          ? const SizedBox(width: double.infinity)
          : _Card(station: station),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final title = context.l10n.keepListening;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Semantics(
        button: true,
        label: '$title: ${station.nombre}',
        excludeSemantics: true,
        child: GlassPanel(
          radius: 18,
          glow: AppColors.live,
          glowStrength: 0.5,
          onTap: () => context.read<RadioProvider>().play(station),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: Row(
              children: [
                StationLogo(station: station, size: 44, borderRadius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: glass.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      Text(
                        station.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: AppColors.live,
                  size: 38,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
