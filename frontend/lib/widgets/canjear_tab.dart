import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CanjearTab extends StatelessWidget {
  final int idCiudadano;
  final int saldoPuntos;
  final List<dynamic> recompensas;
  final bool cargando;
  final VoidCallback onPuntosActualizados;
  final ValueChanged<String> onCuponGenerado;

  const CanjearTab({
    super.key,
    required this.idCiudadano,
    required this.saldoPuntos,
    required this.recompensas,
    required this.cargando,
    required this.onPuntosActualizados,
    required this.onCuponGenerado,
  });

  Future<void> canjearPremio(BuildContext context, int idNegocio) async {
    try {
      final resp = await ApiService.canjearPremio(
        idCiudadano: idCiudadano,
        idNegocio: idNegocio,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        final codigo = (data['codigo_cupon'] ?? '').toString();
        final bytes = ApiService.decodificarBase64Seguro(data['qr_cupon']);
        if (codigo.isNotEmpty) {
          onCuponGenerado(codigo);
        }
        onPuntosActualizados();
        if (context.mounted) {
          mostrarModalCupon(context, data['mensaje'] ?? 'Canje exitoso', codigo, bytes);
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['error'] ?? 'No se pudo realizar el canje')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al conectar con el servidor')),
        );
      }
    }
  }

  void mostrarModalCupon(BuildContext context, String mensaje, String codigo, Uint8List? imagenBytes) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          '¡Cupón Generado!',
          style: TextStyle(color: Color(0xFF4ADE80)),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensaje, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (imagenBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(imagenBytes, width: 180, height: 180, fit: BoxFit.contain),
              ),
            const SizedBox(height: 8),
            SelectableText(
              codigo,
              style: const TextStyle(fontSize: 12, color: Color(0xFF4ADE80), fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text('Presenta este código en el negocio local.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Listo', style: TextStyle(color: Color(0xFF4ADE80))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) return const Center(child: CircularProgressIndicator());
    if (recompensas.isEmpty) return const Center(child: Text('No hay recompensas disponibles'));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: recompensas.length,
      itemBuilder: (context, index) {
        final item = recompensas[index];
        final int costo = item['costo_en_puntos'] ?? 0;
        final bool alcanza = saldoPuntos >= costo;

        return Card(
          color: const Color(0xFF1E1E1E),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(
              item['recompensa_ofrecida'] ?? '',
              style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold),
            ),
            subtitle: Text(item['nombre_negocio'] ?? ''),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: alcanza ? const Color(0xFF28A745) : Colors.grey[800],
                foregroundColor: Colors.white,
              ),
              onPressed: alcanza ? () => canjearPremio(context, item['id_negocio']) : null,
              child: Text('$costo pts'),
            ),
          ),
        );
      },
    );
  }
}