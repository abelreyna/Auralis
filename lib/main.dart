import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/music_provider.dart';
import 'providers/radio_provider.dart';
import 'services/audio_handler.dart';
import 'services/deep_link_service.dart';
import 'services/music_catalog_service.dart';
import 'services/radio_api_service.dart';
import 'services/share_service.dart';
import 'services/storage_service.dart';
import 'services/youtube_api_service.dart';
import 'services/youtube_video_controller.dart';
import 'ui/shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.create();
  // Servicio de audio en segundo plano (notificación y pantalla de bloqueo).
  final audioHandler = await RadioAudioHandler.init();

  final radio = RadioProvider(
    api: RadioApiService(storage: storage),
    storage: storage,
    player: audioHandler,
  );
  final music = MusicProvider(
    youtube: YoutubeApiService(storage: storage),
    catalog: MusicCatalogService(storage: storage),
    storage: storage,
    video: YoutubeVideoController(),
  );
  linkPlayers(radio: radio, music: music);

  // Se escucha desde el arranque para no perder el enlace con el que se abrió
  // la app (por ejemplo, una emisora compartida por WhatsApp).
  DeepLinkService().listen(radio.handleDeepLink);
  unawaited(radio.loadStations());
  unawaited(music.loadMixes());

  runApp(AuralisApp(
    provider: radio,
    music: music,
    shareService: ShareService(),
  ));
}

/// La radio y la música nunca suenan a la vez: al empezar una se detiene la
/// otra.
void linkPlayers({required RadioProvider radio, required MusicProvider music}) {
  radio.onPlaybackStart = music.close;
  music.onPlaybackStart = () {
    if (radio.currentStation != null) unawaited(radio.stop());
  };
}

class AuralisApp extends StatelessWidget {
  const AuralisApp({
    super.key,
    required this.provider,
    required this.music,
    required this.shareService,
  });

  final RadioProvider provider;
  final MusicProvider music;
  final ShareService shareService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RadioProvider>.value(value: provider),
        ChangeNotifierProvider<MusicProvider>.value(value: music),
        Provider<ShareService>.value(value: shareService),
      ],
      child: Selector<RadioProvider, ThemeMode>(
        selector: (_, provider) => provider.themeMode,
        builder: (context, themeMode, _) => MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          locale: const Locale('es', 'PE'),
          supportedLocales: const [Locale('es', 'PE'), Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const AppShell(),
        ),
      ),
    );
  }
}
