import 'package:flutter/material.dart';

enum AppThemePreset { obsidian, porcelain, sage, materialYou }

@immutable
class EndriamColors extends ThemeExtension<EndriamColors> {
  final Color bg;
  final Color surface;
  final Color surfaceSoft;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color warn;
  final Color warnSoft;
  final Color redTask;
  final Color badgeViolet;
  final Color badgeEmerald;
  final Color badgeSapphire;
  final Color badgeAmber;
  final Color badgeCoral;

  const EndriamColors({
    required this.bg,
    required this.surface,
    required this.surfaceSoft,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.warn,
    required this.warnSoft,
    required this.redTask,
    required this.badgeViolet,
    required this.badgeEmerald,
    required this.badgeSapphire,
    required this.badgeAmber,
    required this.badgeCoral,
  });

  // Exact Capacitor HTML v1.4.4 Obsidian OLED palette
  static const obsidian = EndriamColors(
    bg: Color(0xFF080A09),
    surface: Color(0xFF121715),
    surfaceSoft: Color(0xFF1A221F),
    border: Color(0xFF25302B),
    textPrimary: Color(0xFFF1F6F3),
    textMuted: Color(0xFF93A79D),
    accent: Color(0xFF6FB08F),
    accentSoft: Color(0x266FB08F),
    warn: Color(0xFFE0B36A),
    warnSoft: Color(0x26E0B36A),
    redTask: Color(0xFFE47878),
    badgeViolet: Color(0xFFA78BFA),
    badgeEmerald: Color(0xFF6FB08F),
    badgeSapphire: Color(0xFF60A5FA),
    badgeAmber: Color(0xFFE0B36A),
    badgeCoral: Color(0xFFE47878),
  );

