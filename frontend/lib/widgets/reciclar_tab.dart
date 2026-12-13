import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ReciclarTab extends StatefulWidget {
  final int idCiudadano;
  final String emailUsuario;
  final String rolUsuario;
  final VoidCallback onPuntosActualizados;

  const ReciclarTab({
    super.key,
    required this.idCiudadano,
    required this.emailUsuario,
    required this.rolUsuario,
    required this.onPuntosActualizados,
  });

  @override
  State<ReciclarTab> createState() => _ReciclarTabState();
}

class _ReciclarTabState extends State<ReciclarTab> {
  late final TextEditingController correoDestinoCtrl;
  final List<String> _materiales = const [
    'Plástico PET',
    'Cartón / Papel',
    'Vidrio',
    'Aluminio / Metal',
  ];
  String _materialSeleccionado = 'Plástico PET';
  final TextEditingController pesoCtrl = TextEditingController(text: '2.5');
  String? ultimoCodigoQr;
  String? ultimoResumen;
  Uint8List? qrReciclajeBytes;

  bool get esAcopio => widget.rolUsuario.toUpperCase() == 'ACOPIO';

  @override
  void initState() {
    super.initState();
    correoDestinoCtrl = TextEditingController(text: esAcopio ? '' : widget.emailUsuario);
  }

  Future<void> registrarEntrega() async {
    final peso = double.tryParse(pesoCtrl.text.replaceAll(',', '.')) ?? 0;
    final correoObjetivo = esAcopio ? correoDestinoCtrl.text.trim() : widget.emailUsuario;

    if (peso <= 0) {
      mostrarAlerta('Ingresa un peso mayor a 0 kg');
      return;
    }
    if (esAcopio && correoObjetivo.isEmpty) {
      mostrarAlerta('Ingresa el correo del ciudadano que entrega el material');
      return;
    }

    final codigoGenerado = 'QR_ECO_${widget.idCiudadano}_${DateTime.now().millisecondsSinceEpoch}';
    try {
      final resp = await ApiService.registrarReciclaje(
        idCiudadano: widget.idCiudadano,
        emailCiudadano: correoObjetivo,
        material: _materialSeleccionado,
        pesoKg: peso,
        codigoQr: codigoGenerado,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        setState(() {
          ultimoCodigoQr = data['codigo_qr'] ?? codigoGenerado;
          ultimoResumen = data['mensaje'] ?? 'Entrega registrada';
          qrReciclajeBytes = ApiService.decodificarBase64Seguro(data['qr_imagen']);
        });
        mostrarAlerta(data['mensaje'] ?? 'Entrega registrada');
        widget.onPuntosActualizados();
      } else {
        mostrarAlerta(data['error'] ?? 'Error al registrar entrega');
      }
    } catch (e) {
      mostrarAlerta('Error al conectar con el backend');
    }
  }

  void mostrarAlerta(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (esAcopio) ...[
            TextField(
              controller: correoDestinoCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo del ciudadano',
                hintText: 'Ej: correo@ejemplo.com',
                prefixIcon: Icon(Icons.person_search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          DropdownButtonFormField<String>(
            value: _materialSeleccionado,
            dropdownColor: const Color(0xFF1E1E1E),
            decoration: const InputDecoration(
              labelText: 'Material reciclado',
              border: OutlineInputBorder(),
            ),
            items: _materiales
                .map(
                  (material) => DropdownMenuItem<String>(
                    value: material,
                    child: Text(material),
                  ),
                )
                .toList(),
            onChanged: (material) {
              if (material != null) {
                setState(() => _materialSeleccionado = material);
              }
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: pesoCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Peso verificado (kg)'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Los puntos los calcula automáticamente el servidor según material y peso.',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF28A745), foregroundColor: Colors.white),
              icon: const Icon(Icons.qr_code),
              label: const Text('Registrar entrega y generar QR'),
              onPressed: registrarEntrega,
            ),
          ),
          if (ultimoCodigoQr != null) ...[
            const SizedBox(height: 16),
            if (ultimoResumen != null)
              Text(ultimoResumen!, style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Código registrado: $ultimoCodigoQr', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            if (qrReciclajeBytes != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(qrReciclajeBytes!, width: 170, height: 170, fit: BoxFit.contain),
              ),
            ],
          ],
        ],
      ),
    );
  }
}