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
      _ManualSection(
        icon: Icons.radio_rounded,
        title: l10n.manualRadiosTitle,
        body: l10n.manualRadiosBody,
      ),
      _ManualSection(
        icon: Icons.public_rounded,
        title: l10n.manualCountryTitle,
        body: l10n.manualCountryBody,
      ),
      _ManualSection(
        icon: Icons.music_note_rounded,
        title: l10n.manualMusicTitle,
        body: l10n.manualMusicBody,
      ),
      // Justo después de la música y resaltado: es lo que más se confunde
      // (el botón de bloqueo del celular pausa la música).
      _ManualSection(
        icon: Icons.lock_rounded,
        title: l10n.manualLockTitle,
        body: l10n.manualLockBody,
        highlight: true,
      ),
      _ManualSection(
        icon: Icons.mic_rounded,
        title: l10n.manualSearchTitle,
        body: l10n.manualSearchBody,
      ),
      _ManualSection(
        icon: Icons.favorite_rounded,
        title: l10n.manualFavoritesTitle,
        body: l10n.manualFavoritesBody,
      ),
      _ManualSection(
        icon: Icons.queue_music_rounded,
        title: l10n.manualPlaylistsTitle,
        body: l10n.manualPlaylistsBody,
      ),
      _ManualSection(
        icon: Icons.bedtime_rounded,
        title: l10n.manualPlayerTitle,
        body: l10n.manualPlayerBody,
      ),
      if (hasAccount)
        _ManualSection(
          icon: Icons.cloud_sync_rounded,
          title: l10n.manualAccountTitle,
          body: l10n.manualAccountBody,
        ),
      _ManualSection(
        icon: Icons.settings_rounded,
        title: l10n.manualSettingsTitle,
        body: l10n.manualSettingsBody,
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
            ...sections,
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
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Con brillo de neón, para que no se pase por alto.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassPanel(
        glow: highlight ? AppColors.playlistGradient.last : null,
        glowStrength: 0.6,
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
