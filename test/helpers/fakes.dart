import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/models/account.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/services/account_service.dart';
import 'package:auralis/services/audio_handler.dart';
import 'package:auralis/services/device_service.dart';

/// Reproductor falso que registra las llamadas sin usar plugins nativos.
class FakeRadioPlayer implements RadioPlayer {
  final StreamController<PlaybackStatus> _status = StreamController.broadcast();
  final StreamController<String?> _nowPlaying = StreamController.broadcast();
  final StreamController<String> _errors = StreamController.broadcast();
  final ValueNotifier<Duration?> _sleep = ValueNotifier(null);

  final List<Station> played = [];
  int pauses = 0;
  int stops = 0;

  /// Si es `true`, la próxima emisora falla al conectar.
  bool failNext = false;

  /// Emisoras que nunca conectan.
  final Set<String> dead = {};

  /// Si la última emisora se abrió con la opción de probar otra si falla.
  bool skipOnError = false;

  @override
  Stream<PlaybackStatus> get statusStream => _status.stream;
  @override
  Stream<String?> get nowPlayingStream => _nowPlaying.stream;
  @override
  Stream<String> get errorStream => _errors.stream;
  @override
  ValueListenable<Duration?> get sleepRemaining => _sleep;

  final StreamController<RadioSkip> _skips = StreamController.broadcast();
  @override
  Stream<RadioSkip> get skipStream => _skips.stream;

  /// Botón de la notificación, los auriculares o el auto.
  void emitSkip(RadioSkip skip) => _skips.add(skip);

  void emitNowPlaying(String? title) => _nowPlaying.add(title);

  @override
  Future<void> playStation(Station station, {bool skipOnError = false}) async {
    played.add(station);
    this.skipOnError = skipOnError;
    if (failNext || dead.contains(station.id)) {
      failNext = false;
      _errors.add('No se pudo conectar con ${station.nombre}.');
      _status.add(PlaybackStatus.idle);
    } else {
      _status.add(PlaybackStatus.playing);
    }
  }

  @override
  Future<void> pause() async {
    pauses++;
    _status.add(PlaybackStatus.paused);
  }

  @override
  Future<void> resume() async => _status.add(PlaybackStatus.playing);

  @override
  Future<void> stopPlayback() async {
    stops++;
    _sleep.value = null;
    _status.add(PlaybackStatus.idle);
  }

  @override
  void setSleepTimer(Duration duration) => _sleep.value = duration;

  @override
  void cancelSleepTimer() => _sleep.value = null;
}

/// Catálogo curado de ejemplo (sin logos, para no hacer peticiones de red en
/// las pruebas de interfaz).
const List<Map<String, Object>> sampleCurated = [
  {
    'id': 'pe_rpp_lima',
    'nombre': 'RPP Noticias',
    'frecuencia': '89.7 FM',
    'region': 'Lima',
    'genero': 'Noticias',
    'url_stream': 'https://example.com/rpp',
    'url_logo': '',
    'es_destacada': true,
  },
  {
    'id': 'pe_moda_lima',
    'nombre': 'Radio Moda',
    'frecuencia': '97.3 FM',
    'region': 'Lima',
    'genero': 'Urbano',
    'url_stream': 'https://example.com/moda',
    'url_logo': '',
    'es_destacada': false,
  },
  {
    'id': 'pe_yaravi_arequipa',
    'nombre': 'Radio Yaraví',
    'frecuencia': '',
    'region': 'Arequipa',
    'genero': 'Noticias',
    'url_stream': 'https://example.com/yaravi',
    'url_logo': '',
    'es_destacada': false,
  },
];

/// Respuesta de Radio Browser de ejemplo: una emisora nueva y un duplicado
/// de RPP que debe descartarse al unir catálogos.
const List<Map<String, Object>> sampleRadioBrowser = [
  {
    'stationuuid': 'aaaa-1111',
    'name': 'Radio Salkantay 101.5 FM',
    'url': 'https://example.com/salkantay',
    'url_resolved': '',
    'favicon': '',
    'tags': 'cumbia peruana,tropical',
    'state': 'Cusco',
  },
  {
    'stationuuid': 'bbbb-2222',
    'name': 'Radio RPP Noticias',
    'url': 'https://example.com/rpp-otro',
    'url_resolved': '',
    'favicon': '',
    'tags': 'news',
    'state': 'Lima',
  },
];

/// Radios de Estados Unidos en Radio Browser.
const List<Map<String, Object>> sampleRadioBrowserUS = [
  {
    'stationuuid': 'us-1111',
    'name': 'KEXP 90.3 FM',
    'url': 'https://example.com/kexp',
    'url_resolved': '',
    'favicon': '',
    'tags': 'alternative,indie,rock',
    'state': 'WASHINGTON',
    'countrycode': 'US',
  },
  {
    'stationuuid': 'us-2222',
    'name': 'WQXR Classical',
    'url': 'https://example.com/wqxr',
    'url_resolved': '',
    'favicon': '',
    'tags': 'classical,orchestra',
    'state': 'New York',
    'countrycode': 'US',
  },
];

