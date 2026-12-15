import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';

/// Final de la lista de emisoras: cuántas se cargaron del catálogo del país,
/// el botón para traer más y cómo agregar una que falte.
class StationsFooter extends StatelessWidget {
  const StationsFooter({super.key});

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
