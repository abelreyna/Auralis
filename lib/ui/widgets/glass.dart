import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../l10n/l10n.dart';

/// Fondo degradado de la app (violeta arriba a la derecha, azul noche abajo).
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.glass.background;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
          stops: const [0, 0.45, 1],
        ),
      ),
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Panel de vidrio: relleno translúcido, borde fino y brillo de neón opcional.
///
/// [blur] desenfoca lo que hay detrás. Es costoso, así que solo se usa en la
/// barra inferior, el mini reproductor y el selector de arriba.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 20,
    this.glow,
    this.glowStrength = 1,
    this.strong = false,
    this.blur = false,
    this.padding,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final double radius;

  /// Color del brillo de neón; `null` para un panel sin brillo.
  final Color? glow;
  final double glowStrength;

  /// Usa el relleno más opaco de las barras y paneles.
  final bool strong;
  final bool blur;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final borderRadius = BorderRadius.circular(radius);
    final glowColor = glow;

    Widget content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: padding == null
            ? child
            : Padding(padding: padding!, child: child),
      ),
    );
    if (blur) {
      content = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: glowColor == null
            ? null
            : [
                BoxShadow(
                  color: glowColor.withValues(
                    alpha: glass.glowOpacity * glowStrength,
                  ),
                  blurRadius: 18,
                  spreadRadius: 1,
                  // Solo por fuera: así el brillo no tiñe el vidrio.
                  blurStyle: BlurStyle.outer,
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: strong ? glass.glassStrong : glass.glassFill,
            borderRadius: borderRadius,
            border: Border.all(
              color: glowColor == null
                  ? glass.glassBorder
                  : glowColor.withValues(alpha: 0.4 + 0.5 * glowStrength),
              width: glowColor == null ? 1 : 1.4,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

/// Logo de Auralis con las esquinas redondeadas, como el ícono de la app.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        AppConstants.logoAssetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: AppConstants.appName,
      ),
    );
  }
}

/// Insignia «● EN VIVO».
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.label});

  /// Por defecto, «EN VIVO» en el idioma de la app.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final label = this.label ?? context.l10n.liveBadge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.live,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: glass.textPrimary,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

/// Botón con el degradado violeta-rosa de «+ Playlist».
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.playlistGradient),
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: AppColors.playlistGradient.last.withValues(alpha: 0.35),
              blurRadius: 14,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(40),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 18,
                vertical: compact ? 8 : 12,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: compact ? 18 : 20),
                  const SizedBox(width: 4),
                  // Los textos largos bajan de línea en lugar de salirse.
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: compact ? 13 : 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de sección grande («Radios en Vivo», «Recomendados»).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onSeeAll, this.trailing});

  final String title;
  final VoidCallback? onSeeAll;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 12),
      child: Row(
        children: [
          Expanded(
            // Se achica un poco antes que partirse en dos líneas (por ejemplo,
            // junto al botón del país).
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  color: glass.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ?trailing,
          if (onSeeAll != null)
            IconButton(
              tooltip: context.l10n.seeAll,
              onPressed: onSeeAll,
              icon: Icon(
                Icons.chevron_right_rounded,
                color: glass.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// Mensaje centrado con ícono y acción opcional (listas vacías, errores).
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: glass.textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: glass.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: glass.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
