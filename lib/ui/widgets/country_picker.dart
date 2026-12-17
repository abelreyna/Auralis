import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/text_utils.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/radio_country.dart';
import '../../providers/radio_provider.dart';
import '../../services/device_service.dart';
import 'glass.dart';

/// Bandera y nombre del país de las radios. Abre el selector de país.
class CountryButton extends StatelessWidget {
  const CountryButton({super.key, this.keepQuery = false});

  /// Repite la búsqueda escrita en el país que se elija.
  final bool keepQuery;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final code = context.select<RadioProvider, String>((p) => p.countryCode);
    final name = context.select<RadioProvider, String>(
      (p) => p.countryName(code),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        label: '${context.l10n.radioCountry}: $name',
        excludeSemantics: true,
        child: GlassPanel(
          radius: 18,
          onTap: () =>
              showCountryPicker(context, explore: true, keepQuery: keepQuery),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(countryFlag(code), style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: glass.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Selector del país de las radios: «Automático» (el país del teléfono) o
/// cualquier país con radios, con buscador. Con [explore] (el botón de Inicio)
/// el país es solo para esta vez; sin él (Ajustes) es el país del usuario, con
/// el que siempre abre la app.
Future<void> showCountryPicker(
  BuildContext context, {
  bool explore = false,
  bool keepQuery = false,
}) {
  final radio = context.read<RadioProvider>();
  radio.loadCountries();
  return showModalBottomSheet<void>(
    context: context,
    // Encima de la barra de pestañas.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ChangeNotifierProvider<RadioProvider>.value(
      value: radio,
      child: _CountryPickerSheet(explore: explore, keepQuery: keepQuery),
    ),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({required this.explore, required this.keepQuery});

  final bool explore;
  final bool keepQuery;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  String _filter = '';

  void _choose(String? code) {
    Navigator.of(context).pop();
    final radio = context.read<RadioProvider>();
    widget.explore
        ? radio.exploreCountry(code, keepQuery: widget.keepQuery)
        : radio.setCountry(code);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radio = context.watch<RadioProvider>();
    final detected = radio.detectedCountry;
    final explore = widget.explore;
    final home = radio.homeCountryCode;
    final choice = !explore
        ? radio.countryChoice
        : radio.countryCode == home
        ? null
        : radio.countryCode;

    // El país actual siempre aparece, aunque no se haya podido bajar la lista.
    final byCode = {
      for (final country in radio.countries) country.code: country,
    };
    for (final code in [radio.countryCode, home, ?detected]) {
      if (code == AppConstants.worldCode) continue;
      byCode.putIfAbsent(
        code,
        () => RadioCountry(code: code, name: code, stationCount: 0),
      );
    }
    final terms = normalizeText(_filter);
    const world = AppConstants.worldCode;
    final worldCount = radio.worldStationCount;
    final showWorld = explore && normalizeText(l10n.wholeWorld).contains(terms);
    final countries =
        byCode.values
            .where(
              (country) =>
                  terms.isEmpty ||
                  normalizeText(radio.countryName(country.code))
                      .contains(terms) ||
                  normalizeText(country.name).contains(terms) ||
                  country.code.toLowerCase() == terms,
            )
            .toList()
          ..sort((a, b) {
            // El país elegido va primero, debajo de «Automático».
            if (terms.isEmpty && a.code != b.code) {
              if (a.code == choice) return -1;
              if (b.code == choice) return 1;
            }
            return compareNormalized(
              radio.countryName(a.code),
              radio.countryName(b.code),
            );
          });

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 1,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              l10n.chooseCountry,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (!explore)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                l10n.homeCountryHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.glass.textSecondary),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l10n.searchCountry,
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
              onChanged: (value) => setState(() => _filter = value.trim()),
            ),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: EdgeInsets.only(
                top: 8,
                bottom: MediaQuery.paddingOf(context).bottom + 16,
              ),
              children: [
                if (terms.isEmpty)
                  ListTile(
                    leading: Text(
                      countryFlag(explore ? home : detected ?? home),
                      style: const TextStyle(fontSize: 26),
                    ),
                    title: Text(
                      explore
                          ? l10n.yourCountryWith(radio.countryName(home))
                          : detected == null
                          ? l10n.automatic
                          : l10n.automaticWith(radio.countryName(detected)),
                    ),
                    subtitle: Text(
                      explore
                          ? l10n.yourCountryHint
                          : l10n.countryAutomaticHint,
                    ),
                    trailing: choice == null
                        ? const Icon(Icons.check_rounded)
                        : null,
                    selected: choice == null,
                    onTap: () => _choose(null),
                  ),
                if (showWorld)
                  ListTile(
                    leading: Text(
                      countryFlag(world),
                      style: const TextStyle(fontSize: 26),
                    ),
                    title: Text(l10n.wholeWorld),
                    subtitle: Text(
                      worldCount == null
                          ? l10n.wholeWorldHint
                          : l10n.stationCount(worldCount),
                    ),
                    trailing: choice == world
                        ? const Icon(Icons.check_rounded)
                        : null,
                    selected: choice == world,
                    onTap: () => _choose(world),
                  ),
                if (terms.isEmpty) const Divider(height: 1),
                for (final country in countries)
                  ListTile(
                    leading: Text(
                      countryFlag(country.code),
                      style: const TextStyle(fontSize: 26),
                    ),
                    title: Text(radio.countryName(country.code)),
                    subtitle: country.stationCount > 0
                        ? Text(l10n.stationCount(country.stationCount))
                        : null,
                    trailing: choice == country.code
                        ? const Icon(Icons.check_rounded)
                        : null,
                    selected: choice == country.code,
                    onTap: () => _choose(country.code),
                  ),
                if (radio.isLoadingCountries)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (radio.countries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(l10n.noCountries, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: radio.loadCountries,
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
