import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/music_mix.dart';
import '../../providers/music_provider.dart';
import '../screens/mix_screen.dart';
import '../shell/shell_controller.dart';
import 'glass.dart';

/// Fila horizontal de «Recomendados».
class MixCarousel extends StatelessWidget {
  const MixCarousel({super.key, required this.mixes});

  final List<MusicMix> mixes;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 206,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        clipBehavior: Clip.none,
        itemCount: mixes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => MixCard(mix: mixes[index]),
      ),
    );
  }
}

/// Tarjeta grande de un mix recomendado. Al tocarla se abre la lista de sus
/// canciones; el botón ▶ lo reproduce directamente, en un orden nuevo.
class MixCard extends StatelessWidget {
  const MixCard({super.key, required this.mix});

  final MusicMix mix;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final isCurrent = context.select<MusicProvider, bool>(
      (p) => p.isActive && p.playingMix?.id == mix.id,
    );
    final preparing = context.select<MusicProvider, bool>(
      (p) => p.preparingMixId == mix.id,
    );

    return SizedBox(
      width: 150,
      child: GlassPanel(
        radius: 20,
        glow: isCurrent ? AppColors.live : mix.color,
        glowStrength: isCurrent ? 1 : 0.35,
        onTap: () => context.read<ShellController>().push(MixScreen(mix: mix)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(6),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: MixArtwork(
                  mix: mix,
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          mix.title,
                          maxLines: 3,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            height: 1.1,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: preparing
                            ? const Padding(
                                padding: EdgeInsets.all(11),
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: isCurrent
                                    ? context.l10n.goToNowPlaying
                                    : context.l10n.playMix(mix.title),
                                onPressed: isCurrent
                                    ? context.read<MusicProvider>().expand
                                    : () => _play(context),
                                iconSize: 30,
                                icon: Icon(
                                  isCurrent
                                      ? Icons.volume_up_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Text(
                mix.description.isEmpty
                    ? context.l10n.youtubeMix
                    : mix.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: glass.textSecondary, fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _play(BuildContext context) async {
    final music = context.read<MusicProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await music.playMix(mix);
    final error = music.errorMessage;
    // Sin música sonando no hay video que el aviso pueda tapar.
    if (error != null && !music.isActive) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      music.clearError();
    }
  }
}

/// Portada de un mix: degradado de su color con ondas de sonido. [child] va
/// encima (el título y el botón de la tarjeta).
class MixArtwork extends StatelessWidget {
  const MixArtwork({super.key, required this.mix, this.child});

  final MusicMix mix;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(mix.color, Colors.black, 0.55)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [mix.color, dark],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -12,
            bottom: -16,
            child: Icon(
              Icons.graphic_eq_rounded,
              size: 96,
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}
