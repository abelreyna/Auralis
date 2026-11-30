import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../../services/device_service.dart';

/// Micrófono de los buscadores. Abre el reconocimiento de voz de Android y
/// entrega el texto dicho a [onResult], que lo escribe y busca solo.
class VoiceSearchButton extends StatelessWidget {
  const VoiceSearchButton({
    super.key,
    required this.prompt,
    required this.onResult,
  });

  /// Lo que muestra la ventana de voz («Di una canción o artista»).
  final String prompt;
  final ValueChanged<String> onResult;

  @override
  Widget build(BuildContext context) {
    if (!context.read<DeviceService>().supportsVoiceSearch) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: context.l10n.voiceSearch,
      icon: Icon(Icons.mic_none_rounded, color: context.glass.textSecondary),
      onPressed: () => listenForSearch(
        context,
        prompt: prompt,
        onResult: onResult,
      ),
    );
  }
}

/// Escucha una búsqueda por voz. Mientras se habla se pausa lo que suena (para
/// que el micrófono no lo oiga) y luego se reanuda.
Future<void> listenForSearch(
  BuildContext context, {
  required String prompt,
  required ValueChanged<String> onResult,
}) async {
  final device = context.read<DeviceService>();
  final music = context.read<MusicProvider>();
  final radio = context.read<RadioProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final language = voiceLanguageTag(
    Localizations.localeOf(context).languageCode,
    View.of(context).platformDispatcher.locale,
  );
  FocusScope.of(context).unfocus();

  final musicWasPlaying = music.isPlaying;
  final radioWasPlaying = radio.isPlaying;
  if (musicWasPlaying) music.togglePlayPause();
  if (radioWasPlaying) await radio.togglePlayPause();

  String? text;
  try {
    text = await device.listen(language: language, prompt: prompt);
  } on VoiceSearchUnavailable {
    messenger.showSnackBar(SnackBar(content: Text(l10n.voiceUnavailable)));
  }

  if (musicWasPlaying && !music.isPlaying) music.togglePlayPause();
  if (radioWasPlaying && !radio.isPlaying) await radio.togglePlayPause();
  if (text != null) onResult(text);
}

/// Idioma del dictado: el de la app con la región del teléfono si coinciden
/// («es-PE», que entiende mejor el acento) o solo el idioma («en»).
String voiceLanguageTag(String appLanguage, Locale deviceLocale) {
  final country = deviceLocale.countryCode;
  if (deviceLocale.languageCode == appLanguage &&
      country != null &&
      country.isNotEmpty) {
    return '$appLanguage-$country';
  }
  return appLanguage;
}
