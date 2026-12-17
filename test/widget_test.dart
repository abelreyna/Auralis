import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/l10n/l10n.dart';
import 'package:auralis/main.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/providers/account_provider.dart';
import 'package:auralis/providers/language_provider.dart';
import 'package:auralis/providers/onboarding_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/account_service.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/share_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/ui/screens/email_account_screen.dart';
import 'package:auralis/ui/screens/manual_screen.dart';
import 'package:auralis/ui/screens/welcome_screen.dart';
import 'package:auralis/ui/widgets/account_widgets.dart';
import 'package:auralis/ui/widgets/genre_card.dart';
import 'package:auralis/ui/widgets/glass.dart';
import 'package:auralis/ui/widgets/live_station_tile.dart';
import 'package:auralis/ui/widgets/mini_player.dart';
import 'package:auralis/ui/widgets/station_card.dart';
import 'package:auralis/ui/widgets/station_owner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeRadioPlayer player;
  late RadioProvider provider;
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
    device = FakeDeviceService();
    systemLocales = const [Locale('es', 'PE')];
    provider = RadioProvider(
      api: RadioApiService(storage: storage, client: fakeHttpClient()),
      storage: storage,
      player: player,
      device: device,
    );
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
    await tester.runAsync(
      () => provider.loadCountryNames(language.languageCode),
    );
    account = AccountProvider(
      service: accountService,
      radio: provider,
      uploadDelay: Duration.zero,
    )..start();
    addTearDown(account.dispose);
    await tester.pumpWidget(
      AuralisApp(
        provider: provider,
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

  Finder inMiniPlayer(Finder finder) =>
      find.descendant(of: find.byType(MiniPlayer), matching: finder);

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
      // Inicio no repite Buscar: ni lupa, ni géneros, ni filtros.
      expect(
        find.widgetWithIcon(IconButton, Icons.search_rounded),
        findsNothing,
      );
      expect(find.byType(GenreCard), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);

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
    });

    testWidgets('una radio que no está en ningún país se puede sugerir', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Buscar');
      await tester.enterText(find.byType(TextField), 'radio inexistente');
      await tester.pumpAndSettle();
      expect(find.text('Sin resultados'), findsOneWidget);
      // Primero se busca en todos los países.
      expect(find.text('Sugerir esta radio'), findsNothing);
      await tester.tap(find.text('Buscar en todo el mundo'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar en todo el mundo'), findsNothing);
      expect(find.text('Sugerir esta radio'), findsOneWidget);
    });

    testWidgets('«Seguir escuchando» pone la última radio', (tester) async {
      await pumpApp(tester);
      expect(find.text('Seguir escuchando'), findsNothing);
      await provider.play(provider.stations.first);
      await tester.pumpAndSettle();
      expect(find.text('Seguir escuchando'), findsNothing);

      await provider.stop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seguir escuchando'));
      await tester.pumpAndSettle();
      expect(provider.currentStation, provider.stations.first);
      expect(find.text('Seguir escuchando'), findsNothing);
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

    testWidgets('anterior y siguiente cambian de radio sin moverse', (
      tester,
    ) async {
      await pumpApp(tester, realPhone: true);
      final stations = provider.stations;
      await provider.play(stations.first, from: stations);
      await tester.pumpAndSettle();
      await tester.tap(inMiniPlayer(find.text(stations.first.nombre)));
      await tester.pumpAndSettle();

      final next = find.byTooltip('Radio siguiente');
      final place = tester.getCenter(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text(stations[1].nombre), findsOneWidget);

      player.emitNowPlaying('Una canción con un título muy largo ' * 4);
      await tester.pumpAndSettle();
      expect(tester.getCenter(next), place);

      await tester.tap(find.byTooltip('Radio anterior'));
      await tester.pumpAndSettle();
      expect(provider.currentStation, stations.first);
      await tester.tap(find.byTooltip('Radio al azar'));
      await tester.pumpAndSettle();
      expect(provider.currentStation, isNot(stations.first));

      // En horizontal todo se alcanza desplazando.
      tester.view.physicalSize = const Size(2388, 1080);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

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
    });
  });

  group('dueños de emisoras', () {
    testWidgets('Ajustes explica que Auralis es independiente', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Ajustes');
      expect(find.text('Términos del Servicio'), findsOneWidget);
      await tester.tap(find.text('¿Es tu emisora?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Auralis es independiente'), findsOneWidget);
      expect(find.text('Escribir correo'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Escribir correo'), findsNothing);
    });

    testWidgets('el reproductor también lo ofrece', (tester) async {
      await pumpApp(tester, realPhone: true);
      await tester.runAsync(() => provider.play(provider.stations.first));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MiniPlayer));
      await tester.pumpAndSettle();
      final button = find.text('¿Es tu emisora?');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Escribir correo'), findsOneWidget);
    });

    test('el correo lleva los datos de la emisora', () {
      final mail = stationOwnerMail(
        lookupAppLocalizations(const Locale('es')),
        station: Station(
          id: 'rb_1',
          nombre: 'Radio Ñ & Más',
          urlStream: 'https://example.com/n',
        ),
      );
      expect(mail.scheme, 'mailto');
      expect(mail.path, AppConstants.supportEmail);
      expect(mail.queryParameters['subject'], endsWith(': Radio Ñ & Más'));
      expect(mail.queryParameters['body'], contains('Referencia: rb_1'));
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
          '¡Hola, Ana! Tus radios favoritas ya se guardan en tu cuenta.',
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
      expect(find.text('Tus radios, en todos tus teléfonos'), findsOneWidget);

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
      expect(find.text('Tus radios, en todos tus teléfonos'), findsNothing);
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
      expect(find.text('1 de 9'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Tu cuenta'), findsOneWidget);
      expect(find.text('2 de 9'), findsOneWidget);

      // «Omitir» lo cierra y no vuelve a salir.
      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(find.text('Tu cuenta'), findsNothing);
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
        'Tu cuenta',
        'País de las radios',
        'Radios en vivo',
        'Radios al azar',
        'Buscar y por voz',
        'Favoritos',
        'Ajustes',
        '¡Todo listo!',
      ]);
      expect(find.text('¡Todo listo!'), findsNothing);
      expect(storage.getTourSeen(), isTrue);
    });

    testWidgets('al actualizar, quien ya vio el recorrido ve solo las '
        'novedades', (tester) async {
      // Así quedaba guardado en la versión 2.0.0 (3).
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tour_seen', true);
      await storage.saveWelcomeSeen();
      expect(storage.getTourVersion(), 1);
      expect(storage.getTourSeen(), isFalse);

      await pumpApp(tester, firstLaunch: true, realPhone: true);
      expect(find.text('Bienvenido a Auralis'), findsNothing);
      expect(find.text('Auralis ahora es solo radio'), findsOneWidget);
      expect(await walkTour(tester), [
        'Auralis ahora es solo radio',
        'Radios al azar',
      ]);
      expect(find.text('Auralis ahora es solo radio'), findsNothing);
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
        'País de las radios',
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
        'Mis favoritos',
        'Reproductor y temporizador',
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
      await goToStep(tester, 'País de las radios');
      expect(find.text('País de las radios'), findsOneWidget);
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
        'Tu cuenta',
        'País de las radios',
        'Radios en vivo',
        'Radios al azar',
        'Buscar y por voz',
        'Favoritos',
        'Ajustes',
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
      expect(find.text('Radios al azar'), findsOneWidget);

      // La radio sorpresa también se puede probar ahí mismo.
      await tester.tap(find.text('Radio sorpresa'));
      await tester.pumpAndSettle();
      expect(player.played, hasLength(2));
      expect(find.text('Radios al azar'), findsOneWidget);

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
