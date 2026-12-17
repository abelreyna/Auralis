import 'dart:convert';

import 'package:auralis/core/constants.dart';
import 'package:auralis/core/station_logos.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => StationLogos.corrections.value = const {});

  final station = Station(
    id: 'rb_1',
    nombre: 'Uno',
    urlStream: 'https://example.com/1',
    urlLogo: 'https://example.com/roto.png',
  );

  test('descarta direcciones e ids inválidos, y un archivo dañado', () {
    expect(
      StationLogos.parse(
        jsonEncode({
          'rb_1': 'https://example.com/1.png',
          'rb_2': 'file:///sdcard/x.png',
          'rb_3': 5,
          '../x': 'https://example.com/x.png',
        }),
      ),
      {'rb_1': 'https://example.com/1.png'},
    );
    expect(StationLogos.parse('{no es json'), isEmpty);
    expect(StationLogos.parse('[]'), isEmpty);
  });

  test('el logo corregido de GitHub reemplaza al de la emisora', () async {
    expect(StationLogos.urlFor(station), station.urlLogo);
    final api = RadioApiService(
      storage: await StorageService.create(),
      client: MockClient(
        (request) async => request.url.toString() == AppConstants.logosUrl
            ? http.Response('{"rb_1": "https://example.com/bien.png"}', 200)
            : http.Response('', 404),
      ),
    );
    await api.loadLogos();
    expect(StationLogos.urlFor(station), 'https://example.com/bien.png');
  });

  test('sin internet usa la lista incluida, que es válida', () async {
    final api = RadioApiService(
      storage: await StorageService.create(),
      client: MockClient((_) async => http.Response('', 503)),
    );
    await api.loadLogos();
    final json = jsonDecode(
      await rootBundle.loadString(AppConstants.logosAssetPath),
    ) as Map<String, dynamic>;
    expect(StationLogos.corrections.value, hasLength(json.length));
  });

  test('todas las radios de la lista propia tienen logo', () async {
    final curated = RadioApiService.parseCuratedJson(
      await rootBundle.loadString(AppConstants.curatedAssetPath),
    );
    expect(
      curated.where((s) => s.urlLogo.isEmpty).map((s) => s.nombre),
      isEmpty,
    );
  });

  test('un logo nuevo llega al abrir la app, con la lista guardada aún '
      'reciente', () async {
    final storage = await StorageService.create();
    Future<RadioProvider> open(String logo) async {
      final provider = RadioProvider(
        storage: storage,
        api: RadioApiService(
          storage: storage,
          client: fakeHttpClient(
            curated: [
              {...sampleCurated.first, 'url_logo': logo},
            ],
          ),
        ),
        player: FakeRadioPlayer(),
        device: FakeDeviceService(),
      );
      addTearDown(provider.dispose);
      await provider.loadStations();
      return provider;
    }

    final id = sampleCurated.first['id'];
    String logoIn(RadioProvider provider) =>
        provider.stations.firstWhere((s) => s.id == id).urlLogo;

    expect(logoIn(await open('')), isEmpty);
    expect(
      logoIn(await open('https://example.com/nuevo.png')),
      'https://example.com/nuevo.png',
    );
  });
}
