import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xff0a0a0a), // Deep AMOLED dark
      primaryColor: Colors.amber,
      colorScheme: const ColorScheme.dark(
        primary: Colors.amber,
        secondary: Colors.amberAccent,
        surface: Color(0xff121212),
      ),
      useMaterial3: true,
    );
  }
}