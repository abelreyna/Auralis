import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:auralis/core/station_classifier.dart';
import 'package:auralis/l10n/l10n.dart';
import 'package:auralis/providers/language_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/audio_handler.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/ui/widgets/voice_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
  });

  group('idioma', () {
    LanguageProvider create(List<Locale> locales) {
      final language = LanguageProvider(
        storage: storage,
        systemLocales: () => locales,
      );
      addTearDown(language.dispose);
      return language;
    }

    test('usa el idioma del teléfono si la app lo tiene', () {
      expect(create(const [Locale('es', 'PE')]).languageCode, 'es');
      expect(create(const [Locale('pt', 'BR')]).languageCode, 'pt');
      expect(create(const [Locale('en', 'US')]).languageCode, 'en');
      // El primer idioma del teléfono que la app tiene.
      expect(create(const [Locale('fr'), Locale('pt')]).languageCode, 'pt');
    });

    test('con un idioma que la app no tiene, usa inglés', () {
      final language = create(const [Locale('de', 'DE')]);
      expect(language.languageCode, 'en');
      expect(appStrings.tabHome, 'Home');
    });

    test('el usuario elige otro idioma y vuelve al automático', () async {
      final language = create(const [Locale('es', 'PE')]);
      await language.setLanguage('pt');
      expect(language.languageCode, 'pt');
      expect(language.choice, 'pt');
      expect(storage.getLanguage(), 'pt');
      expect(appStrings.tabHome, 'Início');
      // La elección se recuerda al abrir la app de nuevo.
      expect(create(const [Locale('es', 'PE')]).languageCode, 'pt');

      await language.setLanguage(null);
      expect(language.languageCode, 'es');
      expect(storage.getLanguage(), isNull);
      expect(appStrings.tabHome, 'Inicio');
    });
  });

  group('país de las radios', () {
    late FakeDeviceService device;
    late List<String> requested;

    RadioProvider create() {
      requested = [];
      return RadioProvider(
        api: RadioApiService(
          storage: storage,
          client: fakeHttpClient(requestedCountries: requested),
        ),
        storage: storage,
        player: FakeRadioPlayer(),
        device: device,
      );
    }

    setUp(() => device = FakeDeviceService());

    test(
      'en el Perú muestra las radios curadas y las de Radio Browser',
      () async {
        final radio = create();
        await radio.loadStations();
        expect(radio.countryCode, 'PE');
        expect(requested, ['PE']);
        expect(radio.stations.map((s) => s.id), contains('pe_rpp_lima'));
        expect(radio.stations.map((s) => s.id), contains('rb_aaaa-1111'));
      },
    );

    test('en Estados Unidos muestra las radios de allá', () async {
      device.countryCode = 'US';
      final radio = create();
      await radio.loadStations();

      expect(radio.countryCode, 'US');
      expect(requested, ['US']);
      expect(radio.stations.map((s) => s.nombre), [
        'KEXP 90.3 FM',
        'WQXR Classical',
      ]);
      // Las regiones de otros países se muestran como vienen, ordenadas.
      expect(radio.regions, ['New York', 'Washington']);
      expect(radio.genres, ['Rock & Pop', 'Clásica']);
      // Sin radios curadas, «Radios en Vivo» usa las más escuchadas.
      expect(radio.liveStations, hasLength(2));
    });

    test('el usuario cambia de país y vuelve al automático', () async {
      device.countryCode = 'US';
      final radio = create();
      await radio.loadStations();
      radio.setQuery('kexp');

      await radio.setCountry('PE');
      expect(radio.countryCode, 'PE');
      expect(radio.countryChoice, 'PE');
      expect(storage.getRadioCountry(), 'PE');
      // Al cambiar de país se quitan los filtros.
      expect(radio.query, isEmpty);
      expect(radio.stations.map((s) => s.id), contains('pe_moda_lima'));

      // La elección se recuerda al abrir la app de nuevo.
      final reopened = create();
      await reopened.loadStations();
      expect(reopened.countryCode, 'PE');
      // Sus radios salen de la caché, sin volver a pedirlas.
      expect(requested, isEmpty);
      expect(reopened.stations.map((s) => s.id), contains('pe_moda_lima'));
      await reopened.refreshStations();
      expect(requested, ['PE']);

      await radio.setCountry(null);
      expect(radio.countryCode, 'US');
      expect(storage.getRadioCountry(), isNull);
      expect(radio.stations.first.nombre, 'KEXP 90.3 FM');
    });

    group('radio sorpresa', () {
      late FakeRadioPlayer player;
      RadioProvider surprise({
        List<Map<String, Object>>? countries = const [
          {'name': 'Antarctica', 'iso_3166_1': 'DE', 'stationcount': 8},
        ],
      }) {
        player = FakeRadioPlayer();
        final radio = RadioProvider(
          api: RadioApiService(
            storage: storage,
            client: fakeHttpClient(germanStations: 8, countries: countries),
          ),
          storage: storage,
          player: player,
          device: device,
        );
        addTearDown(radio.dispose);
        return radio;
      }

      test('pone una radio de otro país sin cambiar el del usuario', () async {
        final radio = surprise();
        await radio.loadStations();
        expect(await radio.playSurprise(), isTrue);
        await pumpEventQueue();
        expect(player.played.single.nombre, startsWith('Sender'));
        expect(radio.surpriseCountry, 'DE');
        expect(radio.countryCode, 'PE');
        expect(radio.isFindingSurprise, isFalse);

        // Al poner otra radio deja de ser la sorpresa.
        await radio.play(radio.stations.first);
        expect(radio.surpriseCountry, isNull);
      });

      test('si la radio no conecta, prueba con otra', () async {
        final radio = surprise(countries: sampleCountries);
        await radio.loadStations();
        player.failNext = true;
        // México no tiene radios de prueba: se sortea otro país.
        expect(await radio.playSurprise(), isTrue);
        await pumpEventQueue();
        expect(player.played, hasLength(2));
        expect(radio.status, PlaybackStatus.playing);
        expect(radio.errorMessage, isNull);

        // Si se corta cuando ya sonaba, se avisa y no salta a otra.
        player.failNext = true;
        await player.playStation(radio.currentStation!);
        await pumpEventQueue();
        expect(player.played, hasLength(3));
        expect(radio.status, PlaybackStatus.error);
      });

      test('Anterior vuelve a la radio de antes', () async {
        final radio = surprise(countries: sampleCountries);
        await radio.loadStations();
        final first = radio.stations.first;
        await radio.play(first);
        await pumpEventQueue();
        await radio.playSurprise();
        await pumpEventQueue();
        await radio.playPrevious();
        expect(radio.currentStation, first);
      });

      test('sin otra sorpresa, Siguiente sigue con las del país', () async {
        final radio = surprise();
        await radio.loadStations();
        await radio.playSurprise();
        await pumpEventQueue();
        await radio.playNext();
        expect(radio.currentStation, radio.stations.first);
      });

      test('si no hay otra para probar, muestra el error', () async {
        final radio = surprise();
        await radio.loadStations();
        player.failNext = true;
        expect(await radio.playSurprise(), isTrue);
        await pumpEventQueue();
        expect(player.played, hasLength(1));
        expect(radio.status, PlaybackStatus.error);
        expect(radio.isFindingSurprise, isFalse);
      });

      test('sin conexión avisa que no encontró ninguna', () async {
        final radio = surprise(countries: null);
        expect(await radio.playSurprise(), isFalse);
        expect(player.played, isEmpty);
      });
    });

    test('explorar otro país no cambia el país con que abre la app', () async {
      final radio = create();
      await radio.loadStations();
      await radio.setCountry('PE');
      await radio.exploreCountry('US');
      expect(radio.countryCode, 'US');
      expect(radio.homeCountryCode, 'PE');
      expect(radio.stations.first.nombre, 'KEXP 90.3 FM');

      // Al abrir la app de nuevo, sale el país del usuario.
      final reopened = create();
      await reopened.loadStations();
      expect(reopened.countryCode, 'PE');

      // Elegir en Ajustes el mismo país también deja de explorar.
      await radio.setCountry('PE');
      expect(radio.countryCode, 'PE');
    });

    test('«Todo el mundo» busca en las radios de todos los países', () async {
      final radio = create();
      addTearDown(radio.dispose);
      await radio.loadStations();
      radio.setQuery('radio uyuni');
      expect(radio.filteredStations, isEmpty);

      // Repite la búsqueda, aunque la frase exacta no exista.
      await radio.searchWorldwide();
      expect(radio.query, 'radio uyuni');
      expect(radio.isWorldwide, isTrue);
      expect(radio.isSearchingCatalog, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(radio.isSearchingCatalog, isFalse);
      // Mismo nombre en dos países: son dos radios.
      expect(radio.filteredStations.map((s) => s.pais), ['BO', 'CL']);
      expect(radio.foreignCountry(radio.filteredStations.first), '🇧🇴 BO');

      radio.clearFilters();
      expect(radio.liveStations.first.nombre, 'World 0');
      expect(radio.regions, isEmpty);
      // Las curadas del Perú también se encuentran, sin marcar otro país.
      radio.setQuery('moda');
      final moda = radio.filteredStations.single;
      expect(moda.id, 'pe_moda_lima');
      expect(radio.foreignCountry(moda), isNull);
      await Future<void>.delayed(const Duration(milliseconds: 800));

      // No cambia el país del usuario.
      expect(radio.homeCountryCode, 'PE');
      await radio.exploreCountry(null);
      expect(radio.countryCode, 'PE');
      expect(radio.regions, isNotEmpty);
    });

    test('un país grande se carga por partes, hasta el final', () async {
      final radio = RadioProvider(
        api: RadioApiService(
          storage: storage,
          client: fakeHttpClient(germanStations: 1203),
        ),
        storage: storage,
        player: FakeRadioPlayer(),
        device: FakeDeviceService(countryCode: 'DE'),
      );
      addTearDown(radio.dispose);
      await radio.loadStations();
      expect(radio.stations, hasLength(500));
      expect(radio.hasMoreStations, isTrue);

      // La búsqueda encuentra una que aún no se descargó.
      radio.setQuery('Sender 1100');
      expect(radio.filteredStations, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(radio.filteredStations.single.nombre, 'Sender 1100');
      expect(radio.catalogLoaded, 500);
      radio.clearFilters();

      expect(await radio.loadMoreStations(), isTrue);
      expect(radio.catalogLoaded, 1000);
      expect(radio.hasMoreStations, isTrue);
      expect(await radio.loadMoreStations(), isTrue);
      expect(radio.catalogLoaded, 1203);
      expect(radio.hasMoreStations, isFalse);
      // Todas, sin repetir la que ya trajo la búsqueda.
      expect(radio.stations, hasLength(1203));
      expect(radio.regions, ['Sachsen (SN)']);
    });

    test('sin saber dónde está el teléfono, usa el Perú', () async {
      device.countryCode = null;
      final radio = create();
      await radio.loadStations();
      expect(radio.countryCode, 'PE');
    });

    test('lista los países con radios y sus nombres en el idioma', () async {
      final radio = create();
      await radio.loadCountries();
      // Se suman los repetidos y se quitan los que casi no tienen radios.
      expect(radio.countries.map((c) => (c.code, c.stationCount)), [
        ('US', 6012),
        ('MX', 900),
        ('PE', 420),
      ]);
      expect(radio.countryName('US'), 'The United States Of America');

      await radio.loadCountryNames('es');
      expect(radio.countryName('US'), 'Estados Unidos');
      await radio.loadCountryNames('en');
      expect(radio.countryName('PE'), 'Peru');
      expect(radio.countryName('XX'), 'XX');
    });

    test('la lista de países se guarda una semana', () async {
      var now = DateTime(2026, 11, 1);
      final online = RadioApiService(
        storage: storage,
        client: fakeHttpClient(),
        clock: () => now,
      );
      expect(await online.fetchCountries(), hasLength(3));

      // Sin conexión se usa la lista guardada.
      final offline = RadioApiService(
        storage: storage,
        client: fakeHttpClient(countries: null),
        clock: () => now,
      );
      now = now.add(const Duration(days: 30));
      expect(await offline.fetchCountries(), hasLength(3));
    });
  });

  group('clasificación de radios de otros países', () {
    test('reconoce los géneros nuevos', () {
      expect(inferGenre('christian,worship', ''), 'Religiosa');
      expect(inferGenre('classical,opera', ''), 'Clásica');
      expect(inferGenre('smooth jazz', ''), 'Jazz');
      expect(inferGenre('country,americana', ''), 'Country');
      expect(inferGenre('regional mexican,banda', ''), 'Latina');
      expect(inferGenre('techno,house', ''), 'Electrónica');
      // «classic rock» no es música clásica.
      expect(inferGenre('classic rock', ''), 'Rock & Pop');
    });

    test('limpia el nombre de la región', () {
      expect(cleanRegion('  NEW   YORK '), 'New York');
      expect(cleanRegion('são paulo'), 'São Paulo');
      expect(cleanRegion('Rio de Janeiro'), 'Rio de Janeiro');
      expect(cleanRegion('Av. Siempre Viva 742'), '');
    });

    test('los estados de Alemania llevan nombre y abreviatura', () {
      String german(String state) => cleanRegion(state, country: 'DE');
      expect(german('SN'), 'Sachsen (SN)');
      expect(german('st'), 'Sachsen-Anhalt (ST)');
      expect(german('Th'), 'Thüringen (TH)');
      expect(german('DE-BY'), 'Bayern (BY)');
      expect(german('NRW'), 'Nordrhein-Westfalen (NW)');
      // El nombre completo queda en el mismo filtro que su abreviatura.
      expect(german('Sachsen'), german('SN'));
      expect(german('Baden-Württemberg'), 'Baden-Württemberg (BW)');
      // «BA» no es la abreviatura de ningún estado.
      expect(german('BA'), '');
      expect(german(''), '');
      expect(german('Sankt Gallen'), 'Sankt Gallen');
      // Las mismas letras en otro país no se tocan.
      expect(cleanRegion('SN', country: 'US'), 'Sn');
    });
  });

  test('el dictado usa la región del teléfono si coincide el idioma', () {
    expect(voiceLanguageTag('es', const Locale('es', 'PE')), 'es-PE');
    expect(voiceLanguageTag('en', const Locale('es', 'PE')), 'en');
    expect(voiceLanguageTag('pt', const Locale('pt')), 'pt');
  });
}