/// Respuesta de `/json/countries` (Radio Browser repite algunos países).
const List<Map<String, Object>> sampleCountries = [
  {'name': 'Peru', 'iso_3166_1': 'PE', 'stationcount': 420},
  {
    'name': 'The United States Of America',
    'iso_3166_1': 'US',
    'stationcount': 6000,
  },
  {'name': 'United States', 'iso_3166_1': 'US', 'stationcount': 12},
  {'name': 'Mexico', 'iso_3166_1': 'MX', 'stationcount': 900},
  {'name': 'Tiny Island', 'iso_3166_1': 'TI', 'stationcount': 2},
];

/// Cliente HTTP falso: sirve el catálogo curado y las respuestas de Radio
/// Browser indicadas (radios del Perú, de EE. UU. y la lista de países);
/// devuelve 503 si se pasa `null`. Anota los países pedidos.
http.Client fakeHttpClient({
  List<Map<String, Object>>? curated = sampleCurated,
  List<Map<String, Object>>? radioBrowser = sampleRadioBrowser,
  List<Map<String, Object>>? countries = sampleCountries,
  List<String>? requestedCountries,
  String? blocklist,
  int germanStations = 0,
}) {
  return MockClient((request) async {
    final url = request.url.toString();
    if (url == AppConstants.curatedJsonUrl) {
      return curated == null ? http.Response('', 503) : _json(curated);
    }
    if (url == AppConstants.blocklistUrl && blocklist != null) {
      return http.Response(blocklist, 200);
    }
    if (request.url.path.startsWith('/json/stations/byuuid/')) {
      final uuid = request.url.pathSegments.last;
      final matches = (radioBrowser ?? const [])
          .where((station) => station['stationuuid'] == uuid)
          .toList();
      return _json(matches);
    }
    if (request.url.path == '/json/stations/search') {
      if (radioBrowser == null) return http.Response('', 503);
      final country = request.url.queryParameters['countrycode'];
      requestedCountries?.add(country ?? '');
      if (country == 'DE') {
        // Catálogo grande, que se descarga por partes o se busca por nombre.
        final params = request.url.queryParameters;
        final name = params['name']?.toLowerCase() ?? '';
        return _json(
          [
                for (var i = 0; i < germanStations; i++)
                  if ('sender $i'.contains(name))
                    {
                      'stationuuid': 'de$i',
                      'name': 'Sender $i',
                      'url': 'https://de.example/$i',
                      'countrycode': 'DE',
                      'state': 'SN',
                      'tags': 'rock',
                    },
              ]
              .skip(int.parse(params['offset'] ?? '0'))
              .take(int.parse(params['limit']!))
              .toList(),
        );
      }
      final name = request.url.queryParameters['name']?.toLowerCase();
      if (country == null && name != null) {
        // «Todo el mundo»: solo se encuentra buscando la frase exacta.
        return _json([
          for (final (code, uuid) in const [('BO', 'bo-1'), ('CL', 'cl-1')])
            if ('radio folklorica uyuni'.contains(name))
              {
                'stationuuid': uuid,
                'name': 'Radio Folklorica Uyuni',
                'url': 'https://example.com/$uuid',
                'countrycode': code,
                'tags': 'folk',
              },
        ]);
      }
      return _json(switch (country) {
        null => [
          for (var i = 0; i < 500; i++)
            {
              'stationuuid': 'world$i',
              'name': 'World $i',
              'url': 'https://world.example/$i',
              'countrycode': 'GB',
              'state': 'London',
            },
        ],
        'PE' => radioBrowser,
        'US' => sampleRadioBrowserUS,
        _ => const <Object>[],
      });
    }
    if (request.url.path == '/json/countries') {
      return countries == null ? http.Response('', 503) : _json(countries);
    }
    return http.Response('', 404);
  });
}

