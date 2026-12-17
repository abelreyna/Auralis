import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import '../screens/player_screen.dart';
import 'glass.dart';
import 'station_logo.dart';

/// Barra de vidrio flotante sobre las pestañas con la radio que está
/// sonando. Al tocarla se abre el reproductor.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final hasStation = context.select<RadioProvider, bool>(
      (p) => p.currentStation != null,
    );
    if (!hasStation) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: _RadioMiniPlayer(),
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
        : status == PlaybackStatus.reconnecting
        ? context.l10n.reconnecting
        : (station.subtitle.isEmpty
              ? genreLabel(context.l10n, station.genero)
              : station.subtitle);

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
                        if (!hasError && status != PlaybackStatus.reconnecting)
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
      PlaybackStatus.loading ||
      PlaybackStatus.reconnecting => (Icons.pause_rounded, context.l10n.pause),
      PlaybackStatus.error => (Icons.refresh_rounded, context.l10n.retry),
      PlaybackStatus.paused ||
      PlaybackStatus.idle => (Icons.play_arrow_rounded, context.l10n.play),
    };
    return _PlayButton(
      icon: icon,
      tooltip: tooltip,
      loading:
          status == PlaybackStatus.loading ||
          status == PlaybackStatus.reconnecting,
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
