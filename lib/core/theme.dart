import 'package:material_ui/material_ui.dart';

/// Colores fijos de la marca y del brillo de neón.
abstract final class AppColors {
  /// Rojo de la bandera del Perú: marca la emisora o canción que suena.
  static const Color live = Color(0xFFE5243B);

  /// Degradado del botón «+ Playlist».
  static const List<Color> playlistGradient = [
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  /// Color neón de cada género para el brillo de las tarjetas.
  static Color genre(String genre) => switch (genre) {
    'Noticias' => const Color(0xFFFFC93C),
    'Deportes' => const Color(0xFF34D399),
    'Cumbia' => const Color(0xFFFF8A3D),
    'Salsa' => const Color(0xFFFF4D6D),
    'Rock & Pop' => const Color(0xFF4EA8FF),
    'Folklore' => const Color(0xFFB98CFF),
    'Baladas' => const Color(0xFFFF7AC6),
    'Urbano' => const Color(0xFF22D3EE),
    'Latina' => const Color(0xFFFB923C),
    'Electrónica' => const Color(0xFF2DD4BF),
    'Clásica' => const Color(0xFFE8C07A),
    'Jazz' => const Color(0xFF60A5FA),
    'Country' => const Color(0xFFD9A066),
    'Religiosa' => const Color(0xFFA3E635),
    _ => const Color(0xFF8B9CFF),
  };
}

/// Colores del estilo de vidrio que cambian entre Modo Claro y Modo Oscuro.
@immutable
class GlassColors extends ThemeExtension<GlassColors> {
  const GlassColors({
    required this.background,
    required this.glassFill,
    required this.glassStrong,
    required this.glassBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.liveText,
    required this.glowOpacity,
  });

  /// Degradado del fondo, de arriba a la derecha hacia abajo.
  final List<Color> background;

  /// Relleno de las tarjetas.
  final Color glassFill;

  /// Relleno de la barra inferior, el mini reproductor y los paneles.
  final Color glassStrong;
  final Color glassBorder;
  final Color textPrimary;
  final Color textSecondary;

  /// Rojo «en vivo» para textos: [AppColors.live] no llega a 4.5:1 sobre el
  /// vidrio, así que el texto usa un tono más claro (oscuro) u oscuro (claro).
  final Color liveText;

  /// Intensidad del brillo de neón (en claro se suaviza).
  final double glowOpacity;

  static const GlassColors dark = GlassColors(
    background: [Color(0xFF1B1033), Color(0xFF0A0E1A), Color(0xFF05070D)],
    glassFill: Color(0x0FFFFFFF),
    glassStrong: Color(0xB8141A2C),
    glassBorder: Color(0x1AFFFFFF),
    textPrimary: Color(0xEBFFFFFF),
    textSecondary: Color(0x9EFFFFFF),
    liveText: Color(0xFFFF5C70),
    glowOpacity: 0.55,
  );

  static const GlassColors light = GlassColors(
    background: [Color(0xFFEDE6FF), Color(0xFFF6F3FF), Color(0xFFEEF2FF)],
    glassFill: Color(0xB3FFFFFF),
    glassStrong: Color(0xD9FFFFFF),
    glassBorder: Color(0xE6FFFFFF),
    textPrimary: Color(0xFF14121F),
    textSecondary: Color(0xFF575470),
    liveText: Color(0xFFC8102E),
    glowOpacity: 0.35,
  );

  @override
  GlassColors copyWith({
    List<Color>? background,
    Color? glassFill,
    Color? glassStrong,
    Color? glassBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? liveText,
    double? glowOpacity,
  }) {
    return GlassColors(
      background: background ?? this.background,
      glassFill: glassFill ?? this.glassFill,
      glassStrong: glassStrong ?? this.glassStrong,
      glassBorder: glassBorder ?? this.glassBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      liveText: liveText ?? this.liveText,
      glowOpacity: glowOpacity ?? this.glowOpacity,
    );
  }

  @override
  GlassColors lerp(GlassColors? other, double t) {
    if (other == null) return this;
    return GlassColors(
      background: [
        for (var i = 0; i < background.length; i++)
          Color.lerp(background[i], other.background[i], t)!,
      ],
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassStrong: Color.lerp(glassStrong, other.glassStrong, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      liveText: Color.lerp(liveText, other.liveText, t)!,
      glowOpacity: glowOpacity + (other.glowOpacity - glowOpacity) * t,
    );
  }
}

extension GlassThemeContext on BuildContext {
  GlassColors get glass => Theme.of(this).extension<GlassColors>()!;
}

/// Tema de la app: vidrio oscuro con neón por defecto y una versión clara.
abstract final class AppTheme {
  static ThemeData light() => _base(Brightness.light, GlassColors.light);

  static ThemeData dark() => _base(Brightness.dark, GlassColors.dark);

  static ThemeData _base(Brightness brightness, GlassColors glass) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.live,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.live,
          onPrimary: Colors.white,
          surface: isDark ? const Color(0xFF0A0E1A) : const Color(0xFFF6F3FF),
          onSurface: glass.textPrimary,
          onSurfaceVariant: glass.textSecondary,
          surfaceContainerHigh: isDark
              ? const Color(0xFF161B2E)
              : const Color(0xFFFFFFFF),
          surfaceContainerHighest: isDark
              ? const Color(0xFF1E2438)
              : const Color(0xFFF1EDFF),
          outlineVariant: glass.glassBorder,
        );
    final sheetColor = isDark ? const Color(0xFF121626) : Colors.white;
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: scheme.surface,
      extensions: [glass],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: glass.textPrimary,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheetColor,
        modalBackgroundColor: sheetColor,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(backgroundColor: sheetColor),
      chipTheme: ChipThemeData(
        backgroundColor: glass.glassFill,
        selectedColor: AppColors.live,
        side: BorderSide(color: glass.glassBorder),
        labelStyle: TextStyle(color: glass.textPrimary),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      visualDensity: VisualDensity.standard,
    );
  }
}
