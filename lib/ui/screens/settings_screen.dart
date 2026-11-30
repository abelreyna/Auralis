import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/language_provider.dart';
import '../../providers/radio_provider.dart';
import '../../services/device_service.dart';
import '../../services/share_service.dart';
import '../widgets/country_picker.dart';
import '../widgets/glass.dart';
import '../widgets/share_origin.dart';

/// Ajustes: tema, idioma, país de las radios, compartir, política de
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
    final countryCode = provider.countryCode;
    final countryName =
        '${countryFlag(countryCode)} ${provider.countryName(countryCode)}';

    return ListView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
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
        SectionHeader(l10n.appearance),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto_outlined),
                label: Text(l10n.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode_outlined),
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode_outlined),
                label: Text(l10n.themeDark),
              ),
            ],
            selected: {provider.themeMode},
            // Sin el visto: así «Sistema» cabe en una línea.
            showSelectedIcon: false,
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
              title: l10n.radioCountry,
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
                onTap: () => context
                    .read<ShareService>()
                    .shareApp(origin: shareOriginOf(tileContext)),
              ),
            ),
            _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              title: l10n.privacyPolicy,
              onTap: () => _open(context, AppConstants.privacyPolicyUrl),
            ),
            _SettingsTile(
              icon: Icons.info_outline,
              title: l10n.about,
              onTap: () => showAboutDialog(
                context: context,
                applicationName: AppConstants.appName,
                applicationVersion: AppConstants.appVersion,
                applicationIcon: const Icon(Icons.radio_rounded, size: 40),
                applicationLegalese: l10n.aboutLegalese,
              ),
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

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassPanel(
        child: Column(children: children),
      ),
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
