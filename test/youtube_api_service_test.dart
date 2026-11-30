import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/services/youtube_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  late StorageService storage;
  late FakeYoutube youtube;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    youtube = FakeYoutube();
  });

  group('search', () {
    test(
      'lee las canciones en orden y descarta las que no se insertan',
      () async {
        final songs = await fakeYoutubeService(
          storage,
          youtube,
        ).search('grupo 5');

        expect(songs.map((s) => s.videoId), ['vid_motor', 'vid_paloma']);
        final motor = songs.first;
        expect(motor.displayTitle, 'Grupo 5 - Motor y Motivo');
        expect(motor.artist, 'Grupo 5');
        expect(motor.durationLabel, '4:05');
        expect(
          motor.thumbnail,
          'https://i.ytimg.com/vi/vid_motor/hqdefault.jpg',
        );
        // « - Topic» no es parte del nombre del artista.
        expect(songs.last.artist, 'Agua Marina');
      },
    );

    test('pide solo música insertable de Perú y se identifica', () async {
      await fakeYoutubeService(storage, youtube).search('motor y motivo');

      final search = youtube.requests.first;
      expect(search.url.host, 'www.googleapis.com');
      expect(search.url.queryParameters, containsPair('q', 'motor y motivo'));
      expect(search.url.queryParameters, containsPair('videoCategoryId', '10'));
      expect(
        search.url.queryParameters,
        containsPair('videoEmbeddable', 'true'),
      );
      expect(search.url.queryParameters, containsPair('regionCode', 'PE'));
      expect(
        search.url.queryParameters,
        containsPair('key', 'clave-de-prueba'),
      );
      expect(search.headers, containsPair('X-Android-Package', 'com.prueba'));
      // Una búsqueda (100 unidades) y los datos de los videos (1 unidad).
      expect(youtube.count('search'), 1);
      expect(youtube.count('videos'), 1);
    });

    test('guarda la búsqueda 7 días en el teléfono', () async {
      var now = DateTime(2026, 11, 1);
      YoutubeApiService service() =>
          fakeYoutubeService(storage, youtube, clock: () => now);

      await service().search('Grupo 5');
      // Mayúsculas y espacios no cuentan; un servicio nuevo lee la caché
      // guardada en el teléfono.
      final cached = await service().search('  grupo 5 ');
      expect(cached.map((s) => s.videoId), ['vid_motor', 'vid_paloma']);
      expect(youtube.count('search'), 1);

      now = now.add(const Duration(days: 8));
      await service().search('Grupo 5');
      expect(youtube.count('search'), 2);
    });

    test('descarta los videos que no se pueden ver en Perú', () async {
      youtube = FakeYoutube(
        videos: [
          ...sampleVideos,
          youtubeVideo(
            'vid_fuera',
            'Solo en otros países',
            'Canal',
            allowedIn: ['US', 'MX'],
          ),
          youtubeVideo(
            'vid_sin_pe',
            'Bloqueado en Perú',
            'Canal',
            blockedIn: ['PE'],
          ),
          youtubeVideo(
            'vid_con_pe',
            'Permitido en Perú',
            'Canal',
            allowedIn: ['CL', 'PE'],
          ),
        ],
      );
      final songs = await fakeYoutubeService(storage, youtube).search('cumbia');
      expect(songs.map((s) => s.videoId), [
        'vid_motor',
        'vid_paloma',
        'vid_con_pe',
      ]);
    });

    test('sin resultados no pide los datos de los videos', () async {
      youtube.searchIds = const [];
      final songs = await fakeYoutubeService(storage, youtube).search('xyz');
      expect(songs, isEmpty);
      expect(youtube.count('videos'), 0);
    });
  });

  group('errores', () {
    Future<YoutubeErrorKind> kindOf(Future<void> Function() action) async {
      try {
        await action();
      } on YoutubeException catch (error) {
        expect(error.message, isNotEmpty);
        return error.kind;
      }
      fail('Se esperaba una YoutubeException');
    }

    test('sin clave no hace peticiones', () async {
      final service = fakeYoutubeService(storage, youtube, apiKey: '');
      expect(service.isConfigured, isFalse);
      expect(
        await kindOf(() => service.search('cumbia')),
        YoutubeErrorKind.notConfigured,
      );
      expect(youtube.requests, isEmpty);
    });

    test(
      'distingue cupo agotado, clave rechazada y falta de conexión',
      () async {
        final service = fakeYoutubeService(storage, youtube);

        youtube.failure = FakeYoutube.quotaExceeded();
        expect(
          await kindOf(() => service.search('a')),
          YoutubeErrorKind.quotaExceeded,
        );

        youtube.failure = http.Response('{"error":{"code":403}}', 403);
        expect(
          await kindOf(() => service.search('b')),
          YoutubeErrorKind.keyRejected,
        );

        youtube.failure = http.Response('', 500);
        expect(
          await kindOf(() => service.search('c')),
          YoutubeErrorKind.network,
        );
      },
    );
  });

  test('playlistSongs lee la playlist con 2 unidades y la guarda', () async {
    final service = fakeYoutubeService(storage, youtube);

    final songs = await service.playlistSongs('PLcumbia');
    expect(songs.map((s) => s.videoId), ['vid_motor', 'vid_paloma']);
    await service.playlistSongs('PLcumbia');

    expect(youtube.count('playlistItems'), 1);
    expect(youtube.count('videos'), 1);
    expect(youtube.count('search'), 0);
  });

  test('parseIsoDuration', () {
    expect(
      parseIsoDuration('PT3M16S'),
      const Duration(minutes: 3, seconds: 16),
    );
    expect(
      parseIsoDuration('PT1H2M5S'),
      const Duration(hours: 1, minutes: 2, seconds: 5),
    );
    expect(parseIsoDuration('PT45S'), const Duration(seconds: 45));
    expect(parseIsoDuration('P1DT2H'), const Duration(days: 1, hours: 2));
    expect(parseIsoDuration('P0D'), Duration.zero);
    expect(parseIsoDuration(''), isNull);
    expect(parseIsoDuration('3:16'), isNull);
  });
}
