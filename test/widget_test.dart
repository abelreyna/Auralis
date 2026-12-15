import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/main.dart';
import 'package:auralis/providers/account_provider.dart';
import 'package:auralis/providers/language_provider.dart';
import 'package:auralis/providers/music_provider.dart';
import 'package:auralis/providers/onboarding_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/music_video_controller.dart';
import 'package:auralis/services/account_service.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/share_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/ui/screens/email_account_screen.dart';
import 'package:auralis/ui/screens/manual_screen.dart';
import 'package:auralis/ui/screens/mix_screen.dart';
import 'package:auralis/ui/screens/welcome_screen.dart';
import 'package:auralis/ui/widgets/account_widgets.dart';
import 'package:auralis/ui/widgets/genre_card.dart';
import 'package:auralis/ui/widgets/glass.dart';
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
  late LanguageProvider language;
  late FakeDeviceService device;
  late StorageService storage;
  late AccountProvider account;

  /// Idioma del teléfono en las pruebas: español del Perú, salvo que la
  /// prueba lo cambie antes de abrir la app.
  var systemLocales = const [Locale('es', 'PE')];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    player = FakeRadioPlayer();
    video = FakeMusicVideoController();
    youtube = FakeYoutube();
    device = FakeDeviceService();
    systemLocales = const [Locale('es', 'PE')];
    provider = RadioProvider(
      api: RadioApiService(storage: storage, client: fakeHttpClient()),
      storage: storage,
      player: player,
      device: device,
    );
    music = createMusicProvider(
      storage: storage,
      youtube: youtube,
      video: video,
    );
    linkPlayers(radio: provider, music: music);
  });

  /// Abre la app. Con [accountService] hay cuenta de Google; sin él, la app
  /// es como si se hubiera compilado sin Firebase.
  Future<void> pumpApp(
    WidgetTester tester, {
    AccountService? accountService,
    bool firstLaunch = false,
    bool realPhone = false,
  }) async {
    if (!firstLaunch) {
      await storage.saveWelcomeSeen();
      await storage.saveTourSeen();
    }
    if (realPhone) {
      // Un teléfono común (1080 × 2388), con la barra de estado y la de
      // navegación de Android.
      tester.view.physicalSize = const Size(1080, 2388);
      tester.view.devicePixelRatio = 2.75;
      tester.view.padding = const FakeViewPadding(top: 96, bottom: 132);
      tester.view.viewPadding = const FakeViewPadding(top: 96, bottom: 132);
    } else {
      // Pantalla de teléfono muy alta para que toda la lista quede visible.
      tester.view.physicalSize = const Size(1080, 5000);
      tester.view.devicePixelRatio = 2.5;
    }
    addTearDown(tester.view.reset);

    language = LanguageProvider(
      storage: storage,
      systemLocales: () => systemLocales,
    );
    addTearDown(language.dispose);
    await tester.runAsync(provider.loadStations);
    await tester.runAsync(music.loadMixes);
    await tester.runAsync(
      () => provider.loadCountryNames(language.languageCode),
    );
    account = AccountProvider(
      service: accountService,
      radio: provider,
      music: music,
      uploadDelay: Duration.zero,
    )..start();
    addTearDown(account.dispose);
    await tester.pumpWidget(
      AuralisApp(
        provider: provider,
        music: music,
        language: language,
        account: account,
        onboarding: OnboardingProvider(storage: storage),
        shareService: ShareService(),
        device: device,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Cambia el selector «Radios | Música» de la pestaña abierta.
  Future<void> showMode(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Finder inMiniPlayer(Finder finder) =>
      find.descendant(of: find.byType(MiniPlayer), matching: finder);

  /// Simula la parte nativa de la ventana del reproductor (`MainActivity.kt`):
  /// guarda lo que la app le pide y le envía avisos y botones de Android.
  ({
    List<Map<Object?, Object?>> pip,
    List<Map<Object?, Object?>> screensaver,
    Future<void> Function(String method, Object? arguments) fromAndroid,
  })
  mockPlayerWindow(WidgetTester tester) {
    const channel = MethodChannel(AppConstants.playerWindowChannelName);
    final messenger = tester.binding.defaultBinaryMessenger;
    final pip = <Map<Object?, Object?>>[];
    final screensaver = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      final arguments = call.arguments as Map<Object?, Object?>;
      switch (call.method) {
        case 'updatePip':
          pip.add(arguments);
        case 'screensaver':
          screensaver.add(arguments);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<void> fromAndroid(String method, Object? arguments) async {
      await messenger.handlePlatformMessage(
        AppConstants.playerWindowChannelName,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, arguments),
        ),
        (_) {},
      );
      await tester.pump();
    }

    return (pip: pip, screensaver: screensaver, fromAndroid: fromAndroid);
  }

  /// Toca ▶ en la tarjeta del mix y espera a que se lean sus playlists.
  Future<void> startCumbiaMix(WidgetTester tester) async {
    // Los mixes están en Música.
    if (find.byTooltip('Reproducir Cumbia peruana').evaluate().isEmpty) {
      await showMode(tester, 'Música');
    }
    await tester.tap(find.byTooltip('Reproducir Cumbia peruana'));
    for (var i = 0; i < 20 && video.loaded.isEmpty; i++) {
      await tester.pump();
    }
    expect(video.loaded, hasLength(1));
  }

  Future<void> playCumbiaMix(WidgetTester tester) async {
    await startCumbiaMix(tester);
    video.emit(VideoState.playing);
    await tester.pumpAndSettle();
  }

  const unlockHint = 'Mantén presionado el candado para desbloquear';

  group('radios', () {
    testWidgets('Inicio muestra Radios en Vivo y el catálogo; Buscar, los '
        'géneros y las regiones sin repetir el catálogo', (tester) async {
      await pumpApp(tester);

      for (final label in ['Inicio', 'Buscar', 'Favoritos', 'Ajustes']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Radios en Vivo'), findsOneWidget);
      // Las 3 emisoras del catálogo curado y luego las de Radio Browser.
      expect(find.byType(LiveStationTile), findsNWidgets(4));
      // El país de las radios, con su bandera.
      expect(find.text('Perú'), findsOneWidget);
      expect(find.text('🇵🇪'), findsOneWidget);
      expect(find.text('Todas las emisoras'), findsOneWidget);
      expect(find.text('4 emisoras'), findsOneWidget);
      expect(find.byType(StationCard), findsNWidgets(4));
      // Inicio no repite Buscar: ni lupa, ni géneros, ni filtros. Los mixes
      // son de la sección Música.
      expect(
        find.widgetWithIcon(IconButton, Icons.search_rounded),
        findsNothing,
      );
      expect(find.byType(GenreCard), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byType(MixCard), findsNothing);

      // Buscar tiene los géneros y las regiones, pero no el catálogo.
      await openTab(tester, 'Buscar');
      expect(find.text('Géneros'), findsOneWidget);
      expect(find.byType(GenreCard), findsWidgets);
      expect(find.widgetWithText(ChoiceChip, 'Arequipa'), findsOneWidget);
      expect(find.text('Todas las emisoras'), findsNothing);
      expect(find.byType(StationCard), findsNothing);
      expect(
        find.textContaining('Las radios que escuches aparecerán aquí'),
        findsOneWidget,
      );

      // En Música están los mixes, y la tercera pestaña es Mi Mix.
      await openTab(tester, 'Inicio');
      await showMode(tester, 'Música');
      expect(find.text('Recomendados'), findsOneWidget);
      expect(find.byType(MixCard), findsNWidgets(2));
      expect(find.text('Mi Mix'), findsOneWidget);
      expect(find.text('Favoritos'), findsNothing);
    });

    testWidgets('Buscar filtra las emisoras', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');

      await tester.enterText(find.byType(TextField), 'moda');
      await tester.pumpAndSettle();

      expect(find.byType(StationCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SectionHeader),
          matching: find.text('1 emisora'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('en Buscar, los géneros de radio filtran las emisoras', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');
      expect(find.byType(MixCard), findsNothing);

      final first = find.byType(GenreCard).first;
      final genre = tester.widget<GenreCard>(first).genre;
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(provider.selectedGenre, genre);
      expect(
        find.byType(StationCard),
        findsNWidgets(provider.genreCounts[genre]!),
      );

      // Otra vez lo quita.
      await tester.tap(find.byType(GenreCard).first);
      await tester.pumpAndSettle();
      expect(provider.selectedGenre, isNull);
    });

    testWidgets('Buscar muestra las radios escuchadas hace poco', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(StationCard, 'Radio Moda'));
      await tester.pumpAndSettle();

      await openTab(tester, 'Buscar');
      expect(find.text('Escuchado recientemente'), findsOneWidget);
      List<String> names() => [
        for (final card in tester.widgetList<StationCard>(
          find.byType(StationCard),
        ))
          card.station.nombre,
      ];
      expect(names(), ['Radio Moda', 'RPP Noticias']);

      // Al escribir, lo reciente deja lugar a los resultados.
      await tester.enterText(find.byType(TextField), 'rpp');
      await tester.pumpAndSettle();
      expect(find.text('Escuchado recientemente'), findsNothing);
      expect(names(), ['RPP Noticias']);
      await tester.tap(find.text('Limpiar'));
      await tester.pumpAndSettle();
      expect(provider.query, isEmpty);
      expect(names(), ['Radio Moda', 'RPP Noticias']);

      // «Limpiar» borra lo reciente.
      await tester.tap(find.text('Limpiar'));
      await tester.pumpAndSettle();
      expect(find.byType(StationCard), findsNothing);
      expect(storage.getRecentStations(), isEmpty);
    });

    testWidgets('tocar una emisora la reproduce en el mini reproductor', (
      tester,
    ) async {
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

    testWidgets(
      'el reproductor muestra la canción y programa el temporizador',
      (tester) async {
        await pumpApp(tester);

        await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
        await tester.pumpAndSettle();
        player.emitNowPlaying('Programa de la mañana');
        await tester.pumpAndSettle();

        // Abre el reproductor a pantalla completa desde el mini reproductor.
        await tester.tap(
          inMiniPlayer(find.textContaining('Programa de la mañana')),
        );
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
      },
    );

    testWidgets('las favoritas aparecen en Mis favoritos', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Favoritos');
      expect(find.text('Mis favoritos'), findsOneWidget);
      expect(find.byType(StationCard), findsNothing);

      await openTab(tester, 'Inicio');
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(StationCard, 'Radio Yaraví'),
          matching: find.byTooltip('Agregar a favoritos'),
        ),
      );
      await tester.pumpAndSettle();

      // Un aviso lleva directo a Mis favoritos.
      expect(find.text('Radio Yaraví está en Mis favoritos'), findsOneWidget);
      await tester.tap(find.text('Ver'));
      await tester.pumpAndSettle();
      expect(find.text('Mis favoritos'), findsOneWidget);
      expect(find.byType(StationCard), findsOneWidget);
      expect(find.widgetWithText(StationCard, 'Radio Yaraví'), findsOneWidget);

      // En Música, la misma pestaña es Mi Mix, sin las radios.
      await showMode(tester, 'Música');
      expect(find.text('Mi Mix'), findsWidgets);
      expect(find.byType(StationCard), findsNothing);
    });
  });

  group('música', () {
    testWidgets('buscar una canción, escucharla y guardarla en una playlist', (
      tester,
    ) async {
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
      expect(
        inMiniPlayer(find.text('Grupo 5 - Motor y Motivo')),
        findsOneWidget,
      );
      expect(inMiniPlayer(find.byTooltip('Pausar')), findsOneWidget);

      // «+» → Nueva playlist.
      await tester.tap(
        find.descendant(
          of: motor,
          matching: find.byTooltip('Agregar a playlist'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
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
      expect(
        find.widgetWithText(SongTile, 'Grupo 5 - Motor y Motivo'),
        findsOneWidget,
      );
    });

    testWidgets('la música detiene la radio y la radio cierra la música', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.widgetWithText(StationCard, 'Radio Moda'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Detener'), findsOneWidget);

      // El botón ▶ del mix lo reproduce sin abrir su lista.
      await startCumbiaMix(tester);
      expect(youtube.count('search'), 0);
      expect(find.byType(MixScreen), findsNothing);
      video.emit(VideoState.playing);
      await tester.pumpAndSettle();
      expect(player.stops, 1);
      expect(find.byTooltip('Detener'), findsNothing);
      expect(inMiniPlayer(find.byTooltip('Cerrar música')), findsOneWidget);

      await showMode(tester, 'Radios');
      await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
      await tester.pumpAndSettle();
      expect(video.stops, 1);
      expect(find.byTooltip('Cerrar música'), findsNothing);
      expect(inMiniPlayer(find.text('RPP Noticias')), findsOneWidget);
    });

    testWidgets('un mix abre la lista de sus canciones y suena desde la '
        'elegida', (tester) async {
      await pumpApp(tester);
      await showMode(tester, 'Música');
      await tester.tap(find.widgetWithText(MixCard, 'Cumbia peruana'));
      await tester.pumpAndSettle();

      expect(find.byType(MixScreen), findsOneWidget);
      expect(find.text('2 canciones · orden nuevo cada vez'), findsOneWidget);
      final tiles = find.descendant(
        of: find.byType(MixScreen),
        matching: find.byType(SongTile),
      );
      expect(tiles, findsNWidgets(2));
      expect(video.loaded, isEmpty);

      // Suena la canción elegida y la cola sigue el orden de la lista.
      final first = tester.widget<SongTile>(tiles.at(0)).song;
      final second = tester.widget<SongTile>(tiles.at(1)).song;
      await tester.tap(tiles.at(1));
      await tester.pump();
      expect(video.loaded, [second.videoId]);
      expect(music.queueTitle, 'Cumbia peruana');
      expect(music.queue, [first, second]);
      expect(music.queuePosition, 1);
      expect(music.playingMix?.id, 'mix_cumbia');

      // «Reproducir» empieza por la primera de la lista.
      await tester.tap(find.text('Reproducir'));
      await tester.pump();
      expect(video.loaded.last, first.videoId);
      video.emit(VideoState.playing);
      await tester.pumpAndSettle();
    });

    testWidgets('al salir, la música sigue en la ventana flotante con sus '
        'botones', (tester) async {
      final window = mockPlayerWindow(tester);
      final updates = window.pip;
      final fromAndroid = window.fromAndroid;

      await pumpApp(tester);
      // Sin música, Android no abre la ventanita al salir.
      expect(updates.last['enabled'], isFalse);

      await playCumbiaMix(tester);
      expect(updates.last, {
        'enabled': true,
        'playing': true,
        'hasPrevious': false,
        'hasNext': true,
      });

      // Android abre una ventanita de 156 × 156 puntos: solo se ve el video,
      // de borde a borde, y la música no se pausa.
      await fromAndroid('pipChanged', true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.view.physicalSize = const Size(390, 390);
      await tester.pumpAndSettle();
      expect(video.pauses, 0);
      expect(find.text('Inicio'), findsNothing);
      expect(find.byType(MiniPlayer), findsNothing);
      expect(find.byTooltip('Abrir reproductor'), findsNothing);
      // El reproductor mide 200 × 200, el mínimo de YouTube, y se reduce
      // para entrar.
      final view = find.byKey(FakeMusicVideoController.videoViewKey);
      expect(tester.getSize(view), const Size(200, 200));
      expect(
        tester.getRect(view),
        rectMoreOrLessEquals(const Rect.fromLTWH(0, 0, 156, 156)),
      );

      // Botones de la ventanita.
      await fromAndroid('action', 'toggle');
      expect(video.pauses, 1);
      expect(updates.last['playing'], isFalse);
      expect(updates.last['enabled'], isFalse);
      await fromAndroid('action', 'next');
      expect(video.loaded, hasLength(2));
      video.emit(VideoState.playing);

      // Al volver a la app todo sigue como antes.
      tester.view.physicalSize = const Size(1080, 5000);
      await fromAndroid('pipChanged', false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(find.byTooltip('Abrir reproductor'), findsOneWidget);
      expect(tester.getSize(view), const Size(200, 200));
    });

    testWidgets('la pantalla bloqueada deja el video a la vista e ignora los '
        'toques', (tester) async {
      final window = mockPlayerWindow(tester);
      await pumpApp(tester);
      await playCumbiaMix(tester);
      expect(window.screensaver.last, {'keepOn': false});

      await tester.tap(find.byTooltip('Abrir reproductor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bloquear pantalla'));
      await tester.pumpAndSettle();

      // La pantalla no se apaga sola, el brillo sigue siendo el del celular y
      // el video queda grande en el centro.
      expect(find.text(unlockHint), findsOneWidget);
      expect(window.screensaver.last, {'keepOn': true});
      expect(find.text('Inicio'), findsNothing);
      expect(find.byTooltip('Cerrar música'), findsNothing);
      final view = find.byKey(FakeMusicVideoController.videoViewKey);
      expect(tester.getSize(view).width, greaterThanOrEqualTo(200));

      // Los toques sobre el video no le llegan, y Atrás no desbloquea.
      final hit = tester.hitTestOnBinding(tester.getCenter(view));
      expect(
        hit.path.any((entry) => entry.target == tester.renderObject(view)),
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(unlockHint), findsOneWidget);
      expect(video.pauses, 0);

      // En pausa la pantalla puede apagarse sola otra vez.
      music.togglePlayPause();
      await tester.pump();
      expect(window.screensaver.last, {'keepOn': false});
      music.togglePlayPause();
      video.emit(VideoState.playing);
      await tester.pump();
      expect(window.screensaver.last, {'keepOn': true});

      // Manteniendo presionado el candado vuelve al reproductor.
      await tester.longPress(find.byIcon(Icons.lock_rounded));
      await tester.pumpAndSettle();
      expect(find.text(unlockHint), findsNothing);
      expect(window.screensaver.last, {'keepOn': false});
      expect(find.byTooltip('Cerrar música'), findsOneWidget);
    });

    testWidgets('el candado de la ventanita bloquea la pantalla al volver', (
      tester,
    ) async {
      final window = mockPlayerWindow(tester);
      await pumpApp(tester);
      await playCumbiaMix(tester);

      // Android vuelve a abrir la app desde la ventanita con el candado.
      await window.fromAndroid('pipChanged', true);
      await window.fromAndroid('action', 'lock');
      await window.fromAndroid('pipChanged', false);
      await tester.pumpAndSettle();
      expect(find.text(unlockHint), findsOneWidget);
      expect(window.screensaver.last, {'keepOn': true});

      // Si el usuario sale otra vez a la ventanita, se desbloquea.
      await window.fromAndroid('pipChanged', true);
      await tester.pumpAndSettle();
      expect(music.locked, isFalse);
      expect(window.screensaver.last, {'keepOn': false});
      await window.fromAndroid('pipChanged', false);
      await tester.pumpAndSettle();
      expect(find.text(unlockHint), findsNothing);
    });

    testWidgets('el botón Repetir del mini reproductor repite la canción', (
      tester,
    ) async {
      await pumpApp(tester);
      await playCumbiaMix(tester);

      await tester.tap(inMiniPlayer(find.byTooltip('Repetir esta canción')));
      await tester.pump();
      expect(music.repeat, MusicRepeat.one);
      expect(
        inMiniPlayer(find.byIcon(Icons.repeat_one_rounded)),
        findsOneWidget,
      );
      // Ningún aviso tapa el video.
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(inMiniPlayer(find.byTooltip('Quitar repetir')));
      await tester.pump();
      expect(music.repeat, MusicRepeat.off);
      expect(
        inMiniPlayer(find.byTooltip('Repetir esta canción')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('con la pantalla apagada la música se pausa', (tester) async {
      await pumpApp(tester);
      await playCumbiaMix(tester);
      music.lockScreen();
      await tester.pumpAndSettle();

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(video.pauses, 1);
      expect(music.locked, isFalse);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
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

  group('idioma, país y voz', () {
    testWidgets('en un teléfono en inglés la app está en inglés y se puede '
        'cambiar en Ajustes', (tester) async {
      systemLocales = const [Locale('en', 'US')];
      await pumpApp(tester);

      for (final label in ['Home', 'Search', 'Favorites', 'Settings']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Live Radio'), findsOneWidget);
      expect(find.text('All stations'), findsOneWidget);
      await showMode(tester, 'Music');
      expect(find.text('My Mix'), findsOneWidget);
      expect(find.widgetWithText(MixCard, 'Cumbia peruana'), findsOneWidget);

      await openTab(tester, 'Settings');
      expect(find.text('Automatic · English'), findsOneWidget);
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Español'));
      await tester.pumpAndSettle();

      expect(find.text('Ajustes'), findsWidgets);
      expect(find.text('Inicio'), findsOneWidget);
      expect(language.choice, 'es');
      expect(storage.getLanguage(), 'es');
    });

    testWidgets('elegir otro país muestra sus radios', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Perú'));
      await tester.pumpAndSettle();
      expect(find.text('Elige un país'), findsOneWidget);
      expect(find.text('Tu país · Perú'), findsOneWidget);
      // Se puede buscar el país.
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        'estados',
      );
      await tester.pumpAndSettle();
      expect(find.text('México'), findsNothing);
      await tester.tap(find.text('Estados Unidos'));
      await tester.pumpAndSettle();

      expect(provider.countryCode, 'US');
      // Solo es para explorar: no cambia el país del usuario.
      expect(storage.getRadioCountry(), isNull);
      expect(provider.homeCountryCode, 'PE');
      expect(find.text('🇺🇸'), findsOneWidget);
      expect(find.widgetWithText(StationCard, 'KEXP 90.3 FM'), findsOneWidget);
      expect(find.widgetWithText(StationCard, 'RPP Noticias'), findsNothing);

      // «Tu país» vuelve al propio.
      await tester.tap(find.text('Estados Unidos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tu país · Perú'));
      await tester.pumpAndSettle();
      expect(provider.countryCode, 'PE');
    });

    testWidgets('en Ajustes se elige el país con el que abre la app', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Ajustes');
      await tester.tap(find.text('Tu país'));
      await tester.pumpAndSettle();
      expect(find.text('Automático · Perú'), findsOneWidget);
      await tester.tap(find.text('Estados Unidos'));
      await tester.pumpAndSettle();
      expect(provider.countryCode, 'US');
      expect(storage.getRadioCountry(), 'US');
    });

    testWidgets('buscar música deja a la vista los Recomendados y busca por '
        'voz', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');
      await tester.tap(find.text('Música'));
      await tester.pumpAndSettle();
      expect(find.text('Recomendados'), findsOneWidget);
      expect(find.byType(MixCard), findsNWidgets(2));

      // Lo dicho se escribe y se busca solo.
      device.voiceText = 'grupo 5';
      await tester.tap(find.byTooltip('Buscar por voz'));
      await tester.pumpAndSettle();
      expect(device.listens.single.prompt, 'Di una canción o artista');
      expect(device.listens.single.language, 'es');
      expect(find.widgetWithText(TextField, 'grupo 5'), findsOneWidget);
      expect(youtube.count('search'), 1);
      expect(find.byType(SongTile), findsNWidgets(2));
      // Los Recomendados siguen ahí, encima de los resultados.
      expect(find.text('Recomendados'), findsOneWidget);
      expect(find.byType(MixCard), findsNWidgets(2));
    });

    testWidgets('la voz pausa la radio mientras se habla y busca emisoras', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.widgetWithText(StationCard, 'RPP Noticias'));
      await tester.pumpAndSettle();
      await openTab(tester, 'Buscar');

      device.voiceText = 'moda';
      await tester.tap(find.byTooltip('Buscar por voz'));
      await tester.pumpAndSettle();
      expect(device.listens.single.prompt, 'Di el nombre de una emisora');
      expect(player.pauses, 1);
      expect(provider.isPlaying, isTrue);
      expect(provider.query, 'moda');
      expect(find.byType(StationCard), findsOneWidget);
    });

    testWidgets('sin reconocimiento de voz avisa', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');
      device.voiceAvailable = false;
      await tester.tap(find.byTooltip('Buscar por voz'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'La búsqueda por voz no está disponible en este '
          'teléfono.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('dentro de una categoría se buscan sus canciones', (
      tester,
    ) async {
      await pumpApp(tester);
      await showMode(tester, 'Música');
      await tester.tap(find.widgetWithText(MixCard, 'Cumbia peruana'));
      await tester.pumpAndSettle();
      final tiles = find.descendant(
        of: find.byType(MixScreen),
        matching: find.byType(SongTile),
      );
      expect(tiles, findsNWidgets(2));

      await tester.enterText(
        find.descendant(
          of: find.byType(MixScreen),
          matching: find.byType(TextField),
        ),
        'paloma',
      );
      await tester.pumpAndSettle();
      expect(tiles, findsOneWidget);
      expect(find.text('1 de 2'), findsOneWidget);
      // No gasta cupo: filtra la lista que ya se cargó.
      expect(youtube.count('search'), 0);

      // «Reproducir» toca solo lo encontrado.
      await tester.tap(find.text('Reproducir'));
      await tester.pump();
      expect(video.loaded, ['vid_paloma']);
      expect(music.queue.map((s) => s.videoId), ['vid_paloma']);
      video.emit(VideoState.playing);
      await tester.pumpAndSettle();

      // También por voz.
      device.voiceText = 'motor';
      await tester.tap(
        find.descendant(
          of: find.byType(MixScreen),
          matching: find.byTooltip('Buscar por voz'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tiles, findsOneWidget);
      expect(
        find.widgetWithText(SongTile, 'Grupo 5 - Motor y Motivo'),
        findsOneWidget,
      );
    });
  });

  group('cuenta de Google', () {
    testWidgets('sin Firebase no se muestra nada de la cuenta', (tester) async {
      await pumpApp(tester);
      expect(find.byType(AccountButton), findsNothing);
      expect(find.byTooltip('Modo claro'), findsOneWidget);
      await openTab(tester, 'Ajustes');
      expect(find.text('Cuenta'), findsNothing);
      expect(find.byType(SignInCard), findsNothing);
    });

    testWidgets('iniciar sesión desde Ajustes y editar el perfil', (
      tester,
    ) async {
      final cloud = FakeAccountService();
      await pumpApp(tester, accountService: cloud);
      await openTab(tester, 'Ajustes');
      expect(find.text('Cuenta'), findsOneWidget);
      expect(find.byType(SignInCard), findsOneWidget);

      await tester.tap(find.text('Continuar con Google'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          '¡Hola, Ana! Tus playlists y favoritas ya se guardan en tu cuenta.',
        ),
        findsOneWidget,
      );
      expect(find.byType(SignInCard), findsNothing);
      expect(find.text('Ana María Quispe Rojas'), findsOneWidget);
      expect(find.text('ana@example.com'), findsOneWidget);

      // El perfil: nombre y apellido editables, el correo no.
      await tester.tap(find.text('Ana María Quispe Rojas'));
      await tester.pumpAndSettle();
      expect(find.text('Mi cuenta'), findsOneWidget);
      expect(find.text('Miembro desde noviembre de 2026'), findsOneWidget);
      expect(find.text('Sincronizado'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre'),
        'Anita',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Apellido'),
        'Quispe',
      );
      await tester.pump();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil guardado'), findsOneWidget);
      expect(cloud.profiles['uid-ana']!.fullName, 'Anita Quispe');
      expect(find.text('Anita Quispe'), findsOneWidget);

      // Cerrar sesión y dejar todo en el teléfono.
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('¿Cerrar sesión?'), findsOneWidget);
      await tester.tap(find.text('Dejarlas aquí'));
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isFalse);
      expect(find.text('Mi cuenta'), findsNothing);
      expect(find.byType(SignInCard), findsOneWidget);
    });

    testWidgets('el botón de la cuenta en Inicio invita a iniciar sesión', (
      tester,
    ) async {
      final cloud = FakeAccountService()..nextUser = null;
      await pumpApp(tester, accountService: cloud);
      await tester.tap(find.byTooltip('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Tu música, en todos tus teléfonos'), findsOneWidget);

      // Si se cierra el selector de Google, no pasa nada.
      await tester.tap(
        find.widgetWithText(FilledButton, 'Continuar con Google'),
      );
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isFalse);

      cloud.nextUser = FakeAccountService().nextUser;
      await tester.tap(
        find.widgetWithText(FilledButton, 'Continuar con Google'),
      );
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isTrue);
      // La hoja se cierra y el botón ya muestra la foto.
      expect(find.text('Tu música, en todos tus teléfonos'), findsNothing);
      expect(find.byTooltip('Mi cuenta'), findsOneWidget);
    });

    testWidgets('crear una cuenta con correo valida cada campo', (
      tester,
    ) async {
      final cloud = FakeAccountService();
      await pumpApp(tester, accountService: cloud);
      await tester.tap(find.byTooltip('Iniciar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar con correo'));
      await tester.pumpAndSettle();

      Finder field(String key) => find.byKey(ValueKey(key));
      Future<void> submit() async {
        final button = find.widgetWithText(GradientButton, 'Crear cuenta');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await submit();
      expect(find.text('Completa este campo'), findsNWidgets(6));

      await tester.enterText(field('nombre'), 'Ana123');
      await tester.enterText(field('apellido'), 'Quispe');
      await tester.enterText(field('edad'), 'ab9');
      await tester.enterText(field('correo'), 'ana@correo');
      await tester.enterText(field('clave-true'), 'corta1');
      await tester.enterText(field('confirmar'), 'otra');
      await submit();
      expect(
        find.text('Usa solo letras, sin números ni símbolos'),
        findsOneWidget,
      );
      expect(find.text('Debes tener al menos 13 años'), findsOneWidget);
      expect(
        find.text('Escribe un correo válido, como nombre@correo.com'),
        findsOneWidget,
      );
      expect(find.text('Usa al menos 10 caracteres'), findsOneWidget);
      expect(find.text('Las contraseñas no son iguales'), findsOneWidget);
      expect(cloud.passwords, isEmpty);

      await tester.enterText(field('nombre'), 'Ana');
      await tester.enterText(field('edad'), '28');
      await tester.enterText(field('correo'), 'ana@example.com');
      await tester.enterText(field('clave-true'), 'lluvia7verde');
      await tester.enterText(field('confirmar'), 'lluvia7verde');
      await submit();
      expect(account.isSignedIn, isTrue);
      expect(cloud.profiles.values.single.age, 28);
      expect(find.byType(EmailAccountScreen), findsNothing);

      // «Mi cuenta» recuerda que falta confirmar el correo.
      await tester.tap(find.byTooltip('Mi cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Enviar otra vez'), findsOneWidget);
      cloud.emailConfirmed = true;
      await tester.tap(find.text('Ya lo confirmé'));
      await tester.pumpAndSettle();
      expect(find.text('Enviar otra vez'), findsNothing);
      expect(account.syncStatus, SyncStatus.synced);
    });

    testWidgets('entrar con correo: contraseña incorrecta y olvidada', (
      tester,
    ) async {
      final cloud = FakeAccountService()..emailConfirmed = true;
      cloud.passwords['ana@example.com'] = 'lluvia7verde';
      await pumpApp(tester, accountService: cloud);
      await tester.tap(find.byTooltip('Iniciar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar con correo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ya tengo cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya tengo cuenta'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('correo')),
        'ana@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('clave-false')),
        'equivocada',
      );
      await tester.tap(find.widgetWithText(GradientButton, 'Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(
        find.text('El correo o la contraseña no son correctos.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Olvidé mi contraseña'));
      await tester.pumpAndSettle();
      expect(cloud.resets, ['ana@example.com']);

      await tester.enterText(
        find.byKey(const ValueKey('clave-false')),
        'lluvia7verde',
      );
      await tester.tap(find.widgetWithText(GradientButton, 'Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isTrue);
    });

    testWidgets('eliminar la cuenta pide confirmación', (tester) async {
      final cloud = FakeAccountService();
      await pumpApp(tester, accountService: cloud);
      await tester.runAsync(account.signIn);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mi cuenta'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar tu cuenta?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isTrue);

      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar cuenta'));
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isFalse);
      expect(cloud.profiles, isEmpty);
      expect(find.text('Tu cuenta se eliminó'), findsOneWidget);
    });
  });

  group('primera vez', () {
    /// Títulos del recorrido, de principio a fin, tocando «Siguiente».
    Future<List<String>> walkTour(WidgetTester tester) async {
      final titles = <String>[];
      for (var i = 0; i < 20; i++) {
        final card = find.textContaining(RegExp(r'^\d+ de \d+$'));
        if (card.evaluate().isEmpty) break;
        final row = find.ancestor(of: card, matching: find.byType(Row)).first;
        final title = tester
            .widgetList<Text>(
              find.descendant(of: row, matching: find.byType(Text)),
            )
            .map((text) => text.data)
            .firstWhere(
              (text) => text != null && !RegExp(r'^\d').hasMatch(text),
            )!;
        titles.add(title);
        final progress = tester.widget<Text>(card).data!;
        final next = find.text('Siguiente');
        final button = next.evaluate().isEmpty ? find.text('Listo') : next;
        final view = tester.view;
        final screen =
            Offset.zero & (view.physicalSize / view.devicePixelRatio);
        final rect = tester.getRect(button);
        expect(
          screen.contains(rect.topLeft) && screen.contains(rect.bottomRight),
          isTrue,
          reason: '«$title»: el botón se sale de la pantalla',
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(
          find.text(progress),
          findsNothing,
          reason: '«$title»: el botón no responde',
        );
      }
      return titles;
    }

    /// Toca «Siguiente» hasta llegar al paso [title].
    Future<void> goToStep(WidgetTester tester, String title) async {
      for (var i = 0; i < 20 && find.text(title).evaluate().isEmpty; i++) {
        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
      }
      expect(find.text(title), findsOneWidget);
    }

    /// Una radio de «Radios en vivo» que la tarjeta del recorrido no tapa.
    Finder uncoveredRadio(WidgetTester tester) {
      final card = tester.getRect(
        find
            .ancestor(
              of: find.textContaining(RegExp(r'^\d+ de \d+$')),
              matching: find.byType(Material),
            )
            .first,
      );
      final view = tester.view;
      final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
      final tiles = find.byType(LiveStationTile);
      for (var i = 0; i < tiles.evaluate().length; i++) {
        final center = tester.getCenter(tiles.at(i));
        if (screen.contains(center) && !card.contains(center)) {
          return tiles.at(i);
        }
      }
      fail('Ninguna radio queda a la vista');
    }

    testWidgets('bienvenida con «Ahora no» y después el recorrido', (
      tester,
    ) async {
      await pumpApp(
        tester,
        accountService: FakeAccountService(),
        firstLaunch: true,
      );
      expect(find.text('Bienvenido a Auralis'), findsOneWidget);
      expect(find.text('En todos tus teléfonos'), findsOneWidget);
      expect(find.text('Continuar con Google'), findsOneWidget);

      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido a Auralis'), findsNothing);
      expect(account.isSignedIn, isFalse);

      // El recorrido empieza solo.
      expect(find.text('Te mostramos la app'), findsOneWidget);
      expect(find.text('1 de 11'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Bloquea con el candado'), findsOneWidget);
      expect(find.text('2 de 11'), findsOneWidget);

      // «Omitir» lo cierra y no vuelve a salir.
      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(find.text('Bloquea con el candado'), findsNothing);
      expect(storage.getWelcomeSeen(), isTrue);
      expect(storage.getTourSeen(), isTrue);
    });

    testWidgets('al vincular Google, el recorrido explica cada botón', (
      tester,
    ) async {
      await pumpApp(
        tester,
        accountService: FakeAccountService(),
        firstLaunch: true,
      );
      await tester.tap(find.text('Continuar con Google'));
      await tester.pumpAndSettle();
      expect(account.isSignedIn, isTrue);

      expect(await walkTour(tester), [
        'Te mostramos la app',
        'Bloquea con el candado',
        'Radios o música',
        'Tu cuenta',
        'País de las radios',
        'Radios en vivo',
        'Buscar y por voz',
        'Favoritos y Mi Mix',
        'Ajustes',
        'Música encima de otras apps',
        '¡Todo listo!',
      ]);
      expect(find.text('¡Todo listo!'), findsNothing);
      expect(storage.getTourSeen(), isTrue);
    });

    testWidgets('el candado se explica con su dibujo y como importante', (
      tester,
    ) async {
      await pumpApp(tester, firstLaunch: true, realPhone: true);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();
      expect(find.text('Importante'), findsNothing);

      await goToStep(tester, 'Bloquea con el candado');
      expect(find.text('Importante'), findsOneWidget);
      expect(find.text('Botón de bloqueo del celular'), findsOneWidget);
      expect(find.text('La música se pausa'), findsOneWidget);
      expect(find.text('Candado de Auralis'), findsOneWidget);
      expect(find.text('La música sigue sonando'), findsOneWidget);

      // El final lo vuelve a recordar.
      await goToStep(tester, '¡Todo listo!');
      expect(find.textContaining('usa el candado de Auralis'), findsOneWidget);
    });

    testWidgets('al actualizar, quien ya vio el recorrido ve solo lo nuevo', (
      tester,
    ) async {
      // Así quedaba guardado en la versión 2.0.0 (3).
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tour_seen', true);
      await storage.saveWelcomeSeen();
      expect(storage.getTourVersion(), 1);
      expect(storage.getTourSeen(), isFalse);

      await pumpApp(tester, firstLaunch: true, realPhone: true);
      expect(find.text('Bienvenido a Auralis'), findsNothing);
      expect(await walkTour(tester), [
        'Bloquea con el candado',
        'Música encima de otras apps',
      ]);
      expect(storage.getTourSeen(), isTrue);
      expect(storage.getTourVersion(), AppConstants.tourVersion);
    });

    testWidgets('al reinstalar con datos restaurados, todo sale otra vez', (
      tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('favorite_ids', ['rpp']);

      // La 2.0.0 (3) no guardaba la fecha de instalación. Si solo se
      // actualizó, se respeta lo que ya vio.
      await prefs.setBool('tour_seen', true);
      await storage.saveWelcomeSeen();
      await storage.syncInstall(installedAt: 100, updated: true);
      expect(storage.getWelcomeSeen(), isTrue);
      expect(storage.getTourVersion(), 1);

      // Si se reinstaló, esos datos vienen de la copia de Android.
      await prefs.remove('installed_at');
      await storage.syncInstall(installedAt: 200, updated: false);
      expect(storage.getWelcomeSeen(), isFalse);
      expect(storage.getTourVersion(), 0);

      // Ya visto en esta instalación: no se repite, ni al actualizar.
      await storage.saveWelcomeSeen();
      await storage.saveTourSeen();
      await storage.syncInstall(installedAt: 200, updated: false);
      await storage.syncInstall(installedAt: 200, updated: true);
      expect(storage.getWelcomeSeen(), isTrue);
      expect(storage.getTourSeen(), isTrue);

      // Otra instalación con la copia de esta: todo sale otra vez y las
      // favoritas se conservan.
      await storage.syncInstall(installedAt: 300, updated: false);
      expect(storage.getFavoriteIds(), ['rpp']);
      await pumpApp(tester, firstLaunch: true, realPhone: true);
      expect(find.text('Bienvenido a Auralis'), findsOneWidget);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();
      expect((await walkTour(tester)).take(2), [
        'Te mostramos la app',
        'Bloquea con el candado',
      ]);
    });

    testWidgets('sin cuenta, la bienvenida solo dice «Empezar»', (
      tester,
    ) async {
      await pumpApp(tester, firstLaunch: true);
      expect(find.text('Continuar con Google'), findsNothing);
      expect(find.text('En todos tus teléfonos'), findsNothing);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();

      final titles = await walkTour(tester);
      expect(titles, isNot(contains('Tu cuenta')));
      expect(titles.first, 'Te mostramos la app');
      expect(titles.last, '¡Todo listo!');
    });

    testWidgets('el manual de usuario explica la app y repite el recorrido', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Ajustes');
      await tester.tap(find.text('Manual de usuario'));
      await tester.pumpAndSettle();
      final manualList = find.descendant(
        of: find.byType(ManualScreen),
        matching: find.byType(Scrollable),
      );
      for (final title in [
        'Radios en vivo',
        'Música de YouTube',
        'Candado: música en el bolsillo',
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          200,
          scrollable: manualList,
        );
        expect(find.text(title), findsOneWidget);
      }
      await tester.drag(manualList, const Offset(0, 3000));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ver el recorrido otra vez'));
      await tester.pumpAndSettle();
      expect(find.text('Te mostramos la app'), findsOneWidget);
      // Vuelve a Inicio para señalar los botones.
      await goToStep(tester, 'Radios o música');
      expect(find.text('Radios o música'), findsOneWidget);
      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(find.text('Radios en Vivo'), findsOneWidget);
    });

    testWidgets('en un teléfono, cada paso deja ver y tocar sus botones', (
      tester,
    ) async {
      await pumpApp(
        tester,
        accountService: FakeAccountService(),
        firstLaunch: true,
        realPhone: true,
      );
      // En un teléfono, el botón puede quedar más abajo en la bienvenida.
      await tester.scrollUntilVisible(
        find.text('Continuar con Google'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(WelcomeScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Continuar con Google'));
      await tester.pumpAndSettle();

      expect(await walkTour(tester), [
        'Te mostramos la app',
        'Bloquea con el candado',
        'Radios o música',
        'Tu cuenta',
        'País de las radios',
        'Radios en vivo',
        'Buscar y por voz',
        'Favoritos y Mi Mix',
        'Ajustes',
        'Música encima de otras apps',
        '¡Todo listo!',
      ]);
      expect(storage.getTourSeen(), isTrue);
    });

    testWidgets('en «Radios en vivo» se puede poner una radio y seguir', (
      tester,
    ) async {
      await pumpApp(tester, firstLaunch: true, realPhone: true);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();

      // En los otros pasos, tocar la app no hace nada.
      await goToStep(tester, 'País de las radios');
      await tester.tap(uncoveredRadio(tester), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(player.played, isEmpty);

      await goToStep(tester, 'Radios en vivo');
      final progress = tester
          .widget<Text>(find.textContaining(RegExp(r'^\d+ de \d+$')))
          .data!;
      final radio = uncoveredRadio(tester);
      final station = tester.widget<LiveStationTile>(radio).station;
      await tester.tap(radio);
      await tester.pumpAndSettle();

      // Suena la radio y el recorrido sigue en el mismo paso.
      expect(player.played, [station]);
      expect(provider.currentStation?.id, station.id);
      expect(find.text(progress), findsOneWidget);

      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar y por voz'), findsOneWidget);
      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(storage.getTourSeen(), isTrue);
    });

    testWidgets('en un teléfono, el tema «Sistema» cabe en una línea', (
      tester,
    ) async {
      await pumpApp(tester, realPhone: true);
      await openTab(tester, 'Ajustes');
      for (final label in ['Sistema', 'Claro', 'Oscuro']) {
        final text = find.text(label);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: label.length),
            )
            .map((box) => box.top)
            .toSet();
        expect(lines, hasLength(1), reason: '«$label» se parte');
        // Y se ve entero dentro de su botón.
        final button = tester.getRect(
          find.ancestor(of: text, matching: find.byType(TextButton)).first,
        );
        final rect = tester.getRect(text);
        expect(
          button.contains(rect.topLeft) && button.contains(rect.bottomRight),
          isTrue,
          reason: '«$label» se sale de su botón',
        );
      }
    });

    testWidgets('el botón Atrás cierra el recorrido', (tester) async {
      await pumpApp(tester, firstLaunch: true, realPhone: true);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();
      await goToStep(tester, 'Radios en vivo');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^\d+ de \d+$')), findsNothing);
      expect(storage.getTourSeen(), isTrue);
      // La app sigue abierta en Inicio y Atrás vuelve a funcionar normal.
      expect(find.text('Radios en Vivo'), findsOneWidget);
    });
  });
}
