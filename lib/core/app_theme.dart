import 'package:flutter/material.dart';

class AppTheme {
  static const Color azulGCT = Color(0xFF1A237E);
  static const Color grisFondo = Color(0xFFF5F7FA);

  static ThemeData lightTheme = ThemeData(
    primaryColor: azulGCT,
    scaffoldBackgroundColor: grisFondo,
    appBarTheme: const AppBarTheme(backgroundColor: azulGCT, elevation: 0),
    useMaterial3: true,
  );
}