import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool esRegistro = false;
  bool cargando = false;

  final TextEditingController nombreCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController(text: 'correo@ejemplo.com');
  final TextEditingController passCtrl = TextEditingController(text: '1234');

  Future<void> enviarFormulario() async {
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();
    final nombre = nombreCtrl.text.trim();

    if (email.isEmpty || password.isEmpty || (esRegistro && nombre.isEmpty)) {
      mostrarAlerta('Completa todos los campos');
      return;
    }

    setState(() => cargando = true);
    try {
      final resp = await ApiService.autenticar(
        esRegistro: esRegistro,
        nombre: nombre,
        email: email,
        password: password,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200 || status == 201) {
        final usuario = data['usuario'];
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              idCiudadano: usuario['id_ciudadano'],
              nombreInicial: usuario['nombre'] ?? 'Usuario',
              emailInicial: usuario['email'] ?? emailCtrl.text.trim(),
              puntosIniciales: usuario['eco_puntos_acumulados'] ?? 0,
              rolInicial: (usuario['rol'] ?? 'CIUDADANO').toString(),
            ),
          ),
        );
      } else {
        mostrarAlerta(data['error'] ?? 'Credenciales incorrectas');
      }
    } catch (e) {
      mostrarAlerta('Error de conexión con el servidor: $e');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  void mostrarAlerta(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF28A745).withValues(alpha: 0.4)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.recycling, size: 56, color: Color(0xFF4ADE80)),
                  const SizedBox(height: 10),
                  const Text(
                    'Eco-Puntos Quito',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF4ADE80)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    esRegistro ? 'Crea tu cuenta ciudadana' : 'Inicia sesión para reciclar y canjear',
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: 22),
                  if (esRegistro) ...[
                    TextField(
                      controller: nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF28A745),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: cargando ? null : enviarFormulario,
                      child: cargando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              esRegistro ? 'Registrarme y entrar' : 'Iniciar sesión',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        esRegistro = !esRegistro;
                        if (esRegistro) {
                          nombreCtrl.clear();
                          emailCtrl.clear();
                          passCtrl.clear();
                        }
                      });
                    },
                    child: Text(
                      esRegistro
                          ? '¿Ya tienes cuenta? Inicia sesión aquí'
                          : '¿No tienes cuenta? Regístrate aquí',
                      style: const TextStyle(color: Color(0xFF4ADE80)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}