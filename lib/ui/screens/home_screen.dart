import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/app_tour.dart';
import '../widgets/account_widgets.dart';
import '../widgets/country_picker.dart';
import '../widgets/glass.dart';
import '../widgets/keep_listening_card.dart';
import '../widgets/live_station_tile.dart';
import '../widgets/station_card.dart';
import '../widgets/stations_footer.dart';
import '../widgets/surprise_radio_card.dart';

/// Inicio, para escuchar: «Radios en Vivo» y todas las emisoras del país.
/// Buscar, filtrar y lo reciente están en Buscar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      _TopBar(),
      Expanded(child: _RadiosHome()),
    ],
  );
}

/// Logo, nombre y la foto de la cuenta (o, si la app no tiene cuentas, el
/// botón de tema, que también está en Ajustes).
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Row(
          children: [
            const _Logo(),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                AppConstants.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.glass.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (context.select<AccountProvider, bool>((a) => a.isAvailable))
              AccountButton(key: TourTargets.account)
            else
              const ThemeToggleButton(),
          ],
        ),
      ),
    );
  }
}

/// El logo de Auralis. El nombre va escrito al lado.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          AppConstants.logoAssetPath,
          width: 36,
          height: 36,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// Cambia entre Modo Claro y Modo Oscuro (en Ajustes también está «Según el
/// sistema»).
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<RadioProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? context.l10n.lightMode : context.l10n.darkMode,
      onPressed: () =>
          provider.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: context.glass.textPrimary,
        size: 26,
      ),
    );
  }
}

class _RadiosHome extends StatelessWidget {
  const _RadiosHome();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final bottom = MediaQuery.paddingOf(context).bottom;
    final l10n = context.l10n;

    if (!provider.hasStations) {
      return Column(
        children: [
          // El país se puede cambiar aunque sus radios no carguen.
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: const CountryButton(),
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : MessageView(
                    icon: Icons.wifi_off_rounded,
                    title: l10n.stationsLoadError,
                    message: l10n.checkConnection,
                    actionLabel: l10n.retry,
                    onAction: provider.refreshStations,
                  ),
          ),
        ],
      );
    }

    // Inicio muestra siempre todo el catálogo: los filtros de Buscar no lo
    // cambian.
    final stations = provider.stations;
    return RefreshIndicator(
      onRefresh: provider.refreshStations,
      child: CustomScrollView(
        slivers: [
          // Arriba: el mini reproductor no tapa de qué país es la sorpresa.
          const SliverToBoxAdapter(child: KeepListeningCard()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SurpriseRadioCard(key: TourTargets.surprise),
            ),
          ),
          SliverToBoxAdapter(
            child: SectionHeader(
              l10n.liveRadios,
              trailing: CountryButton(key: TourTargets.country),
            ),
          ),
          SliverToBoxAdapter(
            child: LiveStationsGrid(
              key: TourTargets.liveRadios,
              stations: provider.liveStations,
            ),
          ),
          if (!provider.radioBrowserAvailable)
            const SliverToBoxAdapter(child: _OfflineNotice()),
          SliverToBoxAdapter(
            child: SectionHeader(
              l10n.allStations,
              trailing: Text(
                l10n.stationCount(stations.length),
                style: TextStyle(
                  color: context.glass.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: stations.length,
            itemBuilder: (context, index) =>
                StationCard(station: stations[index], from: stations),
          ),
          const SliverToBoxAdapter(child: StationsFooter()),
          SliverPadding(padding: EdgeInsets.only(bottom: bottom + 16)),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GlassPanel(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: glass.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.offlineNotice,
                style: TextStyle(color: glass.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
