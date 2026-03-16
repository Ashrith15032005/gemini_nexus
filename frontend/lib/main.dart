import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/workspace_screen.dart';

void main() {
  runApp(const GeminiNexusApp());
}

class GeminiNexusApp extends StatelessWidget {
  const GeminiNexusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemini Nexus',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const WorkspaceScreen(),
    );
  }

  ThemeData _buildTheme() {
    const bg0 = Color(0xFF0D1117);
    const bg1 = Color(0xFF161B22);
    const bg2 = Color(0xFF21262D);
    const bg3 = Color(0xFF30363D);
    const teal = Color(0xFF00E5CC);
    const textPrimary = Color(0xFFE6EDF3);
    const textSecondary = Color(0xFF8B949E);

    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: bg0,
      colorScheme: const ColorScheme.dark(
        primary: teal,
        secondary: Color(0xFF7C3AED),
        surface: bg1,
        onPrimary: bg0,
        onSurface: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg1,
        foregroundColor: textPrimary,
        elevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: textPrimary,
        ),
        toolbarHeight: 44,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w600, color: textPrimary),
        headlineMedium: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w500, color: textPrimary),
        titleLarge: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: textPrimary),
        titleMedium: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimary),
        bodyLarge: GoogleFonts.inter(fontSize: 14, color: textPrimary, height: 1.6),
        bodyMedium: GoogleFonts.inter(fontSize: 13, color: textSecondary, height: 1.5),
        labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: textSecondary, letterSpacing: 0.04),
      ),
      iconTheme: const IconThemeData(color: textSecondary, size: 16),
      dividerColor: bg3,
      cardColor: bg1,
      cardTheme: CardThemeData(
        color: bg1,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: bg3, width: 0.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bg2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: bg3, width: 0.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: bg3, width: 0.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: teal, width: 1)),
        hintStyle: GoogleFonts.inter(color: const Color(0xFF484F58), fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: bg0,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: bg3, width: 0.5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: GoogleFonts.inter(fontSize: 13),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(bg3),
        thickness: WidgetStateProperty.all(3),
        radius: const Radius.circular(3),
      ),
    );
  }
}
