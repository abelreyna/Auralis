import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';
import '../../providers/radio_provider.dart';
import '../../services/audio_handler.dart';
import '../../services/device_service.dart';
import '../../services/share_service.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/mini_player.dart';
import '../widgets/share_origin.dart';
import '../widgets/station_logo.dart';

/// Reproductor de radio a pantalla completa con logo, metadatos en vivo,
/// temporizador de apagado, «+ Playlist» y opción de compartir.
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const PlayerScreen()));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final station = provider.currentStation;

    // Si se detiene la radio desde la notificación, se vuelve al inicio.
    if (station == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = Navigator.of(context);
        if (navigator.canPop()) navigator.pop();
      });
      return const AppBackground();
    }

    final glass = context.glass;
    final playing = provider.status == PlaybackStatus.playing;
    final nowPlaying = provider.nowPlaying;

    return AppBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: context.l10n.close,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(context.l10n.nowListening),
          centerTitle: true,
          actions: [
            Builder(
              builder: (buttonContext) => IconButton(
                tooltip: context.l10n.shareStation,
                icon: const Icon(Icons.share_outlined),
                onPressed: () => context.read<ShareService>().shareStation(
                  station,
                  origin: shareOriginOf(buttonContext),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final artSize = (constraints.maxWidth - 96)
                  .clamp(160.0, 300.0)
                  .toDouble();
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      GlassPanel(
                        radius: 32,
                        glow: AppColors.live,
                        glowStrength: playing ? 1 : 0.3,
                        padding: const EdgeInsets.all(20),
                        child: Hero(
                          tag: 'logo-${station.id}',
                          child: StationLogo(
                            station: station,
                            size: artSize,
                            borderRadius: 24,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _StationInfo(station: station),
                      const SizedBox(height: 16),
                      _LiveMetadata(
                        status: provider.status,
                        nowPlaying: nowPlaying,
                        errorMessage: provider.errorMessage,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            tooltip: provider.isFavorite(station)
                                ? context.l10n.removeFavorite
                                : context.l10n.addFavorite,
                            iconSize: 28,
                            onPressed: () => provider.toggleFavorite(station),
                            icon: Icon(
                              provider.isFavorite(station)
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: provider.isFavorite(station)
                                  ? AppColors.live
                                  : glass.textSecondary,
                            ),
                          ),
                          PlayPauseButton(
                            status: provider.status,
                            onPressed: provider.togglePlayPause,
                            size: 44,
                            filled: true,
                          ),
                          IconButton(
                            tooltip: context.l10n.stop,
                            iconSize: 32,
                            onPressed: provider.stop,
                            icon: Icon(
                              Icons.stop_rounded,
                              color: glass.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          GradientButton(
                            label: context.l10n.playlistButton,
                            onPressed: nowPlaying == null
                                ? null
                                : () => showRadioSongSheet(context, nowPlaying),
                          ),
                          const _SleepTimerButton(),
                        ],
                      ),
                      if (nowPlaying == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            context.l10n.playlistNeedsSong,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: glass.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StationInfo extends StatelessWidget {
  const _StationInfo({required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    // De qué país es la radio sorpresa.
    final country = context.select<RadioProvider, String?>((p) {
      final code = p.surpriseCountry;
      return code == null
          ? null
          : '${countryFlag(code)} ${p.countryName(code)}';
    });
    final details = [
      ?country,
      station.frecuencia,
      station.region,
      genreLabel(context.l10n, station.genero),
    ].where((part) => part.isNotEmpty).join(' · ');
    return Column(
      children: [
        Text(
          station.nombre,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: glass.textPrimary,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            details,
            textAlign: TextAlign.center,
            style: TextStyle(color: glass.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Muestra la canción en curso (ICY), el estado de conexión o el error.
class _LiveMetadata extends StatelessWidget {
  const _LiveMetadata({
    required this.status,
    required this.nowPlaying,
    required this.errorMessage,
  });

  final PlaybackStatus status;
  final String? nowPlaying;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    if (status == PlaybackStatus.error) {
      return Text(
        errorMessage ?? context.l10n.stationPlayError,
        textAlign: TextAlign.center,
        style: TextStyle(color: glass.liveText),
      );
    }

    return Column(
      children: [
        GlassPanel(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: switch (status) {
            PlaybackStatus.loading => Text(
              context.l10n.connecting,
              style: TextStyle(color: glass.textSecondary, fontSize: 12),
            ),
            PlaybackStatus.paused => Text(
              context.l10n.paused,
              style: TextStyle(color: glass.textSecondary, fontSize: 12),
            ),
            _ => const LiveBadge(),
          },
        ),
        if (nowPlaying != null) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.music_note_rounded,
                size: 18,
                color: AppColors.live,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  nowPlaying!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: glass.textPrimary, fontSize: 17),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Botón del temporizador de apagado con la cuenta regresiva.
class _SleepTimerButton extends StatelessWidget {
  const _SleepTimerButton();

  static String _format(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<RadioProvider>();
    final glass = context.glass;
    return ValueListenableBuilder<Duration?>(
      valueListenable: provider.sleepRemaining,
      builder: (context, remaining, _) {
        final active = remaining != null;
        return GlassPanel(
          radius: 40,
          glow: active ? AppColors.genre('Folklore') : null,
          onTap: () => _showSleepTimerSheet(context, active),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? Icons.bedtime : Icons.bedtime_outlined,
                size: 20,
                color: glass.textPrimary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  active
                      ? context.l10n.sleepTimerEndsIn(_format(remaining))
                      : context.l10n.sleepTimer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSleepTimerSheet(BuildContext context, bool active) async {
    final provider = context.read<RadioProvider>();
    // Duration.zero representa "cancelar el temporizador".
    final selected = await showModalBottomSheet<Duration>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                sheetContext.l10n.sleepTimerTitle,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final minutes in AppConstants.sleepTimerMinutes)
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text(sheetContext.l10n.minutes(minutes)),
                onTap: () =>
                    Navigator.of(sheetContext).pop(Duration(minutes: minutes)),
              ),
            if (active)
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: Text(sheetContext.l10n.cancelSleepTimer),
                onTap: () => Navigator.of(sheetContext).pop(Duration.zero),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    provider.setSleepTimer(selected == Duration.zero ? null : selected);
  }
}
