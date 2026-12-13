import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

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

    setState(() => consultando = true);
    try {
      final resp = await ApiService.validarCupon(codigo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (!mounted) return;
      setState(() {
        esValido = status == 200;
        resultadoValidacion = esValido
            ? (data['mensaje'] ?? 'Cupón válido')
            : (data['error'] ?? 'Cupón no válido');
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al conectar con el validador de cupones'),
        ),
      );
    } finally {
      if (mounted) setState(() => consultando = false);
    }
  }

  Future<void> verificarEntregaQr() async {
    final codigo = widget.codigoController.text.trim();

    setState(() => consultando = true);
    try {
      final resp = await ApiService.verificarQrEntrega(codigo);
      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (!mounted) return;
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
          resultadoValidacion =
              data['error'] ?? 'Código QR de entrega no encontrado';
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

  Future<void> _pegarDesdePortapapeles() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      setState(() {
        widget.codigoController.text = data.text!.trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final bool pantallaAncha = maxWidth >= 600;
        final double horizontalPad = pantallaAncha ? 24 : 16;

        final botonCupon = SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Validar y usar cupón'),
            onPressed: consultando ? null : validarCuponEnLocal,
          ),
        );

        final botonQr = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: EcoTheme.emeraldBright,
              backgroundColor: EcoTheme.emeraldSoftBg.withOpacity(0.45),
              side: const BorderSide(color: EcoTheme.emeraldPrimary, width: 1.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Verificar QR de entrega'),
            onPressed: consultando ? null : verificarEntregaQr,
          ),
        );

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(pantallaAncha ? 22 : 18),
                    decoration: EcoTheme.panelDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: EcoTheme.emeraldSoftBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: EcoTheme.emeraldPrimary.withOpacity(0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.qr_code_scanner_rounded,
                                color: EcoTheme.emeraldBright,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Validación de Cupones y QR',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: EcoTheme.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'El servidor verifica autenticidad y estado en tiempo real',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: EcoTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        TextField(
                          controller: widget.codigoController,
                          style: const TextStyle(
                            color: EcoTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Código del cupón o QR de entrega',
                            hintText: 'Ej: CUPON-1-... o QR_ECO_...',
                            prefixIcon: const Icon(
                              Icons.tag_rounded,
                              color: EcoTheme.textSecondary,
                            ),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Pegar código',
                                  icon: const Icon(
                                    Icons.content_paste_rounded,
                                    color: EcoTheme.emeraldBright,
                                    size: 20,
                                  ),
                                  onPressed: _pegarDesdePortapapeles,
                                ),
                                IconButton(
                                  tooltip: 'Limpiar',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: EcoTheme.textMuted,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      widget.codigoController.clear();
                                      resultadoValidacion = '';
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        if (pantallaAncha)
                          Row(
                            children: [
                              Expanded(child: botonCupon),
                              const SizedBox(width: 12),
                              Expanded(child: botonQr),
                            ],
                          )
                        else ...[
                          botonCupon,
                          const SizedBox(height: 10),
                          botonQr,
                        ],
                      ],
                    ),
                  ),

                  if (consultando) ...[
                    const SizedBox(height: 18),
                    const Center(
                      child: CircularProgressIndicator(
                        color: EcoTheme.emeraldPrimary,
                      ),
                    ),
                  ],

                  if (resultadoValidacion.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: esValido
                            ? EcoTheme.emeraldSoftBg
                            : const Color(0xFF2B1416),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: esValido
                              ? EcoTheme.emeraldPrimary
                              : const Color(0xFFF87171),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            esValido
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: esValido
                                ? EcoTheme.emeraldBright
                                : const Color(0xFFF87171),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  esValido
                                      ? 'Verificación exitosa'
                                      : 'Validación rechazada',
                                  style: TextStyle(
                                    color: esValido
                                        ? EcoTheme.emeraldBright
                                        : const Color(0xFFF87171),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SelectableText(
                                  resultadoValidacion,
                                  style: const TextStyle(
                                    color: EcoTheme.textPrimary,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}