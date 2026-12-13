import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme/app_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final sesionRaw = prefs.getString('usuario_sesion');

  Map<String, dynamic>? usuarioGuardado;
  if (sesionRaw != null && sesionRaw.isNotEmpty) {
    try {
      final decoded = jsonDecode(sesionRaw);
      if (decoded is Map<String, dynamic> && decoded['id_ciudadano'] != null) {
        usuarioGuardado = decoded;
      }
    } catch (_) {}
  }

  runApp(EcoPuntosApp(usuarioInicial: usuarioGuardado));
}

class EcoPuntosApp extends StatelessWidget {
  final Map<String, dynamic>? usuarioInicial;

  const EcoPuntosApp({super.key, this.usuarioInicial});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eco-Puntos Quito',
      debugShowCheckedModeBanner: false,
      theme: EcoTheme.darkTheme,
      home: usuarioInicial != null
          ? HomeScreen(
              idCiudadano: int.parse(usuarioInicial!['id_ciudadano'].toString()),
              nombreInicial: (usuarioInicial!['nombre'] ?? 'Usuario').toString(),
              emailInicial: (usuarioInicial!['email'] ?? '').toString(),
              puntosIniciales: int.tryParse(
                    (usuarioInicial!['eco_puntos_acumulados'] ?? 0).toString(),
                  ) ??
                  0,
              rolInicial: (usuarioInicial!['rol'] ?? 'CIUDADANO').toString(),
            )
          : const AuthScreen(),
    );
  }
}