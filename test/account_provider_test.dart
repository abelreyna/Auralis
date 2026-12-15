import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:auralis/models/account.dart';
import 'package:auralis/models/playlist.dart';
import 'package:auralis/models/song.dart';
import 'package:auralis/models/station_model.dart';
import 'package:auralis/providers/account_provider.dart';
import 'package:auralis/providers/music_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/account_service.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

const _songA = Song(videoId: 'a', title: 'Canción A', artist: 'Artista');
const _songB = Song(videoId: 'b', title: 'Canción B', artist: 'Artista');
const _songC = Song(videoId: 'c', title: 'Canción C', artist: 'Artista');

Station _station(String id) => Station(
  id: id,
  nombre: 'Radio $id',
  urlStream: 'https://example.com/$id.mp3',
);

/// Deja pasar los avisos de la cuenta y de la nube.
Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;
  late RadioProvider radio;
  late MusicProvider music;
  late FakeAccountService cloud;
  late AccountProvider account;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    radio = RadioProvider(
      api: RadioApiService(storage: storage, client: fakeHttpClient()),
      storage: storage,
      player: FakeRadioPlayer(),
      device: FakeDeviceService(),
    );
    music = createMusicProvider(
      storage: storage,
      youtube: FakeYoutube(),
      video: FakeMusicVideoController(),
    );
    cloud = FakeAccountService();
    account = AccountProvider(
      service: cloud,
      radio: radio,
      music: music,
      uploadDelay: Duration.zero,
    )..start();
    addTearDown(account.dispose);
  });

  group('CloudLibrary', () {
    test('al juntar no se pierde nada de la nube ni del teléfono', () {
      final cloudLibrary = CloudLibrary(
        playlists: const [
          Playlist(id: 'p1', name: 'Fiesta', songs: [_songA]),
          Playlist(id: 'p2', name: 'Viaje', songs: [_songB]),
        ],
        favorites: [_station('r1')],
      );
      final local = CloudLibrary(
        playlists: const [
          Playlist(id: 'p1', name: 'Fiesta', songs: [_songA, _songC]),
          Playlist(id: 'p3', name: 'Solo aquí'),
        ],
        favorites: [_station('r2'), _station('r1')],
      );

      final merged = CloudLibrary.merge(cloud: cloudLibrary, local: local);

      expect(merged.playlists.map((p) => p.id), ['p1', 'p2', 'p3']);
      expect(merged.playlists.first.songs, [_songA, _songC]);
      expect(merged.favorites.map((s) => s.id), ['r1', 'r2']);
      // Se guarda como texto y se lee igual.
      expect(CloudLibrary.decode(merged.encode())!.encode(), merged.encode());
    });

    test('un texto dañado no rompe la app', () {
      expect(CloudLibrary.decode('{no es json'), isNull);
      expect(CloudLibrary.decode(null), isNull);
    });

    test('el nombre de Google se separa en nombre y apellido', () {
      final profile = UserProfile.fromGoogleName('Ana María Quispe');
      expect(profile.firstName, 'Ana');
      expect(profile.lastName, 'María Quispe');
      expect(UserProfile.fromGoogleName(null).fullName, '');
    });
  });

  test('sin la configuración de Firebase no hay cuenta', () {
    final disabled = AccountProvider(service: null, radio: radio, music: music)
      ..start();
    addTearDown(disabled.dispose);
    expect(disabled.isAvailable, isFalse);
    expect(disabled.isSignedIn, isFalse);
  });

  test('al iniciar sesión se crea el perfil y se juntan los datos', () async {
    // En el teléfono: una playlist y una favorita.
    await music.createPlaylist('Del teléfono', firstSong: _songC);
    await radio.toggleFavorite(_station('r2'));
    // En la cuenta: lo guardado desde otro teléfono.
    cloud.libraries['uid-ana'] = CloudLibrary(
      playlists: const [
        Playlist(id: 'p1', name: 'De la nube', songs: [_songA]),
      ],
      favorites: [_station('r1')],
    ).encode();

    expect(await account.signIn(), isTrue);
    await settle();

    expect(account.isSignedIn, isTrue);
    expect(account.profile.firstName, 'Ana');
    expect(account.profile.lastName, 'María Quispe Rojas');
    expect(cloud.profiles['uid-ana']!.firstName, 'Ana');
    expect(account.syncStatus, SyncStatus.synced);

    expect(music.playlists.map((p) => p.name), ['De la nube', 'Del teléfono']);
    expect(radio.favoriteStations.map((s) => s.id), ['r1', 'r2']);
    final saved = CloudLibrary.decode(cloud.libraries['uid-ana'])!;
    expect(saved.playlists, hasLength(2));
    expect(saved.favorites, hasLength(2));
  });

  test('si se cierra el selector de Google no pasa nada', () async {
    cloud.nextUser = null;
    expect(await account.signIn(), isFalse);
    expect(account.isSignedIn, isFalse);
  });

  test('los errores de Google llegan a la pantalla', () async {
    cloud.signInError = const AccountException(AccountError.network);
    expect(account.signIn(), throwsA(isA<AccountException>()));
  });

  test('los cambios del teléfono se suben a la cuenta', () async {
    await account.signIn();
    await settle();
    final uploads = cloud.libraryUploads;

    await music.createPlaylist('Nueva', firstSong: _songB);
    await radio.toggleFavorite(_station('r9'));
    await settle();

    expect(cloud.libraryUploads, greaterThan(uploads));
    final saved = CloudLibrary.decode(cloud.libraries['uid-ana'])!;
    expect(saved.playlists.single.name, 'Nueva');
    expect(saved.favorites.single.id, 'r9');
  });

  test('los cambios de otro teléfono llegan solos', () async {
    await account.signIn();
    await settle();

    cloud.changeFromOtherPhone(
      'uid-ana',
      CloudLibrary(
        playlists: const [
          Playlist(id: 'p7', name: 'Del otro', songs: [_songA]),
        ],
        favorites: [_station('r5')],
      ),
    );
    await settle();

    expect(music.playlists.single.name, 'Del otro');
    expect(radio.favoriteStations.single.id, 'r5');
    // Y quedan guardados en este teléfono.
    expect(storage.getPlaylists().single.name, 'Del otro');
  });

  test('el nombre y la foto se pueden cambiar', () async {
    await account.signIn();
    await settle();

    await account.updateProfile(firstName: '  Anita  ', lastName: 'Quispe');
    expect(account.displayName, 'Anita Quispe');
    expect(cloud.profiles['uid-ana']!.firstName, 'Anita');

    await account.setCustomPhoto(Uint8List.fromList([1, 2, 3]));
    expect(account.customPhoto, [1, 2, 3]);
    expect(cloud.profiles['uid-ana']!.customPhoto, isNotNull);

    await account.useGooglePhoto();
    expect(account.customPhoto, isNull);
    expect(account.googlePhotoUrl, 'https://example.com/ana.jpg');
  });

  test('al cerrar sesión se puede quitar todo del teléfono', () async {
    await account.signIn();
    await settle();
    await music.createPlaylist('Mía', firstSong: _songA);
    await settle();

    await account.signOut(clearDevice: true);
    await settle();

    expect(account.isSignedIn, isFalse);
    expect(cloud.signedOut, isTrue);
    expect(music.playlists, isEmpty);
    // En la cuenta sigue.
    expect(
      CloudLibrary.decode(cloud.libraries['uid-ana'])!.playlists,
      hasLength(1),
    );
  });

  test('al cerrar sesión se puede dejar todo en el teléfono', () async {
    await account.signIn();
    await settle();
    await music.createPlaylist('Mía', firstSong: _songA);
    await settle();

    await account.signOut();
    await settle();
    expect(music.playlists, hasLength(1));

    // Ya sin sesión, los cambios no se suben.
    final uploads = cloud.libraryUploads;
    await music.createPlaylist('Otra');
    await settle();
    expect(cloud.libraryUploads, uploads);
  });

  test('eliminar la cuenta borra lo guardado en la nube', () async {
    await account.signIn();
    await settle();
    await music.createPlaylist('Mía', firstSong: _songA);
    await settle();

    await account.deleteAccount();
    await settle();

    expect(account.isSignedIn, isFalse);
    expect(cloud.libraries, isEmpty);
    expect(cloud.profiles, isEmpty);
    // Lo del teléfono se queda.
    expect(music.playlists, hasLength(1));
  });

  group('cuenta con correo', () {
    Future<void> register() => account.register(
      firstName: ' Ana  María ',
      lastName: 'Quispe',
      email: ' Ana@Example.com ',
      age: 28,
      password: 'lluvia7verde',
    );

    test('guarda el perfil completo y espera la confirmación', () async {
      await music.createPlaylist('Fiesta', firstSong: _songA);
      await register();
      await settle();
      const uid = 'uid-ana@example.com';
      expect(account.isSignedIn, isTrue);
      expect(account.needsVerification, isTrue);
      expect(account.syncStatus, SyncStatus.unverified);
      final saved = cloud.profiles[uid]!;
      expect(
        (saved.firstName, saved.lastName, saved.age),
        ('Ana María', 'Quispe', 28),
      );
      // Nada de la biblioteca sube hasta confirmar el correo.
      expect(cloud.libraries, isEmpty);
      await music.createPlaylist('Otra', firstSong: _songB);
      await settle();
      expect(cloud.libraries, isEmpty);

      expect(await account.checkVerification(), isFalse);
      cloud.emailConfirmed = true;
      expect(await account.checkVerification(), isTrue);
      await settle();
      expect(account.syncStatus, SyncStatus.synced);
      expect(
        CloudLibrary.decode(cloud.libraries[uid])!.playlists,
        hasLength(2),
      );
      expect(account.profile.age, 28);
    });

    test('un dato falso no llega al servidor', () async {
      Future<void> attempt({
        String firstName = 'Ana',
        String email = 'ana@example.com',
        int age = 28,
        String password = 'lluvia7verde',
      }) => account.register(
        firstName: firstName,
        lastName: 'Quispe',
        email: email,
        age: age,
        password: password,
      );
      await expectLater(attempt(firstName: '123'), throwsArgumentError);
      await expectLater(attempt(email: 'ana'), throwsArgumentError);
      await expectLater(attempt(age: 5), throwsArgumentError);
      await expectLater(attempt(password: 'quispe12345'), throwsArgumentError);
      expect(cloud.passwords, isEmpty);
      expect(account.busy, isFalse);
    });

    test('el mensaje de confirmación no se puede pedir sin parar', () async {
      await register();
      for (var i = 0; i < 20; i++) {
        await account.resendVerification();
      }
      expect(cloud.verificationsSent, 1);
    });

    test('para eliminarla hace falta la contraseña', () async {
      cloud.emailConfirmed = true;
      await register();
      await settle();
      await expectLater(
        account.deleteAccount(password: 'otra'),
        throwsA(isA<AccountException>()),
      );
      expect(account.isSignedIn, isTrue);
      expect(cloud.profiles, isNotEmpty);
      await account.deleteAccount(password: 'lluvia7verde');
      expect(account.isSignedIn, isFalse);
      expect(cloud.profiles, isEmpty);
    });
  });

  test('una biblioteca que no cabe en la cuenta no se sube', () async {
    await account.signIn();
    await settle();
    final uploads = cloud.libraryUploads;
    await music.replacePlaylists([
      for (var p = 0; p < 20; p++)
        Playlist(
          id: 'p$p',
          name: 'P$p',
          songs: [
            for (var i = 0; i < 1000; i++)
              Song(videoId: 'v${p}_$i', title: 'Canción $i', artist: 'Artista'),
          ],
        ),
    ]);
    music.onLibraryChanged!();
    await settle();
    expect(account.syncStatus, SyncStatus.full);
    expect(cloud.libraryUploads, uploads);
  });
}
