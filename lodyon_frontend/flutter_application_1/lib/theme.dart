import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // --- New Eco-Friendly Theme ---
  static ThemeData get ecoFriendlyTheme {
    final Color primaryColor = const Color(0xFF5E8C6A);
    final Color secondaryColor = const Color(0xFFEAF1E9);
    final Color backgroundColor = const Color(0xFFF9F9F7);
    final Color textColor = const Color(0xFF3D5A4C);

    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      fontFamily: GoogleFonts.sarabun().fontFamily,
      
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: GoogleFonts.sarabun(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.sarabun(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondaryColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        labelStyle: GoogleFonts.sarabun(color: textColor),
        hintStyle: GoogleFonts.sarabun(color: textColor.withOpacity(0.7)),
      ),

      cardTheme: CardThemeData(
        elevation: 2,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      textTheme: TextTheme(
        bodyLarge: GoogleFonts.sarabun(color: textColor, fontSize: 16),
        bodyMedium: GoogleFonts.sarabun(color: textColor, fontSize: 14),
        titleLarge: GoogleFonts.sarabun(color: textColor, fontWeight: FontWeight.bold, fontSize: 22),
        titleMedium: GoogleFonts.sarabun(color: textColor, fontWeight: FontWeight.bold, fontSize: 20),
        labelLarge: GoogleFonts.sarabun(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
      ),
      
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: secondaryColor,
        background: backgroundColor,
        onSurface: textColor,
      ),
    );
  }

  // --- Old Blue Theme (can be removed later) ---
  static ThemeData get blueTheme {
    return ThemeData(
      primaryColor: Colors.blue[700],
      scaffoldBackgroundColor: Colors.blue[50],
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        primary: Colors.blue[700]!,
        secondary: Colors.blue[400]!,
        tertiary: Colors.blue[300]!,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue[600],
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(7)),
        ),
      ),
    );
  }
}
