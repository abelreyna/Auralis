import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:auralis/main.dart';
import 'package:auralis/providers/music_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/music_video_controller.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/share_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/ui/widgets/live_station_tile.dart';
import 'package:auralis/ui/widgets/mini_player.dart';
import 'package:auralis/ui/widgets/mix_card.dart';
import 'package:auralis/ui/widgets/song_tile.dart';
import 'package:auralis/ui/widgets/station_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeRadioPlayer player;
  late FakeMusicVideoController video;
  late FakeYoutube youtube;
  late RadioProvider provider;
  late MusicProvider music;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    player = FakeRadioPlayer();
    video = FakeMusicVideoController();
    youtube = FakeYoutube();
    provider = RadioProvider(
      api: RadioApiService(storage: storage, client: fakeHttpClient()),
      storage: storage,
      player: player,
    );
    music = createMusicProvider(storage: storage, youtube: youtube, video: video);
    linkPlayers(radio: provider, music: music);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    // Pantalla de teléfono muy alta para que toda la lista quede visible.
    tester.view.physicalSize = const Size(1080, 5000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.runAsync(provider.loadStations);
    await tester.runAsync(music.loadMixes);
    await tester.pumpWidget(AuralisApp(
      provider: provider,
      music: music,
      shareService: ShareService(),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Finder inMiniPlayer(Finder finder) =>
      find.descendant(of: find.byType(MiniPlayer), matching: finder);

  group('radios', () {
    testWidgets('Inicio muestra Radios en Vivo, recomendados y el catálogo',
        (tester) async {
      await pumpApp(tester);

      for (final label in ['Inicio', 'Buscar', 'Mi Mix', 'Ajustes']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Radios en Vivo'), findsOneWidget);
      // Las 3 emisoras del catálogo curado (las de Radio Browser no).
      expect(find.byType(LiveStationTile), findsNWidgets(3));
      expect(find.text('Recomendados'), findsOneWidget);
      expect(find.byType(MixCard), findsNWidgets(2));
      expect(find.text('Todas las emisoras'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Arequipa'), findsOneWidget);
      expect(find.byType(StationCard), findsNWidgets(4));
    });

    testWidgets('Buscar filtra las emisoras', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');

      await tester.enterText(find.byType(TextField), 'moda');
      await tester.pumpAndSettle();

      expect(find.byType(StationCard), findsOneWidget);
      expect(find.text('1 emisora'), findsOneWidget);
    });

    testWidgets('tocar una emisora la reproduce en el mini reproductor',
        (tester) async {
      await pumpApp(tester);

      await tester.tap(find.widgetWithText(StationCard, 'Radio Moda'));
      await tester.pumpAndSettle();

      expect(player.played.single.id, 'pe_moda_lima');
      expect(inMiniPlayer(find.text('Radio Moda')), findsOneWidget);
      expect(find.byTooltip('Detener'), findsOneWidget);

      await tester.tap(find.byTooltip('Detener'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Detener'), findsNothing);
    });

    testWidgets('el reproductor muestra la canción y programa el temporizador',
        (tester) async {
      await pumpApp(tester);

      await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
      await tester.pumpAndSettle();
      player.emitNowPlaying('Programa de la mañana');
      await tester.pumpAndSettle();

      // Abre el reproductor a pantalla completa desde el mini reproductor.
      await tester.tap(inMiniPlayer(find.textContaining('Programa de la mañana')));
      await tester.pumpAndSettle();
      expect(find.text('Escuchando ahora'), findsOneWidget);
      expect(find.text('Programa de la mañana'), findsOneWidget);
      expect(find.text('EN VIVO'), findsOneWidget);

      await tester.tap(find.text('Temporizador de apagado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30 minutos'));
      await tester.pumpAndSettle();
      expect(find.text('Se apagará en 30:00'), findsOneWidget);

      // Al detener, el reproductor se cierra y vuelve al inicio.
      await tester.tap(find.byTooltip('Detener'));
      await tester.pumpAndSettle();
      expect(find.text('Escuchando ahora'), findsNothing);
      expect(find.text('Radios en Vivo'), findsOneWidget);
    });

    testWidgets('las favoritas aparecen en Mi Mix', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Mi Mix');
      expect(find.byType(StationCard), findsNothing);

      await openTab(tester, 'Inicio');
      await tester.tap(find.descendant(
        of: find.widgetWithText(StationCard, 'Radio Yaraví'),
        matching: find.byTooltip('Agregar a favoritos'),
      ));
      await tester.pumpAndSettle();

      await openTab(tester, 'Mi Mix');
      expect(find.byType(StationCard), findsOneWidget);
      expect(find.widgetWithText(StationCard, 'Radio Yaraví'), findsOneWidget);
    });
  });

  group('música', () {
    testWidgets('buscar una canción, escucharla y guardarla en una playlist',
        (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');
      await tester.tap(find.text('Música'));
      await tester.pumpAndSettle();
      expect(find.text('Prueba con'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'grupo 5');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(youtube.count('search'), 1);
      expect(find.byType(SongTile), findsNWidgets(2));
      final motor = find.widgetWithText(SongTile, 'Grupo 5 - Motor y Motivo');
      expect(motor, findsOneWidget);
      expect(find.text('Grupo 5 · 4:05'), findsOneWidget);

      // Al tocarla suena en el reproductor de YouTube.
      // (Mientras carga gira un indicador: no se espera a que se detenga.)
      await tester.tap(motor);
      await tester.pump();
      expect(video.loaded, ['vid_motor']);
      video.emit(VideoState.playing);
      await tester.pumpAndSettle();
      expect(inMiniPlayer(find.text('Grupo 5 - Motor y Motivo')), findsOneWidget);
      expect(inMiniPlayer(find.byTooltip('Pausar')), findsOneWidget);

      // «+» → Nueva playlist.
      await tester.tap(find.descendant(
        of: motor,
        matching: find.byTooltip('Agregar a playlist'),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'Para bailar',
      );
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();
      expect(find.text('Agregada a «Para bailar»'), findsOneWidget);

      // La playlist aparece en Mi Mix con su canción.
      await openTab(tester, 'Mi Mix');
      expect(find.text('Para bailar'), findsOneWidget);
      expect(find.text('1 canción'), findsOneWidget);
      await tester.tap(find.text('Para bailar'));
      await tester.pumpAndSettle();
      expect(find.text('Reproducir'), findsOneWidget);
      expect(find.widgetWithText(SongTile, 'Grupo 5 - Motor y Motivo'),
          findsOneWidget);
    });

    testWidgets('la música detiene la radio y la radio cierra la música',
        (tester) async {
      await pumpApp(tester);

      await tester.tap(find.widgetWithText(StationCard, 'Radio Moda'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Detener'), findsOneWidget);

      // Un mix con playlist de YouTube suena sin búsqueda.
      await tester.tap(find.widgetWithText(MixCard, 'Cumbia peruana'));
      await tester.pump();
      expect(video.playlists, ['PLcumbia']);
      video.emit(VideoState.playing);
      await tester.pumpAndSettle();
      expect(player.stops, 1);
      expect(find.byTooltip('Detener'), findsNothing);
      expect(inMiniPlayer(find.byTooltip('Cerrar música')), findsOneWidget);

      await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
      await tester.pumpAndSettle();
      expect(video.stops, 1);
      expect(find.byTooltip('Cerrar música'), findsNothing);
      expect(inMiniPlayer(find.text('RPP Noticias')), findsOneWidget);
    });

    testWidgets('sin clave de YouTube la búsqueda avisa y Ajustes enlaza los '
        'términos', (tester) async {
      final storage = await StorageService.create();
      music = createMusicProvider(
        storage: storage,
        youtube: youtube,
        video: video,
        apiKey: '',
      );
      await pumpApp(tester);

      await openTab(tester, 'Buscar');
      await tester.tap(find.text('Música'));
      await tester.pumpAndSettle();
      expect(find.text('Búsqueda no disponible'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await openTab(tester, 'Ajustes');
      expect(find.text('Términos de servicio de YouTube'), findsOneWidget);
      expect(find.text('Política de privacidad de Google'), findsOneWidget);
    });
  });
}
