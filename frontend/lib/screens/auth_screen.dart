import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  bool esperandoVerificacion = false;
  bool modoRecuperacion = false;
  bool codigoRecuperacionEnviado = false;

  bool cargando = false;
  bool reenviando = false;
  bool ocultarPassword = true;

  String correoPendiente = '';

  final TextEditingController nombreCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();
  final TextEditingController codigoCtrl = TextEditingController();
  final TextEditingController nuevaPassCtrl = TextEditingController();

  @override
  void dispose() {
    nombreCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    codigoCtrl.dispose();
    nuevaPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _irAHome(dynamic usuarioRaw, String fallbackEmail) async {
    if (!mounted) return;
    if (usuarioRaw is! Map) {
      mostrarAlerta('No se recibieron los datos del usuario desde el servidor');
      return;
    }

    final idRaw = usuarioRaw['id_ciudadano'];
    final int? idCiudadano = idRaw is int
        ? idRaw
        : int.tryParse(idRaw?.toString() ?? '');

    if (idCiudadano == null) {
      mostrarAlerta('Respuesta de usuario incompleta (falta id_ciudadano)');
      return;
    }

    final datosSesion = {
      'id_ciudadano': idCiudadano,
      'nombre': (usuarioRaw['nombre'] ?? 'Usuario').toString(),
      'email': (usuarioRaw['email'] ?? fallbackEmail).toString(),
      'eco_puntos_acumulados': int.tryParse(
            (usuarioRaw['eco_puntos_acumulados'] ?? 0).toString(),
          ) ??
          0,
      'rol': (usuarioRaw['rol'] ?? 'CIUDADANO').toString(),
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('usuario_sesion', jsonEncode(datosSesion));

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          idCiudadano: idCiudadano,
          nombreInicial: datosSesion['nombre'] as String,
          emailInicial: datosSesion['email'] as String,
          puntosIniciales: datosSesion['eco_puntos_acumulados'] as int,
          rolInicial: datosSesion['rol'] as String,
        ),
      ),
    );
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
        if (data['requiere_verificacion'] == true) {
          setState(() {
            esperandoVerificacion = true;
            correoPendiente = (data['email'] ?? email).toString();
            codigoCtrl.clear();
          });
          mostrarAlerta(
            (data['mensaje'] ?? 'Revisa tu correo para ver el código').toString(),
          );
          return;
        }

        if (data['usuario'] != null) {
          await _irAHome(data['usuario'], email);
        } else {
          mostrarAlerta(
            (data['mensaje'] ?? 'Respuesta inesperada del servidor').toString(),
          );
        }
      } else {
        if (data['requiere_verificacion'] == true) {
          setState(() {
            esperandoVerificacion = true;
            correoPendiente = (data['email'] ?? email).toString();
            codigoCtrl.clear();
          });
        }
        mostrarAlerta((data['error'] ?? 'Credenciales incorrectas').toString());
      }
    } catch (e) {
      mostrarAlerta('Error de conexión con el servidor: $e');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> confirmarCodigoVerificacion() async {
    final codigo = codigoCtrl.text.trim();
    final correo = correoPendiente.isNotEmpty
        ? correoPendiente
        : emailCtrl.text.trim();

    setState(() => cargando = true);
    try {
      final resp = await ApiService.verificarCorreo(
        email: correo,
        codigo: codigo,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200 && data['usuario'] != null) {
        mostrarAlerta((data['mensaje'] ?? '¡Correo verificado!').toString());
        await _irAHome(data['usuario'], correo);
      } else {
        mostrarAlerta((data['error'] ?? 'Código no válido').toString());
      }
    } catch (e) {
      mostrarAlerta('Error de conexión con el servidor: $e');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> reenviarCodigoVerificacion() async {
    final correo = correoPendiente.isNotEmpty
        ? correoPendiente
        : emailCtrl.text.trim();

    setState(() => reenviando = true);
    try {
      final resp = await ApiService.reenviarCodigo(correo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        mostrarAlerta((data['mensaje'] ?? 'Código reenviado').toString());
      } else {
        mostrarAlerta((data['error'] ?? 'No se pudo reenviar el código').toString());
      }
    } catch (e) {
      mostrarAlerta('Error al reenviar el código: $e');
    } finally {
      if (mounted) setState(() => reenviando = false);
    }
  }

  Future<void> pedirCodigoRecuperacion() async {
    final correo = emailCtrl.text.trim();
    setState(() => cargando = true);
    try {
      final resp = await ApiService.solicitarRecuperacion(correo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        setState(() {
          codigoRecuperacionEnviado = true;
          codigoCtrl.clear();
          nuevaPassCtrl.clear();
        });
        mostrarAlerta((data['mensaje'] ?? 'Código enviado').toString());
      } else {
        mostrarAlerta((data['error'] ?? 'No se pudo enviar el código').toString());
      }
    } catch (e) {
      mostrarAlerta('Error de conexión: $e');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> confirmarNuevaPassword() async {
    final correo = emailCtrl.text.trim();
    final codigo = codigoCtrl.text.trim();
    final nuevaPass = nuevaPassCtrl.text;

    setState(() => cargando = true);
    try {
      final resp = await ApiService.restablecerPassword(
        email: correo,
        codigo: codigo,
        nuevaPassword: nuevaPass,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        mostrarAlerta((data['mensaje'] ?? 'Contraseña actualizada').toString());
        setState(() {
          modoRecuperacion = false;
          codigoRecuperacionEnviado = false;
          esRegistro = false;
          passCtrl.clear();
          codigoCtrl.clear();
          nuevaPassCtrl.clear();
        });
      } else {
        mostrarAlerta((data['error'] ?? 'No se pudo cambiar la contraseña').toString());
      }
    } catch (e) {
      mostrarAlerta('Error de conexión: $e');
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
      esperandoVerificacion = false;
      modoRecuperacion = false;
      codigoRecuperacionEnviado = false;
      codigoCtrl.clear();
      nuevaPassCtrl.clear();
    });
  }

  Widget _construirVistaRecuperacion() {
    return Column(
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
            Icons.lock_reset_rounded,
            size: 46,
            color: EcoTheme.emeraldBright,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Recuperar contraseña',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: EcoTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          codigoRecuperacionEnviado
              ? 'Ingresa el código de 6 dígitos enviado a\n${emailCtrl.text.trim()}'
              : 'Ingresa tu correo y te enviaremos un código para restablecerla',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: EcoTheme.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: emailCtrl,
          enabled: !codigoRecuperacionEnviado,
          style: const TextStyle(color: EcoTheme.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            prefixIcon: Icon(
              Icons.email_outlined,
              color: EcoTheme.textSecondary,
            ),
          ),
        ),
        if (codigoRecuperacionEnviado) ...[
          const SizedBox(height: 14),
          TextField(
            controller: codigoCtrl,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: EcoTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 5,
            ),
            decoration: const InputDecoration(
              labelText: 'Código de 6 dígitos',
              prefixIcon: Icon(
                Icons.pin_outlined,
                color: EcoTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: nuevaPassCtrl,
            obscureText: ocultarPassword,
            style: const TextStyle(color: EcoTheme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Nueva contraseña',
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
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: cargando
                ? null
                : (codigoRecuperacionEnviado
                    ? confirmarNuevaPassword
                    : pedirCodigoRecuperacion),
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
                    codigoRecuperacionEnviado
                        ? 'Guardar nueva contraseña'
                        : 'Enviar código al correo',
                  ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () {
            setState(() {
              modoRecuperacion = false;
              codigoRecuperacionEnviado = false;
              codigoCtrl.clear();
              nuevaPassCtrl.clear();
            });
          },
          child: const Text(
            'Volver a iniciar sesión',
            style: TextStyle(color: EcoTheme.textSecondary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _construirVistaVerificacion() {
    return Column(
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
            Icons.mark_email_read_outlined,
            size: 46,
            color: EcoTheme.emeraldBright,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Verifica tu correo',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: EcoTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Enviamos un código de 6 dígitos a\n$correoPendiente',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: EcoTheme.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: codigoCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: EcoTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 6,
          ),
          decoration: const InputDecoration(
            labelText: 'Código de verificación',
            hintText: '123456',
            prefixIcon: Icon(
              Icons.pin_outlined,
              color: EcoTheme.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: cargando ? null : confirmarCodigoVerificacion,
            child: cargando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF052016),
                    ),
                  )
                : const Text('Verificar y entrar'),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: reenviando ? null : reenviarCodigoVerificacion,
          child: Text(
            reenviando ? 'Reenviando código...' : 'Reenviar código por correo',
            style: const TextStyle(
              color: EcoTheme.emeraldBright,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              esperandoVerificacion = false;
              codigoCtrl.clear();
            });
          },
          child: const Text(
            'Volver a iniciar sesión',
            style: TextStyle(color: EcoTheme.textSecondary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _construirVistaCredenciales() {
    return Column(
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
                              color: EcoTheme.emeraldPrimary.withOpacity(0.5),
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
                              color: EcoTheme.emeraldPrimary.withOpacity(0.5),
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
        if (!esRegistro)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                setState(() {
                  modoRecuperacion = true;
                  codigoRecuperacionEnviado = false;
                  codigoCtrl.clear();
                  nuevaPassCtrl.clear();
                });
              },
              child: const Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(
                  color: EcoTheme.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        else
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
                        ? 'Registrarme y verificar correo'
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
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget contenido;
    if (esperandoVerificacion) {
      contenido = _construirVistaVerificacion();
    } else if (modoRecuperacion) {
      contenido = _construirVistaRecuperacion();
    } else {
      contenido = _construirVistaCredenciales();
    }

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
                  child: contenido,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}