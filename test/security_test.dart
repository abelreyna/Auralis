import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/core/security.dart';
import 'package:auralis/core/validators.dart';
import 'package:auralis/models/song.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/services/cache_store.dart';
import 'package:auralis/services/guarded_client.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/services/youtube_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('direcciones', () {
    test('bloquea la red de la casa y las formas disfrazadas', () {
      for (final url in [
        'http://192.168.1.1/admin',
        'http://10.0.0.5:8000/stream',
        'http://172.16.0.1/',
        'http://172.31.255.1/',
        'http://127.0.0.1:8080/',
        'http://169.254.169.254/latest/meta-data',
        'http://100.64.0.1/',
        'http://0.0.0.0/',
        'http://224.0.0.1/',
        'http://localhost/',
        'http://localhost./',
        'http://router/',
        'http://impresora.local/',
        'http://2130706433/',
        'http://0x7f.0.0.1/',
        'http://127.1/',
        'http://0177.0.0.1/',
        'http://[::1]/',
        'http://[fe80::1]/',
        'http://[fc00::1]/',
        'http://[::ffff:192.168.1.1]/',
        'http://[64:ff9b::c0a8:101]/',
        'http://usuario:clave@radio.pe/',
        'file:///data/data/com.radiosperumix.app/shared_prefs',
        'javascript:alert(1)',
        'content://media/external',
        'intent://x#Intent;end',
        '',
        'http://',
        'https://radio.pe/${'a' * 3000}',
      ]) {
        expect(isPublicWebUrl(url), isFalse, reason: url);
      }
    });

    test('acepta las emisoras de verdad', () {
      for (final url in [
        'https://stream.radio.pe/rpp',
        'http://radio.pe:8000/;stream.mp3?x=1',
        'http://200.48.1.10:9000/live',
        'http://172.32.0.1/',
        'http://[2001:4860:4860::8888]:8000/',
        'https://cdn.radio.co/s1/listen',
      ]) {
        expect(isPublicWebUrl(url), isTrue, reason: url);
      }
    });

    test('todas las emisoras del catálogo propio siguen siendo válidas', () {
      final list = (jsonDecode(
        File(AppConstants.curatedAssetPath).readAsStringSync(),
      ) as List<dynamic>).cast<Map<String, dynamic>>();
      for (final json in list) {
        expect(Station.fromJson(json).isValid, isTrue, reason: '$json');
      }
    });

    test('las miniaturas solo vienen de YouTube', () {
      expect(isYoutubeImageUrl('https://i.ytimg.com/vi/x/hq.jpg'), isTrue);
      expect(isYoutubeImageUrl('http://i.ytimg.com/vi/x/hq.jpg'), isFalse);
      expect(isYoutubeImageUrl('https://ytimg.com.malo.com/x'), isFalse);
      expect(isYoutubeImageUrl('https://maloytimg.com/x'), isFalse);
    });
  });

  test('los identificadores no pueden cambiar la dirección', () {
    expect(isValidStationId('rb_960e57c5-0601-11e8-ae97-52543be04c81'), isTrue);
    for (final id in ['rb_../json/stats', 'rb_a/b', 'rb_a?x', 'a b', '', 'ñ']) {
      expect(isValidStationId(id), isFalse, reason: id);
    }
    expect(
      const Song(videoId: "x');alert(1)//", title: 'a', artist: '').isValid,
      isFalse,
    );
  });

  test('cleanExternalText quita lo invisible y corta lo largo', () {
    expect(cleanExternalText('  Radio\u202E\u0000  Uno\n\t2 '), 'Radio Uno 2');
    expect(cleanExternalText('x' * 100000).length, 120);
    expect(cleanExternalText('👨‍👩‍👧 Familia'), '👨‍👩‍👧 Familia');
    expect(cleanExternalText('a😀', maxLength: 2), 'a');
  });

  group('registro', () {
    test('nombres', () {
      for (final ok in [
        'Ana',
        'María José',
        "O'Higgins",
        'Pérez-Luna',
        'Ma. Elena',
        'De la Cruz',
        'Ñusta',
        'Łukasz',
        '李明',
        'José  Luis ',
      ]) {
        expect(Validators.name(ok), isNull, reason: ok);
      }
      expect(Validators.name('  '), FieldError.required);
      expect(Validators.name('A'), FieldError.nameTooShort);
      expect(Validators.name('Abc' * 20), FieldError.nameTooLong);
      for (final bad in [
        'Ana3',
        '12345',
        'ana@correo.com',
        '<script>',
        'aaaa',
        'Ana😀',
        '-Ana',
        'Ana\u202Eana',
        r'{$ne: 1}',
      ]) {
        expect(Validators.name(bad), FieldError.nameInvalid, reason: bad);
      }
    });

    test('correo', () {
      for (final ok in [
        'ana@example.com',
        'a.b+c@sub.dominio.pe',
        ' A@B.PE ',
      ]) {
        expect(Validators.email(ok), isNull, reason: ok);
      }
      for (final bad in [
        'ana',
        'ana@',
        '@a.com',
        'ana@gmail',
        'ana@gmail.con',
        'a..b@x.com',
        '.a@x.com',
        'a b@x.com',
        'a@-x.com',
        'a@x.com\nbcc:b@x.com',
        '${'a' * 65}@x.com',
        'a@${'x' * 300}.com',
      ]) {
        expect(Validators.email(bad), FieldError.emailInvalid, reason: bad);
      }
    });

    test('edad', () {
      expect(Validators.age('13'), isNull);
      expect(Validators.age('120'), isNull);
      expect(Validators.age('12'), FieldError.ageTooYoung);
      for (final bad in ['0', '121', '-5', '18.5', 'veinte', '1e2', '٢٠']) {
        expect(Validators.age(bad), FieldError.ageInvalid, reason: bad);
      }
    });

    test('contraseña', () {
      FieldError? check(String value) => Validators.newPassword(
        value,
        personal: ['Ana María', 'Quispe', 'anita.q@example.com'],
      );
      expect(check('lluvia7verde'), isNull);
      expect(check('corta1'), FieldError.passwordTooShort);
      expect(check('solamenteletras'), FieldError.passwordNeedsLetterAndNumber);
      expect(check('90817263549'), FieldError.passwordNeedsLetterAndNumber);
      expect(check('quispe2026x'), FieldError.passwordTooEasy);
      expect(check('xxmaría2026'), FieldError.passwordTooEasy);
      expect(check('anita.q2026'), FieldError.passwordTooEasy);
      expect(check('abc1234567'), FieldError.passwordTooEasy);
      expect(check('aaaaaaaaa1'), FieldError.passwordTooEasy);
      expect(check('a1' * 80), FieldError.passwordTooLong);
    });

    test('un texto malicioso no cuelga las comprobaciones', () {
      final clock = Stopwatch()..start();
      Validators.name('a ' * 50000);
      Validators.email('${'a.' * 50000}@');
      Validators.email('a@${'a-' * 50000}');
      Validators.name("${'a' * 39}!");
      expect(clock.elapsedMilliseconds, lessThan(500));
    });
  });

  group('GuardedClient', () {
    const host = 'de1.api.radio-browser.info';
    var now = DateTime(2026, 12, 15, 12);
    GuardedClient create(
      Future<http.Response> Function(http.Request) handler, {
      RequestLimit limit = const RequestLimit(5, Duration(seconds: 10)),
      int maxBytes = 1000,
    }) => GuardedClient(
      allowedHosts: {host},
      inner: MockClient(handler),
      limit: limit,
      maxBytes: maxBytes,
      clock: () => now,
    );
    Uri url([String path = 'a']) => Uri.parse('https://$host/$path');
    final blocked = throwsA(isA<RequestBlockedException>());

    test('solo HTTPS y servidores conocidos', () async {
      final client = create((_) async => http.Response('', 200));
      expect(client.get(Uri.parse('http://$host/a')), blocked);
      expect(client.get(Uri.parse('https://malo.com/a')), blocked);
      expect((await client.get(url())).statusCode, 200);
    });

    test('frena una avalancha de peticiones', () async {
      var sent = 0;
      final client = create((_) async {
        sent++;
        return http.Response('', 200);
      });
      var refused = 0;
      for (var i = 0; i < 1000; i++) {
        try {
          await client.get(url('$i'));
        } on RequestBlockedException {
          refused++;
        }
      }
      expect((sent, refused), (5, 995));
      now = now.add(const Duration(seconds: 11));
      expect((await client.get(url('z'))).statusCode, 200);
    });

    test('dos peticiones iguales a la vez son una', () async {
      var sent = 0;
      final client = create((_) async {
        sent++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response('hola', 200);
      });
      final all = await Future.wait([
        for (var i = 0; i < 50; i++) client.get(url()),
      ]);
      expect(sent, 1);
      expect(all.every((response) => response.body == 'hola'), isTrue);
    });

    test('respeta Retry-After y descansa si el servidor falla', () async {
      var status = 429;
      var sent = 0;
      final client = create((_) async {
        sent++;
        return http.Response('', status, headers: {'retry-after': '30'});
      }, limit: const RequestLimit(100, Duration(seconds: 10)));
      expect((await client.get(url())).statusCode, 429);
      expect(client.get(url()), blocked);
      now = now.add(const Duration(seconds: 31));
      status = 500;
      for (var i = 0; i < 10; i++) {
        try {
          await client.get(url('$i'));
        } on RequestBlockedException {
          // Descansando.
        }
      }
      expect(sent, lessThanOrEqualTo(4));
    });

    test('corta las respuestas enormes aunque mientan el tamaño', () async {
      final client = create((_) async => http.Response('x' * 5000, 200));
      await expectLater(client.get(url()), blocked);
      final endless = GuardedClient(
        allowedHosts: {host},
        maxBytes: 1000,
        inner: MockClient.streaming(
          (request, body) async => http.StreamedResponse(
            Stream.periodic(Duration.zero, (_) => List.filled(100, 65)),
            200,
          ),
        ),
      );
      await expectLater(endless.get(url()), blocked);
    });
  });

  group('caché en disco', () {
    late Directory directory;
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('auralis_cache');
    });
    tearDown(() => directory.delete(recursive: true));

    test('guarda, lee y caduca', () async {
      final cache = FileCacheStore(directory);
      final saved = DateTime(2026, 12, 15, 10);
      await cache.write('clave', '{"ñ":"línea\n2"}', savedAt: saved);
      final entry = (await FileCacheStore(directory).read('clave'))!;
      expect(entry.body, '{"ñ":"línea\n2"}');
      const ttl = Duration(hours: 1);
      expect(
        entry.isFresh(saved.add(const Duration(minutes: 59)), ttl),
        isTrue,
      );
      expect(
        entry.isFresh(saved.add(const Duration(minutes: 61)), ttl),
        isFalse,
      );
      // Se atrasó la hora del teléfono.
      expect(entry.isFresh(saved.subtract(ttl), ttl), isFalse);
      expect(await cache.read('otra'), isNull);
    });

    test('un archivo dañado se ignora', () async {
      final cache = FileCacheStore(directory);
      await cache.write('clave', 'hola');
      final file = directory.listSync().whereType<File>().single;
      for (final garbage in ['', '{', 'null\nx', '{"k":"otra","t":1}\nx']) {
        file.writeAsStringSync(garbage);
        expect(await cache.read('clave'), isNull);
      }
      file.writeAsBytesSync([0xff, 0xfe, 0x00]);
      expect(await cache.read('clave'), isNull);
    });

    test('no crece sin límite', () async {
      final cache = FileCacheStore(directory, maxFiles: 10, maxBytes: 4000);
      for (var i = 0; i < 60; i++) {
        await cache.write('clave $i', 'x' * 100);
      }
      await cache.prune();
      expect(directory.listSync().length, lessThanOrEqualTo(10));
      await cache.write('enorme', 'x' * 5000);
      expect(await cache.read('enorme'), isNull);
    });
  });

  group('YouTube', () {
    late StorageService storage;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.create();
    });

    final song = {'id': 'abc', 'titulo': 'Motor y motivo', 'artista': 'G5'};

    test('con servidor propio la clave no sale del servidor', () async {
      final requests = <http.Request>[];
      final api = YoutubeApiService(
        storage: storage,
        apiKey: 'clave-secreta',
        proxyUrl: 'https://auralis.example.workers.dev',
        appToken: () async => 'prueba',
        identityHeaders: () async => {},
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'canciones': [
                song,
                {'id': '../x', 'titulo': 'malo'},
              ],
            }),
            200,
          );
        }),
      );
      final songs = await api.search('motor');
      expect(songs.map((s) => s.videoId), ['abc']);
      final request = requests.single;
      expect(request.url.host, 'auralis.example.workers.dev');
      expect(request.url.path, '/v1/search');
      expect('${request.url}${request.headers}', isNot(contains('secreta')));
      expect(request.headers['X-Firebase-AppCheck'], 'prueba');
      // Repetirla no gasta nada.
      await api.search('  MOTOR ');
      expect(requests, hasLength(1));
    });

    test('un teléfono no puede gastar el cupo de todos', () async {
      var sent = 0;
      final api = YoutubeApiService(
        storage: storage,
        proxyUrl: 'https://auralis.example.workers.dev',
        identityHeaders: () async => {},
        clock: () => DateTime(2026, 12, 15),
        client: MockClient((_) async {
          sent++;
          return http.Response(
            jsonEncode({
              'canciones': [song],
            }),
            200,
          );
        }),
      );
      var refused = 0;
      for (var i = 0; i < 100; i++) {
        try {
          await api.search('canción $i');
        } on YoutubeException catch (error) {
          expect(error.kind, YoutubeErrorKind.tooManySearches);
          refused++;
        }
      }
      expect(sent, AppConstants.youtubeSearchesPerDay);
      expect(refused, 100 - AppConstants.youtubeSearchesPerDay);
      // Lo ya buscado sigue funcionando.
      expect(await api.search('canción 1'), hasLength(1));
    });

    test('un servidor sin HTTPS se ignora', () {
      final api = YoutubeApiService(
        storage: storage,
        apiKey: '',
        proxyUrl: 'http://auralis.example.com',
        identityHeaders: () async => {},
      );
      expect(api.isConfigured, isFalse);
    });
  });
}
