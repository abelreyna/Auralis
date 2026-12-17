import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../core/constants.dart';
import '../core/station_logos.dart';
import '../core/security.dart';
import '../l10n/l10n.dart';
import '../models/station_model.dart';
import 'reconnector.dart';

/// Estado simplificado del reproductor que consume la interfaz.
/// [reconnecting]: ya sonaba, se cortó y se está recuperando sola.
enum PlaybackStatus { idle, loading, playing, reconnecting, paused, error }

/// Hacia dónde cambiar de radio con Anterior y Siguiente.
enum RadioSkip { previous, next }

/// Contrato del reproductor de radio. La app usa [RadioAudioHandler]; las
/// pruebas pueden usar una implementación falsa sin plugins nativos.
abstract interface class RadioPlayer {
  Stream<PlaybackStatus> get statusStream;

  /// Título de la canción o programa en curso (metadatos ICY), si la emisora
  /// lo transmite.
  Stream<String?> get nowPlayingStream;

  /// Mensajes de error de conexión con el stream.
  Stream<String> get errorStream;

  /// Tiempo restante del temporizador de apagado, o `null` si está inactivo.
  ValueListenable<Duration?> get sleepRemaining;

  /// Anterior y Siguiente de la notificación, la pantalla de bloqueo, los
  /// auriculares o el auto.
  Stream<RadioSkip> get skipStream;

  /// Con [skipOnError], si la emisora no conecta se va a probar otra: el
  /// servicio sigue en primer plano, porque Android no deja volver a ponerlo
  /// con la pantalla apagada.
  Future<void> playStation(Station station, {bool skipOnError = false});
  Future<void> pause();
  Future<void> resume();

  /// Detiene la radio sin cerrar la app (botón Detener de la app).
  Future<void> stopPlayback();
  void setSleepTimer(Duration duration);
  void cancelSleepTimer();
}

/// Controlador de audio basado en `just_audio` y `audio_service`.
///
/// `audio_service` mantiene la reproducción activa con la pantalla apagada y
/// publica la notificación nativa (Android) y los controles de la pantalla de
/// bloqueo (iOS) con Anterior, Play/Pausa, Siguiente y Cerrar.
class RadioAudioHandler extends BaseAudioHandler implements RadioPlayer {
  RadioAudioHandler() {
    _listen();
  }

  void _listen() {
    final player = _player;
    _playerEvents.addAll([
      player.playbackEventStream.listen(
        (_) => _sync(),
        onError: (Object _) => _onStreamError(),
      ),
      player.playingStream.listen((_) => _sync()),
      player.playerStateStream.listen((_) => _sync()),
      player.errorStream.listen((_) => _onStreamError()),
      player.icyMetadataStream.listen(_onIcyMetadata),
    ]);
  }

  /// just_audio pone en cola la emisora nueva hasta que la anterior termine de
  /// conectar, que con una caída puede ser medio minuto. Si todavía no
  /// responde, se deja ese reproductor y se usa otro.
  void _replacePlayer() {
    final stuck = _player;
    for (final subscription in _playerEvents) {
      unawaited(subscription.cancel());
    }
    _playerEvents.clear();
    _player = AudioPlayer();
    // Nace ya en marcha: en pausa parecería que la detuvo el usuario.
    unawaited(_player.play());
    _listen();
    unawaited(stuck.dispose().catchError((Object _) {}));
  }

  /// Arranca el servicio de audio en segundo plano. Debe llamarse una sola vez
  /// antes de `runApp`.
  static Future<RadioAudioHandler> init() {
    return AudioService.init(
      builder: RadioAudioHandler.new,
      config: AudioServiceConfig(
        androidNotificationChannelId: 'com.radiosperumix.app.audio',
        androidNotificationChannelName: appStrings.notificationChannelName,
        androidNotificationChannelDescription:
            appStrings.notificationChannelDescription,
        // Se usan los valores por defecto de androidStopForegroundOnPause (true)
        // y androidNotificationOngoing (false): al pausar o detener, el servicio
        // sale de primer plano y la notificación se puede descartar deslizándola.
        // Con otros valores quedaba fija tras pulsar Detener.
      ),
    );
  }

  /// Canal de `MainActivity.kt` que saca la app de la pantalla de Recientes.
  static const MethodChannel _appChannel = MethodChannel(
    AppConstants.appChannelName,
  );

