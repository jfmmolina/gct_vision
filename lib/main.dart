import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'ui/screens/login/login_screen.dart';

void main() {
  runApp(const GCTVisionApp());
}

class GCTVisionApp extends StatelessWidget {
  const GCTVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GCT Vision',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(), 
    );
  }
}