import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/security.dart';
import '../core/text_utils.dart';
import '../l10n/l10n.dart';
import '../models/music_mix.dart';
import '../models/playlist.dart';
import '../models/song.dart';
import '../services/music_catalog_service.dart';
import '../services/music_video_controller.dart';
import '../services/storage_service.dart';
import '../services/youtube_api_service.dart';

enum MusicStatus { idle, loading, playing, paused, error }

enum MusicRepeat { off, all, one }

/// Estado de la música: mixes, búsqueda en YouTube, playlists, historial y la
/// cola que suena en el reproductor de video.
class MusicProvider extends ChangeNotifier {
  MusicProvider({
    required this._youtube,
    required this._catalog,
    required StorageService storage,
    required MusicVideoController video,
    Random? random,
  }) : _storage = storage,
       _video = video,
       _random = random ?? Random(),
       _playlists = storage.getPlaylists(),
       _recentSongs = storage.getRecentSongs(),
       _recentSearches = storage.getRecentSearches(),
       _unplayable = storage.getUnplayableSongs().toSet() {
    _videoSubscription = video.stateStream.listen(_onVideoState);
  }

  final YoutubeApiService _youtube;
  final MusicCatalogService _catalog;
  final StorageService _storage;
  final MusicVideoController _video;
  final Random _random;
  late final StreamSubscription<VideoState> _videoSubscription;

  /// Se llama al empezar a sonar música; `main.dart` detiene la radio aquí.
  VoidCallback? onPlaybackStart;

  MusicVideoController get video => _video;

  // ---------------------------------------------------------------------------
  // Mixes recomendados
  // ---------------------------------------------------------------------------

  List<MusicMix> _mixes = const [];
  bool _mixesLoading = false;

  List<MusicMix> get mixes => _mixes;
  bool get mixesLoading => _mixesLoading;

  Future<void> loadMixes() async {
    if (_mixesLoading) return;
    _mixesLoading = true;
    notifyListeners();
    try {
      _mixes = await _catalog.loadMixes();
    } finally {
      _mixesLoading = false;
      notifyListeners();
    }
  }

  /// Canciones de cada mix y país, ya juntas, mientras la app está abierta.
  /// Cada playlist además queda guardada en el teléfono ([YoutubeApiService]).
  final Map<String, List<Song>> _mixSongs = {};

  /// Mix que se está preparando para sonar: su tarjeta muestra que carga.
  String? _preparingMixId;
  String? get preparingMixId => _preparingMixId;

  /// Cuenta los pedidos de mixes: si se elige otra cosa o se cierra la música
  /// mientras un mix carga, ese mix ya no suena.
  int _mixRequest = 0;

  /// Canciones de [mix]: junta sus playlists oficiales y quita las repetidas,
  /// las muy cortas o muy largas y las que YouTube ya bloqueó. Si el mix no
  /// tiene playlists, usa su búsqueda.
  ///
  /// Lanza [YoutubeException] si no se pudo leer ninguna playlist.
  Future<List<Song>> mixSongs(MusicMix mix) async {
    // Lo que se puede ver en YouTube cambia según el país.
    final key = '${_youtube.region}:${mix.id}';
    final saved = _mixSongs[key];
    if (saved != null) return _playable(saved);
    YoutubeException? failure;
    final List<List<Song>> lists;
    if (mix.playlistIds.isEmpty) {
      lists = [await _youtube.search(mix.query)];
    } else {
      Future<List<Song>> load(String playlistId) async {
        try {
          return await _youtube.playlistSongs(playlistId);
        } on YoutubeException catch (error) {
          failure ??= error;
          return const [];
        }
      }

      lists = await Future.wait(mix.playlistIds.map(load));
      if (failure != null && lists.every((songs) => songs.isEmpty)) {
        throw failure!;
      }
    }
    final songs = _mergeMixSongs(lists);
    // Si alguna playlist falló, se vuelve a intentar la próxima vez.
    if (failure == null) _mixSongs[key] = songs;
    return _playable(songs);
  }

