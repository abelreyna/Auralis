import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../widgets/glass.dart';

/// Botones y secciones que señala el recorrido guiado. Cada llave se pone en
/// un solo lugar de la app.
abstract final class TourTargets {
  static final GlobalKey mode = GlobalKey(debugLabel: 'tour:mode');
  static final GlobalKey account = GlobalKey(debugLabel: 'tour:account');
  static final GlobalKey country = GlobalKey(debugLabel: 'tour:country');
  static final GlobalKey liveRadios = GlobalKey(debugLabel: 'tour:live');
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
    this.important = false,
    this.visual,
    this.since = 1,
  });

  /// Sin [target], la tarjeta aparece en el centro (bienvenida y final).
  final GlobalKey? target;
  final IconData icon;
  final String title;
  final String body;

  /// Lo señalado se puede tocar durante el paso (por ejemplo, poner una
  /// radio). Si no, los toques sobre la app no hacen nada.
  final bool interactive;

  /// Algo que el usuario no debe pasar por alto: la tarjeta se resalta y
  /// lleva la etiqueta «Importante».
  final bool important;

  /// Dibujo que va antes del texto.
  final Widget? visual;

  /// Versión del recorrido (`AppConstants.tourVersion`) en que se agregó el
  /// paso.
  final int since;
}

/// Los pasos del recorrido por la app, en el idioma de la app. Con
/// [newerThan], solo los que se agregaron después de esa versión del
/// recorrido (para quien ya vio uno anterior).
List<TourStep> appTourSteps(
  BuildContext context, {
  required bool hasAccount,
  required bool signedIn,
  int newerThan = 0,
}) {
  final l10n = context.l10n;
  final steps = [
    TourStep(
      icon: Icons.waving_hand_rounded,
      title: l10n.tourWelcomeTitle,
      body: l10n.tourWelcomeBody,
    ),
    // YouTube pausa la música si se apaga la pantalla. El candado es la forma
    // de llevar el celular en el bolsillo con la música sonando, así que es lo
    // primero que se explica, aunque su botón solo aparezca cuando suena algo.
    TourStep(
      since: 2,
      important: true,
      icon: Icons.lock_rounded,
      title: l10n.tourLockTitle,
      body: l10n.tourLockBody,
      visual: const _LockComparison(),
    ),
    TourStep(
      target: TourTargets.mode,
      icon: Icons.swap_horiz_rounded,
      title: l10n.tourModeTitle,
      body: l10n.tourModeBody,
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
      since: 2,
      icon: Icons.picture_in_picture_alt_rounded,
      title: l10n.tourFloatingTitle,
      body: l10n.tourFloatingBody,
    ),
    TourStep(
      icon: Icons.cloud_done_rounded,
      title: l10n.tourDoneTitle,
      body: hasAccount ? l10n.tourDoneBody : l10n.tourDoneBodyNoAccount,
    ),
  ];
  return [
    for (final step in steps)
      if (step.since > newerThan) step,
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
    final visual = step.visual;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: step.important
            ? BorderSide(color: glass.liveText, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (step.important) ...[
                const _ImportantLabel(),
                const SizedBox(height: 10),
              ],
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
                    style: TextStyle(color: glass.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
              const SizedBox(height: 10),
              // Si el texto no cabe, se desplaza; los botones siguen a la
              // vista.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (visual != null) ...[
                        visual,
                        const SizedBox(height: 12),
                      ],
                      Text(
                        step.body,
                        style: TextStyle(
                          color: glass.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ],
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

/// Etiqueta «Importante» de los pasos que no hay que pasar por alto.
class _ImportantLabel extends StatelessWidget {
  const _ImportantLabel();

  @override
  Widget build(BuildContext context) {
    final color = context.glass.liveText;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.priority_high_rounded, size: 16, color: color),
            const SizedBox(width: 2),
            Text(
              context.l10n.tourImportant,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El botón de bloqueo del celular pausa la música; el candado de la app la
/// deja sonar. Se dibuja porque el candado solo aparece cuando suena música.
class _LockComparison extends StatelessWidget {
  const _LockComparison();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _LockOption(
              good: false,
              icon: Icons.power_settings_new_rounded,
              label: l10n.tourLockPhoneLabel,
              result: l10n.tourLockPhoneResult,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _LockOption(
              good: true,
              icon: Icons.lock_outline_rounded,
              label: l10n.tourLockAppLabel,
              result: l10n.tourLockAppResult,
            ),
          ),
        ],
      ),
    );
  }
}

class _LockOption extends StatelessWidget {
  const _LockOption({
    required this.good,
    required this.icon,
    required this.label,
    required this.result,
  });

  final bool good;
  final IconData icon;
  final String label;
  final String result;

  static const Color _ok = Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final accent = good ? AppColors.playlistGradient.first : glass.liveText;
    final surface = Theme.of(context).colorScheme.surface;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accent.withValues(alpha: good ? 0.8 : 0.45),
            width: good ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: good
                          ? const LinearGradient(
                              colors: AppColors.playlistGradient,
                            )
                          : null,
                      color: good
                          ? null
                          : glass.textSecondary.withValues(alpha: 0.15),
                    ),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        icon,
                        size: 26,
                        color: good ? Colors.white : glass.textSecondary,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -5,
                    bottom: -5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: good ? _ok : AppColors.live,
                        border: Border.all(color: surface, width: 2),
                      ),
                      child: SizedBox.square(
                        dimension: 24,
                        child: Icon(
                          good ? Icons.check_rounded : Icons.close_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: glass.textSecondary,
                  fontSize: 12.5,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                result,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: good ? glass.textPrimary : glass.liveText,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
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
        ..shader = const LinearGradient(colors: AppColors.playlistGradient)
            .createShader(hole)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
  }

  @override
  bool shouldRepaint(_HolePainter oldDelegate) => oldDelegate.hole != hole;
}
