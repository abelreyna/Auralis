import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auralis/core/constants.dart';
import 'package:auralis/models/account.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/providers/music_provider.dart';
import 'package:auralis/services/account_service.dart';
import 'package:auralis/services/audio_handler.dart';
import 'package:auralis/services/device_service.dart';
import 'package:auralis/services/music_catalog_service.dart';
import 'package:auralis/services/music_video_controller.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:auralis/services/youtube_api_service.dart';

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

  @override
  Stream<PlaybackStatus> get statusStream => _status.stream;
  @override
  Stream<String?> get nowPlayingStream => _nowPlaying.stream;
  @override
  Stream<String> get errorStream => _errors.stream;
  @override
  ValueListenable<Duration?> get sleepRemaining => _sleep;

  void emitNowPlaying(String? title) => _nowPlaying.add(title);

  @override
  Future<void> playStation(Station station) async {
    played.add(station);
    if (failNext) {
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
  int germanStations = 0,
}) {
  return MockClient((request) async {
    final url = request.url.toString();
    if (url == AppConstants.curatedJsonUrl) {
      return curated == null ? http.Response('', 503) : _json(curated);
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
      return _json(switch (country) {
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

// -----------------------------------------------------------------------------
// Música
// -----------------------------------------------------------------------------

/// Reproductor de video falso: registra las órdenes y deja emitir estados.
class FakeMusicVideoController implements MusicVideoController {
  final StreamController<VideoState> _states = StreamController.broadcast();

  final List<String> loaded = [];
  final List<String> playlists = [];
  int plays = 0;
  int pauses = 0;
  int stops = 0;
  int nexts = 0;
  int replays = 0;
  int previouses = 0;
  bool? shuffle;
  bool? loop;

  @override
  VideoInfo? currentVideo;

  void emit(VideoState state) => _states.add(state);

  @override
  Stream<VideoState> get stateStream => _states.stream;

  @override
  void loadVideo(String videoId) {
    loaded.add(videoId);
    currentVideo = VideoInfo(videoId: videoId);
  }

  @override
  void loadPlaylist(String playlistId, {bool shuffle = false}) {
    playlists.add(playlistId);
    this.shuffle = shuffle;
  }

  @override
  void play() => plays++;
  @override
  void pause() => pauses++;
  @override
  void stop() => stops++;
  @override
  void replay() => replays++;
  @override
  void nextVideo() => nexts++;
  @override
  void previousVideo() => previouses++;
  @override
  void setShuffle(bool shuffle) => this.shuffle = shuffle;
  @override
  void setLoop(bool loop) => this.loop = loop;

  @override
  Widget buildView() =>
      const ColoredBox(key: videoViewKey, color: Color(0xFF000000));

  /// Para encontrar el video falso en las pruebas de widgets.
  static const Key videoViewKey = ValueKey('video-falso');

  @override
  void dispose() => _states.close();
}

/// Video de la API de YouTube (`videos.list`) de ejemplo.
Map<String, Object> youtubeVideo(
  String id,
  String title,
  String channel, {
  String duration = 'PT3M30S',
  bool embeddable = true,
  List<String>? allowedIn,
  List<String>? blockedIn,
}) => {
  'id': id,
  'snippet': {
    'title': title,
    'channelTitle': channel,
    'thumbnails': {
      'high': {'url': 'https://i.ytimg.com/vi/$id/hqdefault.jpg'},
    },
  },
  'contentDetails': {
    'duration': duration,
    if (allowedIn != null || blockedIn != null)
      'regionRestriction': {'allowed': ?allowedIn, 'blocked': ?blockedIn},
  },
  'status': {'embeddable': embeddable},
};

final List<Map<String, Object>> sampleVideos = [
  youtubeVideo(
    'vid_motor',
    'Grupo 5 - Motor y Motivo (Video Oficial)',
    'Grupo 5',
    duration: 'PT4M5S',
  ),
  youtubeVideo(
    'vid_paloma',
    'Agua Marina - Paloma Ajena',
    'Agua Marina - Topic',
    duration: 'PT3M58S',
  ),
  youtubeVideo(
    'vid_bloqueado',
    'Video que no se puede insertar',
    'Otro canal',
    embeddable: false,
  ),
];

/// API de YouTube falsa: cada búsqueda devuelve [searchIds] y registra las
/// peticiones para contar el cupo gastado.
class FakeYoutube {
  FakeYoutube({List<Map<String, Object>>? videos})
    : videos = {
        for (final video in videos ?? sampleVideos)
          video['id']! as String: video,
      };

  final Map<String, Map<String, Object>> videos;
  final List<http.Request> requests = [];

  /// Ids que devuelve la búsqueda; por defecto, todos los videos.
  List<String>? searchIds;

  /// Videos de cada playlist; las que no están aquí traen todos los videos.
  final Map<String, List<String>> playlistVideos = {};

  /// Playlists que YouTube no encuentra (borradas o privadas).
  final Set<String> missingPlaylists = {};

  /// Respuesta de error que se devuelve en lugar de los datos.
  http.Response? failure;

  int count(String endpoint) =>
      requests.where((r) => r.url.path == '/youtube/v3/$endpoint').length;

  http.Client get client => MockClient((request) async {
    requests.add(request);
    final failure = this.failure;
    if (failure != null) return failure;
    switch (request.url.path) {
      case '/youtube/v3/search':
        return _json({
          'items': [
            for (final id in searchIds ?? videos.keys)
              {
                'id': {'kind': 'youtube#video', 'videoId': id},
              },
          ],
        });
      case '/youtube/v3/playlistItems':
        final playlistId = request.url.queryParameters['playlistId']!;
        if (missingPlaylists.contains(playlistId)) {
          return _json({
            'error': {
              'code': 404,
              'errors': [
                {'reason': 'playlistNotFound'},
              ],
            },
          }, 404);
        }
        return _json({
          'items': [
            for (final id in playlistVideos[playlistId] ?? videos.keys)
              {
                'contentDetails': {'videoId': id},
              },
          ],
        });
      case '/youtube/v3/videos':
        final ids = request.url.queryParameters['id']!.split(',');
        return _json({
          'items': [for (final id in ids) ?videos[id]],
        });
    }
    return http.Response('', 404);
  });

  static http.Response quotaExceeded() => _json({
    'error': {
      'code': 403,
      'errors': [
        {'reason': 'quotaExceeded', 'domain': 'youtube.quota'},
      ],
    },
  }, 403);
}

/// Mixes de ejemplo: uno con dos playlists de YouTube y otro que usa
/// búsqueda.
const List<Map<String, Object>> sampleMixes = [
  {
    'id': 'mix_cumbia',
    'titulo': 'Cumbia peruana',
    'descripcion': 'Grupo 5, Agua Marina y más',
    'color': '#FF8A3D',
    'fuentes': ['PLcumbia'],
    'playlist_id': 'PLnectar',
    'consulta': 'cumbia peruana',
  },
  {
    'id': 'mix_salsa',
    'titulo': 'Salsa para bailar',
    'descripcion': 'Clásicos y salsa romántica',
    'color': '#FF4D6D',
    'playlist_id': '',
    'consulta': 'salsa clásica',
  },
];

/// Sirve [mixes] como `musica_peru.json` de GitHub (503 si es `null`).
http.Client fakeMixesClient({List<Map<String, Object>>? mixes = sampleMixes}) =>
    MockClient((request) async {
      if (request.url.toString() == AppConstants.musicCatalogUrl) {
        return mixes == null ? http.Response('', 503) : _json(mixes);
      }
      return http.Response('', 404);
    });

/// Servicio de YouTube con la API falsa y sin el canal nativo de identidad.
YoutubeApiService fakeYoutubeService(
  StorageService storage,
  FakeYoutube youtube, {
  String apiKey = 'clave-de-prueba',
  DateTime Function()? clock,
}) => YoutubeApiService(
  storage: storage,
  client: youtube.client,
  apiKey: apiKey,
  identityHeaders: () async => const {'X-Android-Package': 'com.prueba'},
  clock: clock,
);

MusicProvider createMusicProvider({
  required StorageService storage,
  required FakeYoutube youtube,
  required FakeMusicVideoController video,
  String apiKey = 'clave-de-prueba',
  Random? random,
}) => MusicProvider(
  youtube: fakeYoutubeService(storage, youtube, apiKey: apiKey),
  catalog: MusicCatalogService(storage: storage, client: fakeMixesClient()),
  storage: storage,
  video: video,
  random: random,
);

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
