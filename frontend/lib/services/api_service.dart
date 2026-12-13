import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiService {
  // Cambia a la IP de tu computadora cuando pruebes en el celular.
  static const String baseUrl = 'http://localhost:3000/api';

  static Uint8List? decodificarBase64Seguro(dynamic dataUri) {
    if (dataUri == null) return null;
    try {
      final limpio = dataUri.toString().replaceFirst(
        RegExp(r'data:image/[^;]+;base64,'),
        '',
      );
      return base64Decode(limpio);
    } catch (_) {
      return null;
    }
  }

  // REGISTRO E INICIO DE SESIÓN
  static Future autenticar({
    required bool esRegistro,
    String? nombre,
    required String email,
    required String password,
  }) async {
    final url = esRegistro ? '$baseUrl/registro' : '$baseUrl/login';

    final body = esRegistro
        ? {'nombre': nombre, 'email': email, 'password': password}
        : {'email': email, 'password': password};

    final res = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // VERIFICAR CÓDIGO DE CORREO
  static Future verificarCorreo({
    required String email,
    required String codigo,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/verificar-correo'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'codigo': codigo,
      }),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // REENVIAR CÓDIGO DE VERIFICACIÓN
  static Future reenviarCodigo(String email) async {
    final res = await http.post(
      Uri.parse('$baseUrl/reenviar-codigo'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // SOLICITAR RECUPERACIÓN DE CONTRASEÑA
  static Future solicitarRecuperacion(String email) async {
    final res = await http.post(
      Uri.parse('$baseUrl/solicitar-recuperacion'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // RESTABLECER CONTRASEÑA CON CÓDIGO
  static Future restablecerPassword({
    required String email,
    required String codigo,
    required String nuevaPassword,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/restablecer-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'codigo': codigo,
        'nuevaPassword': nuevaPassword,
      }),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // OBTENER INFORMACIÓN DEL CIUDADANO
  static Future obtenerCiudadano(int idCiudadano) async {
    final res = await http.get(
      Uri.parse('$baseUrl/ciudadano/$idCiudadano'),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }

    return null;
  }

  // OBTENER HISTORIAL DEL CIUDADANO
  static Future obtenerHistorial(int idCiudadano) async {
    final res = await http.get(
      Uri.parse('$baseUrl/historial/$idCiudadano'),
    );

    if (res.statusCode == 200) {
      return Map.from(jsonDecode(res.body));
    }

    return {
      'entregas': [],
      'canjes': [],
    };
  }

  // OBTENER RECOMPENSAS
  static Future<List> obtenerRecompensas() async {
    final res = await http.get(
      Uri.parse('$baseUrl/recompensas'),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }

    return [];
  }

  // REGISTRAR RECICLAJE
  static Future registrarReciclaje({
    required int idCiudadano,
    String? emailCiudadano,
    required String material,
    required double pesoKg,
    required String codigoQr,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/registrar-reciclaje'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_ciudadano': idCiudadano,
        if (emailCiudadano != null && emailCiudadano.trim().isNotEmpty)
          'email_ciudadano': emailCiudadano.trim(),
        'id_acopio': 1,
        'tipo_material': material,
        'peso_kg': pesoKg,
        'codigo_qr': codigoQr,
      }),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // VERIFICAR QR DE ENTREGA
  static Future verificarQrEntrega(String codigoQr) async {
    final res = await http.get(
      Uri.parse('$baseUrl/verificar-qr/${Uri.encodeComponent(codigoQr)}'),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // CANJEAR PREMIO
  static Future canjearPremio({
    required int idCiudadano,
    required int idNegocio,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/canjear'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_ciudadano': idCiudadano,
        'id_negocio': idNegocio,
      }),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }

  // VALIDAR CUPÓN
  static Future validarCupon(String codigoCupon) async {
    final res = await http.post(
      Uri.parse('$baseUrl/validar-cupon'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'codigo_cupon': codigoCupon,
      }),
    );

    return {
      'statusCode': res.statusCode,
      'data': jsonDecode(res.body),
    };
  }
}