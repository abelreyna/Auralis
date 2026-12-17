import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import '../shell/shell_controller.dart';
import '../widgets/glass.dart';
import '../widgets/station_card.dart';

/// Mis favoritos: las radios marcadas con el corazón, en el orden en que se
/// agregaron. Se guardan en el teléfono y, con una cuenta, también en ella.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<RadioProvider>().favoriteStations;
    final l10n = context.l10n;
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
              l10n.myFavorites,
              style: TextStyle(
                color: context.glass.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (favorites.isEmpty)
          MessageView(
            icon: Icons.favorite_border_rounded,
            title: l10n.noFavoritesTitle,
            message: l10n.noFavoritesYet,
            actionLabel: l10n.exploreRadios,
            onAction: () =>
                context.read<ShellController>().selectTab(ShellTab.home),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              l10n.stationCount(favorites.length),
              style: TextStyle(color: context.glass.textSecondary),
            ),
          ),
          for (final station in favorites)
            StationCard(station: station, from: favorites),
        ],
      ],
    );
  }
}
