import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Static accessor for consistency
  static const Color primaryColor = Color(0xFF6C63FF);
  
  // Semantic Colors
  static const Color surfaceCards = Color(0xFF1E2129);
  static const Color surfaceError = Color(0xFF3F1515); // Dark red background
  static const Color primaryError = Color(0xFFFF4B4B);
  static const Color primaryAccent = Color(0xFF00E5FF);

  // ── EDITOR TOKENS ──
  static const Color editorAccent = Color(0xFF6C63FF); // Main purple accent
  static const Color editorBackground = Color(0xFF1E2129); // Card surface
  static const Color editorInput = Color(0xFF2C2C2C); // Input field background
  static const Color editorLabel = Colors.white54;
  static const Color editorText = Colors.white;

  // ── SPACING TOKENS ──
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;

  // ── RADIUS TOKENS ──
  static const double radiusSm = 10;  // chips, badges, small containers
  static const double radiusMd = 14;  // cards, sections, dialogs


  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0F1115), // Deep dark
    primaryColor: primaryColor, // Use the static constant
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF6C63FF),
      secondary: Color(0xFF00E5FF),
      surface: Color(0xFF1E2129),
      error: Color(0xFFFF4B4B),
    ),
    
    // Modern Typography
    textTheme: TextTheme(
      displayLarge: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
      displayMedium: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
      titleLarge: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
      titleMedium: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
      bodyLarge: GoogleFonts.inter(fontSize: 16, color: Colors.white),
      bodyMedium: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
    ),

    // Card Theme (Glassmorphism base)
    cardTheme: CardTheme(
      color: Colors.white.withOpacity(0.05),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withOpacity(0.12)), // Improved from 0.1
      ),
    ),
    
    // AppBar Theme
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold),
    ),

    // Button Themes (Touch Target 48px)
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600), // Actionable text
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 48), // Ensure touch target
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: Colors.white.withOpacity(0.2)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
    ),

    // Input Decoration (Comfortable typing)
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.12)), // Improved from 0.1
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.12)), // Improved from 0.1
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      hintStyle: GoogleFonts.inter(color: Colors.white38), // Improved from white24
    ),
  );

  // Gradient Background
  static const BoxDecoration backgroundGradient = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
         Color(0xFF0F1115), // Dark
         Color(0xFF1A1D26), // Slightly lighter
         Color(0xFF0F1115),
      ],
      stops: [0.0, 0.5, 1.0],
    ),
  );
  
  // ── SECTION CONTAINER ── (for logical grouping only)
  static BoxDecoration sectionDecoration = BoxDecoration(
    color: Colors.white.withOpacity(0.04),
    borderRadius: BorderRadius.circular(radiusMd),
    border: Border.all(color: Colors.white.withOpacity(0.06)),
  );

  // Glassmorphic Decoration Helper (toned down)
  static BoxDecoration glassDecoration = BoxDecoration(
     color: Colors.white.withOpacity(0.04),
     borderRadius: BorderRadius.circular(radiusMd),
     border: Border.all(color: Colors.white.withOpacity(0.06)),
  );
}

// ── NEW VISUAL SYSTEM TOKENS ──
class EditorColors {
  static const Color sectionAccent = Color(0xFF6C63FF); // Main branding
  static const Color surface = Color(0xFF1E2129);       // Cards/Containers
  static const Color surfacePrimary = Color(0xFF1E2129); // Semantic: Primary Panels
  static const Color surfaceSecondary = Color(0xFF252830); // Semantic: Secondary Panels
  static const Color inputSurface = Color(0xFF2C2C2C);  // Text Fields
  static const Color primaryText = Colors.white;        // Headers/Input Text
  static const Color secondaryText = Colors.white54;    // Labels/Global Hints
  static const Color interactiveAccent = Color(0xFF00E5FF); // Buttons/Toggles
}

class EditorSpacing {
  static const double sectionGap = 24.0;
  static const double elementGap = 16.0;
  static const double labelGap = 8.0;
  static const double containerPadding = 16.0;
}

class EditorTypography {
  static const TextStyle editorSectionHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: EditorColors.primaryText,
  );

  static const TextStyle editorLabel = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    color: EditorColors.secondaryText,
  );

  static const TextStyle editorInput = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: EditorColors.primaryText,
  );

  static const TextStyle editorHelper = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: EditorColors.secondaryText,
  );
}
