import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:auralis/main.dart' show linkPlayers;
import 'package:auralis/models/music_mix.dart';
import 'package:auralis/models/song.dart';
import 'package:auralis/providers/music_provider.dart';
import 'package:auralis/providers/radio_provider.dart';
import 'package:auralis/services/music_video_controller.dart';
import 'package:auralis/services/radio_api_service.dart';
import 'package:auralis/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

const _songs = [
  Song(videoId: 'a', title: 'Canción A', artist: 'Artista'),
  Song(videoId: 'b', title: 'Canción B', artist: 'Artista'),
  Song(videoId: 'c', title: 'Canción C', artist: 'Artista'),
];

/// Deja pasar los eventos del reproductor falso.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;
  late FakeYoutube youtube;
  late FakeMusicVideoController video;

  MusicProvider create({String apiKey = 'clave-de-prueba', Random? random}) =>
      createMusicProvider(
        storage: storage,
        youtube: youtube,
        video: video,
        apiKey: apiKey,
        random: random,
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    youtube = FakeYoutube();
    video = FakeMusicVideoController();
  });

  group('playlists', () {
    test('crear, agregar, reordenar, quitar, renombrar y eliminar', () async {
      final music = create();
      final playlist = await music.createPlaylist(
        '  Para bailar ',
        firstSong: _songs[0],
      );
      expect(playlist.name, 'Para bailar');

      expect(await music.addToPlaylist(playlist.id, _songs[1]), isTrue);
      expect(await music.addToPlaylist(playlist.id, _songs[2]), isTrue);
      // La misma canción no se repite.
      expect(await music.addToPlaylist(playlist.id, _songs[1]), isFalse);

      List<String> ids() =>
          music.playlistById(playlist.id)!.songs.map((s) => s.videoId).toList();
      expect(ids(), ['a', 'b', 'c']);

      // newIndex es la posición final, como en onReorderItem.
      await music.reorderPlaylist(playlist.id, 0, 2);
      expect(ids(), ['b', 'c', 'a']);
      await music.reorderPlaylist(playlist.id, 2, 0);
      expect(ids(), ['a', 'b', 'c']);

      await music.removeFromPlaylist(playlist.id, 1);
      expect(ids(), ['a', 'c']);

      await music.renamePlaylist(playlist.id, 'Cumbias');
      await music.renamePlaylist(playlist.id, '   ');
      expect(music.playlistById(playlist.id)!.name, 'Cumbias');

      // Se guardan en el teléfono.
      final reopened = create();
      expect(reopened.playlists.single.name, 'Cumbias');
      expect(reopened.playlists.single.songs.map((s) => s.videoId), ['a', 'c']);

      await music.deletePlaylist(playlist.id);
      expect(music.playlists, isEmpty);
      expect(create().playlists, isEmpty);
    });

    test('un nombre vacío se llama «Mi playlist»', () async {
      final playlist = await create().createPlaylist('');
      expect(playlist.name, 'Mi playlist');
      expect(playlist.songs, isEmpty);
    });
  });

  group('cola', () {
    test('avanza sola y se pausa al terminar la lista', () async {
      final music = create();
      music.playSongs(_songs, start: 1, title: 'Prueba');
      expect(music.current, _songs[1]);
      expect(music.status, MusicStatus.loading);
      expect(video.loaded, ['b']);

      video.emit(VideoState.playing);
      await settle();
      expect(music.status, MusicStatus.playing);
      expect(music.recentSongs, [_songs[1]]);

      video.emit(VideoState.ended);
      await settle();
      expect(music.current, _songs[2]);
      expect(video.loaded, ['b', 'c']);
      expect(music.hasNext, isFalse);

      video.emit(VideoState.ended);
      await settle();
      expect(music.status, MusicStatus.paused);
      expect(video.loaded, ['b', 'c']);
    });

    test('siguiente y anterior', () async {
      final music = create();
      music.playSongs(_songs, title: 'Prueba');
      expect(music.hasPrevious, isFalse);
      music.previous();
      expect(video.loaded, ['a']);

      music
        ..next()
        ..next()
        ..next();
      expect(video.loaded, ['a', 'b', 'c']);
      music.previous();
      expect(music.current, _songs[1]);
      music.playAt(0);
      expect(music.current, _songs[0]);
    });

    test(
      'repetir: la lista vuelve al inicio y una canción se repite',
      () async {
        final music = create();
        music
          ..playSongs(_songs, start: 2, title: 'Prueba')
          ..cycleRepeat();
        expect(music.repeat, MusicRepeat.all);
        expect(music.hasNext, isTrue);

        video.emit(VideoState.ended);
        await settle();
        expect(music.current, _songs[0]);

        music.cycleRepeat();
        expect(music.repeat, MusicRepeat.one);
        video.emit(VideoState.ended);
        await settle();
        expect(video.loaded, ['c', 'a', 'a']);

        // «Siguiente» sí pasa a otra canción aunque se repita una.
        music.next();
        expect(music.current, _songs[1]);

        music.cycleRepeat();
        expect(music.repeat, MusicRepeat.off);
      },
    );

    test(
      'aleatorio mantiene la canción actual y luego vuelve al orden',
      () async {
        final music = create(random: Random(7));
        music
          ..playSongs(_songs, start: 1, title: 'Prueba')
          ..toggleShuffle();

        expect(music.shuffle, isTrue);
        expect(music.queue.first, _songs[1]);
        expect(music.queue.toSet(), _songs.toSet());
        expect(music.queuePosition, 0);

        music.toggleShuffle();
        expect(music.queue, _songs);
        expect(music.queuePosition, 1);
        expect(music.current, _songs[1]);
      },
    );

    test('si un video no se puede reproducir pasa al siguiente', () async {
      final music = create();
      music.playSongs(_songs, title: 'Prueba');

      video.emit(VideoState.error);
      await settle();
      expect(music.current, _songs[1]);

      music.playAt(2);
      video.emit(VideoState.error);
      await settle();
      expect(music.status, MusicStatus.error);
      expect(music.errorMessage, isNotNull);
    });

    test(
      'una canción bloqueada por YouTube se salta y no vuelve a la cola',
      () async {
        final music = create();
        music.playSongs(_songs, title: 'Prueba');

        // Dos bloqueadas seguidas: no se queda «cargando».
        video.emit(VideoState.unavailable);
        await settle();
        expect(music.current, _songs[1]);
        expect(music.status, MusicStatus.loading);
        expect(music.errorMessage, contains('pasando a la siguiente'));
        video.emit(VideoState.unavailable);
        await settle();
        expect(music.current, _songs[2]);
        video.emit(VideoState.playing);
        await settle();
        expect(music.errorMessage, isNull);

        // La próxima vez (aunque se cierre la app) ya no se ponen en la cola,
        // salvo si se elige esa canción.
        final reopened = create();
        reopened.playSongs(_songs, start: 2, title: 'Prueba');
        expect(reopened.queue, [_songs[2]]);
        reopened.playSongs(_songs, start: 1, title: 'Prueba');
        expect(reopened.queue, [_songs[1], _songs[2]]);
        expect(reopened.current, _songs[1]);
      },
    );

    test('si se repite la lista y todo está bloqueado, se detiene', () async {
      final music = create();
      music
        ..playSongs(_songs, title: 'Prueba')
        ..cycleRepeat();
      for (var i = 0; i < 2; i++) {
        video.emit(VideoState.unavailable);
        await settle();
      }
      expect(video.loaded, ['a', 'b', 'c']);
      video.emit(VideoState.unavailable);
      await settle();
      expect(video.loaded, ['a', 'b', 'c']);
      expect(music.status, MusicStatus.error);
    });

    test('Repetir esta canción: un toque la repite y otro lo quita', () async {
      final music = create();
      music
        ..playSongs(_songs, title: 'Prueba')
        ..toggleRepeatSong();
      expect(music.repeat, MusicRepeat.one);
      video.emit(VideoState.ended);
      await settle();
      expect(video.loaded, ['a', 'a']);

      music.toggleRepeatSong();
      expect(music.repeat, MusicRepeat.off);
      video.emit(VideoState.ended);
      await settle();
      expect(music.current, _songs[1]);

      // Si se repetía la lista, el mismo botón quita la repetición.
      music
        ..cycleRepeat()
        ..toggleRepeatSong();
      expect(music.repeat, MusicRepeat.off);
    });

    test('pausar, reanudar, pausar al salir de la app y cerrar', () async {
      final music = create();
      music.playSongs(_songs, title: 'Prueba');
      video.emit(VideoState.playing);
      await settle();

      music.togglePlayPause();
      expect(music.status, MusicStatus.paused);
      expect(video.pauses, 1);
      music.togglePlayPause();
      expect(video.plays, 1);
      video.emit(VideoState.playing);
      await settle();

      music.pauseForBackground();
      expect(music.status, MusicStatus.paused);
      expect(video.pauses, 2);

      music
        ..expand()
        ..lockScreen();
      expect(music.locked, isTrue);
      music.close();
      expect(video.stops, 1);
      expect(music.isActive, isFalse);
      expect(music.expanded, isFalse);
      expect(music.locked, isFalse);
      // Sin música no hay nada que bloquear.
      music.lockScreen();
      expect(music.locked, isFalse);

      // Los eventos tardíos del video no reabren la sesión.
      video.emit(VideoState.playing);
      await settle();
      expect(music.isActive, isFalse);
    });
  });

  group('mixes', () {
    test('se cargan de GitHub', () async {
      final music = create();
      await music.loadMixes();
      expect(music.mixes.map((m) => m.id), ['mix_cumbia', 'mix_salsa']);
      // «fuentes» y el antiguo «playlist_id» se juntan.
      expect(music.mixes.first.playlistIds, ['PLcumbia', 'PLnectar']);
      expect(music.mixes.last.playlistIds, isEmpty);
    });

    test(
      'un mix junta sus playlists sin repetidas, cortos ni videos largos',
      () async {
        youtube = FakeYoutube(
          videos: [
            ...sampleVideos,
            youtubeVideo(
              'vid_motor_infopesa',
              'Grupo 5 - Motor y Motivo',
              'INFOPESAvideos',
            ),
            youtubeVideo(
              'vid_concierto',
              'Grupo 5 - Concierto completo',
              'Grupo 5',
              duration: 'PT1H5M',
            ),
            youtubeVideo(
              'vid_avance',
              'Grupo 5 - Avance',
              'Grupo 5',
              duration: 'PT45S',
            ),
            youtubeVideo(
              'vid_arbolito',
              'Grupo Néctar - El Arbolito',
              'Grupo Néctar',
            ),
          ],
        );
        youtube.playlistVideos
          ..['PLcumbia'] = [
            'vid_motor',
            'vid_motor_infopesa',
            'vid_concierto',
            'vid_avance',
            'vid_bloqueado',
          ]
          ..['PLnectar'] = ['vid_arbolito', 'vid_motor', 'vid_paloma'];
        final music = create(random: Random(3));
        await music.loadMixes();
        final mix = music.mixes.first;

        final songs = await music.mixSongs(mix);
        expect(songs.map((s) => s.videoId), [
          'vid_motor',
          'vid_arbolito',
          'vid_paloma',
        ]);
        // 2 unidades del cupo por playlist, y luego nada.
        await music.mixSongs(mix);
        expect(youtube.count('playlistItems'), 2);
        expect(youtube.count('videos'), 2);
        expect(youtube.count('search'), 0);

        await music.playMix(mix);
        expect(music.queue.map((s) => s.videoId).toSet(), {
          'vid_motor',
          'vid_arbolito',
          'vid_paloma',
        });
        expect(video.loaded, [music.queue.first.videoId]);
        expect(video.playlists, isEmpty);
        expect(music.queueTitle, 'Cumbia peruana');
        expect(music.playingMix?.id, 'mix_cumbia');
        expect(music.currentMix, isNull);
        expect(music.preparingMixId, isNull);
        expect(youtube.count('playlistItems'), 2);
      },
    );

    test(
      'las canciones se mezclan distinto cada vez y sin repetir artista',
      () {
        final songs = [
          for (final (artist, count) in [
            ('Grupo 5', 6),
            ('Agua Marina', 4),
            ('Armonía 10', 3),
            ('Los Mirlos', 1),
          ])
            for (var i = 0; i < count; i++)
              Song(videoId: '$artist $i', title: '$artist - Canción $i'),
        ];
        String artistOf(Song song) => song.title.split(' - ').first;

        final orders = <String>{};
        for (var seed = 0; seed < 40; seed++) {
          final order = create(random: Random(seed)).shuffleForVariety(songs);
          expect(order, unorderedEquals(songs));
          for (var i = 1; i < order.length; i++) {
            expect(
              artistOf(order[i]),
              isNot(artistOf(order[i - 1])),
              reason: 'semilla $seed, posición $i',
            );
          }
          orders.add(order.map((s) => s.videoId).join(','));
        }
        expect(orders.length, greaterThan(35));

        // Si un artista tiene casi todo, se intercala mientras se puede.
        final mostly = [
          for (var i = 0; i < 5; i++)
            Song(videoId: 'a$i', title: 'Grupo 5 - Canción $i'),
          const Song(videoId: 'b', title: 'Agua Marina - Paloma Ajena'),
        ];
        final order = create(random: Random(1)).shuffleForVariety(mostly);
        expect(order, unorderedEquals(mostly));
        expect(artistOf(order[1]), 'Agua Marina');
      },
    );

    test('si una playlist falla, el mix suena con las demás', () async {
      youtube.missingPlaylists.add('PLnectar');
      final music = create();
      await music.loadMixes();
      final songs = await music.mixSongs(music.mixes.first);
      expect(songs.map((s) => s.videoId), ['vid_motor', 'vid_paloma']);
      // La que falló se vuelve a intentar la próxima vez.
      youtube.missingPlaylists.clear();
      await music.mixSongs(music.mixes.first);
      expect(youtube.count('playlistItems'), 3);
    });

    test(
      'sin clave o sin cupo, suena una de sus playlists en YouTube',
      () async {
        final music = create(apiKey: '');
        await music.loadMixes();
        await music.playMix(music.mixes.first);
        expect(video.playlists.single, isIn(['PLcumbia', 'PLnectar']));
        expect(video.shuffle, isTrue);
        expect(music.currentMix?.id, 'mix_cumbia');
        expect(music.errorMessage, isNull);

        final withKey = create();
        await withKey.loadMixes();
        youtube.failure = FakeYoutube.quotaExceeded();
        await withKey.playMix(withKey.mixes.first);
        expect(video.playlists, hasLength(2));
        expect(withKey.currentMix?.id, 'mix_cumbia');
      },
    );

    test(
      'si se elige otra cosa mientras el mix carga, el mix no suena',
      () async {
        final music = create();
        await music.loadMixes();
        final loading = music.playMix(music.mixes.first);
        expect(music.preparingMixId, 'mix_cumbia');
        music.playSongs(_songs, title: 'Mi playlist');
        expect(music.preparingMixId, isNull);
        await loading;
        expect(music.queueTitle, 'Mi playlist');
        expect(video.loaded, ['a']);

        // Cerrar la música también lo cancela.
        final again = music.playMix(music.mixes.first);
        music.close();
        await again;
        expect(music.isActive, isFalse);
        expect(music.preparingMixId, isNull);
        expect(video.loaded, ['a']);
      },
    );

    test(
      'un mix de YouTube: el reproductor decide qué canción suena',
      () async {
        final music = create(apiKey: '');
        await music.loadMixes();
        await music.playMix(music.mixes.first);
        expect(music.isActive, isTrue);
        expect(music.current, isNull);

        // El reproductor decide qué canción suena.
        video.currentVideo = const VideoInfo(
          videoId: 'vid_motor',
          title: 'Motor y Motivo',
          author: 'Grupo 5 - Topic',
        );
        video.emit(VideoState.playing);
        await settle();
        expect(music.current?.videoId, 'vid_motor');
        expect(music.current?.artist, 'Grupo 5');

        music.next();
        expect(video.nexts, 1);
        music.toggleShuffle();
        expect(video.shuffle, isTrue);
      },
    );

    test(
      'en un mix de YouTube, repetir la canción la vuelve a empezar',
      () async {
        final music = create(apiKey: '');
        await music.loadMixes();
        await music.playMix(music.mixes.first);
        music.toggleRepeatSong();
        expect(video.loop, isTrue);

        video.emit(VideoState.ended);
        await settle();
        expect(video.replays, 1);

        music.toggleRepeatSong();
        expect(video.loop, isFalse);
        video.emit(VideoState.ended);
        await settle();
        expect(video.replays, 1);
        expect(music.status, MusicStatus.paused);
      },
    );

    test('en un mix de YouTube, un video bloqueado pasa al siguiente', () async {
      final music = create(apiKey: '');
      await music.loadMixes();
      await music.playMix(music.mixes.first);

      for (var i = 1; i < 10; i++) {
        video.emit(VideoState.unavailable);
        await settle();
        expect(video.nexts, i);
        expect(music.status, MusicStatus.loading);
      }
      // Si nada se puede ver, se detiene con un aviso en vez de saltar sin fin.
      video.emit(VideoState.unavailable);
      await settle();
      expect(video.nexts, 9);
      expect(music.status, MusicStatus.error);
      expect(music.errorMessage, isNotNull);
    });

    test('un mix no vuelve a poner canciones ya bloqueadas', () async {
      final music = create();
      await music.loadMixes();
      await music.playMix(music.mixes.first);
      final blocked = music.current!.videoId;
      final other = blocked == 'vid_motor' ? 'vid_paloma' : 'vid_motor';
      video.emit(VideoState.unavailable);
      await settle();
      expect(music.current?.videoId, other);

      await music.playMix(music.mixes.first);
      expect(music.queue.map((s) => s.videoId), [other]);
      expect((await music.mixSongs(music.mixes.first)).map((s) => s.videoId), [
        other,
      ]);
      await music.search('grupo 5');
      expect(music.results.map((s) => s.videoId), [other]);
    });

    test('un mix sin playlists se arma con una búsqueda', () async {
      final music = create();
      await music.loadMixes();
      await music.playMix(music.mixes.last);

      expect(youtube.count('search'), 1);
      expect(music.queueTitle, 'Salsa para bailar');
      expect(music.queue.map((s) => s.videoId).toSet(), {
        'vid_motor',
        'vid_paloma',
      });
      expect(video.loaded, [music.queue.first.videoId]);

      await music.playMix(music.mixes.last);
      expect(youtube.count('search'), 1);
    });

    test('sin clave, un mix de búsqueda avisa del error', () async {
      final music = create(apiKey: '');
      await music.playMix(
        const MusicMix(id: 'mix', title: 'Mix', query: 'salsa'),
      );
      expect(music.isActive, isFalse);
      expect(music.errorMessage, contains('no está disponible'));
      music.clearError();
      expect(music.errorMessage, isNull);
    });
  });

  group('búsqueda', () {
    test('guarda los resultados y las búsquedas recientes', () async {
      final music = create();
      await music.search('  Grupo 5 ');
      await music.search('agua marina');
      await music.search('grupo 5');

      expect(music.query, 'grupo 5');
      expect(music.results.length, 2);
      expect(music.recentSearches, ['grupo 5', 'agua marina']);
      expect(create().recentSearches, ['grupo 5', 'agua marina']);

      music.clearSearch();
      expect(music.query, isEmpty);
      expect(music.results, isEmpty);
    });

    test('muestra un aviso si se acabó el cupo', () async {
      final music = create();
      youtube.failure = FakeYoutube.quotaExceeded();
      await music.search('cumbia');

      expect(music.results, isEmpty);
      expect(music.searchError, contains('límite diario'));
      expect(music.isSearching, isFalse);
      expect(music.recentSearches, isEmpty);
    });

    test('sin clave no se puede buscar', () {
      expect(create(apiKey: '').canSearch, isFalse);
      expect(create().canSearch, isTrue);
    });
  });

  group('radio y música', () {
    late FakeRadioPlayer player;
    late RadioProvider radio;
    late MusicProvider music;

    setUp(() async {
      player = FakeRadioPlayer();
      radio = RadioProvider(
        api: RadioApiService(storage: storage, client: fakeHttpClient()),
        storage: storage,
        player: player,
        device: FakeDeviceService(),
      );
      await radio.loadStations();
      music = create();
      linkPlayers(radio: radio, music: music);
    });

    test('la música detiene la radio', () async {
      await radio.play(radio.stations.first);
      await settle();
      expect(radio.currentStation, isNotNull);

      music.playSongs(_songs, title: 'Prueba');
      await settle();
      expect(player.stops, 1);
      expect(radio.currentStation, isNull);
    });

    test('la radio cierra la música', () async {
      music.playSongs(_songs, title: 'Prueba');
      expect(music.isActive, isTrue);

      await radio.play(radio.stations.first);
      await settle();
      expect(music.isActive, isFalse);
      expect(video.stops, 1);
      expect(player.played, isNotEmpty);
    });
  });
}
