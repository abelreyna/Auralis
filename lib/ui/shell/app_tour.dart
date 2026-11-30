import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../widgets/glass.dart';

/// Botones y secciones que señala el recorrido guiado. Cada llave se pone en
/// un solo lugar de la app.
abstract final class TourTargets {
  static final GlobalKey mode = GlobalKey(debugLabel: 'tour:mode');
  static final GlobalKey search = GlobalKey(debugLabel: 'tour:search');
  static final GlobalKey account = GlobalKey(debugLabel: 'tour:account');
  static final GlobalKey country = GlobalKey(debugLabel: 'tour:country');
  static final GlobalKey liveRadios = GlobalKey(debugLabel: 'tour:live');
  static final GlobalKey genres = GlobalKey(debugLabel: 'tour:genres');
  static final GlobalKey tabSearch = GlobalKey(debugLabel: 'tour:tab-search');
  static final GlobalKey tabLibrary = GlobalKey(debugLabel: 'tour:tab-library');
  static final GlobalKey tabSettings = GlobalKey(
    debugLabel: 'tour:tab-settings',
  );
}

/// Un paso del recorrido: qué se señala y qué se explica.
class TourStep {
  const TourStep({
    required this.icon,
    required this.title,
    required this.body,
    this.target,
  });

  /// Sin [target], la tarjeta aparece en el centro (bienvenida y final).
  final GlobalKey? target;
  final IconData icon;
  final String title;
  final String body;
}

/// Los pasos del recorrido por la app, en el idioma de la app.
List<TourStep> appTourSteps(
  BuildContext context, {
  required bool hasAccount,
  required bool signedIn,
}) {
  final l10n = context.l10n;
  return [
    TourStep(
      icon: Icons.waving_hand_rounded,
      title: l10n.tourWelcomeTitle,
      body: l10n.tourWelcomeBody,
    ),
    TourStep(
      target: TourTargets.mode,
      icon: Icons.swap_horiz_rounded,
      title: l10n.tourModeTitle,
      body: l10n.tourModeBody,
    ),
    TourStep(
      target: TourTargets.search,
      icon: Icons.search_rounded,
      title: l10n.tourSearchTitle,
      body: l10n.tourSearchBody,
    ),
    if (hasAccount)
      TourStep(
        target: TourTargets.account,
        icon: Icons.account_circle_rounded,
        title: l10n.tourAccountTitle,
        body: signedIn ? l10n.tourAccountBody : l10n.tourAccountSignedOutBody,
      ),
    TourStep(
      target: TourTargets.country,
      icon: Icons.public_rounded,
      title: l10n.tourCountryTitle,
      body: l10n.tourCountryBody,
    ),
    TourStep(
      target: TourTargets.liveRadios,
      icon: Icons.radio_rounded,
      title: l10n.tourLiveTitle,
      body: l10n.tourLiveBody,
    ),
    TourStep(
      target: TourTargets.genres,
      icon: Icons.category_rounded,
      title: l10n.tourGenresTitle,
      body: l10n.tourGenresBody,
    ),
    TourStep(
      target: TourTargets.tabSearch,
      icon: Icons.mic_rounded,
      title: l10n.tourVoiceTitle,
      body: l10n.tourVoiceBody,
    ),
    TourStep(
      target: TourTargets.tabLibrary,
      icon: Icons.favorite_rounded,
      title: l10n.tourLibraryTitle,
      body: l10n.tourLibraryBody,
    ),
    TourStep(
      target: TourTargets.tabSettings,
      icon: Icons.settings_rounded,
      title: l10n.tourSettingsTitle,
      body: l10n.tourSettingsBody,
    ),
    TourStep(
      icon: Icons.cloud_done_rounded,
      title: l10n.tourDoneTitle,
      body: hasAccount ? l10n.tourDoneBody : l10n.tourDoneBodyNoAccount,
    ),
  ];
}

