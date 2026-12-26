import 'package:flutter/material.dart';

class RePixelTheme {
  // --- Core Palette Hex Colors ---
  static const Color goldenTaupe = Color(0xFFADA996);
  static const Color offWhite = Color(0xFFF2F2F2);
  static const Color silverGray = Color(0xFFDBDBDB);
  static const Color lightGray = Color(0xFFEAEAEA);

  // --- Derived Shades & Tonal Values ---
  static const Color darkTaupe = Color(0xFF7D7967);
  static const Color deepOliveTaupe = Color(0xFF4C4A3E);
  static const Color charcoalBackground = Color(0xFF1A1A18);
  static const Color surfaceDark = Color(0xFF262623);
  static const Color subtleBorder = Color(0xFFCCCCCC);

  static const LinearGradient primaryFullGradient = LinearGradient(
    colors: [goldenTaupe, offWhite, silverGray, lightGray],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.35, 0.70, 1.0],
  );

  static const RadialGradient primaryRadialGradient = RadialGradient(
    colors: [offWhite, lightGray, silverGray, goldenTaupe],
    center: Alignment.center,
    radius: 0.85,
    stops: [0.0, 0.4, 0.75, 1.0],
  );

  static const LinearGradient reconstructionSweepGradient = LinearGradient(
    colors: [goldenTaupe, silverGray, lightGray, offWhite],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );

  static const LinearGradient softMetallicGradient = LinearGradient(
    colors: [offWhite, lightGray, silverGray, offWhite],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient duoToneTaupeSilver = LinearGradient(
    colors: [goldenTaupe, silverGray],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cleanWhiteToGray = LinearGradient(
    colors: [offWhite, lightGray, silverGray],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient subtleOverlayGradient = LinearGradient(
    colors: [
      Color(0x1AADA996),
      Color(0x0DF2F2F2),
      Color(0x00DBDBDB),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Screen surface gradients requested for Splash, Auth, and Dashboard
  static const LinearGradient lightSplashGradient = LinearGradient(
    colors: [offWhite, lightGray, silverGray, goldenTaupe],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.42, 0.78, 1.0],
  );

  static const LinearGradient midDarkAuthGradient = LinearGradient(
    colors: [charcoalBackground, deepOliveTaupe, surfaceDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
  );

  static const Color lightTintCard = Color(0xF2F2F2F2);
  static const Color dashboardBodyTint = Color(0xFFECEAE4);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: goldenTaupe,
        onPrimary: Colors.white,
        secondary: silverGray,
        onSecondary: Color(0xFF262623),
        tertiary: lightGray,
        onTertiary: Color(0xFF333333),
        surface: offWhite,
        onSurface: Color(0xFF1E1E1C),
        error: Color(0xFFBA1A1A),
        onError: Colors.white,
        outline: goldenTaupe,
      ),
      scaffoldBackgroundColor: offWhite,
      appBarTheme: const AppBarTheme(
        backgroundColor: charcoalBackground,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: offWhite,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
        iconTheme: IconThemeData(color: offWhite),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: silverGray, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldenTaupe,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: goldenTaupe,
        onPrimary: charcoalBackground,
        secondary: silverGray,
        onSecondary: charcoalBackground,
        tertiary: lightGray,
        onTertiary: charcoalBackground,
        surface: surfaceDark,
        onSurface: offWhite,
        error: Color(0xFFFFB4AB),
        onError: Color(0xFF690005),
        outline: goldenTaupe,
      ),
      scaffoldBackgroundColor: charcoalBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: charcoalBackground,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: offWhite,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
        iconTheme: IconThemeData(color: offWhite),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF232321),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF3A3A35), width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldenTaupe,
          foregroundColor: charcoalBackground,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 1,
        ),
      ),
    );
  }
}