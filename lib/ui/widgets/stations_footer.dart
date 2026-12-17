import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import 'glass.dart';

/// Final de la lista de emisoras: cuántas se cargaron del catálogo del país,
/// el botón para traer más y cómo agregar una que falte.
class StationsFooter extends StatelessWidget {
  const StationsFooter({super.key, this.showAdd = true});

  /// `false` donde ya está [AddStationCard].
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final radio = context.watch<RadioProvider>();
    final l10n = context.l10n;
    final loaded = radio.catalogLoaded;
    // El total se guarda una semana: puede ser algo menor que lo descargado.
    final total = math.max(radio.catalogTotal ?? 0, loaded);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          // El total del catálogo es mayor que la lista mientras falten partes
          // y también al final, por las emisoras repetidas.
          if (loaded > 0 && total > radio.stations.length) ...[
            Text(
              l10n.catalogProgress(loaded, total),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.glass.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (radio.hasMoreStations)
            FilledButton.tonalIcon(
              onPressed: radio.isLoadingMore
                  ? null
                  : () => _loadMore(context, radio),
              icon: radio.isLoadingMore
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded),
              label: Text(l10n.loadMoreStations),
            ),
          if (showAdd)
            TextButton.icon(
              onPressed: () => showAddStation(context),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: Text(l10n.missingStation),
            ),
        ],
      ),
    );
  }

  Future<void> _loadMore(BuildContext context, RadioProvider radio) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.loadMoreFailed;
    if (!await radio.loadMoreStations()) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// «¿Falta una radio?» en Buscar: donde se nota que una emisora no está.
class AddStationCard extends StatelessWidget {
  const AddStationCard({super.key});

  @override
  Widget build(BuildContext context) => _SearchOption(
    icon: Icons.add_circle_outline_rounded,
    title: context.l10n.missingStation,
    subtitle: context.l10n.missingStationHint,
    onTap: () => showAddStation(context),
  );
}

/// Repite la búsqueda en las radios de todos los países. No se muestra si ya
/// se está buscando en todos.
class SearchWorldCard extends StatelessWidget {
  const SearchWorldCard({super.key});

  @override
  Widget build(BuildContext context) {
    final visible = context.select<RadioProvider, bool>(
      (p) => !p.isWorldwide && p.query.isNotEmpty,
    );
    if (!visible) return const SizedBox.shrink();
    return _SearchOption(
      icon: Icons.public_rounded,
      title: context.l10n.searchWorldwide,
      subtitle: context.l10n.searchWorldwideHint,
      onTap: context.read<RadioProvider>().searchWorldwide,
    );
  }
}

class _SearchOption extends StatelessWidget {
  const _SearchOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassPanel(
        radius: 18,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: AppColors.playlistGradient.last, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: glass.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: glass.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explica cómo agregar una radio nueva: en Radio Browser, el catálogo público
/// del que salen las emisoras, con su país y su categoría.
Future<void> showAddStation(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l10n.couldNotOpen(AppConstants.addStationUrl);
  final accepted = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) {
      final l10n = dialogContext.l10n;
      return AlertDialog(
        title: Text(l10n.addStationTitle),
        content: SingleChildScrollView(child: Text(l10n.addStationBody)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.openRadioBrowser),
          ),
        ],
      );
    },
  );
  if (accepted != true) return;
  final opened = await launchUrl(
    Uri.parse(AppConstants.addStationUrl),
    mode: LaunchMode.externalApplication,
  );
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
}
