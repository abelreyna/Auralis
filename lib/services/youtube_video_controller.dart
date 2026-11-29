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
        _states.add(VideoState.error);
        return;
      }
    }
    if (value.playerState == _lastState) return;
    _lastState = value.playerState;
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

  @override
  void loadVideo(String videoId) => _controller.loadVideoById(videoId: videoId);

  @override
  void loadPlaylist(String playlistId, {bool shuffle = false}) {
    _controller.loadPlaylist(list: [playlistId], listType: ListType.playlist);
    if (shuffle) _controller.setShuffle(shufflePlaylists: true);
  }

  @override
  void play() => _controller.playVideo();

  @override
  void pause() => _controller.pauseVideo();

  @override
  void stop() => _controller.stopVideo();

  @override
  void nextVideo() => _controller.nextVideo();

  @override
  void previousVideo() => _controller.previousVideo();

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
    _subscription.cancel();
    _states.close();
    _controller.close();
  }
}