  static List<Song> _mergeMixSongs(List<List<Song>> lists) {
    final ids = <String>{};
    final titles = <String>{};
    final songs = <Song>[];
    for (final song in lists.expand((list) => list)) {
      final duration = song.duration;
      if (duration != null &&
          (duration < AppConstants.mixMinSongDuration ||
              duration > AppConstants.mixMaxSongDuration)) {
        continue;
      }
      // La misma canción subida por dos canales cuenta una sola vez.
      if (!ids.add(song.videoId) ||
          !titles.add(normalizeText(song.displayTitle))) {
        continue;
      }
      songs.add(song);
    }
    return songs;
  }

  /// [songs] en un orden al azar, distinto cada vez, sin dos canciones
  /// seguidas del mismo artista cuando se puede.
  List<Song> shuffleForVariety(List<Song> songs) {
    // Canciones de cada artista, ya mezcladas.
    final byArtist = <String, List<Song>>{};
    for (final song in [...songs]..shuffle(_random)) {
      byArtist.putIfAbsent(_artistKey(song), () => []).add(song);
    }
    final result = <Song>[];
    String? previous;
    for (var remaining = songs.length; remaining > 0; remaining--) {
      final choices = [
        for (final artist in byArtist.keys)
          if (artist != previous) artist,
      ];
      final String artist;
      if (choices.isEmpty) {
        // Solo queda el mismo artista.
        artist = previous!;
      } else {
        final largest = choices.reduce(
          (a, b) => byArtist[a]!.length >= byArtist[b]!.length ? a : b,
        );
        if (byArtist[largest]!.length * 2 >= remaining) {
          // Si no va ahora, sus canciones terminarían juntas al final.
          artist = largest;
        } else {
          // Al azar, según cuántas canciones le quedan a cada artista.
          var pick = _random.nextInt(
            remaining -
                (previous == null ? 0 : byArtist[previous]?.length ?? 0),
          );
          artist = choices.firstWhere((choice) {
            pick -= byArtist[choice]!.length;
            return pick < 0;
          });
        }
      }
      final pending = byArtist[artist]!;
      result.add(pending.removeLast());
      if (pending.isEmpty) byArtist.remove(artist);
      previous = artist;
    }
    return result;
  }

  /// Artista de una canción: lo que va antes del guion en «Artista - Canción»
  /// o, si no hay guion, el canal.
  static String _artistKey(Song song) {
    final title = song.displayTitle;
    final dash = title.indexOf(' - ');
    return normalizeText(dash > 0 ? title.substring(0, dash) : song.artist);
  }

  // ---------------------------------------------------------------------------
  // Búsqueda
  // ---------------------------------------------------------------------------

  String _query = '';
  List<Song> _results = const [];
  bool _isSearching = false;
  String? _searchError;
  final List<String> _recentSearches;

  String get query => _query;
  List<Song> get results => _results;
  bool get isSearching => _isSearching;
  String? get searchError => _searchError;
  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  /// `false` si la app se compiló sin la clave de YouTube.
  bool get canSearch => _youtube.isConfigured;

