import 'package:flutter/material.dart';

// Couleurs principales
class DjayeColors {
  // Couleurs principales
  static const Color primary = Color(0xFF6C4BFB);     // Violet
  static const Color secondary = Color(0xFFE94D97);   // Rose
  static const Color tertiary = Color(0xFFFF6B81);    // Corail
  
  // Nuances de fond
  static const Color lightBackground = Color(0xFFF5F5F5);
  static const Color darkBackground = Color(0xFF0F0B16);
  
  // Surfaces
  static const Color lightSurface = Colors.white;
  static const Color darkSurface = Color(0xFF1A1625);
  
  // États
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF2196F3);
  
  // Texte
  static const Color darkText = Color(0xFF1D1D1D);
  static const Color lightText = Colors.white;
  static const Color secondaryText = Color(0xFF757575);


}

// Thèmes de l'application
class DjayeTheme {
  // Thème clair
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: DjayeColors.primary,
    scaffoldBackgroundColor: DjayeColors.lightBackground,
    fontFamily: 'Poppins',
    
    colorScheme: ColorScheme.light(
      primary: DjayeColors.primary,
      secondary: DjayeColors.secondary,
      tertiary: DjayeColors.tertiary,
      surface: DjayeColors.lightSurface,
      background: DjayeColors.lightBackground,
      error: DjayeColors.error,
    ),
    
    appBarTheme: AppBarTheme(
      backgroundColor: DjayeColors.lightSurface,
      foregroundColor: DjayeColors.darkText,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: DjayeColors.darkText,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    
    cardTheme: CardTheme(
      color: DjayeColors.lightSurface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DjayeColors.primary,
        side: BorderSide(color: DjayeColors.primary),
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
      ),
    ),
    
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DjayeColors.primary,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DjayeColors.lightSurface,
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.error, width: 2),
      ),
    ),
    
    textTheme: TextTheme(
      displayLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: DjayeColors.darkText),
      displayMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: DjayeColors.darkText),
      displaySmall: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: DjayeColors.darkText),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: DjayeColors.darkText),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: DjayeColors.darkText),
      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: DjayeColors.darkText),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: DjayeColors.darkText),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: DjayeColors.darkText),
      bodyLarge: TextStyle(fontSize: 16, color: DjayeColors.darkText),
      bodyMedium: TextStyle(fontSize: 14, color: DjayeColors.darkText),
      bodySmall: TextStyle(fontSize: 12, color: DjayeColors.secondaryText),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: DjayeColors.darkText),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: DjayeColors.darkText),
      labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: DjayeColors.secondaryText),
    ),
  );

  // Thème sombre
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: DjayeColors.primary,
    scaffoldBackgroundColor: DjayeColors.darkBackground,
    fontFamily: 'Poppins',
    
    colorScheme: ColorScheme.dark(
      primary: DjayeColors.primary,
      secondary: DjayeColors.secondary,
      tertiary: DjayeColors.tertiary,
      surface: DjayeColors.darkSurface,
      background: DjayeColors.darkBackground,
      error: DjayeColors.error,
    ),
    
    appBarTheme: AppBarTheme(
      backgroundColor: DjayeColors.darkSurface,
      foregroundColor: DjayeColors.lightText,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: DjayeColors.lightText,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    
    cardTheme: CardTheme(
      color: DjayeColors.darkSurface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DjayeColors.primary,
        side: BorderSide(color: DjayeColors.primary),
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
      ),
    ),
    
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DjayeColors.primary,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DjayeColors.darkSurface,
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade800),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: DjayeColors.error, width: 2),
      ),
    ),
    
    textTheme: TextTheme(
      displayLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: DjayeColors.lightText),
      displayMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: DjayeColors.lightText),
      displaySmall: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: DjayeColors.lightText),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: DjayeColors.lightText),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: DjayeColors.lightText),
      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: DjayeColors.lightText),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: DjayeColors.lightText),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: DjayeColors.lightText),
      bodyLarge: TextStyle(fontSize: 16, color: DjayeColors.lightText),
      bodyMedium: TextStyle(fontSize: 14, color: DjayeColors.lightText),
      bodySmall: TextStyle(fontSize: 12, color: Colors.grey[400]),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: DjayeColors.lightText),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: DjayeColors.lightText),
      labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.grey[400]),
    ),
  );
}

// Espacements et rayons standards
class DjayeSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
  
  // Bordures arrondies
  static const double borderRadiusSm = 8.0;
  static const double borderRadiusMd = 12.0;
  static const double borderRadiusLg = 16.0;
  static const double borderRadiusXl = 24.0;
  static const double borderRadiusCircular = 50.0;
}

// Styles de glassmorphisme
class DjayeGlassMorphism {
  static const double blur = 10.0;
  static const double opacity = 0.1;
  
  static BoxDecoration light({
    BorderRadius? borderRadius,
    Color? color,
    double? blur,
    double? opacity,
  }) {
    return BoxDecoration(
      borderRadius: borderRadius ?? BorderRadius.circular(DjayeSpacing.borderRadiusLg),
      color: (color ?? Colors.white).withOpacity(opacity ?? 0.1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          spreadRadius: 0,
        ),
      ],
    );
  }
  
  static BoxDecoration dark({
    BorderRadius? borderRadius,
    Color? color,
    double? blur,
    double? opacity,
  }) {
    return BoxDecoration(
      borderRadius: borderRadius ?? BorderRadius.circular(DjayeSpacing.borderRadiusLg),
      color: (color ?? Colors.black).withOpacity(opacity ?? 0.2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 10,
          spreadRadius: 0,
        ),
      ],
    );
  }
}
