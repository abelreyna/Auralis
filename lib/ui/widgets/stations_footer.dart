import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import 'glass.dart';

/// Final de la lista de emisoras: cuántas se cargaron del catálogo del país,
/// y el botón para traer más.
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
