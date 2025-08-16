// lib/theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// The theme builder now accepts a font size to apply it dynamically.
ThemeData buildAppTheme(double fontSize) {
  const Color primaryRed = Color(0xFFC62828);
  const Color backgroundWhite = Color(0xFFF5F5F5);

  // Base text theme that will be scaled
  final textTheme = GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme);

  return ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryRed,
    scaffoldBackgroundColor: backgroundWhite,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryRed,
      brightness: Brightness.light,
      primary: primaryRed,
      surface: Colors.white,
      onSurface: Colors.black,
      background: backgroundWhite,
      onBackground: Colors.black,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: primaryRed,
      foregroundColor: Colors.white, // Add this line to make icons white
      elevation: 0,
      titleTextStyle: GoogleFonts.poppins(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20 * (fontSize / 16.0), // Scale font size
      ),
    ),
    // Apply the scaled font size to the entire text theme
    textTheme: textTheme.copyWith(
      bodyMedium: textTheme.bodyMedium?.copyWith(fontSize: fontSize),
      titleMedium: textTheme.titleMedium?.copyWith(fontSize: fontSize * 1.1),
      headlineSmall: textTheme.headlineSmall?.copyWith(fontSize: fontSize * 1.5),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryRed,
        foregroundColor: Colors.white,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.all(primaryRed),
       trackColor: MaterialStateProperty.resolveWith((states) {
        return states.contains(MaterialState.selected) ? primaryRed.withOpacity(0.5) : null;
      }),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: primaryRed,
      unselectedItemColor: Colors.grey.shade600,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: backgroundWhite, // Use theme color
    ),
  );
}