http.Response _json(Object body, [int statusCode = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  statusCode,
  headers: {'content-type': 'application/json'},
);

/// Teléfono falso: país, nombres de países y dictado por voz sin Android.
class FakeDeviceService extends DeviceService {
  FakeDeviceService({this.countryCode = 'PE'});

  /// País donde «está» el teléfono.
  String? countryCode;

  /// Lo que «dice» el usuario; `null` si cancela.
  String? voiceText;

  /// `false` simula un teléfono sin reconocimiento de voz.
  bool voiceAvailable = true;

  final List<({String language, String prompt})> listens = [];

  @override
  Future<String?> country() async => countryCode;

  @override
  Future<Map<String, String>> countryNames(String language) async =>
      switch (language) {
        'en' => const {'PE': 'Peru', 'US': 'United States', 'MX': 'Mexico'},
        'pt' => const {'PE': 'Peru', 'US': 'Estados Unidos', 'MX': 'México'},
        _ => const {'PE': 'Perú', 'US': 'Estados Unidos', 'MX': 'México'},
      };

  @override
  bool get supportsVoiceSearch => true;

  @override
  Future<String?> listen({
    required String language,
    required String prompt,
  }) async {
    listens.add((language: language, prompt: prompt));
    if (!voiceAvailable) throw const VoiceSearchUnavailable();
    return voiceText;
  }
}

/// Cuenta de Google y nube falsas: guardan todo en memoria.
class FakeAccountService implements AccountService {
  final StreamController<AccountUser?> _users =
      StreamController<AccountUser?>.broadcast();
  final Map<String, StreamController<CloudLibrary?>> _libraryWatchers = {};

  AccountUser? _current;

  /// La cuenta que se elige en el selector de Google; `null`: se cierra sin
  /// elegir.
  AccountUser? nextUser = AccountUser(
    uid: 'uid-ana',
    email: 'ana@example.com',
    displayName: 'Ana María Quispe Rojas',
    photoUrl: 'https://example.com/ana.jpg',
    createdAt: DateTime(2026, 11, 3),
  );

  /// Error que se lanza al iniciar sesión en lugar de iniciarla.
  AccountException? signInError;

  final Map<String, UserProfile> profiles = {};

  /// Biblioteca guardada de cada cuenta, tal como se sube a Firestore.
  final Map<String, String> libraries = {};
  int libraryUploads = 0;
  bool signedOut = false;

  /// Simula un cambio hecho desde otro teléfono.
  void changeFromOtherPhone(String uid, CloudLibrary library) {
    libraries[uid] = library.encode();
    _libraryWatchers[uid]?.add(library);
  }

  @override
  Stream<AccountUser?> get userChanges => _users.stream;

  @override
  AccountUser? get currentUser => _current;

  @override
  Future<AccountUser?> signInWithGoogle() async {
    final error = signInError;
    if (error != null) throw error;
    final user = nextUser;
    if (user == null) return null;
    _current = user;
    _users.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    _current = null;
    _users.add(null);
  }

  /// Contraseña de cada correo registrado.
  final Map<String, String> passwords = {};
  bool emailConfirmed = false;
  int verificationsSent = 0;
  final List<String> resets = [];

  AccountUser _emailUser(String email) => AccountUser(
    uid: 'uid-$email',
    email: email,
    emailVerified: emailConfirmed,
    usesPassword: true,
  );

  @override
  Future<AccountUser> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (signInError case final error?) throw error;
    if (passwords.containsKey(email)) {
      throw const AccountException(AccountError.emailInUse);
    }
    passwords[email] = password;
    verificationsSent++;
    // Como Firebase: avisa de la cuenta nueva antes de tener el nombre.
    _users.add(_emailUser(email));
    await Future<void>.delayed(Duration.zero);
    return _current = _emailUser(email);
  }

  @override
  Future<AccountUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (passwords[email] != password) {
      throw const AccountException(AccountError.wrongCredentials);
    }
    return _current = _emailUser(email);
  }

  @override
  Future<void> sendEmailVerification() async => verificationsSent++;

  @override
  Future<void> sendPasswordReset(String email) async => resets.add(email);

  @override
  Future<AccountUser?> reloadUser() async {
    final user = _current;
    return user == null || !user.usesPassword
        ? user
        : _current = _emailUser(user.email);
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    final user = _current;
    if (user == null) return;
    if (user.usesPassword && passwords[user.email] != password) {
      throw const AccountException(AccountError.wrongCredentials);
    }
    profiles.remove(user.uid);
    libraries.remove(user.uid);
    _current = null;
    _users.add(null);
  }

  @override
  Future<UserProfile?> loadProfile(String uid) async => profiles[uid];

  @override
  Future<void> saveProfile(AccountUser user, UserProfile profile) async {
    profiles[user.uid] = profile;
  }

  @override
  Future<CloudLibrary?> loadLibrary(String uid) async =>
      CloudLibrary.decode(libraries[uid]);

  @override
  Future<void> saveLibrary(String uid, CloudLibrary library) async {
    libraryUploads++;
    libraries[uid] = library.encode();
    // Como Firestore, la escucha también recibe los cambios propios.
    _libraryWatchers[uid]?.add(library);
  }

  @override
  Stream<CloudLibrary?> watchLibrary(String uid) {
    final watcher = _libraryWatchers.putIfAbsent(
      uid,
      StreamController<CloudLibrary?>.broadcast,
    );
    return Stream.multi((controller) {
      controller.add(CloudLibrary.decode(libraries[uid]));
      final subscription = watcher.stream.listen(controller.add);
      controller.onCancel = subscription.cancel;
    });
  }
}