/// Muestra el recorrido sobre toda la app. Termina cuando el usuario llega al
/// final o lo omite. Los pasos cuyo botón no está en pantalla se saltan.
Future<void> showAppTour(BuildContext context, List<TourStep> steps) {
  final completer = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TourOverlay(
      steps: steps,
      onDone: () {
        entry
          ..remove()
          ..dispose();
        completer.complete();
      },
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  return completer.future;
}

class _TourOverlay extends StatefulWidget {
  const _TourOverlay({required this.steps, required this.onDone});

  final List<TourStep> steps;
  final VoidCallback onDone;

  @override
  State<_TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<_TourOverlay> {
  /// Pasos que se pueden mostrar (los que tienen su botón en pantalla).
  late final List<TourStep> _steps = [
    for (final step in widget.steps)
      if (step.target == null || step.target!.currentContext != null) step,
  ];
  int _index = 0;
  Rect? _hole;
  bool _done = false;

  TourStep get _step => _steps[_index];

  @override
  void initState() {
    super.initState();
    unawaited(_show(0));
  }

  Future<void> _show(int index) async {
    if (index >= _steps.length) return _finish();
    final target = _steps[index].target;
    final targetContext = target?.currentContext;
    if (target != null && targetContext == null) return _show(index + 1);
    if (targetContext != null && targetContext.mounted) {
      // Si está dentro de una lista, se desplaza hasta que se vea.
      await Scrollable.ensureVisible(
        targetContext,
        alignment: 0.3,
        duration: const Duration(milliseconds: 250),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    setState(() {
      _index = index;
      _hole = _rectOf(target);
    });
  }

  Rect? _rectOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final overlay = context.findRenderObject();
    final origin = overlay is RenderBox
        ? box.localToGlobal(Offset.zero, ancestor: overlay)
        : box.localToGlobal(Offset.zero);
    return (origin & box.size).inflate(6);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    if (_steps.isEmpty) return const SizedBox.shrink();
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final hole = _hole;
    final below = hole == null || hole.center.dy < size.height / 2;
    final card = _TourCard(
      step: _step,
      index: _index,
      total: _steps.length,
      onSkip: _finish,
      onNext: () => unawaited(_show(_index + 1)),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Fondo oscuro con un hueco en el botón que se explica. Los toques
          // fuera de la tarjeta no hacen nada.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(painter: _HolePainter(hole)),
            ),
          ),
          if (hole == null)
            Center(
              child: Padding(padding: const EdgeInsets.all(20), child: card),
            )
          else
            Positioned(
              left: 16,
              right: 16,
              top: below ? hole.bottom + 14 : null,
              bottom: below ? null : size.height - hole.top + 14,
              child: Align(
                alignment: below ? Alignment.topCenter : Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: below
                        ? size.height - hole.bottom - 30 - padding.bottom
                        : hole.top - 30 - padding.top,
                  ),
                  child: SingleChildScrollView(child: card),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.step,
    required this.index,
    required this.total,
    required this.onSkip,
    required this.onNext,
  });

  final TourStep step;
  final int index;
  final int total;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final l10n = context.l10n;
    final last = index == total - 1;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 12,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: AppColors.playlistGradient,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(step.icon, color: Colors.white, size: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        step.title,
                        style: TextStyle(
                          color: glass.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      l10n.tourProgress(index + 1, total),
                      style: TextStyle(
                        color: glass.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  step.body,
                  style: TextStyle(color: glass.textPrimary, height: 1.35),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (!last)
                      TextButton(onPressed: onSkip, child: Text(l10n.tourSkip)),
                    const Spacer(),
                    GradientButton(
                      icon: last
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      label: last ? l10n.tourFinish : l10n.tourNext,
                      onPressed: last ? onSkip : onNext,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Oscurece la pantalla menos el botón que se explica, con un borde de neón.
class _HolePainter extends CustomPainter {
  const _HolePainter(this.hole);

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Path()..addRect(Offset.zero & size);
    final dim = Paint()..color = Colors.black.withValues(alpha: 0.72);
    final hole = this.hole;
    if (hole == null) {
      canvas.drawPath(screen, dim);
      return;
    }
    final rrect = RRect.fromRectAndRadius(hole, const Radius.circular(18));
    canvas.drawPath(
      Path.combine(PathOperation.difference, screen, Path()..addRRect(rrect)),
      dim,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = const LinearGradient(colors: AppColors.playlistGradient)
            .createShader(hole)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
  }

  @override
  bool shouldRepaint(_HolePainter oldDelegate) => oldDelegate.hole != hole;
}
