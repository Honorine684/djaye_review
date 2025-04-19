import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  static const THEME_KEY = 'theme_preference';

  ThemeProvider() {
    _loadThemeFromPrefs();
  }

  // Chargement du thème depuis les préférences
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

  Future<void> setDarkMode(bool isDark) async {
    _isDarkMode = isDark;
    
    // Sauvegarde de la préférence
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

  // Thème sombre
  ThemeData _getDarkTheme() {
    return ThemeData.dark().copyWith(
      primaryColor: Color(0xFFE94D97),
      colorScheme: ColorScheme.dark(
        primary: Color(0xFFE94D97),
        secondary: Color(0xFF6C4BFB),
        tertiary: Color(0xFFFF6B81),
        surface: Color(0xFF1A1625),
        background: Color(0xFF0F0B16),
      ),
      scaffoldBackgroundColor: Color(0xFF0F0B16),
      appBarTheme: AppBarTheme(
        backgroundColor: Color(0xFF1A1625),
        elevation: 0,
      ),
      // fontFamily: 'Comic Neue',
    );
  }

  // Thème clair
  ThemeData _getLightTheme() {
    return ThemeData.light().copyWith(
      primaryColor: Color(0xFFE94D97),
      colorScheme: ColorScheme.light(
        primary: Color(0xFFE94D97),
        secondary: Color(0xFF6C4BFB),
        tertiary: Color(0xFFFF6B81),
        surface: Colors.white,
        background: Color(0xFFF5F5F5),
      ),
      scaffoldBackgroundColor: Color(0xFFF5F5F5),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      // fontFamily: 'Comic Neue',
    );
  }
}