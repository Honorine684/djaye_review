import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  static const THEME_KEY = 'theme_preference';

  ThemeProvider() {
    _loadThemeFromPrefs();
  }

  Future<void> _loadThemeFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(THEME_KEY) ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(THEME_KEY, _isDarkMode);
    
    notifyListeners();
  }

  ThemeData getTheme() {
    if (_isDarkMode) {
      return _getDarkTheme();
    } else {
      return _getLightTheme();
    }
  }

  // Thème sombre amélioré
  ThemeData _getDarkTheme() {
    return ThemeData.dark().copyWith(
      primaryColor: const Color(0xFFE94D97),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFE94D97),
        secondary: Color(0xFF6C4BFB),
        tertiary: Color(0xFFFF6B81),
        surface: Color(0xFF1A1625),
        background: Color(0xFF0F0B16),
        // Couleurs pour les cartes et conteneurs
        surfaceVariant: Color(0xFF272235),
        // Couleurs pour le texte
        onSurface: Colors.white,
        onBackground: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF0F0B16),
      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1A1625),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(color: Colors.white),
      ),
      // Card Theme
      cardTheme: CardTheme(
        color: const Color(0xFF1A1625),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        fillColor: const Color(0xFF272235),
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3E3651)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3E3651)),
        ),
        labelStyle: const TextStyle(color: Colors.white70),
      ),
      // Divider color
      dividerTheme: const DividerThemeData(
        color: Color(0xFF3E3651),
      ),
      // Button themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE94D97),
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFE94D97),
          side: const BorderSide(color: Color(0xFFE94D97)),
        ),
      ),
      // Dialog Theme
      dialogTheme: DialogTheme(
        backgroundColor: const Color(0xFF1A1625),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Thème clair amélioré
  ThemeData _getLightTheme() {
    return ThemeData.light().copyWith(
      primaryColor: const Color(0xFFE94D97),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFFE94D97),
        secondary: Color(0xFF6C4BFB),
        tertiary: Color(0xFFFF6B81),
        surface: Colors.white,
        background: Color(0xFFF5F5F5),
        // Couleurs pour les cartes et conteneurs
        surfaceVariant: Color(0xFFF8F8F8),
        // Couleurs pour le texte
        onSurface: Colors.black87,
        onBackground: Colors.black87,
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black87),
        titleTextStyle: TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      // Card Theme
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        fillColor: Colors.grey.shade50,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        labelStyle: TextStyle(color: Colors.grey.shade700),
      ),
      // Divider color
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade300,
      ),
      // Button themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE94D97),
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFE94D97),
          side: const BorderSide(color: Color(0xFFE94D97)),
        ),
      ),
      // Dialog Theme
      dialogTheme: DialogTheme(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}