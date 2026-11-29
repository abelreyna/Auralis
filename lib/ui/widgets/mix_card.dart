import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/music_mix.dart';
import '../../providers/music_provider.dart';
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

/// Tarjeta grande de un mix recomendado.
class MixCard extends StatelessWidget {
  const MixCard({super.key, required this.mix});

  final MusicMix mix;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final isCurrent = context
        .select<MusicProvider, bool>((p) => p.currentMix?.id == mix.id ||
            (p.currentMix == null && p.isActive && p.queueTitle == mix.title));
    final dark = Color.lerp(mix.color, Colors.black, 0.55)!;

    return SizedBox(
      width: 150,
      child: GlassPanel(
        radius: 20,
        glow: isCurrent ? AppColors.live : mix.color,
        glowStrength: isCurrent ? 1 : 0.35,
        onTap: () => _play(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [mix.color, dark],
                  ),
                ),
                child: Stack(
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
                      left: 8,
                      bottom: 8,
                      child: Icon(
                        isCurrent
                            ? Icons.volume_up_rounded
                            : Icons.play_circle_fill_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Text(
                mix.description.isEmpty ? 'Mix de YouTube' : mix.description,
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
    if (error != null && !music.isActive) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      music.clearError();
    }
  }
}
