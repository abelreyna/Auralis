import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

/// Con 100 000 emisoras la pantalla no se puede quedar congelada. Los límites
/// son amplios, para que no fallen en una computadora lenta.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final count in [500, 10000, 100000]) {
    test('$count emisoras sin trabar la pantalla', () async {
      final bytes = utf8.encode(
        jsonEncode([
          for (var i = 0; i < count; i++)
            {
              'stationuuid':
                  '00000000-0000-0000-0000-${i.toString().padLeft(12, '0')}',
              'name': 'Estación Número $i ${i % 100}.5 FM',
              'url_resolved': 'https://s$i.example.com/live',
              'favicon': 'https://s$i.example.com/f.png',
              'tags': 'rock,pop,news',
              'state': 'Sachsen',
              'countrycode': 'DE',
            },
        ]),
      );
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      var requests = 0;
      RadioProvider create() {
        final radio = RadioProvider(
          api: RadioApiService(
            storage: storage,
            client: MockClient((request) async {
              requests++;
              return http.Response.bytes(bytes, 200);
            }),
          ),
          storage: storage,
          player: FakeRadioPlayer(),
          device: FakeDeviceService(countryCode: 'DE'),
        );
        addTearDown(radio.dispose);
        return radio;
      }

      /// La pausa más larga del hilo de la pantalla mientras corre [work].
      Future<(int, int)> measure(Future<void> Function() work) async {
        var longest = 0;
        final gap = Stopwatch()..start();
        final timer = Timer.periodic(const Duration(milliseconds: 1), (_) {
          if (gap.elapsedMilliseconds > longest) {
            longest = gap.elapsedMilliseconds;
          }
          gap.reset();
        });
        final total = Stopwatch()..start();
        await work();
        final elapsed = total.elapsedMilliseconds;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        timer.cancel();
        return (elapsed, longest);
      }

      final radio = create();
      final (download, pause) = await measure(radio.loadStations);
      expect(radio.stations.length, lessThanOrEqualTo(20000));
      expect(radio.stations, isNotEmpty);
      expect(pause, lessThan(1500));

      // Al abrir la app otra vez salen de la caché, sin internet.
      final before = requests;
      final again = create();
      final (reopen, cachedPause) = await measure(again.loadStations);
      expect(requests, before);
      expect(again.stations.length, radio.stations.length);
      expect(cachedPause, lessThan(1500));

      radio.setQuery('numero 77');
      final filter = Stopwatch()..start();
      expect(radio.filteredStations, isNotEmpty);
      final first = filter.elapsedMicroseconds;
      expect(identical(radio.filteredStations, radio.filteredStations), isTrue);
      expect(first, lessThan(500 * 1000));
      debugPrint(
        '$count: descarga $download ms (pausa máxima $pause ms), '
        'desde la caché $reopen ms (pausa $cachedPause ms), '
        'primer filtro ${first / 1000} ms; '
        'máximo en memoria ${AppConstants.maxStationsInMemory}',
      );
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
