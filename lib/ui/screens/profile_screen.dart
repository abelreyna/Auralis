import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../../services/account_service.dart';
import '../widgets/account_fields.dart';
import '../widgets/account_widgets.dart';
import '../widgets/glass.dart';

/// Perfil de la cuenta: foto, nombre, apellido y edad editables, correo,
/// estado de la sincronización, cerrar sesión y eliminar la cuenta.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AccountProvider _account = context.read<AccountProvider>();
  late final TextEditingController _firstName = TextEditingController(
    text: _account.profile.firstName,
  );
  late final TextEditingController _lastName = TextEditingController(
    text: _account.profile.lastName,
  );
  late final TextEditingController _age = TextEditingController(
    text: _ageText(_account.profile.age),
  );
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  static String _ageText(int? age) => age == null ? '' : '$age';

  /// Lo que se escribió todavía no se guardó.
  bool _edited = false;
  bool _saving = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _account.addListener(_onAccountChanged);
  }

  @override
  void dispose() {
    _account.removeListener(_onAccountChanged);
    _firstName.dispose();
    _lastName.dispose();
    _age.dispose();
    super.dispose();
  }

  void _onAccountChanged() {
    if (!_account.isSignedIn) {
      // Se cerró la sesión o se eliminó la cuenta.
      if (!_closing) {
        _closing = true;
        Navigator.of(context).maybePop();
      }
      return;
    }
    // El perfil guardado llega después de abrir la pantalla.
    if (!_edited) {
      final profile = _account.profile;
      if (_firstName.text != profile.firstName) {
        _firstName.text = profile.firstName;
      }
      if (_lastName.text != profile.lastName) {
        _lastName.text = profile.lastName;
      }
      if (_age.text != _ageText(profile.age)) {
        _age.text = _ageText(profile.age);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final user = account.user;
    final glass = context.glass;
    final l10n = context.l10n;
    if (user == null) return const AppBackground();

    final created = user.createdAt;
    return AppBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.myAccount)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            Center(child: _PhotoButton(onTap: _changePhoto)),
            const SizedBox(height: 12),
            Text(
              account.displayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              user.email,
              textAlign: TextAlign.center,
              style: TextStyle(color: glass.textSecondary),
            ),
            if (created != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l10n.memberSince(_formatMonth(context, created)),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: glass.textSecondary, fontSize: 13),
                ),
              ),
            if (account.needsVerification) const _VerifyEmailPanel(),
            SectionHeader(l10n.profile),
            GlassPanel(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NameField(
                        controller: _firstName,
                        label: l10n.firstName,
                        onChanged: _onNameChanged,
                      ),
                      const SizedBox(height: 12),
                      NameField(
                        controller: _lastName,
                        label: l10n.lastName,
                        onChanged: _onNameChanged,
                      ),
                      const SizedBox(height: 12),
                      AgeField(
                        controller: _age,
                        optional: account.profile.age == null,
                        onChanged: _onNameChanged,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: user.email,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: l10n.email,
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GradientButton(
                          icon: Icons.check_rounded,
                          label: l10n.save,
                          onPressed: _edited && !_saving ? _saveName : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SectionHeader(l10n.savedInAccount),
            const _SyncPanel(),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 20),
              child: Text(
                l10n.accountDataNote,
                style: TextStyle(color: glass.textSecondary, fontSize: 13),
              ),
            ),
            OutlinedButton.icon(
              onPressed: account.busy ? null : _signOut,
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.signOut),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: glass.liveText),
              onPressed: account.busy ? null : _deleteAccount,
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteAccount),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatMonth(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    try {
      return DateFormat.yMMMM(locale).format(date);
    } on Object {
      return '${date.month}/${date.year}';
    }
  }

  void _onNameChanged() {
    final profile = _account.profile;
    final edited =
        _firstName.text.trim() != profile.firstName ||
        _lastName.text.trim() != profile.lastName ||
        _age.text != _ageText(profile.age);
    if (edited != _edited) setState(() => _edited = edited);
  }

  Future<void> _saveName() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _account.updateProfile(
        firstName: _firstName.text,
        lastName: _lastName.text,
        age: int.tryParse(_age.text),
      );
      if (!mounted) return;
      _firstName.text = _account.profile.firstName;
      _lastName.text = _account.profile.lastName;
      setState(() => _edited = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Galería del teléfono o volver a la foto de Google.
  Future<void> _changePhoto() async {
    final l10n = context.l10n;
    final account = _account;
    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.changePhoto,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.of(sheetContext).pop(_PhotoChoice.gallery),
            ),
            if (account.customPhoto != null && account.googlePhotoUrl != null)
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(l10n.useGooglePhoto),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PhotoChoice.google),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (choice) {
        case _PhotoChoice.gallery:
          // Selector de fotos del sistema: no pide permisos. La foto llega
          // ya pequeña (256 px) para guardarla en la cuenta.
          final file = await ImagePicker().pickImage(
            source: ImageSource.gallery,
            maxWidth: 256,
            maxHeight: 256,
            imageQuality: 80,
            requestFullMetadata: false,
          );
          if (file == null) return;
          await account.setCustomPhoto(await file.readAsBytes());
        case _PhotoChoice.google:
          await account.useGooglePhoto();
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    }
  }

  Future<void> _signOut() async {
    final l10n = context.l10n;
    final clear = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.signOutTitle),
        content: Text(l10n.signOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOutClear),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.signOutKeep),
          ),
        ],
      ),
    );
    if (clear == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _account.signOut(clearDevice: clear);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    }
  }

  Future<void> _deleteAccount() async {
    final l10n = context.l10n;
    // Las cuentas de correo confirman con su contraseña; las de Google, con
    // el selector de cuentas.
    final usesPassword = _account.user?.usesPassword ?? false;
    final typed = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => _DeleteAccountDialog(usesPassword: usesPassword),
    );
    if (typed == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _account.deleteAccount(password: usesPassword ? typed : null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
    } on AccountException catch (error) {
      if (error.reason == AccountError.cancelled) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(accountErrorText(l10n, error.reason))),
        );
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    }
  }
}

