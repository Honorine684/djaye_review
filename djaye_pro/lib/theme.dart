// Pour theme.dart
import 'package:flutter/material.dart';

ThemeData lightMode = ThemeData(
  brightness: Brightness.light,
  colorScheme: ColorScheme.light(
    background: Colors.grey.shade200,
    primary: Colors.blue,
    secondary: Colors.grey.shade500,
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: Colors.white,
  cardColor: Colors.white,
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: Colors.black,
    elevation: 0,
  ),
  textTheme: TextTheme(
    titleLarge: TextStyle(color: Colors.black),
    bodyLarge: TextStyle(color: Colors.black87),
    bodyMedium: TextStyle(color: Colors.black87),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.blue,
      foregroundColor: Colors.white,
    ),
  ),
);

ThemeData darkMode = ThemeData(
  brightness: Brightness.dark,
  colorScheme: ColorScheme.dark(
    background: Colors.black,
    primary: Color(0xFF2697FF), 
    secondary: Colors.grey.shade700,
    surface: Color(0xFF1E1E1E),
  ),
  scaffoldBackgroundColor: Colors.black,
  cardColor: Color(0xFF121212), 
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.black,
    foregroundColor: Color(0xFF2697FF),
    elevation: 0,
  ),
  textTheme: TextTheme(
    titleLarge: TextStyle(color: Color(0xFF2697FF)), 
    bodyMedium: TextStyle(color: Colors.white70),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Color(0xFF2697FF),
      foregroundColor: Colors.white,
    ),
  ),
  dividerColor: Colors.grey.shade800,
);