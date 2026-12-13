import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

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
    Clipboard.setData(ClipboardData(text: codigo));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Código copiado: $codigo')),
    );
  }

  Widget _construirCabeceraSeccion({
    required IconData icon,
    required String titulo,
    required int cantidad,
    required Color accentColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: accentColor, size: 19),
        const SizedBox(width: 8),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: EcoTheme.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accentColor.withOpacity(0.35)),
          ),
          child: Text(
            '$cantidad',
            style: TextStyle(
              color: accentColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _construirTarjetaEntrega(BuildContext context, dynamic e) {
    final item = e is Map ? e : <String, dynamic>{};
    final material = (item['tipo_material'] ?? 'Material').toString();
    final peso = (item['peso_kg'] ?? 0).toString();
    final punto = (item['punto_acopio'] ?? 'Punto de acopio').toString();
    final codigoQr = (item['codigo_qr_seguro'] ?? '').toString();
    final puntos = (item['puntos_ganados'] ?? 0).toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: EcoTheme.panelDecoration(),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _copiarCodigo(context, codigoQr),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EcoTheme.emeraldSoftBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: EcoTheme.emeraldPrimary.withOpacity(0.35),
                ),
              ),
              child: const Icon(
                Icons.recycling_rounded,
                color: EcoTheme.emeraldBright,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$material ($peso kg)',
                    style: const TextStyle(
                      color: EcoTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    punto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: EcoTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (codigoQr.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      codigoQr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: EcoTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: EcoTheme.pointsBadgeDecoration(soft: true),
              child: Text(
                '+$puntos pts',
                style: const TextStyle(
                  color: EcoTheme.emeraldBright,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Copiar código QR',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.copy_rounded,
                size: 18,
                color: EcoTheme.textSecondary,
              ),
              onPressed: () => _copiarCodigo(context, codigoQr),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirTarjetaCanje(BuildContext context, dynamic c) {
    final item = c is Map ? c : <String, dynamic>{};
    final recompensa = (item['recompensa_ofrecida'] ?? 'Recompensa').toString();
    final negocio = (item['nombre_negocio'] ?? 'Local').toString();
    final codigoCupon = (item['codigo_cupon'] ?? '').toString();
    final estado = (item['estado'] ?? 'ACTIVO').toString();
    final bool usado = estado.toUpperCase() == 'USADO';
    final puntosGastados = (item['puntos_gastados'] ?? 0).toString();
    final Color estadoColor = usado ? EcoTheme.textMuted : Colors.amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: EcoTheme.panelDecoration(),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _copiarCodigo(context, codigoCupon),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: estadoColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: estadoColor.withOpacity(0.35)),
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: estadoColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recompensa,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: EcoTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    negocio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: EcoTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: estadoColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          estado,
                          style: TextStyle(
                            color: estadoColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (codigoCupon.isNotEmpty)
                        Text(
                          codigoCupon,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: EcoTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF87171).withOpacity(0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFFF87171).withOpacity(0.35),
                ),
              ),
              child: Text(
                '-$puntosGastados pts',
                style: const TextStyle(
                  color: Color(0xFFF87171),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Copiar código de cupón',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.copy_rounded,
                size: 18,
                color: EcoTheme.textSecondary,
              ),
              onPressed: () => _copiarCodigo(context, codigoCupon),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listaEntregas = entregas ?? const <dynamic>[];
    final listaCanjes = canjes ?? const <dynamic>[];

    if (cargando) {
      return const Center(
        child: CircularProgressIndicator(color: EcoTheme.emeraldPrimary),
      );
    }

    if (listaEntregas.isEmpty && listaCanjes.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(22),
          decoration: EcoTheme.panelDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.history_toggle_off_rounded,
                color: EcoTheme.emeraldBright,
                size: 36,
              ),
              const SizedBox(height: 10),
              const Text(
                'Aún no tienes movimientos registrados.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: EcoTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onRefrescar,
                icon: const Icon(Icons.refresh, color: EcoTheme.emeraldBright),
                label: const Text(
                  'Actualizar',
                  style: TextStyle(
                    color: EcoTheme.emeraldBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double horizontalPad = constraints.maxWidth >= 600 ? 24 : 16;

        return RefreshIndicator(
          color: EcoTheme.emeraldPrimary,
          backgroundColor: EcoTheme.surfaceDark,
          onRefresh: () async => onRefrescar(),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView(
                padding: EdgeInsets.fromLTRB(horizontalPad, 6, horizontalPad, 24),
                children: [
                  if (listaEntregas.isNotEmpty) ...[
                    _construirCabeceraSeccion(
                      icon: Icons.recycling_rounded,
                      titulo: 'Entregas de reciclaje',
                      cantidad: listaEntregas.length,
                      accentColor: EcoTheme.emeraldBright,
                    ),
                    const SizedBox(height: 10),
                    ...listaEntregas.map((e) => _construirTarjetaEntrega(context, e)),
                    const SizedBox(height: 14),
                  ],
                  if (listaCanjes.isNotEmpty) ...[
                    _construirCabeceraSeccion(
                      icon: Icons.card_giftcard_rounded,
                      titulo: 'Canjes en negocios locales',
                      cantidad: listaCanjes.length,
                      accentColor: Colors.amber,
                    ),
                    const SizedBox(height: 10),
                    ...listaCanjes.map((c) => _construirTarjetaCanje(context, c)),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}