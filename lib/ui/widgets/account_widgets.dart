import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../services/account_service.dart';
import '../screens/email_account_screen.dart';
import '../screens/profile_screen.dart';
import '../shell/shell_controller.dart';
import 'glass.dart';

/// Foto del perfil: la elegida por el usuario, la de Google o sus iniciales.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, this.radius = 18});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final custom = account.customPhoto;
    final google = account.googlePhotoUrl;
    final ImageProvider? image = custom != null
        ? MemoryImage(custom)
        : google != null
        ? CachedNetworkImageProvider(google)
        : null;
    final initials = account.initials;
    return Semantics(
      label: context.l10n.accountPhoto,
      image: true,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.playlistGradient.first,
        foregroundImage: image,
        // Si la foto no carga, quedan las iniciales.
        onForegroundImageError: image == null ? null : (_, _) {},
        child: !account.isSignedIn || initials.isEmpty
            ? Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: radius * 1.2,
              )
            : Text(
                initials,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: radius * 0.8,
                ),
              ),
      ),
    );
  }
}

/// Botón de la cuenta en la barra de arriba: abre el perfil o invita a
/// iniciar sesión.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    if (!account.isAvailable) return const SizedBox.shrink();
    return IconButton(
      tooltip: account.isSignedIn
          ? context.l10n.myAccount
          : context.l10n.signIn,
      onPressed: () => openAccount(context),
      icon: account.isSignedIn
          ? const AccountAvatar(radius: 15)
          : Icon(
              Icons.account_circle_outlined,
              color: context.glass.textPrimary,
              size: 28,
            ),
    );
  }
}

/// Abre el perfil si hay sesión, o la invitación a iniciarla.
Future<void> openAccount(BuildContext context) async {
  final account = context.read<AccountProvider>();
  if (account.isSignedIn) {
    await context.read<ShellController>().push(const ProfileScreen());
  } else {
    await showSignInSheet(context);
  }
}

/// Hoja con los beneficios de la cuenta y las formas de iniciar sesión.
Future<void> showSignInSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SignInCard(
          framed: false,
          onSignedIn: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    ),
  );
}

/// Aviso de cada error de la cuenta.
String accountErrorText(AppLocalizations l10n, AccountError error) =>
    switch (error) {
      AccountError.network => l10n.signInNetworkError,
      AccountError.configuration => l10n.signInConfigError,
      AccountError.wrongCredentials => l10n.wrongCredentials,
      AccountError.emailInUse => l10n.emailInUse,
      AccountError.weakPassword => l10n.weakPassword,
      AccountError.tooManyAttempts => l10n.tooManyAttempts,
      AccountError.cancelled ||
      AccountError.unknown => l10n.accountActionFailed,
    };

/// Inicia sesión con Google y avisa cómo terminó. Devuelve `true` si se
/// inició.
Future<bool> signInWithGoogle(BuildContext context) async {
  final account = context.read<AccountProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  try {
    final signedIn = await account.signIn();
    if (signedIn) {
      final name = account.profile.firstName.isNotEmpty
          ? account.profile.firstName
          : account.displayName;
      messenger.showSnackBar(SnackBar(content: Text(l10n.signedInAs(name))));
    }
    return signedIn;
  } on AccountException catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(accountErrorText(l10n, error.reason))),
    );
    return false;
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    return false;
  }
}

/// Botón «Continuar con Google».
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, this.onSignedIn});

  final VoidCallback? onSignedIn;

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AccountProvider, bool>((a) => a.busy);
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: const StadiumBorder(),
          side: const BorderSide(color: Color(0xFFDADCE0)),
        ),
        onPressed: busy
            ? null
            : () async {
                if (await signInWithGoogle(context)) onSignedIn?.call();
              },
        icon: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const _GoogleMark(),
        label: Text(
          context.l10n.signInWithGoogle,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }
}

/// Botón «Continuar con correo»: crear una cuenta o entrar con ella.
class EmailSignInButton extends StatelessWidget {
  const EmailSignInButton({super.key, this.onSignedIn});

  final VoidCallback? onSignedIn;

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AccountProvider, bool>((a) => a.busy);
    final glass = context.glass;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: glass.textPrimary,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: const StadiumBorder(),
        ),
        onPressed: busy
            ? null
            : () async {
                final signedIn =
                    await Navigator.of(context, rootNavigator: true).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => const EmailAccountScreen(),
                      ),
                    );
                if (signedIn ?? false) onSignedIn?.call();
              },
        icon: const Icon(Icons.mail_outline_rounded),
        label: Text(
          context.l10n.continueWithEmail,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }
}

/// La «G» de Google en sus cuatro colores.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const SweepGradient(
        colors: [
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
          Color(0xFF34A853),
          Color(0xFF4285F4),
          Color(0xFFEA4335),
        ],
        stops: [0.0, 0.3, 0.55, 0.8, 1.0],
      ).createShader(bounds),
      child: const Text(
        'G',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1),
      ),
    );
  }
}

/// Invitación a iniciar sesión: beneficios, y Google o correo.
class SignInCard extends StatelessWidget {
  const SignInCard({super.key, this.onSignedIn, this.framed = true});

  final VoidCallback? onSignedIn;

  /// Con el panel de vidrio (en Ajustes) o sin él (en una hoja).
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final l10n = context.l10n;
    final content = Padding(
      padding: EdgeInsets.all(framed ? 16 : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_sync_rounded,
                color: AppColors.live,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.accountBenefitsTitle,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.accountBenefits,
            style: TextStyle(color: glass.textSecondary),
          ),
          const SizedBox(height: 16),
          GoogleSignInButton(onSignedIn: onSignedIn),
          const SizedBox(height: 10),
          EmailSignInButton(onSignedIn: onSignedIn),
        ],
      ),
    );
    return framed ? GlassPanel(child: content) : content;
  }
}