/// Confirma que se quiere borrar la cuenta. Se cierra con la contraseña (vacía
/// en las cuentas de Google) o con `null` si se cancela.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.usesPassword});

  final bool usesPassword;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final TextEditingController _password = TextEditingController();
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_form.currentState!.validate()) {
      Navigator.of(context).pop(_password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(l10n.deleteAccountTitle),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.deleteAccountMessage),
            if (widget.usesPassword) ...[
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: l10n.deleteAccountPassword,
                last: true,
                onSubmitted: _confirm,
                validator: (value) =>
                    value.isEmpty ? FieldError.required : null,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.live),
          onPressed: _confirm,
          child: Text(l10n.deleteAccount),
        ),
      ],
    );
  }
}

enum _PhotoChoice { gallery, google }

/// Foto grande con el botón de cámara para cambiarla.
class _PhotoButton extends StatelessWidget {
  const _PhotoButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.l10n.changePhoto,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Stack(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.playlistGradient.first.withValues(
                      alpha: 0.5,
                    ),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: const AccountAvatar(radius: 52),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: AppColors.playlistGradient),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso de que falta confirmar el correo. Al volver a la app desde el correo
/// se comprueba solo.
class _VerifyEmailPanel extends StatefulWidget {
  const _VerifyEmailPanel();

  @override
  State<_VerifyEmailPanel> createState() => _VerifyEmailPanelState();
}

class _VerifyEmailPanelState extends State<_VerifyEmailPanel> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => _check(quiet: true),
  );
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _show(ScaffoldMessengerState messenger, String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _check({bool quiet = false}) async {
    if (_working) return;
    final account = context.read<AccountProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _working = true);
    try {
      final confirmed = await account.checkVerification();
      if (confirmed) {
        _show(messenger, l10n.verifyEmailConfirmed);
      } else if (!quiet) {
        _show(messenger, l10n.verifyEmailPending);
      }
    } on Object {
      if (!quiet) _show(messenger, l10n.accountActionFailed);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _resend() async {
    final account = context.read<AccountProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    if (account.resendWait > Duration.zero) {
      _show(messenger, l10n.verifyEmailWait);
      return;
    }
    setState(() => _working = true);
    try {
      await account.resendVerification();
      _show(messenger, l10n.verifyEmailSent);
    } on AccountException catch (error) {
      _show(messenger, accountErrorText(l10n, error.reason));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GlassPanel(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.verifyEmailTitle,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.verifyEmailBody,
                style: TextStyle(color: glass.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _working ? null : _resend,
                    child: Text(l10n.verifyEmailResend),
                  ),
                  FilledButton(
                    onPressed: _working ? null : _check,
                    child: Text(l10n.verifyEmailDone),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Estado de la sincronización y lo que hay guardado en la cuenta.
class _SyncPanel extends StatelessWidget {
  const _SyncPanel();

  @override
  Widget build(BuildContext context) {
    final status = context.select<AccountProvider, SyncStatus>(
      (a) => a.syncStatus,
    );
    final playlists = context.select<MusicProvider, int>(
      (m) => m.playlists.length,
    );
    final favorites = context.select<RadioProvider, int>(
      (r) => r.favoriteStations.length,
    );
    final glass = context.glass;
    final l10n = context.l10n;
    final (icon, color, text) = switch (status) {
      SyncStatus.synced => (
        Icons.cloud_done_rounded,
        Colors.green,
        l10n.syncSynced,
      ),
      SyncStatus.syncing || SyncStatus.off => (
        Icons.cloud_sync_rounded,
        glass.textSecondary,
        l10n.syncSyncing,
      ),
      SyncStatus.unverified => (
        Icons.mark_email_unread_outlined,
        glass.textSecondary,
        l10n.verifyEmailTitle,
      ),
      SyncStatus.full => (
        Icons.cloud_off_rounded,
        glass.liveText,
        l10n.syncFull,
      ),
      SyncStatus.error => (
        Icons.cloud_off_rounded,
        glass.liveText,
        l10n.syncError,
      ),
    };
    return GlassPanel(
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, color: color),
            title: Text(text, style: TextStyle(color: glass.textPrimary)),
          ),
          ListTile(
            leading: Icon(
              Icons.queue_music_rounded,
              color: glass.textSecondary,
            ),
            title: Text(
              l10n.playlistCount(playlists),
              style: TextStyle(color: glass.textPrimary),
            ),
          ),
          ListTile(
            leading: Icon(Icons.favorite_rounded, color: glass.textSecondary),
            title: Text(
              l10n.favoriteCount(favorites),
              style: TextStyle(color: glass.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
