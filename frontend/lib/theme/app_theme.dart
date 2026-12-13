  import 'package:flutter/material.dart';

class EcoTheme {
  // Paleta principal (negro carbón + verde esmeralda)
  static const Color bgDark = Color(0xFF0E1210);
  static const Color surfaceDark = Color(0xFF171D1A);
  static const Color surfaceElevated = Color(0xFF131916);
  static const Color borderDark = Color(0xFF26332C);

  static const Color emeraldPrimary = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color emeraldDeep = Color(0xFF064E3B);
  static const Color emeraldBright = Color(0xFF34D399);
  static const Color emeraldSoftBg = Color(0xFF112920);

  static const Color textPrimary = Color(0xFFF9FAFB);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: emeraldPrimary,
      brightness: Brightness.dark,
      primary: emeraldPrimary,
      onPrimary: const Color(0xFF052016),
      secondary: emeraldBright,
      surface: surfaceDark,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: emeraldPrimary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldPrimary,
          foregroundColor: const Color(0xFF052016),
          disabledBackgroundColor: const Color(0xFF1D2621),
          disabledForegroundColor: textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 0.2,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: emeraldPrimary,
        inactiveTrackColor: borderDark,
        thumbColor: emeraldBright,
        overlayColor: emeraldPrimary.withOpacity(0.18),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceDark,
        contentTextStyle: const TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Tarjeta degradada principal del boceto
  static BoxDecoration heroCardDecoration() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        colors: [
          emeraldDeep,
          emeraldDark,
          emeraldPrimary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: emeraldBright.withOpacity(0.32), width: 1),
      boxShadow: [
        BoxShadow(
          color: emeraldPrimary.withOpacity(0.22),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  // Tarjeta estándar oscura con borde verde sutil
  static BoxDecoration panelDecoration({bool highlighted = false}) {
    return BoxDecoration(
      color: highlighted ? emeraldSoftBg : surfaceDark,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: highlighted ? emeraldPrimary : borderDark,
        width: highlighted ? 1.4 : 1,
      ),
    );
  }

  // Badge verde para puntos o etiquetas del boceto
  static BoxDecoration pointsBadgeDecoration({bool soft = false}) {
    return BoxDecoration(
      color: soft ? emeraldSoftBg : emeraldPrimary,
      borderRadius: BorderRadius.circular(999),
      border: soft
          ? Border.all(color: emeraldPrimary.withOpacity(0.45), width: 1)
          : null,
    );
  }
}