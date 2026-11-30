import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../widgets/account_widgets.dart';
import '../widgets/glass.dart';

/// Perfil de la cuenta de Google: foto, nombre y apellido editables, correo,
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
            SectionHeader(l10n.profile),
            GlassPanel(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _NameField(
                      controller: _firstName,
                      label: l10n.firstName,
                      onChanged: _onNameChanged,
                    ),
                    const SizedBox(height: 12),
                    _NameField(
                      controller: _lastName,
                      label: l10n.lastName,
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
        _lastName.text.trim() != profile.lastName;
    if (edited != _edited) setState(() => _edited = edited);
  }

  Future<void> _saveName() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _account.updateName(
        firstName: _firstName.text,
        lastName: _lastName.text,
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
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.live),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _account.deleteAccount();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
    }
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

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLength: 40,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.badge_outlined),
        border: const OutlineInputBorder(),
        counterText: '',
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
