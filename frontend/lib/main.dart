import 'package:flutter/material.dart';
import 'screens/auth_screen.dart';

void main() {
  runApp(const EcoReciclajeApp());
}

class EcoReciclajeApp extends StatelessWidget {
  const EcoReciclajeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Eco-Puntos Quito',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF28A745),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4ADE80),
          secondary: Color(0xFF28A745),
        ),
      ),
      home: const AuthScreen(),
    );
  }
}