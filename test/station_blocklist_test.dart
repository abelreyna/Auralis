import 'dart:convert';

import 'package:auralis/core/constants.dart';
import 'package:auralis/models/station_blocklist.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

Station _station(String id, {String? name, String host = 'example.com'}) =>
    Station(id: id, nombre: name ?? id, urlStream: 'https://$host/$id');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StationBlocklist', () {
    final list = StationBlocklist.parse(
      jsonEncode({
        'ids': ['rb_1'],
        'nombres': ['Radio Yaraví'],
        'servidores': ['Mala.com'],
      }),
    )!;

    test('retira por id, por nombre o por servidor', () {
      expect(list.blocks(_station('rb_1')), isTrue);
      expect(list.blocks(_station('x', name: 'RADIO YARAVI')), isTrue);
      expect(list.blocks(_station('x', host: 'mala.com')), isTrue);
      expect(list.blocks(_station('x', host: 'cdn.mala.com')), isTrue);
    });

    test('no se lleva otras emisoras', () {
      expect(list.blocks(_station('rb_11')), isFalse);
      expect(list.blocks(_station('x', name: 'Radio Moda')), isFalse);
      expect(list.blocks(_station('x', host: 'nomala.com')), isFalse);
      expect(list.blocks(_station('x', host: 'mala.com.pe')), isFalse);
    });

    test('un archivo dañado no sirve y uno vacío no retira nada', () {
      expect(StationBlocklist.parse('{no es json'), isNull);
      expect(StationBlocklist.parse('[]'), isNull);
      final odd = StationBlocklist.parse(
        '{"ids": "rb_1", "nombres": ["", " ", 5], "servidores": [""]}',
      )!;
      expect(odd.isEmpty, isTrue);
    });

    test('el archivo de la app es válido', () async {
      SharedPreferences.setMockInitialValues({});
      final api = RadioApiService(
        storage: await StorageService.create(),
        client: fakeHttpClient(),
      );
      // Sin internet (404): usa el que viene en la app.
      expect((await api.loadBlocklist()).isEmpty, isTrue);
    });
  });

  group('en la app', () {
    late StorageService storage;
    late FakeRadioPlayer player;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.create();
      player = FakeRadioPlayer();
    });

    RadioProvider create(String? blocklist) => RadioProvider(
      api: RadioApiService(
        storage: storage,
        client: fakeHttpClient(blocklist: blocklist),
      ),
      storage: storage,
      player: player,
      device: FakeDeviceService(),
    );

    const moda = 'pe_moda_lima';
    const blockModa = '{"ids": ["$moda"]}';

    test(
      'la emisora retirada se detiene y desaparece de todas partes',
      () async {
        final provider = create(blockModa);
        await provider.loadStations();
        final station = provider.stations.firstWhere((s) => s.id == moda);
        await provider.toggleFavorite(station);
        await provider.play(station);
        await provider.loadBlocklist();
        await pumpEventQueue();

        expect(provider.stations.map((s) => s.id), isNot(contains(moda)));
        expect(provider.liveStations.map((s) => s.id), isNot(contains(moda)));
        expect(provider.favoriteStations, isEmpty);
        expect(provider.recentStations, isEmpty);
        expect(player.stops, 1);
        expect(provider.currentStation, isNull);

        // Ni desde un enlace compartido ni tocándola.
        player.played.clear();
        await provider.playStationById(moda);
        await provider.play(station);
        expect(player.played, isEmpty);

        // Tampoco vuelve al recargar.
        await provider.refreshStations();
        expect(provider.stations.map((s) => s.id), isNot(contains(moda)));

        // Cambiar otra favorita no borra la retirada: si vuelve, sigue ahí.
        await provider.toggleFavorite(provider.stations.first);
        expect(storage.getFavoriteIds(), contains(moda));
      },
    );

    test('sin internet se usa la última lista descargada', () async {
      await create(blockModa).loadBlocklist();
      final offline = create(null);
      await offline.loadStations();
      await offline.loadBlocklist();
      expect(offline.stations.map((s) => s.id), isNot(contains(moda)));

      // Una respuesta dañada tampoco la borra.
      final broken = create('<html>');
      await broken.loadStations();
      await broken.loadBlocklist();
      expect(broken.stations.map((s) => s.id), isNot(contains(moda)));
      expect(
        (await storage.cache.read(AppConstants.blocklistCacheKey))!.body,
        blockModa,
      );
    });
  });
}
