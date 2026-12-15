import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../widgets/account_widgets.dart';
import '../widgets/glass.dart';

/// Bienvenida de la primera vez: qué ofrece Auralis y la invitación a iniciar
/// sesión con Google (opcional, con «Ahora no»).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final glass = context.glass;
    final l10n = context.l10n;
    final askSignIn = account.isAvailable && !account.isSignedIn;
    void close() => Navigator.of(context).pop();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                children: [
                  const Center(child: AppLogo(size: 96)),
                  const SizedBox(height: 16),
                  Text(
                    l10n.welcomeTitle(AppConstants.appName),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.welcomeSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: glass.textSecondary, fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  _Benefit(
                    icon: Icons.radio_rounded,
                    title: l10n.welcomeRadiosTitle,
                    body: l10n.welcomeRadiosBody,
                  ),
                  _Benefit(
                    icon: Icons.music_note_rounded,
                    title: l10n.welcomeMusicTitle,
                    body: l10n.welcomeMusicBody,
                  ),
                  if (account.isAvailable)
                    _Benefit(
                      icon: Icons.devices_rounded,
                      title: l10n.welcomeCloudTitle,
                      body: l10n.welcomeCloudBody,
                    ),
                  const SizedBox(height: 24),
                  if (askSignIn) ...[
                    GoogleSignInButton(onSignedIn: close),
                    const SizedBox(height: 10),
                    EmailSignInButton(onSignedIn: close),
                    const SizedBox(height: 8),
                    TextButton(onPressed: close, child: Text(l10n.notNow)),
                  ] else
                    Center(
                      child: GradientButton(
                        icon: Icons.arrow_forward_rounded,
                        label: l10n.getStarted,
                        onPressed: close,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: AppColors.playlistGradient),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(body, style: TextStyle(color: glass.textSecondary)),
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
