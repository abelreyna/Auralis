import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/radio_provider.dart';
import '../../services/share_service.dart';
import '../widgets/glass.dart';
import '../widgets/share_origin.dart';

/// Ajustes: tema, compartir, política de privacidad, términos de YouTube y
/// Acerca de.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final glass = context.glass;

    return ListView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              'Ajustes',
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SectionHeader('Apariencia'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_outlined),
                label: Text('Sistema'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined),
                label: Text('Claro'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined),
                label: Text('Oscuro'),
              ),
            ],
            selected: {provider.themeMode},
            onSelectionChanged: (modes) => provider.setThemeMode(modes.first),
          ),
        ),
        const SectionHeader(AppConstants.appName),
        _SettingsGroup(
          children: [
            Builder(
              builder: (tileContext) => _SettingsTile(
                icon: Icons.share_outlined,
                title: 'Compartir la app',
                onTap: () => context
                    .read<ShareService>()
                    .shareApp(origin: shareOriginOf(tileContext)),
              ),
            ),
            _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Política de privacidad',
              onTap: () => _open(context, AppConstants.privacyPolicyUrl),
            ),
            _SettingsTile(
              icon: Icons.info_outline,
              title: 'Acerca de',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: AppConstants.appName,
                applicationVersion: AppConstants.appVersion,
                applicationIcon: const Icon(Icons.radio_rounded, size: 40),
                applicationLegalese:
                    'Directorio independiente de radios del Perú. Los nombres, '
                    'logos y transmisiones pertenecen a cada emisora. La música '
                    'se reproduce con el reproductor oficial de YouTube.',
              ),
            ),
          ],
        ),
        const SectionHeader('Música de YouTube'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            'Al buscar y escuchar música aceptas los Términos de servicio de '
            'YouTube. Google trata esos datos según su política de privacidad.',
            style: TextStyle(color: glass.textSecondary, fontSize: 13),
          ),
        ),
        _SettingsGroup(
          children: [
            _SettingsTile(
              icon: Icons.smart_display_outlined,
              title: 'Términos de servicio de YouTube',
              onTap: () => _open(context, AppConstants.youtubeTermsUrl),
            ),
            _SettingsTile(
              icon: Icons.policy_outlined,
              title: 'Política de privacidad de Google',
              onTap: () => _open(context, AppConstants.googlePrivacyUrl),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo abrir $url')));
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
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return ListTile(
      leading: Icon(icon, color: glass.textSecondary),
      title: Text(title, style: TextStyle(color: glass.textPrimary)),
      trailing: Icon(Icons.chevron_right_rounded, color: glass.textSecondary),
      onTap: onTap,
    );
  }
}
