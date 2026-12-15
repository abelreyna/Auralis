import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/radio_provider.dart';
import '../../services/device_service.dart';
import '../../services/share_service.dart';
import '../shell/shell_controller.dart';
import '../widgets/account_widgets.dart';
import '../widgets/country_picker.dart';
import '../widgets/glass.dart';
import '../widgets/stations_footer.dart';
import '../widgets/share_origin.dart';
import 'manual_screen.dart';

/// Ajustes: cuenta, tema, idioma, país de las radios, compartir, política de
/// privacidad, términos de YouTube y Acerca de.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final language = context.watch<LanguageProvider>();
    final glass = context.glass;
    final l10n = context.l10n;

    final languageName = LanguageProvider.languages[language.languageCode]!;
    final countryCode = provider.homeCountryCode;
    final countryName =
        '${countryFlag(countryCode)} ${provider.countryName(countryCode)}';

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 16,
      ),
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              l10n.settings,
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const _AccountSection(),
        SectionHeader(l10n.appearance),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto_outlined),
                label: _OneLine(l10n.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode_outlined),
                label: _OneLine(l10n.themeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode_outlined),
                label: _OneLine(l10n.themeDark),
              ),
            ],
            selected: {provider.themeMode},
            // Sin el visto y con menos margen: así «Sistema» cabe en una
            // línea en un teléfono angosto.
            showSelectedIcon: false,
            style: const ButtonStyle(
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
            onSelectionChanged: (modes) => provider.setThemeMode(modes.first),
          ),
        ),
        SectionHeader(l10n.languageAndCountry),
        _SettingsGroup(
          children: [
            _SettingsTile(
              icon: Icons.translate_rounded,
              title: l10n.language,
              subtitle: language.choice == null
                  ? l10n.automaticWith(languageName)
                  : languageName,
              onTap: () => _chooseLanguage(context),
            ),
            _SettingsTile(
              icon: Icons.radio_outlined,
              title: l10n.yourCountry,
              subtitle: provider.countryChoice == null
                  ? l10n.automaticWith(countryName)
                  : countryName,
              onTap: () => showCountryPicker(context),
            ),
          ],
        ),
        const SectionHeader(AppConstants.appName),
        _SettingsGroup(
          children: [
            Builder(
              builder: (tileContext) => _SettingsTile(
                icon: Icons.share_outlined,
                title: l10n.shareApp,
                onTap: () => context.read<ShareService>().shareApp(
                  origin: shareOriginOf(tileContext),
                ),
              ),
            ),
            _SettingsTile(
              icon: Icons.menu_book_outlined,
              title: l10n.userManual,
              onTap: () =>
                  context.read<ShellController>().push(const ManualScreen()),
            ),
            _SettingsTile(
              icon: Icons.add_circle_outline_rounded,
              title: l10n.addStationTitle,
              onTap: () => showAddStation(context),
            ),
            _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              title: l10n.privacyPolicy,
              onTap: () => _open(context, AppConstants.privacyPolicyUrl),
            ),
            _SettingsTile(
              icon: Icons.info_outline,
              title: l10n.about,
              onTap: () => _showAbout(context),
            ),
          ],
        ),
        SectionHeader(l10n.youtubeMusic),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            l10n.youtubeTermsNote,
            style: TextStyle(color: glass.textSecondary, fontSize: 13),
          ),
        ),
        _SettingsGroup(
          children: [
            _SettingsTile(
              icon: Icons.smart_display_outlined,
              title: l10n.youtubeTerms,
              onTap: () => _open(context, AppConstants.youtubeTermsUrl),
            ),
            _SettingsTile(
              icon: Icons.policy_outlined,
              title: l10n.googlePrivacy,
              onTap: () => _open(context, AppConstants.googlePrivacyUrl),
            ),
          ],
        ),
      ],
    );
  }

  /// Hoja con «Automático» (el idioma del teléfono) y los idiomas de la app,
  /// cada uno con su nombre en ese idioma.
  Future<void> _chooseLanguage(BuildContext context) {
    final language = context.read<LanguageProvider>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final l10n = sheetContext.l10n;
        Widget tile(String? code, String title, {String? subtitle}) {
          final selected = language.choice == code;
          return ListTile(
            title: Text(title),
            subtitle: subtitle == null ? null : Text(subtitle),
            trailing: selected ? const Icon(Icons.check_rounded) : null,
            selected: selected,
            onTap: () {
              Navigator.of(sheetContext).pop();
              language.setLanguage(code);
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  l10n.language,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
              tile(
                null,
                l10n.automaticWith(
                  LanguageProvider.languages[language.systemLanguage]!,
                ),
                subtitle: l10n.languageAutomaticHint,
              ),
              for (final MapEntry(key: code, value: name)
                  in LanguageProvider.languages.entries)
                tile(code, name),
            ],
          ),
        );
      },
    );
  }

  /// Acerca de: logo, versión, aviso legal, créditos y correo de soporte.
  Future<void> _showAbout(BuildContext context) {
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final theme = Theme.of(dialogContext);
        final secondary = dialogContext.glass.textSecondary;
        const logo = AppLogo(size: 88);
        return AlertDialog(
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                logo,
                const SizedBox(height: 12),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  l10n.versionLabel(AppConstants.appVersion),
                  style: TextStyle(color: secondary),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.aboutLegalese,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
                const Divider(height: 28),
                Text(l10n.developedBy, style: TextStyle(color: secondary)),
                const SizedBox(height: 2),
                Text(
                  AppConstants.developerName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(l10n.developerTitle, style: TextStyle(color: secondary)),
                const SizedBox(height: 16),
                Text(l10n.supportContact, style: TextStyle(color: secondary)),
                TextButton.icon(
                  icon: const Icon(Icons.mail_outline_rounded),
                  label: const Text(AppConstants.supportEmail),
                  onPressed: () => _open(
                    dialogContext,
                    Uri(
                      scheme: 'mailto',
                      path: AppConstants.supportEmail,
                      query:
                          'subject=${Uri.encodeComponent(AppConstants.appName)}',
                    ).toString(),
                  ),
                ),
                Text(
                  l10n.supportHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => showLicensePage(
                context: dialogContext,
                applicationName: AppConstants.appName,
                applicationVersion: AppConstants.appVersion,
                applicationIcon: const Padding(
                  padding: EdgeInsets.all(8),
                  child: logo,
                ),
              ),
              child: Text(l10n.licenses),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.close),
            ),
          ],
        );
      },
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.couldNotOpen(url);
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// Cuenta de Google: el perfil si hay sesión, o la invitación a iniciarla.
class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    if (!account.isAvailable) return const SizedBox.shrink();
    final glass = context.glass;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.account),
        if (account.isSignedIn)
          _SettingsGroup(
            children: [
              ListTile(
                leading: const AccountAvatar(radius: 22),
                title: Text(
                  account.displayName,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  account.user!.email,
                  style: TextStyle(color: glass.textSecondary),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: glass.textSecondary,
                ),
                onTap: () => openAccount(context),
              ),
            ],
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SignInCard(),
          ),
      ],
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassPanel(child: Column(children: children)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final subtitle = this.subtitle;
    return ListTile(
      leading: Icon(icon, color: glass.textSecondary),
      title: Text(title, style: TextStyle(color: glass.textPrimary)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: TextStyle(color: glass.textSecondary)),
      trailing: Icon(Icons.chevron_right_rounded, color: glass.textSecondary),
      onTap: onTap,
    );
  }
}

/// Texto de un botón que nunca se parte en dos líneas ni se corta: si no
/// cabe (letra grande o teléfono angosto), se achica un poco.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}
