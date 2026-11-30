import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import '../screens/player_screen.dart';
import 'add_to_playlist_sheet.dart';
import 'glass.dart';
import 'song_tile.dart';
import 'station_logo.dart';

/// Barra de vidrio flotante sobre las pestañas con lo que está sonando: la
/// radio o la música. Al tocarla se abre el reproductor.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final hasStation = context.select<RadioProvider, bool>(
      (p) => p.currentStation != null,
    );
    final hasMusic = context.select<MusicProvider, bool>((p) => p.isActive);
    final Widget? content = hasStation
        ? const _RadioMiniPlayer()
        : (hasMusic ? const _MusicMiniPlayer() : null);
    if (content == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: content,
    );
  }
}

class _RadioMiniPlayer extends StatelessWidget {
  const _RadioMiniPlayer();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final provider = context.watch<RadioProvider>();
    final station = provider.currentStation!;
    final status = provider.status;
    final hasError = status == PlaybackStatus.error;
    final nowPlaying = provider.nowPlaying;
    final title = nowPlaying == null
        ? station.nombre
        : '$nowPlaying • ${station.nombre}';
    final detail = hasError
        ? context.l10n.connectFailedTapRetry
        : (station.subtitle.isEmpty
              ? genreLabel(context.l10n, station.genero)
              : station.subtitle);
    final narrow = MediaQuery.sizeOf(context).width < 400;

