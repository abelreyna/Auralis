import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';

/// Chips de región y género del catálogo de radios.
class StationFilters extends StatelessWidget {
  const StationFilters({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChipRow(
          icon: Icons.place_outlined,
          options: provider.regions,
          selected: provider.selectedRegion,
          onSelected: provider.setRegion,
          allLabel: context.l10n.allRegions,
        ),
        _ChipRow(
          icon: Icons.music_note_outlined,
          options: provider.genres,
          selected: provider.selectedGenre,
          onSelected: provider.setGenre,
          allLabel: context.l10n.allGenres,
          labelOf: (genre) => genreLabel(context.l10n, genre),
        ),
      ],
    );
  }
}

/// Fila desplazable de chips de un solo valor con opción "Todos".
class _ChipRow extends StatelessWidget {
  const _ChipRow({
    required this.icon,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.allLabel,
    this.labelOf,
  });

  final IconData icon;
  final List<String> options;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final String allLabel;

  /// Texto visible de cada opción (los géneros se traducen).
  final String Function(String option)? labelOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(icon, size: 20, color: context.glass.textSecondary),
          ),
          _chip(allLabel, selected == null, () => onSelected(selected)),
          for (final option in options)
            _chip(
              labelOf?.call(option) ?? option,
              option == selected,
              () => onSelected(option),
            ),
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