  /// Ocupa el lugar de Detener en la notificación. Con la app en segundo
  /// plano, detener y cerrar son casi lo mismo, y así el botón se ve en todos
  /// los Android: audio_service solo muestra botones personalizados desde
  /// Android 13.
  static MediaControl get _closeControl => MediaControl(
    androidIcon: 'drawable/ic_notification_close',
    label: appStrings.close,
    action: MediaAction.stop,
  );

  AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _playerEvents = [];

  /// El reproductor que aún está abriendo una transmisión.
  AudioPlayer? _loading;
  final StreamController<String> _errors = StreamController.broadcast();
  final StreamController<String?> _nowPlaying = StreamController.broadcast();
  final StreamController<RadioSkip> _skips = StreamController.broadcast();
  final ValueNotifier<Duration?> _sleepRemaining = ValueNotifier(null);
  final StreamController<PlaybackStatus> _statuses =
      StreamController.broadcast();

  late final Reconnector _reconnector = Reconnector(
    retry: () => unawaited(_connect()),
    giveUp: _onGiveUp,
  );

  /// Se puso en pausa mientras se recuperaba la conexión: al continuar hay que
  /// conectar de nuevo.
  bool _pausedOffline = false;

  /// Ya se avisó que la emisora elegida no conectó.
  bool _failed = false;

  /// Si la emisora elegida no conecta, la app prueba otra enseguida.
  bool _skipOnError = false;
  PlaybackStatus? _lastStatus;

  /// Numera las conexiones, para ignorar lo que llega tarde de la anterior.
  int _request = 0;

  /// Se eligió una emisora y aún no se sabe si conecta.
  bool _opening = false;

  Station? _station;
  DateTime? _pausedAt;
  Timer? _sleepTicker;

  @override
  Stream<PlaybackStatus> get statusStream => _statuses.stream;

  @override
  Stream<String?> get nowPlayingStream => _nowPlaying.stream;

  @override
  Stream<String> get errorStream => _errors.stream;

  @override
  Stream<RadioSkip> get skipStream => _skips.stream;

  @override
  ValueListenable<Duration?> get sleepRemaining => _sleepRemaining;

  // ---------------------------------------------------------------------------
  // Reproducción
  // ---------------------------------------------------------------------------

  @override
  Future<void> playStation(Station station, {bool skipOnError = false}) async {
    _station = station;
    _skipOnError = skipOnError;
    unawaited(_linkControls());
    _pausedAt = null;
    _pausedOffline = false;
    _failed = false;
    _opening = true;
    _reconnector.reset();
    _nowPlaying.add(null);

    final logo = StationLogos.urlFor(station);
    final item = MediaItem(
      id: station.id,
      title: station.nombre,
      artist: station.subtitle.isEmpty
          ? AppConstants.appName
          : station.subtitle,
      album: AppConstants.appName,
      genre: station.genero,
      artUri: logo.isEmpty ? null : Uri.tryParse(logo),
      isLive: true,
    );
    mediaItem.add(item);
    await _connect();
  }

  /// Abre la transmisión de la emisora elegida. También la usa la reconexión.
  Future<void> _connect() async {
    final station = _station;
    final item = mediaItem.value;
    if (station == null || item == null) return;
    final request = ++_request;
    if (_loading == _player) _replacePlayer();
    final player = _player;
    _loading = player;
    try {
      await player
          .setAudioSource(
            AudioSource.uri(Uri.parse(station.urlStream), tag: item),
          )
          .whenComplete(() {
            if (_loading == player) _loading = null;
          })
          .timeout(AppConstants.connectTimeout);
      // play() termina cuando se detiene la reproducción, por eso no se espera.
      if (request != _request) return;
      unawaited(player.play());
      unawaited(_linkControls());
      _opening = false;
      _sync();
    } on PlayerInterruptedException {
      // Se pidió otra emisora antes de que esta terminara de cargar.
    } catch (_) {
      // Mientras tanto el usuario pudo elegir otra.
      if (request != _request) return;
      _opening = false;
      _onPlaybackError();
    }
  }

  /// En radio en vivo, tras una pausa larga se reconecta para volver al
  /// directo en lugar de continuar con audio atrasado del búfer.
  @override
  Future<void> resume() async {
    final station = _station;
    if (station == null) return;
    final pausedAt = _pausedAt;
    final needsResync =
        _pausedOffline ||
        _player.processingState == ProcessingState.idle ||
        (pausedAt != null &&
            DateTime.now().difference(pausedAt) >
                AppConstants.liveResyncAfterPause);
    if (needsResync) {
      await playStation(station);
    } else {
      _pausedAt = null;
      unawaited(_player.play());
      unawaited(_linkControls());
    }
  }

