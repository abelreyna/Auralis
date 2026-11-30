import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import 'glass.dart';
import 'voice_search.dart';

/// Campo de búsqueda de vidrio con botón para borrar y micrófono. Lo dicho
/// por voz se escribe en el campo y se busca solo, como si se pulsara Enter.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onClear,
    required this.voicePrompt,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onClear;
  final String voicePrompt;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  void _onVoice(String text) {
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged?.call(text);
    onSubmitted?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassPanel(
      radius: 16,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: onSubmitted == null
            ? TextInputAction.done
            : TextInputAction.search,
        style: TextStyle(color: glass.textPrimary),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: glass.textSecondary),
          prefixIcon: Icon(Icons.search_rounded, color: glass.textSecondary),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.text.isNotEmpty)
                  IconButton(
                    tooltip: context.l10n.clearSearch,
                    icon: Icon(Icons.close_rounded, color: glass.textSecondary),
                    onPressed: () {
                      controller.clear();
                      onClear();
                    },
                  ),
                VoiceSearchButton(prompt: voicePrompt, onResult: _onVoice),
              ],
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
