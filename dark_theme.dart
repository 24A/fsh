// lib/dark_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// The dark theme builder also accepts the font size.
ThemeData buildDarkTheme(double fontSize) {
  const Color primaryRed = Color(0xFFC62828);
  const Color darkBackground = Color(0xFF121212);
  const Color darkSurface = Color(0xFF1E1E1E);

  final textTheme = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme);

  return ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryRed,
    scaffoldBackgroundColor: darkBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryRed,
      brightness: Brightness.dark,
      primary: primaryRed,
      surface: darkSurface,
      onSurface: Colors.white,
      background: darkBackground,
      onBackground: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.red.shade700, // Change to a red color
      foregroundColor: Colors.white,         // Add this to make icons white
      elevation: 0,
      titleTextStyle: GoogleFonts.poppins(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20 * (fontSize / 16.0), // Scale font size
      ),
    ),
    textTheme: textTheme.copyWith(
      bodyMedium: textTheme.bodyMedium?.copyWith(fontSize: fontSize),
      titleMedium: textTheme.titleMedium?.copyWith(fontSize: fontSize * 1.1),
      headlineSmall: textTheme.headlineSmall?.copyWith(fontSize: fontSize * 1.5),
    ).apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: darkSurface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryRed,
        foregroundColor: Colors.black,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.all(primaryRed),
      trackColor: MaterialStateProperty.resolveWith((states) {
        return states.contains(MaterialState.selected) ? primaryRed.withOpacity(0.5) : Colors.grey.shade700;
      }),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: darkSurface,
      selectedItemColor: primaryRed,
      unselectedItemColor: Colors.grey[600],
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: darkSurface, // Use theme color
    ),
  );
}