  // Exact Capacitor HTML v1.4.4 Porcelain Light palette
  static const porcelain = EndriamColors(
    bg: Color(0xFFF5F4EF),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFECEAE2),
    border: Color(0xFFDFDCD1),
    textPrimary: Color(0xFF1B221E),
    textMuted: Color(0xFF5B6760),
    accent: Color(0xFF3A7257),
    accentSoft: Color(0x1F3A7257),
    warn: Color(0xFFB4781C),
    warnSoft: Color(0x20B4781C),
    redTask: Color(0xFFC44A4A),
    badgeViolet: Color(0xFF7C3AED),
    badgeEmerald: Color(0xFF3A7257),
    badgeSapphire: Color(0xFF2563EB),
    badgeAmber: Color(0xFFB4781C),
    badgeCoral: Color(0xFFC44A4A),
  );

  // Exact Capacitor HTML v1.4.4 Sage Calm palette
  static const sage = EndriamColors(
    bg: Color(0xFF141E1A),
    surface: Color(0xFF1C2A24),
    surfaceSoft: Color(0xFF24362E),
    border: Color(0xFF31483F),
    textPrimary: Color(0xFFEDF5F0),
    textMuted: Color(0xFFA3BCB0),
    accent: Color(0xFF8CC9A8),
    accentSoft: Color(0x248CC9A8),
    warn: Color(0xFFEAC278),
    warnSoft: Color(0x24EAC278),
    redTask: Color(0xFFEA8888),
    badgeViolet: Color(0xFFC4B5FD),
    badgeEmerald: Color(0xFF8CC9A8),
    badgeSapphire: Color(0xFF93C5FD),
    badgeAmber: Color(0xFFEAC278),
    badgeCoral: Color(0xFFEA8888),
  );

  // Exact Capacitor HTML v1.4.4 Material You fallback palette
  static const materialFallback = EndriamColors(
    bg: Color(0xFF11131A),
    surface: Color(0xFF1A1D28),
    surfaceSoft: Color(0xFF232838),
    border: Color(0xFF32394F),
    textPrimary: Color(0xFFEEF0F9),
    textMuted: Color(0xFFA2AAC5),
    accent: Color(0xFF8AB4F8),
    accentSoft: Color(0x248AB4F8),
    warn: Color(0xFFF2C078),
    warnSoft: Color(0x24F2C078),
    redTask: Color(0xFFF28B82),
    badgeViolet: Color(0xFFA78BFA),
    badgeEmerald: Color(0xFF6FB08F),
    badgeSapphire: Color(0xFF8AB4F8),
    badgeAmber: Color(0xFFF2C078),
    badgeCoral: Color(0xFFF28B82),
  );

  static EndriamColors fromDynamicScheme(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    final warnColor = isDark ? const Color(0xFFF2C078) : const Color(0xFFB4781C);
    return EndriamColors(
      bg: scheme.surface,
      surface: scheme.surfaceContainerLow,
      surfaceSoft: scheme.surfaceContainer,
      border: scheme.outlineVariant,
      textPrimary: scheme.onSurface,
      textMuted: scheme.onSurfaceVariant,
      accent: scheme.primary,
      accentSoft: scheme.primary.withValues(alpha: 0.16),
      warn: warnColor,
      warnSoft: warnColor.withValues(alpha: 0.16),
      redTask: scheme.error,
      badgeViolet: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      badgeEmerald: isDark ? const Color(0xFF6FB08F) : const Color(0xFF3A7257),
      badgeSapphire: isDark ? const Color(0xFF8AB4F8) : const Color(0xFF2563EB),
      badgeAmber: warnColor,
      badgeCoral: isDark ? const Color(0xFFF28B82) : const Color(0xFFC44A4A),
    );
  }

  @override
  EndriamColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceSoft,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? warn,
    Color? warnSoft,
    Color? redTask,
    Color? badgeViolet,
    Color? badgeEmerald,
    Color? badgeSapphire,
    Color? badgeAmber,
    Color? badgeCoral,
  }) {
    return EndriamColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceSoft: surfaceSoft ?? this.surfaceSoft,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      warn: warn ?? this.warn,
      warnSoft: warnSoft ?? this.warnSoft,
      redTask: redTask ?? this.redTask,
      badgeViolet: badgeViolet ?? this.badgeViolet,
      badgeEmerald: badgeEmerald ?? this.badgeEmerald,
      badgeSapphire: badgeSapphire ?? this.badgeSapphire,
      badgeAmber: badgeAmber ?? this.badgeAmber,
      badgeCoral: badgeCoral ?? this.badgeCoral,
    );
  }

  @override
  EndriamColors lerp(ThemeExtension<EndriamColors>? other, double t) {
    if (other is! EndriamColors) return this;
    return EndriamColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSoft: Color.lerp(surfaceSoft, other.surfaceSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnSoft: Color.lerp(warnSoft, other.warnSoft, t)!,
      redTask: Color.lerp(redTask, other.redTask, t)!,
      badgeViolet: Color.lerp(badgeViolet, other.badgeViolet, t)!,
      badgeEmerald: Color.lerp(badgeEmerald, other.badgeEmerald, t)!,
      badgeSapphire: Color.lerp(badgeSapphire, other.badgeSapphire, t)!,
      badgeAmber: Color.lerp(badgeAmber, other.badgeAmber, t)!,
      badgeCoral: Color.lerp(badgeCoral, other.badgeCoral, t)!,
    );
  }
}