  /// Si la app se reabrió justo después de cerrarla, los botones de la
  /// notificación quedaban sin respuesta (ver `AudioControlsLink.java`).
  Future<void> _linkControls() async {
    try {
      await _appChannel.invokeMethod<void>('linkControls');
    } on Object {
      // Solo hace falta en Android.
    }
  }

  @override
  Future<void> play() => resume();

  @override
  Future<void> skipToNext() async => _skips.add(RadioSkip.next);

  @override
  Future<void> skipToPrevious() async => _skips.add(RadioSkip.previous);

  @override
  Future<void> pause() async {
    _pausedAt = DateTime.now();
    // Primero se pausa: si no, parecería que continúa tras una llamada.
    final waiting = _reconnector.isActive || _opening;
    final paused = _player.pause();
    if (waiting) _holdOffline();
    await paused;
  }

  void _holdOffline() {
    _request++;
    _opening = false;
    _reconnector.reset();
    _pausedOffline = true;
    _sync();
  }

  @override
  Future<void> stopPlayback() async {
    cancelSleepTimer();
    _pausedAt = null;
    _pausedOffline = false;
    _failed = false;
    _opening = false;
    _request++;
    _reconnector.reset();
    _station = null;
    await _player.stop();
    _nowPlaying.add(null);
    // Con el estado en "idle" el sistema retira la notificación.
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
  }

  /// Botón Cerrar de la notificación y de la pantalla de bloqueo (también llega
  /// con la tecla Detener de auriculares o Bluetooth): detiene la radio y
  /// cierra la app.
  @override
  Future<void> stop() async {
    await stopPlayback();
    try {
      await _appChannel.invokeMethod<void>('close');
    } on MissingPluginException {
      // iOS no permite que una app se cierre sola: solo se detiene la radio.
    }
  }

  /// El usuario cerró la app desde recientes (Android): se detiene el audio.
  @override
  Future<void> onTaskRemoved() => stopPlayback();

  /// Al descartar la notificación con la radio en pausa solo se detiene el
  /// audio; la app sigue en Recientes.
  @override
  Future<void> onNotificationDeleted() => stopPlayback();

  // ---------------------------------------------------------------------------
  // Temporizador de apagado
  // ---------------------------------------------------------------------------

