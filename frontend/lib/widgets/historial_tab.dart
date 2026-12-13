import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HistorialTab extends StatelessWidget {
  final List<dynamic>? entregas;
  final List<dynamic>? canjes;
  final bool cargando;
  final VoidCallback onRefrescar;

  const HistorialTab({
    super.key,
    required this.entregas,
    required this.canjes,
    required this.cargando,
    required this.onRefrescar,
  });

  void _copiarCodigo(BuildContext context, String codigo) {
    if (codigo.isEmpty) return;
    Clipboard.setData(ClipboardData(text: codigo));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Código copiado: $codigo')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listaEntregas = entregas ?? const <dynamic>[];
    final listaCanjes = canjes ?? const <dynamic>[];

    if (cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (listaEntregas.isEmpty && listaCanjes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Aún no tienes movimientos registrados.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRefrescar,
              icon: const Icon(Icons.refresh, color: Color(0xFF4ADE80)),
              label: const Text('Actualizar', style: TextStyle(color: Color(0xFF4ADE80))),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => onRefrescar(),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (listaEntregas.isNotEmpty) ...[
            const Text(
              'Entregas de reciclaje',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF4ADE80)),
            ),
            const SizedBox(height: 8),
            ...listaEntregas.map((e) {
              final item = e is Map ? e : <String, dynamic>{};
              final codigoQr = (item['codigo_qr_seguro'] ?? '').toString();
              return Card(
                color: const Color(0xFF1E1E1E),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => _copiarCodigo(context, codigoQr),
                  leading: const Icon(Icons.recycling, color: Color(0xFF4ADE80)),
                  title: Text(
                    '${item['tipo_material'] ?? 'Material'} (${item['peso_kg'] ?? 0} kg)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${item['punto_acopio'] ?? 'Punto de acopio'} • $codigoQr',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+${item['puntos_ganados'] ?? 0} pts',
                        style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Copiar código QR',
                        icon: const Icon(Icons.copy, size: 18, color: Colors.white70),
                        onPressed: () => _copiarCodigo(context, codigoQr),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
          if (listaCanjes.isNotEmpty) ...[
            const Text(
              'Canjes en negocios locales',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.amber),
            ),
            const SizedBox(height: 8),
            ...listaCanjes.map((c) {
              final item = c is Map ? c : <String, dynamic>{};
              final estado = (item['estado'] ?? 'ACTIVO').toString();
              final usado = estado == 'USADO';
              final codigoCupon = (item['codigo_cupon'] ?? '').toString();
              return Card(
                color: const Color(0xFF1E1E1E),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => _copiarCodigo(context, codigoCupon),
                  leading: Icon(
                    Icons.card_giftcard,
                    color: usado ? Colors.grey : Colors.amber,
                  ),
                  title: Text(
                    item['recompensa_ofrecida'] ?? 'Recompensa',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${item['nombre_negocio'] ?? 'Local'} • $codigoCupon • Estado: $estado',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '-${item['puntos_gastados'] ?? 0} pts',
                        style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Copiar código de cupón',
                        icon: const Icon(Icons.copy, size: 18, color: Colors.white70),
                        onPressed: () => _copiarCodigo(context, codigoCupon),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}