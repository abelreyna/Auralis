import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';

/// Chips de las regiones del país (Lima, Arequipa…) en Buscar. Al tocar la
/// región elegida otra vez, o «Todas las regiones», se quita el filtro. Los
/// géneros se eligen con sus tarjetas.
class RegionFilter extends StatelessWidget {
  const RegionFilter({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final regions = provider.regions;
    if (regions.isEmpty) return const SizedBox.shrink();
    final selected = provider.selectedRegion;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              Icons.place_outlined,
              size: 20,
              color: context.glass.textSecondary,
            ),
          ),
          _chip(
            context.l10n.allRegions,
            selected == null,
            () => provider.setRegion(selected),
          ),
          for (final region in regions)
            _chip(region, region == selected, () => provider.setRegion(region)),
        ],
      ),
    );
  }

  Widget _chip(String label, bool isSelected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
