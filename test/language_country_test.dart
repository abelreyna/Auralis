import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:auralis/core/station_classifier.dart';
import 'package:auralis/l10n/l10n.dart';
import 'package:auralis/models/music_mix.dart';
import 'package:auralis/providers/language_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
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

    test('los mixes muestran su título en el idioma de la app', () async {
      final mix = MusicMix.fromJson({
        'id': 'mix',
        'titulo': 'Salsa para bailar',
        'descripcion': 'Clásicos',
        'consulta': 'salsa',
        'traducciones': {
          'en': {'titulo': 'Salsa to dance to', 'descripcion': 'Classics'},
          'pt': {'titulo': 'Salsa para dançar'},
        },
      });
      final language = create(const [Locale('en')]);
      expect(mix.title, 'Salsa to dance to');
      expect(mix.description, 'Classics');
      await language.setLanguage('pt');
      expect(mix.title, 'Salsa para dançar');
      // Sin traducción de la descripción, queda la de español.
      expect(mix.description, 'Clásicos');
      await language.setLanguage('es');
      expect(mix.title, 'Salsa para bailar');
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
      expect(requested, ['PE']);

      await radio.setCountry(null);
      expect(radio.countryCode, 'US');
      expect(storage.getRadioCountry(), isNull);
      expect(radio.stations.first.nombre, 'KEXP 90.3 FM');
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
  });

  test('el dictado usa la región del teléfono si coincide el idioma', () {
    expect(voiceLanguageTag('es', const Locale('es', 'PE')), 'es-PE');
    expect(voiceLanguageTag('en', const Locale('es', 'PE')), 'en');
    expect(voiceLanguageTag('pt', const Locale('pt')), 'pt');
  });
}
