import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ValidarTab extends StatefulWidget {
  final TextEditingController codigoController;

  const ValidarTab({super.key, required this.codigoController});

  @override
  State<ValidarTab> createState() => _ValidarTabState();
}

class _ValidarTabState extends State<ValidarTab> {
  String resultadoValidacion = '';
  bool esValido = false;
  bool consultando = false;

  Future<void> validarCuponEnLocal() async {
    final codigo = widget.codigoController.text.trim();
    if (codigo.isEmpty) return;

    setState(() => consultando = true);
    try {
      final resp = await ApiService.validarCupon(codigo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      setState(() {
        esValido = status == 200;
        resultadoValidacion = esValido
            ? (data['mensaje'] ?? 'Cupón válido')
            : (data['error'] ?? 'Cupón no válido');
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al conectar con el validador de cupones')),
      );
    } finally {
      if (mounted) setState(() => consultando = false);
    }
  }

  Future<void> verificarEntregaQr() async {
    final codigo = widget.codigoController.text.trim();
    if (codigo.isEmpty) return;

    setState(() => consultando = true);
    try {
      final resp = await ApiService.verificarQrEntrega(codigo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200 && data['entrega'] != null) {
        final e = data['entrega'];
        setState(() {
          esValido = true;
          resultadoValidacion =
              'Entrega verificada (${e['codigo_qr_seguro']})\n'
              'Ciudadano: ${e['ciudadano']} • Punto: ${e['punto_acopio']}\n'
              'Material: ${e['tipo_material']} (${e['peso_kg']} kg) • +${e['puntos_ganados']} pts';
        });
      } else {
        setState(() {
          esValido = false;
          resultadoValidacion = data['error'] ?? 'Código QR de entrega no encontrado';
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al verificar el QR de entrega')),
      );
    } finally {
      if (mounted) setState(() => consultando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Validación de Cupones y Comprobantes QR',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4ADE80)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: widget.codigoController,
            decoration: const InputDecoration(
              labelText: 'Código del cupón o QR de entrega',
              hintText: 'Ej: CUPON-1-... o QR_ECO_...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF28A745), foregroundColor: Colors.white),
              icon: const Icon(Icons.verified_user),
              label: const Text('Validar y marcar cupón como USADO'),
              onPressed: consultando ? null : validarCuponEnLocal,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF4ADE80),
                side: const BorderSide(color: Color(0xFF4ADE80)),
              ),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Verificar QR de entrega en base de datos'),
              onPressed: consultando ? null : verificarEntregaQr,
            ),
          ),
          if (consultando) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (resultadoValidacion.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: esValido ? const Color(0xFF1E3C2F) : const Color(0xFF3E1A1A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: esValido ? const Color(0xFF4ADE80) : Colors.redAccent),
              ),
              child: Text(
                resultadoValidacion,
                style: TextStyle(color: esValido ? const Color(0xFF4ADE80) : Colors.redAccent, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}