import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/music_provider.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_tile.dart';

/// Capa del video de YouTube, encima de toda la app.
///
/// El reproductor es uno solo y nunca se vuelve a crear: se mueve entre el
/// reproductor a pantalla completa y una ventana flotante de 200 × 200 que se
/// puede arrastrar. Así el video siempre está a la vista mientras suena, como
/// exige YouTube.
class MusicPlayerLayer extends StatefulWidget {
  const MusicPlayerLayer({super.key});

  /// Tamaño mínimo del reproductor según los términos de YouTube.
  static const double floatingSize = 200;
  static const double handleHeight = 32;

  @override
  State<MusicPlayerLayer> createState() => _MusicPlayerLayerState();
}

class _MusicPlayerLayerState extends State<MusicPlayerLayer> {
  final GlobalKey _videoKey = GlobalKey();

  /// Esquina superior izquierda de la ventana flotante (con su barra).
  Offset? _floatingOffset;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    if (!music.isActive) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = MediaQuery.paddingOf(context);
        final screen = constraints.biggest;
        final expanded = music.expanded;

        const header = 64.0;
        final videoSize = math.max(
          MusicPlayerLayer.floatingSize,
          math.min(screen.width - 48, math.min(360.0, screen.height * 0.42)),
        );
        final expandedRect = Rect.fromLTWH(
          (screen.width - videoSize) / 2,
          padding.top + header,
          videoSize,
          videoSize,
        );

        const floatSize = MusicPlayerLayer.floatingSize;
        const handle = MusicPlayerLayer.handleHeight;
        // padding.bottom ya incluye la barra inferior y el mini reproductor.
        final maxTop = screen.height - padding.bottom - floatSize - handle - 8;
        final minTop = padding.top + 8;
        final offset = _clamp(
          _floatingOffset ??
              Offset(screen.width - floatSize - 12, math.max(minTop, maxTop)),
          screen,
          minTop,
          math.max(minTop, maxTop),
        );
        final rect = expanded
            ? expandedRect
            : Rect.fromLTWH(offset.dx, offset.dy + handle, floatSize, floatSize);