    return GlassPanel(
      strong: true,
      blur: true,
      radius: 20,
      glow: AppColors.live,
      glowStrength: status == PlaybackStatus.playing ? 0.5 : 0.15,
      onTap: () => PlayerScreen.open(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
        child: Row(
          children: [
            Hero(
              tag: 'logo-${station.id}',
              child: StationLogo(station: station, size: 46, borderRadius: 12),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        if (!hasError)
                          TextSpan(
                            text: '${context.l10n.liveShort}  ',
                            style: TextStyle(
                              color: glass.liveText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        TextSpan(text: detail),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasError ? glass.liveText : glass.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            PlayPauseButton(
              status: status,
              onPressed: provider.togglePlayPause,
            ),
            if (narrow)
              _GradientIconButton(
                tooltip: context.l10n.addToPlaylist,
                onPressed: nowPlaying == null
                    ? null
                    : () => showRadioSongSheet(context, nowPlaying),
              )
            else
              GradientButton(
                label: context.l10n.playlistButton,
                compact: true,
                onPressed: nowPlaying == null
                    ? null
                    : () => showRadioSongSheet(context, nowPlaying),
              ),
            IconButton(
              tooltip: context.l10n.stop,
              onPressed: provider.stop,
              icon: Icon(Icons.stop_rounded, color: glass.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _MusicMiniPlayer extends StatelessWidget {
  const _MusicMiniPlayer();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final music = context.watch<MusicProvider>();
    final song = music.current;
    final title = song?.displayTitle ?? music.queueTitle;
    final detail =
        music.errorMessage ??
        (song == null || song.artist.isEmpty
            ? context.l10n.youtube
            : song.artist);

    return GlassPanel(
      strong: true,
      blur: true,
      radius: 20,
      glow: AppColors.playlistGradient.last,
      glowStrength: music.isPlaying ? 0.5 : 0.15,
      onTap: music.expand,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
        child: Row(
          children: [
            if (song != null)
              SongThumbnail(song: song, size: 46)
            else
              const SizedBox.square(
                dimension: 46,
                child: Icon(Icons.queue_music_rounded),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: glass.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            _RepeatSongButton(music: music),
            MusicPlayPauseButton(
              status: music.status,
              onPressed: music.togglePlayPause,
            ),
            IconButton(
              tooltip: context.l10n.next,
              visualDensity: VisualDensity.compact,
              onPressed: music.hasNext ? music.next : null,
              icon: const Icon(Icons.skip_next_rounded),
            ),
            IconButton(
              tooltip: context.l10n.closeMusic,
              visualDensity: VisualDensity.compact,
              onPressed: music.close,
              icon: Icon(Icons.close_rounded, color: glass.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Repetir la canción que suena, o quitar la repetición. Se enciende en rojo
/// mientras se repite algo, igual que en el reproductor a pantalla completa.
/// (Sin avisos emergentes: taparían el video, y YouTube no lo permite.)
class _RepeatSongButton extends StatelessWidget {
  const _RepeatSongButton({required this.music});

  final MusicProvider music;

  @override
  Widget build(BuildContext context) {
    final repeat = music.repeat;
    return IconButton(
      tooltip: repeat == MusicRepeat.off
          ? context.l10n.repeatThisSong
          : context.l10n.stopRepeating,
      visualDensity: VisualDensity.compact,
      isSelected: repeat != MusicRepeat.off,
      onPressed: music.toggleRepeatSong,
      icon: Icon(
        repeat == MusicRepeat.all
            ? Icons.repeat_rounded
            : Icons.repeat_one_rounded,
        color: repeat == MusicRepeat.off
            ? context.glass.textSecondary
            : AppColors.live,
      ),
    );
  }
}

class _GradientIconButton extends StatelessWidget {
  const _GradientIconButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: Material(
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: AppColors.playlistGradient),
            ),
            child: InkWell(
              onTap: onPressed,
              child: const SizedBox.square(
                dimension: 36,
                child: Icon(Icons.add_rounded, color: Colors.white, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón de Play/Pausa de la radio que muestra un indicador mientras conecta.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.status,
    required this.onPressed,
    this.size = 24,
    this.filled = false,
  });

  final PlaybackStatus status;
  final VoidCallback onPressed;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String tooltip) = switch (status) {
      PlaybackStatus.playing => (Icons.pause_rounded, context.l10n.pause),
      PlaybackStatus.loading => (Icons.pause_rounded, context.l10n.pause),
      PlaybackStatus.error => (Icons.refresh_rounded, context.l10n.retry),
      PlaybackStatus.paused ||
      PlaybackStatus.idle => (Icons.play_arrow_rounded, context.l10n.play),
    };
    return _PlayButton(
      icon: icon,
      tooltip: tooltip,
      loading: status == PlaybackStatus.loading,
      onPressed: onPressed,
      size: size,
      filled: filled,
    );
  }
}

/// Botón de Play/Pausa de la música.
class MusicPlayPauseButton extends StatelessWidget {
  const MusicPlayPauseButton({
    super.key,
    required this.status,
    required this.onPressed,
    this.size = 24,
    this.filled = false,
  });

  final MusicStatus status;
  final VoidCallback onPressed;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String tooltip) = switch (status) {
      MusicStatus.playing ||
      MusicStatus.loading => (Icons.pause_rounded, context.l10n.pause),
      MusicStatus.error => (Icons.refresh_rounded, context.l10n.retry),
      MusicStatus.paused ||
      MusicStatus.idle => (Icons.play_arrow_rounded, context.l10n.play),
    };
    return _PlayButton(
      icon: icon,
      tooltip: tooltip,
      loading: status == MusicStatus.loading,
      onPressed: onPressed,
      size: size,
      filled: filled,
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.icon,
    required this.tooltip,
    required this.loading,
    required this.onPressed,
    required this.size,
    required this.filled,
  });

  final IconData icon;
  final String tooltip;
  final bool loading;
  final VoidCallback onPressed;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final Widget child = loading
        ? SizedBox.square(
            dimension: size * 0.8,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: filled ? Colors.white : AppColors.live,
            ),
          )
        : Icon(icon, size: size);

    if (!filled) {
      return IconButton(tooltip: tooltip, onPressed: onPressed, icon: child);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.live.withValues(alpha: 0.5),
            blurRadius: 24,
          ),
        ],
      ),
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        iconSize: size,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.live,
          foregroundColor: Colors.white,
        ),
        padding: EdgeInsets.all(size * 0.4),
        icon: child,
      ),
    );
  }
}
