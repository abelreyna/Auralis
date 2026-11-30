import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:youtube_player/youtube_player.dart';

import 'music_video_controller.dart';

/// Reproductor oficial de YouTube (paquete `youtube_player`).
///
/// No se ocultan la marca, los anuncios ni los controles de YouTube, como
/// exigen sus términos. El paquete identifica la app ante YouTube con su
/// paquete de Android, lo que evita el error 153.
class YoutubeVideoController implements MusicVideoController {
  YoutubeVideoController()
      : _controller = YoutubePlayerController(
          params: const YoutubePlayerParams(
            interfaceLanguage: 'es',
            captionLanguage: 'es',
            enableCaption: false,
            // Al terminar, sugiere videos del mismo canal.
            strictRelatedVideos: true,
          ),
        ) {
    _subscription = _controller.stream.listen(_onValue);
  }

  final YoutubePlayerController _controller;
  final StreamController<VideoState> _states = StreamController.broadcast();
  late final StreamSubscription<YoutubePlayerValue> _subscription;
  PlayerState _lastState = PlayerState.unknown;
  YoutubeError _lastError = YoutubeError.none;

  /// El paquete no vuelve a avisar un error igual al anterior hasta que algún
  /// video suena. Si se salta una canción bloqueada y la siguiente también lo
  /// está, no llegaría ningún aviso y la app quedaría «cargando». Por eso, al
  /// pedir otro video con un error pendiente, se revisa si llegó a sonar.
  static const Duration _errorCheckDelay = Duration(seconds: 4);

  /// Mientras el video sigue cargando se espera más (hasta 5 revisiones).
  static const int _maxErrorChecks = 5;
  Timer? _errorCheck;
  bool _errorReported = false;
  bool _pauseRequested = false;

  /// Posición en la playlist de YouTube del video que suena, o -1 si no se
  /// está reproduciendo una playlist.
  int _playlistIndex = -1;
  bool _inPlaylist = false;

  @override
  Stream<VideoState> get stateStream => _states.stream;

  @override
  VideoInfo? get currentVideo {
    final meta = _controller.metadata;
    if (meta.videoId.isEmpty) return null;
    return VideoInfo(videoId: meta.videoId, title: meta.title, author: meta.author);
  }

  void _onValue(YoutubePlayerValue value) {
    if (value.error != _lastError) {
      _lastError = value.error;
      if (value.hasError) {
        _reportError(value.error);
        return;
      }
    }
    if (value.playerState == _lastState) return;
    _lastState = value.playerState;
    if (value.playerState == PlayerState.playing) {
      _errorCheck?.cancel();
      _errorReported = false;
      if (_inPlaylist) unawaited(_rememberPlaylistIndex());
    }
    final state = switch (value.playerState) {
      PlayerState.unStarted || PlayerState.cued => VideoState.unstarted,
      PlayerState.buffering => VideoState.buffering,
      PlayerState.playing => VideoState.playing,
      PlayerState.paused => VideoState.paused,
      PlayerState.ended => VideoState.ended,
      PlayerState.unknown => null,
    };
    if (state != null) _states.add(state);
  }

  void _reportError(YoutubeError error) {
    _errorCheck?.cancel();
    if (_errorReported) return;
    _errorReported = true;
    _states.add(switch (error) {
      YoutubeError.videoNotFound ||
      YoutubeError.notEmbeddable =>
        VideoState.unavailable,
      _ => VideoState.error,
    });
  }

  /// Se llama cada vez que se pide otro video.
  void _onNewVideo() {
    _errorReported = false;
    _pauseRequested = false;
    _errorCheck?.cancel();
    if (_controller.value.hasError) _scheduleErrorCheck(0);
  }

  void _scheduleErrorCheck(int attempt) {
    _errorCheck = Timer(_errorCheckDelay, () {
      final value = _controller.value;
      // Al sonar, el paquete borra el error: si sigue, el video no empezó.
      if (!value.hasError || value.isAutoplayBlocked || _pauseRequested) return;
      switch (value.playerState) {
        case PlayerState.playing:
          return;
        case PlayerState.buffering when attempt < _maxErrorChecks:
          _scheduleErrorCheck(attempt + 1);
        default:
          _reportError(value.error);
      }
    });
  }

  Future<void> _rememberPlaylistIndex() async {
    try {
      final index = await _controller.playlistIndex;
      if (_inPlaylist) _playlistIndex = index;
    } catch (_) {
      // Si el reproductor no responde, se repite desde el inicio del video.
    }
  }

  @override
  void loadVideo(String videoId) {
    _inPlaylist = false;
    _playlistIndex = -1;
    _onNewVideo();
    _controller.loadVideoById(videoId: videoId);
  }

  @override
  void loadPlaylist(String playlistId, {bool shuffle = false}) {
    _inPlaylist = true;
    _playlistIndex = -1;
    _onNewVideo();
    _controller.loadPlaylist(list: [playlistId], listType: ListType.playlist);
    if (shuffle) _controller.setShuffle(shufflePlaylists: true);
  }

  /// En una playlist vuelve al video guardado, aunque YouTube ya haya pasado
  /// al siguiente; si no, regresa al segundo 0.
  @override
  void replay() {
    _onNewVideo();
    if (_inPlaylist && _playlistIndex >= 0) {
      _controller.playVideoAt(_playlistIndex);
    } else {
      _controller
        ..seekTo(seconds: 0, allowSeekAhead: true)
        ..playVideo();
    }
  }

  @override
  void play() {
    if (_pauseRequested) {
      _pauseRequested = false;
      if (_controller.value.hasError && !_errorReported) _scheduleErrorCheck(0);
    }
    _controller.playVideo();
  }

  @override
  void pause() {
    _pauseRequested = true;
    _controller.pauseVideo();
  }

  @override
  void stop() {
    _errorCheck?.cancel();
    _controller.stopVideo();
  }

  @override
  void nextVideo() {
    _onNewVideo();
    _controller.nextVideo();
  }

  @override
  void previousVideo() {
    _onNewVideo();
    _controller.previousVideo();
  }

  @override
  void setShuffle(bool shuffle) =>
      _controller.setShuffle(shufflePlaylists: shuffle);

  @override
  void setLoop(bool loop) => _controller.setLoop(loopPlaylists: loop);

  /// Recuadro cuadrado: el video queda con franjas negras, y así cumple el
  /// mínimo de 200 × 200 aun en la ventana flotante.
  @override
  Widget buildView() => YoutubePlayer(
        controller: _controller,
        aspectRatio: 1,
        autoPlayWhenVisible: false,
      );

  @override
  void dispose() {
    _errorCheck?.cancel();
    _subscription.cancel();
    _states.close();
    _controller.close();
  }
}
