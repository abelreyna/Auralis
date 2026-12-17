import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../widgets/glass.dart';

/// Botones y secciones que señala el recorrido guiado. Cada llave se pone en
/// un solo lugar de la app.
abstract final class TourTargets {
  static final GlobalKey account = GlobalKey(debugLabel: 'tour:account');
  static final GlobalKey country = GlobalKey(debugLabel: 'tour:country');
  static final GlobalKey liveRadios = GlobalKey(debugLabel: 'tour:live');
  static final GlobalKey surprise = GlobalKey(debugLabel: 'tour:surprise');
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
    this.interactive = false,
  });

  /// Sin [target], la tarjeta aparece en el centro (bienvenida y final).
  final GlobalKey? target;
  final IconData icon;
  final String title;
  final String body;

  /// Lo señalado se puede tocar durante el paso (por ejemplo, poner una
  /// radio). Si no, los toques sobre la app no hacen nada.
  final bool interactive;
}

/// Los pasos del recorrido por la app, en el idioma de la app. Quien ya vio un
/// recorrido anterior ([newerThan] mayor que 0) solo ve las novedades.
List<TourStep> appTourSteps(
  BuildContext context, {
  required bool hasAccount,
  required bool signedIn,
  int newerThan = 0,
}) {
  final l10n = context.l10n;
  if (newerThan > 0) {
    return [
      TourStep(
        icon: Icons.radio_rounded,
        title: l10n.tourNewsTitle,
        body: l10n.tourNewsBody,
      ),
      TourStep(
        target: TourTargets.surprise,
        interactive: true,
        icon: Icons.casino_rounded,
        title: l10n.tourRandomTitle,
        body: l10n.tourRandomBody,
      ),
    ];
  }
  return [
    TourStep(
      icon: Icons.waving_hand_rounded,
      title: l10n.tourWelcomeTitle,
      body: l10n.tourWelcomeBody,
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
      interactive: true,
      icon: Icons.radio_rounded,
      title: l10n.tourLiveTitle,
      body: l10n.tourLiveBody,
    ),
    TourStep(
      target: TourTargets.surprise,
      interactive: true,
      icon: Icons.casino_rounded,
      title: l10n.tourRandomTitle,
      body: l10n.tourRandomBody,
    ),
    TourStep(
      target: TourTargets.tabSearch,
      icon: Icons.search_rounded,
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

/// Permite cerrar el recorrido desde afuera, por ejemplo con el botón Atrás.
class AppTourController extends ChangeNotifier {
  /// Cierra el recorrido igual que «Omitir».
  void skip() => notifyListeners();
}

/// Muestra el recorrido sobre toda la app. Termina cuando el usuario llega al
/// final o lo omite. Los pasos cuyo botón no está en pantalla se saltan.
Future<void> showAppTour(
  BuildContext context,
  List<TourStep> steps, {
  AppTourController? controller,
}) {
  final completer = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TourOverlay(
      steps: steps,
      controller: controller,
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
  const _TourOverlay({
    required this.steps,
    required this.onDone,
    this.controller,
  });

  final List<TourStep> steps;
  final VoidCallback onDone;
  final AppTourController? controller;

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
    widget.controller?.addListener(_finish);
    unawaited(_show(0));
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_finish);
    super.dispose();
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
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || _done) return;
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
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final hole = _hole;
    final opening = hole == null || !_step.interactive
        ? null
        : hole.intersect(screen);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Fondo oscuro con un hueco en lo que se explica. Solo pinta.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _HolePainter(hole)),
            ),
          ),
          // Los toques sobre la app no hacen nada, salvo dentro del hueco en
          // los pasos que dejan probar: ahí pasan a la app.
          if (opening == null || opening.isEmpty)
            const Positioned.fill(child: AbsorbPointer())
          else
            for (final rect in _around(opening, screen))
              Positioned.fromRect(rect: rect, child: const AbsorbPointer()),
          // La tarjeta siempre cabe en la pantalla, con sus botones a la vista.
          Positioned.fill(
            child: CustomSingleChildLayout(
              delegate: _CardLayout(
                hole: hole,
                padding: MediaQuery.paddingOf(context),
              ),
              child: _TourCard(
                step: _step,
                index: _index,
                total: _steps.length,
                onSkip: _finish,
                onNext: () => unawaited(_show(_index + 1)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Las franjas de la pantalla alrededor de [hole].
  static Iterable<Rect> _around(Rect hole, Rect screen) => [
    Rect.fromLTRB(screen.left, screen.top, screen.right, hole.top),
    Rect.fromLTRB(screen.left, hole.bottom, screen.right, screen.bottom),
    Rect.fromLTRB(screen.left, hole.top, hole.left, hole.bottom),
    Rect.fromLTRB(hole.right, hole.top, screen.right, hole.bottom),
  ].where((rect) => !rect.isEmpty);
}

/// Pone la tarjeta junto a lo que se explica: debajo o encima, donde quepa.
/// Si no cabe en ningún lado (la cuadrícula de radios ocupa casi toda la
/// pantalla), la pone sobre lo señalado, pegada al borde con más espacio.
/// Nunca se sale de la pantalla.
class _CardLayout extends SingleChildLayoutDelegate {
  const _CardLayout({required this.hole, required this.padding});

  final Rect? hole;
  final EdgeInsets padding;

  static const double _margin = 16;
  static const double _gap = 14;
  static const double _maxWidth = 420;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = math.min(_maxWidth, constraints.maxWidth - 2 * _margin);
    final height = constraints.maxHeight - padding.vertical - 2 * _margin;
    return BoxConstraints(
      maxWidth: math.max(0, width),
      maxHeight: math.max(0, height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (size.width - childSize.width) / 2;
    final minY = padding.top + _margin;
    final maxY = math.max(
      minY,
      size.height - padding.bottom - _margin - childSize.height,
    );
    final hole = this.hole;
    if (hole == null) {
      final centered = (size.height - childSize.height) / 2;
      return Offset(x, centered.clamp(minY, maxY));
    }
    final below = hole.bottom + _gap;
    final above = hole.top - _gap - childSize.height;
    final fitsBelow = below <= maxY;
    final fitsAbove = above >= minY;
    final preferBelow = hole.center.dy < size.height / 2;
    final double y;
    if (fitsBelow && (preferBelow || !fitsAbove)) {
      y = below;
    } else if (fitsAbove) {
      y = above;
    } else {
      // No cabe: sobre lo señalado, en el lado con más espacio libre.
      y = size.height - hole.bottom >= hole.top ? maxY : minY;
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_CardLayout oldDelegate) =>
      oldDelegate.hole != hole || oldDelegate.padding != padding;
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
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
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
                      gradient: LinearGradient(colors: AppColors.brandGradient),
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
                  if (total > 1)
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
              // Si el texto no cabe, se desplaza; los botones siguen a la
              // vista.
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    step.body,
                    style: TextStyle(color: glass.textPrimary, height: 1.35),
                  ),
                ),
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
        ..shader = const LinearGradient(colors: AppColors.brandGradient)
            .createShader(hole)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
  }

  @override
  bool shouldRepaint(_HolePainter oldDelegate) => oldDelegate.hole != hole;
}