        return Stack(
          children: [
            if (expanded)
              Positioned.fill(child: _ExpandedPanel(videoRect: expandedRect))
            else
              Positioned(
                left: offset.dx,
                top: offset.dy,
                width: floatSize,
                height: handle,
                child: _FloatingHandle(
                  onDragUpdate: (delta) => setState(() {
                    _dragging = true;
                    _floatingOffset = _clamp(
                      offset + delta,
                      screen,
                      minTop,
                      math.max(minTop, maxTop),
                    );
                  }),
                  onDragEnd: () => setState(() {
                    _dragging = false;
                    // Se pega al lado más cercano.
                    final left = offset.dx + floatSize / 2 < screen.width / 2;
                    _floatingOffset = Offset(
                      left ? 12 : screen.width - floatSize - 12,
                      offset.dy,
                    );
                  }),
                ),
              ),
            AnimatedPositioned(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height: rect.height,
              child: _VideoFrame(
                expanded: expanded,
                child: KeyedSubtree(
                  key: _videoKey,
                  child: music.video.buildView(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static Offset _clamp(Offset value, Size screen, double minTop, double maxTop) {
    return Offset(
      value.dx.clamp(8, screen.width - MusicPlayerLayer.floatingSize - 8),
      value.dy.clamp(minTop, maxTop),
    );
  }
}

/// Marco del video con el brillo de neón.
class _VideoFrame extends StatelessWidget {
  const _VideoFrame({required this.expanded, required this.child});

  final bool expanded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: Radius.circular(expanded ? 20 : 0),
      bottom: const Radius.circular(20),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: Colors.black,
        boxShadow: [
          BoxShadow(
            color: (expanded ? AppColors.live : AppColors.playlistGradient.last)
                .withValues(alpha: expanded ? 0.45 : 0.3),
            blurRadius: expanded ? 32 : 16,
            spreadRadius: expanded ? 2 : 0,
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

/// Barra de la ventana flotante: se arrastra, abre el reproductor o lo cierra.
class _FloatingHandle extends StatelessWidget {
  const _FloatingHandle({required this.onDragUpdate, required this.onDragEnd});

  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final music = context.read<MusicProvider>();
    final glass = context.glass;
    return GestureDetector(
      onPanUpdate: (details) => onDragUpdate(details.delta),
      onPanEnd: (_) => onDragEnd(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: glass.glassStrong,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          border: Border.all(color: glass.glassBorder),
        ),
        child: Row(
          children: [
            const SizedBox(width: 8),
            Icon(Icons.drag_indicator_rounded, size: 18, color: glass.textSecondary),
            const Spacer(),
            _HandleButton(
              icon: Icons.open_in_full_rounded,
              tooltip: 'Abrir reproductor',
              onPressed: music.expand,
            ),
            _HandleButton(
              icon: Icons.close_rounded,
              tooltip: 'Cerrar música',
              onPressed: music.close,
            ),
          ],
        ),
      ),
    );
  }
}

class _HandleButton extends StatelessWidget {
  const _HandleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 36, height: 32),
      iconSize: 18,
      icon: Icon(icon, color: context.glass.textPrimary),
    );
  }
}

/// Reproductor de música a pantalla completa. El video se dibuja encima, en
/// [videoRect]; aquí solo se le reserva el espacio.
class _ExpandedPanel extends StatelessWidget {
  const _ExpandedPanel({required this.videoRect});

  final Rect videoRect;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final music = context.watch<MusicProvider>();
    final song = music.current;
    final queue = music.queue;

    return AppBackground(
      child: Column(
        children: [
          SizedBox(
            height: videoRect.top,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Minimizar',
                    onPressed: music.collapse,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'REPRODUCIENDO',
                          style: TextStyle(
                            color: glass.textSecondary,
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          music.queueTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar música',
                    onPressed: music.close,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: videoRect.height),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(
                top: 20,
                bottom: MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Text(
                        song?.displayTitle ?? music.queueTitle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        music.errorMessage ??
                            (song == null || song.artist.isEmpty
                                ? 'YouTube'
                                : song.artist),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: music.errorMessage != null
                              ? glass.liveText
                              : glass.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: music.shuffle
                          ? 'Desactivar aleatorio'
                          : 'Activar aleatorio',
                      onPressed: music.toggleShuffle,
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: music.shuffle ? AppColors.live : glass.textSecondary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Anterior',
                      iconSize: 36,
                      onPressed: music.hasPrevious ? music.previous : null,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    MusicPlayPauseButton(
                      status: music.status,
                      onPressed: music.togglePlayPause,
                      size: 36,
                      filled: true,
                    ),
                    IconButton(
                      tooltip: 'Siguiente',
                      iconSize: 36,
                      onPressed: music.hasNext ? music.next : null,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                    IconButton(
                      tooltip: switch (music.repeat) {
                        MusicRepeat.off => 'Repetir la lista',
                        MusicRepeat.all => 'Repetir la canción',
                        MusicRepeat.one => 'No repetir',
                      },
                      onPressed: music.cycleRepeat,
                      icon: Icon(
                        music.repeat == MusicRepeat.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                        color: music.repeat == MusicRepeat.off
                            ? glass.textSecondary
                            : AppColors.live,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: GradientButton(
                    label: 'Playlist',
                    onPressed: song == null
                        ? null
                        : () => showAddToPlaylistSheet(context, song),
                  ),
                ),
                const SizedBox(height: 8),
                if (music.currentMix != null)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Mix de YouTube: las canciones pasan solas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: glass.textSecondary),
                    ),
                  )
                else if (queue.length > 1) ...[
                  const SectionHeader('A continuación'),
                  for (var i = 0; i < queue.length; i++)
                    SongTile(song: queue[i], onTap: () => music.playAt(i)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
