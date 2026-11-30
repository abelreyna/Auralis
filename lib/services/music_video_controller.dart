import 'package:flutter/widgets.dart';

/// Estado del reproductor de video de YouTube.
///
/// [unavailable]: el video no se puede ver aquí porque se borró, es privado o
/// su autor no deja verlo fuera de YouTube (por derechos de autor).
/// [error]: cualquier otro fallo del reproductor.
enum VideoState {
  unstarted,
  buffering,
  playing,
  paused,
  ended,
  unavailable,
  error,
}

/// Video que está sonando según el propio reproductor. En los mixes de YouTube
/// el reproductor pasa solo de un video a otro y así se sabe cuál suena.
class VideoInfo {
  const VideoInfo({required this.videoId, this.title = '', this.author = ''});

  final String videoId;
  final String title;
  final String author;
}

/// Contrato del reproductor de video. La app usa el reproductor oficial de
/// YouTube; las pruebas usan una implementación falsa sin WebView.
abstract interface class MusicVideoController {
  Stream<VideoState> get stateStream;

  /// Video actual, o `null` si aún no se cargó ninguno.
  VideoInfo? get currentVideo;

  void loadVideo(String videoId);

  /// Reproduce una playlist pública de YouTube; el reproductor avanza solo.
  void loadPlaylist(String playlistId, {bool shuffle = false});

  void play();
  void pause();
  void stop();

  /// Vuelve a empezar el video que acaba de sonar. En una playlist de
  /// YouTube lo usa «Repetir esta canción», porque ahí el reproductor pasa
  /// solo al siguiente video.
  void replay();

  /// Solo para playlists de YouTube ([loadPlaylist]).
  void nextVideo();
  void previousVideo();
  void setShuffle(bool shuffle);
  void setLoop(bool loop);

  /// El reproductor visible. YouTube exige que se vea mientras suena.
  Widget buildView();

  void dispose();
}
