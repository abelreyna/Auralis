import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/onboarding_provider.dart';
import '../widgets/glass.dart';

/// Manual de usuario: qué hace cada parte de la app, y el botón para ver el
/// recorrido guiado otra vez.
class ManualScreen extends StatelessWidget {
  const ManualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasAccount = context.select<AccountProvider, bool>(
      (a) => a.isAvailable,
    );
    final sections = [
      (Icons.radio_rounded, l10n.manualRadiosTitle, l10n.manualRadiosBody),
      (Icons.public_rounded, l10n.manualCountryTitle, l10n.manualCountryBody),
      (Icons.music_note_rounded, l10n.manualMusicTitle, l10n.manualMusicBody),
      (Icons.mic_rounded, l10n.manualSearchTitle, l10n.manualSearchBody),
      (
        Icons.favorite_rounded,
        l10n.manualFavoritesTitle,
        l10n.manualFavoritesBody,
      ),
      (
        Icons.queue_music_rounded,
        l10n.manualPlaylistsTitle,
        l10n.manualPlaylistsBody,
      ),
      (Icons.bedtime_rounded, l10n.manualPlayerTitle, l10n.manualPlayerBody),
      (Icons.lock_rounded, l10n.manualLockTitle, l10n.manualLockBody),
      if (hasAccount)
        (
          Icons.cloud_sync_rounded,
          l10n.manualAccountTitle,
          l10n.manualAccountBody,
        ),
      (
        Icons.settings_rounded,
        l10n.manualSettingsTitle,
        l10n.manualSettingsBody,
      ),
    ];

    return AppBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.userManual)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            GlassPanel(
              glow: AppColors.playlistGradient.last,
              glowStrength: 0.5,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.manualIntro,
                      style: TextStyle(color: context.glass.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(
                      icon: Icons.play_circle_outline_rounded,
                      label: l10n.replayTour,
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        context.read<OnboardingProvider>().requestTour();
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final (icon, title, body) in sections)
              _ManualSection(icon: icon, title: title, body: body),
          ],
        ),
      ),
    );
  }
}

class _ManualSection extends StatelessWidget {
  const _ManualSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassPanel(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.playlistGradient.first, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(color: glass.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
