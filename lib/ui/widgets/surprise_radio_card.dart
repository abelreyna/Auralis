import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import '../../services/device_service.dart';
import 'glass.dart';

/// «Radio sorpresa»: pone una radio al azar de cualquier parte del mundo. Con
/// ella sonando, dice cuál es y de qué país; otro toque busca una distinta.
class SurpriseRadioCard extends StatelessWidget {
  const SurpriseRadioCard({super.key});

  @override
  Widget build(BuildContext context) {
    final radio = context.watch<RadioProvider>();
    final glass = context.glass;
    final l10n = context.l10n;
    final country = radio.surpriseCountry;
    final station = radio.currentStation;
    final finding = radio.isFindingSurprise;
    final subtitle = finding
        ? l10n.surpriseFinding
        : country != null && station != null
        ? '${countryFlag(country)} ${radio.countryName(country)} · '
              '${station.nombre}'
        : l10n.surpriseHint;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Semantics(
        button: true,
        child: GlassPanel(
          radius: 18,
          glow: AppColors.playlistGradient.first,
          glowStrength: 0.6,
          onTap: finding ? null : () => _play(context, radio),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: AppColors.playlistGradient,
                    ),
                  ),
                  child: SizedBox.square(
                    dimension: 38,
                    child: finding
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.casino_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.surpriseTitle,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        subtitle,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _play(BuildContext context, RadioProvider radio) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.surpriseFailed;
    if (!await radio.playSurprise()) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