  Future<void> search(String value) async {
    final query = cleanExternalText(value, maxLength: 100);
    if (query.isEmpty) return;
    _query = query;
    _isSearching = true;
    _searchError = null;
    notifyListeners();
    try {
      _results = _playable(await _youtube.search(query));
      _rememberSearch(query);
    } on YoutubeException catch (error) {
      _results = const [];
      _searchError = error.message;
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _query = '';
    _results = const [];
    _searchError = null;
    notifyListeners();
  }

  /// Busca sin tocar los resultados de la pestaña Buscar (por ejemplo, la
  /// canción que suena en la radio). Lanza [YoutubeException].
  Future<List<Song>> findSongs(String query) async =>
      _playable(await _youtube.search(query));

  void _rememberSearch(String query) {
    _recentSearches
      ..removeWhere((item) => item.toLowerCase() == query.toLowerCase())
      ..insert(0, query);
    if (_recentSearches.length > AppConstants.recentSearchesLimit) {
      _recentSearches.removeRange(
        AppConstants.recentSearchesLimit,
        _recentSearches.length,
      );
    }
    unawaited(_storage.saveRecentSearches(_recentSearches));
  }

  // ---------------------------------------------------------------------------
  // Playlists e historial
  // ---------------------------------------------------------------------------

  List<Playlist> _playlists;
  List<Song> _recentSongs;

  List<Playlist> get playlists => List.unmodifiable(_playlists);
  List<Song> get recentSongs => List.unmodifiable(_recentSongs);

  Playlist? playlistById(String id) {
    for (final playlist in _playlists) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  static String _cleanName(String name) =>
      cleanExternalText(name, maxLength: Playlist.maxNameLength);

  Future<Playlist> createPlaylist(String name, {Song? firstSong}) async {
    final clean = _cleanName(name);
    // Más que suficientes: pasado el tope se agrega a la última.
    if (_playlists.length >= AppConstants.maxPlaylists) {
      final last = _playlists.last;
      if (firstSong != null) await addToPlaylist(last.id, firstSong);
      return last;
    }
    final playlist = Playlist(
      id: 'pl_${DateTime.now().microsecondsSinceEpoch}',
      name: clean.isEmpty ? appStrings.defaultPlaylistName : clean,
      songs: [?firstSong],
    );
    _playlists = [..._playlists, playlist];
    await _savePlaylists();
    return playlist;
  }

  Future<void> renamePlaylist(String id, String name) async {
    final trimmed = _cleanName(name);
    if (trimmed.isEmpty) return;
    await _updatePlaylist(id, (playlist) => playlist.copyWith(name: trimmed));
  }

  Future<void> deletePlaylist(String id) async {
    _playlists = _playlists.where((playlist) => playlist.id != id).toList();
    await _savePlaylists();
  }

  /// Devuelve `false` si la canción ya estaba en la playlist.
  Future<bool> addToPlaylist(String id, Song song) async {
    final playlist = playlistById(id);
    if (playlist == null ||
        playlist.contains(song) ||
        playlist.songs.length >= AppConstants.maxSongsPerPlaylist) {
      return false;
    }
    await _updatePlaylist(
      id,
      (playlist) => playlist.copyWith(songs: [...playlist.songs, song]),
    );
    return true;
  }

  Future<void> removeFromPlaylist(String id, int index) => _updatePlaylist(
    id,
    (playlist) =>
        playlist.copyWith(songs: [...playlist.songs]..removeAt(index)),
  );

  /// Mueve una canción de [oldIndex] a [newIndex], que es su posición final
  /// (como `ReorderableListView.onReorderItem`).
  Future<void> reorderPlaylist(String id, int oldIndex, int newIndex) =>
      _updatePlaylist(id, (playlist) {
        final songs = [...playlist.songs];
        final song = songs.removeAt(oldIndex);
        songs.insert(newIndex.clamp(0, songs.length), song);
        return playlist.copyWith(songs: songs);
      });

  Future<void> _updatePlaylist(
    String id,
    Playlist Function(Playlist playlist) update,
  ) async {
    _playlists = [
      for (final playlist in _playlists)
        playlist.id == id ? update(playlist) : playlist,
    ];
    await _savePlaylists();
  }

  Future<void> _savePlaylists() async {
    notifyListeners();
    onLibraryChanged?.call();
    await _storage.savePlaylists(_playlists);
  }

  /// Avisa que el usuario cambió sus playlists (para subirlas a su cuenta).
  VoidCallback? onLibraryChanged;

  /// Pone las playlists que llegan de la cuenta (otro teléfono), sin volver a
  /// avisar con [onLibraryChanged].
  Future<void> replacePlaylists(List<Playlist> playlists) async {
    _playlists = [...playlists];
    notifyListeners();
    await _storage.savePlaylists(_playlists);
  }

  /// Canciones que YouTube no dejó reproducir en la app (por derechos de
  /// autor, borradas o privadas). Se guardan en el teléfono y se quitan de
  /// los mixes y de los resultados.
  final Set<String> _unplayable;

  List<Song> _playable(List<Song> songs) => [
    for (final song in songs)
      if (!_unplayable.contains(song.videoId)) song,
  ];

  void _rememberUnplayable(String videoId) {
    _unplayable
      ..remove(videoId)
      ..add(videoId);
    while (_unplayable.length > AppConstants.unplayableSongsLimit) {
      _unplayable.remove(_unplayable.first);
    }
    unawaited(_storage.saveUnplayableSongs(_unplayable.toList()));
    if (_results.any((song) => song.videoId == videoId)) {
      _results = _playable(_results);
    }
  }

  void _rememberSong(Song song) {
    _recentSongs = [
      song,
      ..._recentSongs.where((item) => item != song),
    ].take(AppConstants.recentSongsLimit).toList();
    unawaited(_storage.saveRecentSongs(_recentSongs));
  }

  // ---------------------------------------------------------------------------
  // Reproducción
  // ---------------------------------------------------------------------------

  List<Song> _queue = const [];

  /// Orden de reproducción: índices de [_queue] (mezclados con aleatorio).
  List<int> _order = const [];
  int _position = 0;

  /// Mix que suena en el reproductor de YouTube, que maneja la lista solo
  /// (respaldo cuando no se puede usar la API).
  MusicMix? _mix;

  /// Mix del que salen las canciones de la cola.
  MusicMix? _queueMix;
  String _queueTitle = '';
  Song? _current;
  MusicStatus _status = MusicStatus.idle;
  String? _errorMessage;
  bool _shuffle = false;
  MusicRepeat _repeat = MusicRepeat.off;
  bool _expanded = false;
  bool _locked = false;

  /// Videos seguidos que no se pudieron reproducir; evita saltar sin fin.
  int _failedInARow = 0;

  /// Se salta hasta este número de videos bloqueados seguidos. (En un mix de
  /// YouTube además no se sabe cuántos videos quedan.)
  static const int _maxSkipsInARow = 10;

  /// Hay una sesión de música abierta: el video se muestra.
  bool get isActive => _current != null || _mix != null;
  Song? get current => _current;
  MusicStatus get status => _status;
  bool get isPlaying => _status == MusicStatus.playing;
  String? get errorMessage => _errorMessage;
  String get queueTitle => _queueTitle;

  /// Cola en orden de reproducción. En un mix de YouTube está vacía: el
  /// reproductor maneja la lista.
  List<Song> get queue => [for (final i in _order) _queue[i]];
  int get queuePosition => _position;

  /// Mix de YouTube que maneja el propio reproductor (sin cola).
  MusicMix? get currentMix => _mix;

  /// Mix que suena, sea con cola propia o en el reproductor de YouTube.
  MusicMix? get playingMix => _mix ?? _queueMix;
  bool get shuffle => _shuffle;
  MusicRepeat get repeat => _repeat;

  /// Reproductor a pantalla completa (si no, ventana flotante).
  bool get expanded => _expanded;

  /// Pantalla bloqueada, como un protector de pantalla: el video queda en el
  /// centro, la pantalla no se apaga sola y los toques se ignoran hasta
  /// mantener presionado el candado.
  bool get locked => _locked;

  bool get hasNext =>
      _mix != null ||
      _repeat != MusicRepeat.off ||
      _position < _order.length - 1;
  bool get hasPrevious => _mix != null || _position > 0;

  /// Reproduce [songs] empezando por [start], como una cola llamada [title].
  ///
  /// Las canciones que YouTube ya bloqueó se quitan de la cola, salvo la que
  /// se eligió: esa se intenta igual.
  void playSongs(List<Song> songs, {int start = 0, required String title}) =>
      _playQueue(songs, start: start, title: title);

  /// Reproduce canciones de [mix] (por ejemplo, desde su lista) empezando
  /// por [start].
  void playMixSongs(MusicMix mix, List<Song> songs, {int start = 0}) =>
      _playQueue(songs, start: start, title: mix.title, mix: mix);

  void _playQueue(
    List<Song> songs, {
    required int start,
    required String title,
    MusicMix? mix,
  }) {
    if (songs.isEmpty) return;
    final chosen = songs[start.clamp(0, songs.length - 1)];
    _startSession(title: title, mix: mix);
    _queue = [
      for (final song in songs)
        if (identical(song, chosen) || !_unplayable.contains(song.videoId))
          song,
    ];
    _order = List.generate(_queue.length, (i) => i);
    _position = _queue.indexWhere((song) => identical(song, chosen));
    if (_shuffle) _shuffleOrder(keepCurrent: true);
    _playCurrent();
  }

  /// Reproduce un mix con sus canciones en un orden distinto cada vez.
  ///
  /// Sin clave de YouTube, sin cupo o sin conexión con la API, suena una de
  /// sus playlists en el reproductor de YouTube, en aleatorio.
  Future<void> playMix(MusicMix mix) async {
    final request = ++_mixRequest;
    _preparingMixId = mix.id;
    notifyListeners();
    List<Song> songs = const [];
    YoutubeException? failure;
    try {
      songs = await mixSongs(mix);
    } on YoutubeException catch (error) {
      failure = error;
    }
    // Mientras cargaba se eligió otra cosa.
    if (request != _mixRequest) return;
    _preparingMixId = null;
    if (songs.isNotEmpty) {
      playMixSongs(mix, shuffleForVariety(songs));
    } else if (!_playYoutubePlaylist(mix)) {
      _errorMessage = failure?.message ?? appStrings.noSongsForMix(mix.title);
      notifyListeners();
    }
  }

  /// Respaldo sin la API: una de las playlists del mix suena en el
  /// reproductor de YouTube, que pasa solo de una canción a otra.
  bool _playYoutubePlaylist(MusicMix mix) {
    final ids = mix.playlistIds;
    if (ids.isEmpty) return false;
    _startSession(title: mix.title);
    _mix = mix;
    _queue = const [];
    _order = const [];
    _status = MusicStatus.loading;
    notifyListeners();
    _video
      ..loadPlaylist(ids[_random.nextInt(ids.length)], shuffle: true)
      ..setLoop(_repeat != MusicRepeat.off);
    return true;
  }

  void playAt(int position) {
    if (_mix != null || position < 0 || position >= _order.length) return;
    _position = position;
    _failedInARow = 0;
    _playCurrent();
  }

  void togglePlayPause() {
    switch (_status) {
      case MusicStatus.playing:
      case MusicStatus.loading:
        _status = MusicStatus.paused;
        notifyListeners();
        _video.pause();
      case MusicStatus.paused:
        onPlaybackStart?.call();
        _video.play();
      case MusicStatus.idle:
      case MusicStatus.error:
        if (_mix != null) {
          playMix(_mix!);
        } else if (_current != null) {
          _playCurrent();
        }
    }
  }

  void next() => _advance(auto: false);

  void previous() {
    if (_mix != null) {
      _video.previousVideo();
      return;
    }
    if (_position > 0) {
      _position--;
    } else if (_repeat == MusicRepeat.all) {
      _position = _order.length - 1;
    } else {
      return;
    }
    _playCurrent();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    if (_mix != null) {
      _video.setShuffle(_shuffle);
    } else if (_shuffle) {
      _shuffleOrder(keepCurrent: true);
    } else if (_order.isNotEmpty) {
      // Vuelve al orden original desde la canción que suena.
      final currentIndex = _order[_position];
      _order = List.generate(_queue.length, (i) => i);
      _position = currentIndex;
    }
    notifyListeners();
  }

  /// Botón del reproductor a pantalla completa: no repetir → repetir la
  /// lista → repetir la canción.
  void cycleRepeat() {
    _setRepeat(
      MusicRepeat.values[(_repeat.index + 1) % MusicRepeat.values.length],
    );
  }

  /// Botón Repetir del mini reproductor: repite la canción que suena o, si ya
  /// se estaba repitiendo algo, quita la repetición.
  void toggleRepeatSong() {
    _setRepeat(_repeat == MusicRepeat.off ? MusicRepeat.one : MusicRepeat.off);
  }

  void _setRepeat(MusicRepeat repeat) {
    _repeat = repeat;
    if (_mix != null) _video.setLoop(_repeat != MusicRepeat.off);
    notifyListeners();
  }

  void expand() {
    if (_expanded || !isActive) return;
    _expanded = true;
    notifyListeners();
  }

  void collapse() {
    if (!_expanded) return;
    _expanded = false;
    notifyListeners();
  }

  void lockScreen() {
    if (_locked || !isActive) return;
    _locked = true;
    notifyListeners();
  }

  void unlockScreen() {
    if (!_locked) return;
    _locked = false;
    notifyListeners();
  }

  /// Cierra la sesión de música: se detiene el video y se oculta. También
  /// cancela el mix que se estaba preparando.
  void close() {
    _mixRequest++;
    if (_preparingMixId != null) {
      _preparingMixId = null;
      notifyListeners();
    }
    if (!isActive) return;
    _video.stop();
    _current = null;
    _mix = null;
    _queueMix = null;
    _queue = const [];
    _order = const [];
    _position = 0;
    _status = MusicStatus.idle;
    _errorMessage = null;
    _expanded = false;
    _locked = false;
    notifyListeners();
  }

  /// YouTube no permite que su reproductor suene en segundo plano: se pausa al
  /// salir de la app o apagar la pantalla.
  void pauseForBackground() {
    if (_status == MusicStatus.playing || _status == MusicStatus.loading) {
      _status = MusicStatus.paused;
      notifyListeners();
      _video.pause();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _startSession({required String title, MusicMix? mix}) {
    onPlaybackStart?.call();
    _mixRequest++;
    _preparingMixId = null;
    _mix = null;
    _queueMix = mix;
    _current = null;
    _queueTitle = title;
    _errorMessage = null;
    _failedInARow = 0;
  }

  void _playCurrent() {
    final song = _queue[_order[_position]];
    _current = song;
    _status = MusicStatus.loading;
    _errorMessage = null;
    notifyListeners();
    _video.loadVideo(song.videoId);
  }

  void _advance({required bool auto}) {
    if (_mix != null) {
      _video.nextVideo();
      return;
    }
    if (_order.isEmpty) return;
    if (auto && _repeat == MusicRepeat.one) {
      _playCurrent();
      return;
    }
    if (_position < _order.length - 1) {
      _position++;
    } else if (_repeat != MusicRepeat.off) {
      if (_shuffle) _shuffleOrder(keepCurrent: false);
      _position = 0;
    } else {
      // Fin de la cola: queda en pausa en la última canción.
      if (auto) {
        _status = MusicStatus.paused;
        notifyListeners();
      }
      return;
    }
    _playCurrent();
  }

  void _shuffleOrder({required bool keepCurrent}) {
    final rest = List.generate(_queue.length, (i) => i);
    if (keepCurrent && _order.isNotEmpty) {
      final currentIndex = _order[_position];
      rest
        ..remove(currentIndex)
        ..shuffle(_random);
      _order = [currentIndex, ...rest];
    } else {
      _order = rest..shuffle(_random);
    }
    _position = 0;
  }

  void _onVideoState(VideoState state) {
    if (!isActive) return;
    switch (state) {
      case VideoState.playing:
        if (_mix != null) _syncMixSong();
        final song = _current;
        if (_status != MusicStatus.playing && song != null) _rememberSong(song);
        _status = MusicStatus.playing;
        _errorMessage = null;
        _failedInARow = 0;
      case VideoState.paused:
        _status = MusicStatus.paused;
      case VideoState.buffering:
        if (_status != MusicStatus.paused) _status = MusicStatus.loading;
      case VideoState.unstarted:
        return;
      case VideoState.ended:
        if (_mix == null) {
          _advance(auto: true);
          return;
        }
        // En un mix el reproductor pasa solo al siguiente video; si se
        // repite la canción, se vuelve a empezar. Si era el último, queda en
        // pausa.
        if (_repeat == MusicRepeat.one) {
          _video.replay();
          return;
        }
        _status = MusicStatus.paused;
      case VideoState.unavailable:
        // Bloqueada por su autor, borrada o privada: se recuerda para no
        // volver a ponerla. (En un mix de YouTube no se sabe cuál era.)
        final song = _current;
        if (_mix == null && song != null) _rememberUnplayable(song.videoId);
        _skipUnplayable();
        return;
      case VideoState.error:
        _skipUnplayable();
        return;
    }
    notifyListeners();
  }

  /// Algunos videos no se pueden ver fuera de YouTube: se pasa al siguiente
  /// para que la lista no se detenga. Si no hay otro, queda el aviso.
  void _skipUnplayable() {
    _failedInARow++;
    final canSkip =
        _failedInARow < _maxSkipsInARow &&
        (_mix != null ||
            _failedInARow < _order.length &&
                (_position < _order.length - 1 || _repeat != MusicRepeat.off));
    if (!canSkip) {
      _status = MusicStatus.error;
      _errorMessage = appStrings.songCannotPlay;
      notifyListeners();
      return;
    }
    _advance(auto: false);
    _status = MusicStatus.loading;
    _errorMessage = appStrings.songUnavailableSkipping;
    notifyListeners();
  }

  /// En un mix de YouTube, la canción actual la decide el reproductor.
  void _syncMixSong() {
    final info = _video.currentVideo;
    if (info == null || info.videoId == _current?.videoId) return;
    _current = Song(
      videoId: info.videoId,
      title: info.title.isEmpty ? (_mix?.title ?? '') : info.title,
      artist: cleanChannelName(info.author),
    );
    _status = MusicStatus.loading;
  }

  @override
  void dispose() {
    _videoSubscription.cancel();
    super.dispose();
  }
}
