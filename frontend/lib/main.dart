import 'package:flutter/material.dart';
import 'screens/auth_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const EcoPuntosApp());
}

class EcoPuntosApp extends StatelessWidget {
  const EcoPuntosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eco-Puntos',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: EcoTheme.darkTheme,
      home: const AuthScreen(),
    );
  }
}