class EndriamTheme {
  static ThemeData build(
    AppThemePreset preset, {
    ColorScheme? dynamicLight,
    ColorScheme? dynamicDark,
    Brightness platformBrightness = Brightness.dark,
    double englishFontScale = 1.0,
  }) {
    late final EndriamColors ext;
    late final Brightness brightness;
    late final ColorScheme scheme;

    switch (preset) {
      case AppThemePreset.obsidian:
        ext = EndriamColors.obsidian;
        brightness = Brightness.dark;
        scheme = ColorScheme.dark(
          primary: ext.accent,
          onPrimary: const Color(0xFF071A11),
          secondary: ext.accent,
          secondaryContainer: ext.accentSoft,
          onSecondaryContainer: ext.accent,
          surface: ext.bg,
          onSurface: ext.textPrimary,
          error: ext.redTask,
        );
        break;
      case AppThemePreset.porcelain:
        ext = EndriamColors.porcelain;
        brightness = Brightness.light;
        scheme = ColorScheme.light(
          primary: ext.accent,
          onPrimary: Colors.white,
          secondary: ext.accent,
          secondaryContainer: ext.accentSoft,
          onSecondaryContainer: ext.accent,
          surface: ext.bg,
          onSurface: ext.textPrimary,
          error: ext.redTask,
        );
        break;
      case AppThemePreset.sage:
        ext = EndriamColors.sage;
        brightness = Brightness.dark;
        scheme = ColorScheme.dark(
          primary: ext.accent,
          onPrimary: const Color(0xFF091B12),
          secondary: ext.accent,
          secondaryContainer: ext.accentSoft,
          onSecondaryContainer: ext.accent,
          surface: ext.bg,
          onSurface: ext.textPrimary,
          error: ext.redTask,
        );
        break;
      case AppThemePreset.materialYou:
        final dyn = platformBrightness == Brightness.dark ? dynamicDark : dynamicLight;
        if (dyn != null) {
          scheme = dyn;
          brightness = dyn.brightness;
          ext = EndriamColors.fromDynamicScheme(dyn);
        } else {
          ext = EndriamColors.materialFallback;
          brightness = Brightness.dark;
          scheme = ColorScheme.dark(
            primary: ext.accent,
            onPrimary: const Color(0xFF0A1426),
            secondary: ext.accent,
            secondaryContainer: ext.accentSoft,
            onSecondaryContainer: ext.accent,
            surface: ext.bg,
            onSurface: ext.textPrimary,
            error: ext.redTask,
          );
        }
        break;
    }

    final rawBase = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    TextStyle? scaleStyle(TextStyle? s) {
      if (s == null) return null;
      return s.copyWith(
        fontFamily: 'PlusJakartaSans',
        fontFamilyFallback: const ['AbhayaLibre'],
        fontSize: s.fontSize != null ? s.fontSize! * englishFontScale : null,
        color: ext.textPrimary,
      );
    }

    final baseText = rawBase.copyWith(
      displayLarge: scaleStyle(rawBase.displayLarge),
      displayMedium: scaleStyle(rawBase.displayMedium),
      displaySmall: scaleStyle(rawBase.displaySmall),
      headlineLarge: scaleStyle(rawBase.headlineLarge),
      headlineMedium: scaleStyle(rawBase.headlineMedium),
      headlineSmall: scaleStyle(rawBase.headlineSmall),
      titleLarge: scaleStyle(rawBase.titleLarge),
      titleMedium: scaleStyle(rawBase.titleMedium),
      titleSmall: scaleStyle(rawBase.titleSmall),
      bodyLarge: scaleStyle(rawBase.bodyLarge),
      bodyMedium: scaleStyle(rawBase.bodyMedium),
      bodySmall: scaleStyle(rawBase.bodySmall),
      labelLarge: scaleStyle(rawBase.labelLarge),
      labelMedium: scaleStyle(rawBase.labelMedium),
      labelSmall: scaleStyle(rawBase.labelSmall),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      colorScheme: scheme,
      scaffoldBackgroundColor: ext.bg,
      textTheme: baseText,
      cardTheme: CardThemeData(
        color: ext.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ext.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ext.accent,
        contentTextStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontFamilyFallback: const ['AbhayaLibre'],
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: scheme.onPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: [ext],
    );
  }

  /// Offline bundled Abhaya Libre ONLY for Sinhala text with independent scale.
  static TextStyle sinhalaText(TextStyle base, {double scale = 1.20}) {
    final baseSize = base.fontSize ?? 13.5;
    return base.copyWith(
      fontFamily: 'AbhayaLibre',
      fontFamilyFallback: const ['PlusJakartaSans'],
      fontSize: baseSize * scale,
      height: 1.58,
    );
  }
}

extension EndriamColorsContext on BuildContext {
  EndriamColors get ec => Theme.of(this).extension<EndriamColors>() ?? EndriamColors.obsidian;
}
