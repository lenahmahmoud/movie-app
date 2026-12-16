// Light and dark theme definitions for CineLog.
// Colors and shapes are kept the same as the original app.

import 'package:material_ui/material_ui.dart';

/// Midnight background color.
const Color kCineLogMidnight = Color(0xFF111827);

/// Surface/card color.
const Color kCineLogSurface = Color(0xFF1F2937);

/// Primary text color.
const Color kCineLogPrimaryText = Color(0xFFF9FAFB);

/// Primary accent (purple) used for actions and selected states.
const Color kCineLogPurple = Color(0xFF8B5CF6);

/// Gold color used for movie ratings and stars.
const Color kCineLogGold = Color(0xFFFBBF24);

/// Muted/secondary text color.
const Color kCineLogMutedText = Color(0xFF9CA3AF);

/// Dark theme background color.
const Color kCineLogDarkBackground = Color(0xFF0B1120);

/// Dark theme surface/card color.
const Color kCineLogDarkSurface = Color(0xFF151F32);

/// Dark theme elevated surface color.
const Color kCineLogDarkElevated = Color(0xFF1E2D45);

/// Dark theme primary accent color.
const Color kCineLogDarkAccent = Color(0xFF3B82F6);

/// Dark theme primary text color.
const Color kCineLogDarkPrimaryText = Color(0xFFF8FAFC);

/// Dark theme muted text color.
const Color kCineLogDarkMutedText = Color(0xFF94A3B8);

/// Light-theme background.
const Color kCineLogLightBackground = Color(0xFFF9FAFB);

/// Light-theme surface.
const Color kCineLogLightSurface = Color(0xFFFFFFFF);

/// Light-theme primary text.
const Color kCineLogLightPrimaryText = Color(0xFF111827);

/// Dark Material 3 theme for CineLog.
ThemeData darkTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: kCineLogDarkAccent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: kCineLogDarkAccent,
        onPrimary: Colors.white,
        secondary: kCineLogDarkAccent,
        onSecondary: Colors.white,
        surface: kCineLogDarkSurface,
        onSurface: kCineLogDarkPrimaryText,
        error: const Color(0xFFF87171),
        onError: kCineLogDarkPrimaryText,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: kCineLogDarkBackground,
    canvasColor: kCineLogDarkBackground,
    cardTheme: const CardThemeData(
      color: kCineLogDarkSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      elevation: 0,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kCineLogDarkBackground,
      foregroundColor: kCineLogDarkPrimaryText,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kCineLogDarkElevated,
      indicatorColor: kCineLogDarkAccent,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? Colors.white : kCineLogDarkMutedText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? kCineLogDarkPrimaryText : kCineLogDarkMutedText,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCineLogDarkSurface,
      labelStyle: const TextStyle(color: kCineLogDarkMutedText),
      hintStyle: const TextStyle(color: kCineLogDarkMutedText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: kCineLogDarkMutedText.withValues(alpha: 0.4),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(
          color: kCineLogDarkMutedText.withValues(alpha: 0.4),
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogDarkAccent, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kCineLogDarkAccent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: kCineLogDarkAccent),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kCineLogDarkAccent,
        side: const BorderSide(color: kCineLogDarkAccent),
        minimumSize: const Size(48, 48),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: kCineLogDarkPrimaryText,
        minimumSize: const Size(48, 48),
      ),
    ),
    textTheme: ThemeData(brightness: Brightness.dark).textTheme.apply(
      bodyColor: kCineLogDarkPrimaryText,
      displayColor: kCineLogDarkPrimaryText,
    ),
    dividerColor: kCineLogDarkMutedText.withValues(alpha: 0.2),
    hintColor: kCineLogDarkMutedText,
  );
}

/// Light Material 3 theme for CineLog.
ThemeData lightTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: kCineLogPurple,
        brightness: Brightness.light,
      ).copyWith(
        primary: kCineLogPurple,
        onPrimary: Colors.white,
        secondary: kCineLogPurple,
        onSecondary: Colors.white,
        surface: kCineLogLightSurface,
        onSurface: kCineLogLightPrimaryText,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: kCineLogLightBackground,
    canvasColor: kCineLogLightBackground,
    cardTheme: const CardThemeData(
      color: kCineLogLightSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      elevation: 0,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kCineLogLightBackground,
      foregroundColor: kCineLogLightPrimaryText,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kCineLogLightSurface,
      indicatorColor: kCineLogPurple.withValues(alpha: 0.2),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? kCineLogPurple : kCineLogMutedText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? kCineLogPurple : kCineLogMutedText,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCineLogLightSurface,
      labelStyle: const TextStyle(color: kCineLogMutedText),
      hintStyle: const TextStyle(color: kCineLogMutedText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogMutedText.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogMutedText.withValues(alpha: 0.5)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogPurple, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kCineLogPurple,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: kCineLogPurple),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kCineLogPurple,
        side: const BorderSide(color: kCineLogPurple),
        minimumSize: const Size(48, 48),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: kCineLogLightPrimaryText,
        minimumSize: const Size(48, 48),
      ),
    ),
    textTheme: ThemeData(brightness: Brightness.light).textTheme.apply(
      bodyColor: kCineLogLightPrimaryText,
      displayColor: kCineLogLightPrimaryText,
    ),
    dividerColor: kCineLogMutedText.withValues(alpha: 0.25),
    hintColor: kCineLogMutedText,
  );
}
