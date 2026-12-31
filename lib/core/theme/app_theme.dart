import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const royalBlue = Color(0xFF2454E6);
  static const skyBlue = Color(0xFF69C9FF);
  static const sunnyYellow = Color(0xFFFFD447);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF173B58);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: royalBlue,
      onPrimary: white,
      primaryContainer: isLight
          ? const Color(0xFFE5ECFF)
          : const Color(0xFF203D94),
      onPrimaryContainer: isLight
          ? const Color(0xFF102B83)
          : const Color(0xFFDDE5FF),
      secondary: skyBlue,
      onSecondary: ink,
      secondaryContainer: isLight
          ? const Color(0xFFDDF5FF)
          : const Color(0xFF245A73),
      onSecondaryContainer: isLight
          ? const Color(0xFF174D65)
          : const Color(0xFFDDF5FF),
      tertiary: sunnyYellow,
      onTertiary: ink,
      tertiaryContainer: isLight
          ? const Color(0xFFFFF2BF)
          : const Color(0xFF745C00),
      onTertiaryContainer: isLight
          ? const Color(0xFF4D3B00)
          : const Color(0xFFFFF2BF),
      error: const Color(0xFFB3261E),
      onError: white,
      errorContainer: const Color(0xFFF9DEDC),
      onErrorContainer: const Color(0xFF410E0B),
      surface: isLight ? const Color(0xFFF8FBFF) : const Color(0xFF101923),
      onSurface: isLight ? ink : const Color(0xFFE5EDF5),
      surfaceContainerHighest: isLight
          ? const Color(0xFFE7F1FA)
          : const Color(0xFF2A3947),
      outline: isLight ? const Color(0xFF7392A8) : const Color(0xFF94AAB9),
      outlineVariant: isLight
          ? const Color(0xFFC9DAE5)
          : const Color(0xFF3E5261),
      shadow: const Color(0xFF10233A),
      scrim: const Color(0xFF000000),
      inverseSurface: isLight
          ? const Color(0xFF173B58)
          : const Color(0xFFE5EDF5),
      onInverseSurface: isLight ? white : const Color(0xFF173B58),
      inversePrimary: const Color(0xFFB4C5FF),
      surfaceTint: royalBlue,
    );

    final poppins = _textTheme(brightness, 'Poppins');
    final nunito = _textTheme(brightness, 'Nunito');
    final textTheme = poppins.copyWith(
      bodyLarge: nunito.bodyLarge,
      bodyMedium: nunito.bodyMedium,
      bodySmall: nunito.bodySmall,
      labelLarge: nunito.labelLarge,
      labelMedium: nunito.labelMedium,
      labelSmall: nunito.labelSmall,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: isLight ? white : const Color(0xFF192733),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: isLight ? const Color(0xFFE1EDF6) : const Color(0xFF314754),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static TextTheme _textTheme(Brightness brightness, String fontFamily) {
    final color = brightness == Brightness.light
        ? ink
        : const Color(0xFFE5EDF5);
    final heading = fontFamily == 'Poppins';
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 57,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      displayMedium: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 45,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      displaySmall: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 36,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 32,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 28,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 24,
        fontWeight: heading ? FontWeight.w700 : FontWeight.w600,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 22,
        fontWeight: heading ? FontWeight.w600 : FontWeight.w700,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 16,
        fontWeight: heading ? FontWeight.w600 : FontWeight.w700,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 14,
        fontWeight: heading ? FontWeight.w600 : FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