  @override
  void setSleepTimer(Duration duration) {
    cancelSleepTimer();
    final endsAt = DateTime.now().add(duration);
    _sleepRemaining.value = duration;
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = endsAt.difference(DateTime.now());
      if (left <= Duration.zero) {
        stopPlayback();
      } else {
        _sleepRemaining.value = left;
      }
    });
  }

  @override
  void cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepRemaining.value = null;
  }

  // ---------------------------------------------------------------------------
  // Estado, errores y metadatos
  // ---------------------------------------------------------------------------

  /// Revisa si la radio se cortó y publica el estado en la app, la
  /// notificación y la pantalla de bloqueo.
  void _sync() {
    final playing = _player.playing;
    final state = _player.processingState;
    if (!playing) {
      // Una llamada la pausó justo mientras se recuperaba.
      if (_reconnector.isActive) return _holdOffline();
      _reconnector.pausedWhileWaiting();
    } else if (_pausedOffline) {
      // Terminó la llamada: just_audio continúa, pero ya no hay conexión.
      final station = _station;
      if (station != null) unawaited(playStation(station));
      return;
    } else {
      switch (state) {
        case ProcessingState.ready:
          if (!_opening && !_failed) _reconnector.playing();
        case ProcessingState.buffering:
          _reconnector.stalled();
        case ProcessingState.idle || ProcessingState.completed:
          if (!_reconnector.isActive) _reconnector.failed();
        case ProcessingState.loading:
          break;
      }
    }
    _publish();
  }

  void _publish() {
    _broadcastState();
    final status = _status;
    if (status == _lastStatus) return;
    _lastStatus = status;
    _statuses.add(status);
  }

  PlaybackStatus get _status {
    if (_reconnector.isActive) return PlaybackStatus.reconnecting;
    if (_opening) return PlaybackStatus.loading;
    if (_pausedOffline) return PlaybackStatus.paused;
    return _toStatus(PlayerState(_player.playing, _player.processingState));
  }

  static PlaybackStatus _toStatus(PlayerState state) {
    switch (state.processingState) {
      case ProcessingState.idle:
      case ProcessingState.completed:
        return PlaybackStatus.idle;
      case ProcessingState.loading:
      case ProcessingState.buffering:
        return state.playing ? PlaybackStatus.loading : PlaybackStatus.paused;
      case ProcessingState.ready:
        return state.playing ? PlaybackStatus.playing : PlaybackStatus.paused;
    }
  }

  /// Publica el estado para la notificación y la pantalla de bloqueo.
  void _broadcastState() {
    if (_failed) return;
    // Mientras se reconecta figura como activa: si no, Android quitaría la
    // notificación y, con la pantalla apagada, dormiría la app.
    final reconnecting = _reconnector.isActive;
    final connecting = reconnecting || _opening;
    final playing = (_player.playing || connecting) && !_pausedOffline;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious.copyWith(
            label: appStrings.previousStation,
          ),
          if (playing)
            MediaControl.pause.copyWith(label: appStrings.pause)
          else
            MediaControl.play.copyWith(label: appStrings.play),
          MediaControl.skipToNext.copyWith(label: appStrings.nextStation),
          _closeControl,
        ],
        systemActions: const {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          MediaAction.stop,
        },
        // Plegada caben tres: Play/Pausa, Siguiente y Cerrar.
        androidCompactActionIndices: const [1, 2, 3],
        processingState: switch (_player.processingState) {
          _ when reconnecting => AudioProcessingState.buffering,
          _ when _opening => AudioProcessingState.loading,
          _ when _pausedOffline => AudioProcessingState.ready,
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }

  /// Errores sueltos del reproductor. Mientras se abre una emisora pueden ser
  /// de la anterior: los de la nueva los informa [_connect].
  void _onStreamError() {
    if (!_opening) _onPlaybackError();
  }

  void _onPlaybackError() {
    if (_station == null || _pausedOffline || _failed) return;
    if (_reconnector.heard) {
      _reconnector.failed();
      // Si se acabaron los intentos, [_onGiveUp] ya avisó.
      if (!_failed) _publish();
      return;
    }
    _showError();
  }

  /// No volvió la conexión: se avisa y se suelta la transmisión.
  void _onGiveUp() {
    _showError();
    unawaited(_player.stop());
  }

  void _showError() {
    _failed = true;
    _lastStatus = null;
    _errors.add(
      appStrings.stationConnectError(_station?.nombre ?? appStrings.theStation),
    );
    if (_skipOnError) return;
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
      ),
    );
  }

  /// El último título recibido y la emisora que lo envió.
  ({String raw, String? stationId})? _lastIcy;

  void _onIcyMetadata(IcyMetadata? metadata) {
    final raw = metadata?.info?.title ?? '';
    final last = _lastIcy;
    final stationId = _station?.id;
    // Al cambiar de emisora, just_audio repite el título de la anterior hasta
    // que la nueva envía el suyo.
    if (raw.isNotEmpty && last?.raw == raw && last?.stationId != stationId) {
      return;
    }
    if (raw.isNotEmpty) _lastIcy = (raw: raw, stationId: stationId);
    final title = cleanIcyTitle(raw, _station?.nombre);
    _nowPlaying.add(title);
    final current = mediaItem.value;
    if (current != null) {
      // Muestra la canción en la notificación en lugar de la frecuencia.
      mediaItem.add(
        current.copyWith(
          artist: title ?? _station?.subtitle ?? AppConstants.appName,
        ),
      );
    }
  }

  /// Limpia el título ICY: descarta valores vacíos, genéricos, iguales al
  /// nombre de la emisora o códigos internos sin espacios (algunas emisoras
  /// envían, por ejemplo, "GRPP-OXIGENO" en lugar de la canción).
  @visibleForTesting
  static String? cleanIcyTitle(String? raw, String? stationName) {
    // Lo escribe la emisora: puede traer cualquier cosa.
    final title = cleanExternalText(raw ?? '', maxLength: 150);
    if (title.isEmpty || title == '-' || title.length < 3) return null;
    if (!title.contains(' ')) return null;
    final lower = title.toLowerCase();
    if (stationName != null && lower == stationName.trim().toLowerCase()) {
      return null;
    }
    const generic = {'unknown', 'live', 'en vivo', 'advertisement', 'ads'};
    if (generic.contains(lower)) return null;
    return title;
  }
}
