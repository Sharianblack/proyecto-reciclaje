import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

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
          mostrarModalCupon(
            context,
            (data['mensaje'] ?? 'Canje exitoso').toString(),
            codigo,
            bytes,
          );
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (data['error'] ?? 'No se pudo realizar el canje').toString(),
            ),
          ),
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

  void mostrarModalCupon(
    BuildContext context,
    String mensaje,
    String codigo,
    Uint8List? imagenBytes,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EcoTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: EcoTheme.borderDark),
        ),
        title: const Text(
          '¡Cupón Generado!',
          style: TextStyle(
            color: EcoTheme.emeraldBright,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: EcoTheme.textPrimary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 14),
              if (imagenBytes != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      imagenBytes,
                      width: 175,
                      height: 175,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: EcoTheme.pointsBadgeDecoration(soft: true),
                child: SelectableText(
                  codigo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: EcoTheme.emeraldBright,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Presenta este código en el negocio local.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: EcoTheme.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Listo',
              style: TextStyle(
                color: EcoTheme.emeraldBright,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirTarjetaRecompensa(BuildContext context, dynamic item) {
    final int costo = int.tryParse((item['costo_en_puntos'] ?? 0).toString()) ?? 0;
    final String premio = (item['recompensa_ofrecida'] ?? '').toString();
    final String negocio = (item['nombre_negocio'] ?? '').toString();
    final idNegocio = item['id_negocio'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: EcoTheme.panelDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EcoTheme.emeraldSoftBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: EcoTheme.emeraldPrimary.withOpacity(0.35),
              ),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: EcoTheme.emeraldBright,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  premio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: EcoTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  negocio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: EcoTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: idNegocio == null
                ? null
                : () => canjearPremio(
                      context,
                      idNegocio is int
                          ? idNegocio
                          : int.parse(idNegocio.toString()),
                    ),
            child: Text(
              '$costo pts',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Center(
        child: CircularProgressIndicator(color: EcoTheme.emeraldPrimary),
      );
    }
    if (recompensas.isEmpty) {
      return const Center(
        child: Text(
          'No hay recompensas disponibles',
          style: TextStyle(color: EcoTheme.textSecondary),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final bool usarGrid = maxWidth >= 700;
        final double horizontalPad = maxWidth >= 600 ? 24 : 16;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: usarGrid
                ? GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      6,
                      horizontalPad,
                      24,
                    ),
                    itemCount: recompensas.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 3.1,
                    ),
                    itemBuilder: (context, index) => _construirTarjetaRecompensa(
                      context,
                      recompensas[index],
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      6,
                      horizontalPad,
                      24,
                    ),
                    itemCount: recompensas.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _construirTarjetaRecompensa(
                      context,
                      recompensas[index],
                    ),
                  ),
          ),
        );
      },
    );
  }
}