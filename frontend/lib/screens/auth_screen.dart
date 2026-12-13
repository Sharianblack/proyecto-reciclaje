import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool esRegistro = false;
  bool cargando = false;
  bool ocultarPassword = true;

  final TextEditingController nombreCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController(
    text: 'correo@ejemplo.com',
  );
  final TextEditingController passCtrl = TextEditingController(text: '1234');

  @override
  void dispose() {
    nombreCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> enviarFormulario() async {
    final email = emailCtrl.text.trim();
    final password = passCtrl.text;
    final nombre = nombreCtrl.text.trim();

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
              nombreInicial: (usuario['nombre'] ?? 'Usuario').toString(),
              emailInicial: (usuario['email'] ?? email).toString(),
              puntosIniciales: usuario['eco_puntos_acumulados'] ?? 0,
              rolInicial: (usuario['rol'] ?? 'CIUDADANO').toString(),
            ),
          ),
        );
      } else {
        mostrarAlerta((data['error'] ?? 'Credenciales incorrectas').toString());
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

  void _cambiarModo(bool registro) {
    setState(() {
      esRegistro = registro;
      if (esRegistro) {
        nombreCtrl.clear();
        emailCtrl.clear();
        passCtrl.clear();
      } else if (emailCtrl.text.isEmpty) {
        emailCtrl.text = 'correo@ejemplo.com';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoTheme.bgDark,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double maxWidth = constraints.maxWidth;
          final bool esPantallaAncha = maxWidth >= 600;
          final double paddingExterno = esPantallaAncha ? 32 : 20;
          final double paddingTarjeta = esPantallaAncha ? 28 : 22;

          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(paddingExterno),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: EdgeInsets.all(paddingTarjeta),
                  decoration: EcoTheme.panelDecoration(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: EcoTheme.emeraldSoftBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: EcoTheme.emeraldPrimary.withOpacity(0.45),
                          ),
                        ),
                        child: const Icon(
                          Icons.eco_rounded,
                          size: 46,
                          color: EcoTheme.emeraldBright,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Eco-Puntos Quito',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: EcoTheme.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        esRegistro
                            ? 'Crea tu cuenta ciudadana'
                            : 'Inicia sesión para reciclar y canjear',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: EcoTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Selector visual Login / Registro
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: EcoTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: EcoTheme.borderDark),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(11),
                                onTap: () => _cambiarModo(false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !esRegistro
                                        ? EcoTheme.emeraldSoftBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(11),
                                    border: !esRegistro
                                        ? Border.all(
                                            color: EcoTheme.emeraldPrimary
                                                .withOpacity(0.5),
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Iniciar sesión',
                                    style: TextStyle(
                                      color: !esRegistro
                                          ? EcoTheme.emeraldBright
                                          : EcoTheme.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(11),
                                onTap: () => _cambiarModo(true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: esRegistro
                                        ? EcoTheme.emeraldSoftBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(11),
                                    border: esRegistro
                                        ? Border.all(
                                            color: EcoTheme.emeraldPrimary
                                                .withOpacity(0.5),
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Registrarse',
                                    style: TextStyle(
                                      color: esRegistro
                                          ? EcoTheme.emeraldBright
                                          : EcoTheme.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      if (esRegistro) ...[
                        TextField(
                          controller: nombreCtrl,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[0-9]')),
                          ],
                          style: const TextStyle(color: EcoTheme.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                            prefixIcon: Icon(
                              Icons.person_outline,
                              color: EcoTheme.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      TextField(
                        controller: emailCtrl,
                        style: const TextStyle(color: EcoTheme.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: EcoTheme.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: passCtrl,
                        obscureText: ocultarPassword,
                        style: const TextStyle(color: EcoTheme.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: EcoTheme.textSecondary,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => ocultarPassword = !ocultarPassword,
                            ),
                            icon: Icon(
                              ocultarPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: EcoTheme.textMuted,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: cargando ? null : enviarFormulario,
                          child: cargando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Color(0xFF052016),
                                  ),
                                )
                              : Text(
                                  esRegistro
                                      ? 'Registrarme y entrar'
                                      : 'Iniciar sesión',
                                ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextButton(
                        onPressed: () => _cambiarModo(!esRegistro),
                        child: Text(
                          esRegistro
                              ? '¿Ya tienes cuenta? Inicia sesión aquí'
                              : '¿No tienes cuenta? Regístrate aquí',
                          style: const TextStyle(
                            color: EcoTheme.emeraldBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}