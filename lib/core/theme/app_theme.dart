import 'package:flutter/material.dart';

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
        seedColor: kCineLogPurple,
        brightness: Brightness.dark,
      ).copyWith(
        primary: kCineLogPurple,
        onPrimary: kCineLogPrimaryText,
        secondary: kCineLogPurple,
        onSecondary: kCineLogPrimaryText,
        surface: kCineLogSurface,
        onSurface: kCineLogPrimaryText,
        error: const Color(0xFFF87171),
        onError: kCineLogPrimaryText,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: kCineLogMidnight,
    canvasColor: kCineLogMidnight,
    cardTheme: const CardThemeData(
      color: kCineLogSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      elevation: 0,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kCineLogMidnight,
      foregroundColor: kCineLogPrimaryText,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kCineLogSurface,
      indicatorColor: kCineLogPurple,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? kCineLogPrimaryText : kCineLogMutedText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? kCineLogPrimaryText : kCineLogMutedText,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCineLogSurface,
      labelStyle: const TextStyle(color: kCineLogMutedText),
      hintStyle: const TextStyle(color: kCineLogMutedText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogMutedText.withValues(alpha: 0.4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogMutedText.withValues(alpha: 0.4)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: kCineLogPurple, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kCineLogPurple,
        foregroundColor: kCineLogPrimaryText,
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
        foregroundColor: kCineLogPrimaryText,
        minimumSize: const Size(48, 48),
      ),
    ),
    textTheme: ThemeData(brightness: Brightness.dark).textTheme.apply(
      bodyColor: kCineLogPrimaryText,
      displayColor: kCineLogPrimaryText,
    ),
    dividerColor: kCineLogMutedText.withValues(alpha: 0.2),
    hintColor: kCineLogMutedText,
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
