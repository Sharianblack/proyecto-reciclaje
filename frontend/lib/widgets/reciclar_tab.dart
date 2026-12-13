import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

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
  final TextEditingController pesoCtrl = TextEditingController(text: '2.5');

  final List<Map<String, dynamic>> _materiales = const [
    {
      'nombre': 'Plástico PET',
      'puntosPorKg': 20,
      'icon': Icons.local_drink_outlined,
    },
    {
      'nombre': 'Cartón / Papel',
      'puntosPorKg': 15,
      'icon': Icons.inventory_2_outlined,
    },
    {
      'nombre': 'Vidrio',
      'puntosPorKg': 25,
      'icon': Icons.wine_bar_outlined,
    },
    {
      'nombre': 'Aluminio / Metal',
      'puntosPorKg': 35,
      'icon': Icons.settings_input_component_outlined,
    },
  ];

  String _materialSeleccionado = 'Plástico PET';
  double _pesoSlider = 2.5;
  bool _enviando = false;
  String? ultimoCodigoQr;
  String? ultimoResumen;
  Uint8List? qrReciclajeBytes;

  bool get esAcopio => widget.rolUsuario.toUpperCase() == 'ACOPIO';

  int get _puntosEstimados {
    final matData = _materiales.firstWhere(
      (m) => m['nombre'] == _materialSeleccionado,
      orElse: () => _materiales.first,
    );
    final int tarifa = matData['puntosPorKg'] as int;
    final double? peso = double.tryParse(pesoCtrl.text.trim().replaceAll(',', '.'));
    final double base = peso ?? _pesoSlider;
    if (base <= 0) return 0;
    return (base * tarifa).round().clamp(1, 999999);
  }

  @override
  void initState() {
    super.initState();
    correoDestinoCtrl = TextEditingController(
      text: esAcopio ? '' : widget.emailUsuario,
    );
    pesoCtrl.addListener(_refrescarVistaPrevia);
  }

  @override
  void dispose() {
    pesoCtrl.removeListener(_refrescarVistaPrevia);
    correoDestinoCtrl.dispose();
    pesoCtrl.dispose();
    super.dispose();
  }

  void _refrescarVistaPrevia() {
    final parsed = double.tryParse(pesoCtrl.text.trim().replaceAll(',', '.'));
    setState(() {
      if (parsed != null) {
        _pesoSlider = parsed.clamp(0.5, 50.0);
      }
    });
  }

  void _onPesoSliderCambiado(double valor) {
    final redondeado = double.parse(valor.toStringAsFixed(1));
    setState(() {
      _pesoSlider = redondeado;
      pesoCtrl.removeListener(_refrescarVistaPrevia);
      pesoCtrl.text = redondeado.toStringAsFixed(1);
      pesoCtrl.addListener(_refrescarVistaPrevia);
    });
  }

  Future<void> registrarEntrega() async {
    final correoObjetivo =
        esAcopio ? correoDestinoCtrl.text.trim() : widget.emailUsuario.trim();
    final textoPeso = pesoCtrl.text.trim().replaceAll(',', '.');
    final double pesoEnviar = double.tryParse(textoPeso) ?? -1;

    final codigoGenerado =
        'QR_ECO_${widget.idCiudadano}_${DateTime.now().millisecondsSinceEpoch}';

    setState(() => _enviando = true);

    try {
      final resp = await ApiService.registrarReciclaje(
        idCiudadano: widget.idCiudadano,
        emailCiudadano: correoObjetivo,
        material: _materialSeleccionado,
        pesoKg: pesoEnviar,
        codigoQr: codigoGenerado,
      );

      final int status = resp['statusCode'];
      final Map<String, dynamic> data = resp['data'];

      if (status == 200) {
        setState(() {
          ultimoCodigoQr = data['codigo_qr'] ?? codigoGenerado;
          ultimoResumen = data['mensaje'] ?? 'Entrega registrada';
          qrReciclajeBytes =
              ApiService.decodificarBase64Seguro(data['qr_imagen']);
        });
        mostrarAlerta(data['mensaje'] ?? 'Entrega registrada');
        widget.onPuntosActualizados();
      } else {
        mostrarAlerta(data['error'] ?? 'Error al registrar entrega');
      }
    } catch (e) {
      mostrarAlerta('Error al conectar con el backend');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void mostrarAlerta(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matActual = _materiales.firstWhere(
      (m) => m['nombre'] == _materialSeleccionado,
      orElse: () => _materiales.first,
    );
    final int tarifaActual = matActual['puntosPorKg'] as int;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final int columnas = maxWidth >= 640 ? 4 : 2;
        final double aspectRatio = maxWidth >= 640 ? 1.35 : 1.65;
        final double horizontalPad = maxWidth >= 600 ? 24 : 16;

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
                    padding: EdgeInsets.all(maxWidth >= 600 ? 22 : 18),
                    decoration: EcoTheme.panelDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Registrar Entrega',
                          style: TextStyle(
                            color: EcoTheme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'El servidor valida los campos y calcula los Eco-Puntos',
                          style: TextStyle(
                            color: EcoTheme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (esAcopio) ...[
                          TextField(
                            controller: correoDestinoCtrl,
                            style: const TextStyle(color: EcoTheme.textPrimary),
                            decoration: const InputDecoration(
                              labelText: 'Correo del ciudadano',
                              hintText: 'Ej: correo@ejemplo.com',
                              prefixIcon: Icon(
                                Icons.person_search_outlined,
                                color: EcoTheme.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _materiales.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columnas,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: aspectRatio,
                          ),
                          itemBuilder: (context, index) {
                            final item = _materiales[index];
                            final nombreMat = item['nombre'] as String;
                            final seleccionada =
                                nombreMat == _materialSeleccionado;

                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(
                                () => _materialSeleccionado = nombreMat,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: seleccionada
                                      ? EcoTheme.emeraldSoftBg
                                      : EcoTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: seleccionada
                                        ? EcoTheme.emeraldPrimary
                                        : EcoTheme.borderDark,
                                    width: seleccionada ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      item['icon'] as IconData,
                                      color: seleccionada
                                          ? EcoTheme.emeraldBright
                                          : EcoTheme.textSecondary,
                                      size: 22,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      nombreMat,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: seleccionada
                                            ? EcoTheme.textPrimary
                                            : EcoTheme.textSecondary,
                                        fontWeight: seleccionada
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '${item['puntosPorKg']} pts/kg',
                                      style: TextStyle(
                                        color: seleccionada
                                            ? EcoTheme.emeraldBright
                                            : EcoTheme.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 14),

                        DropdownButtonFormField<String>(
                          value: _materialSeleccionado,
                          dropdownColor: EcoTheme.surfaceDark,
                          style: const TextStyle(color: EcoTheme.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Material reciclado',
                            prefixIcon: Icon(
                              Icons.recycling_outlined,
                              color: EcoTheme.emeraldPrimary,
                            ),
                          ),
                          items: _materiales
                              .map(
                                (material) => DropdownMenuItem<String>(
                                  value: material['nombre'] as String,
                                  child: Text(material['nombre'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: (material) {
                            if (material != null) {
                              setState(() => _materialSeleccionado = material);
                            }
                          },
                        ),

                        const SizedBox(height: 14),

                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runAlignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Peso: ${_pesoSlider.toStringAsFixed(1)} kg ($tarifaActual pts/kg)',
                              style: const TextStyle(
                                color: EcoTheme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration:
                                  EcoTheme.pointsBadgeDecoration(soft: true),
                              child: Text(
                                '+$_puntosEstimados pts est.',
                                style: const TextStyle(
                                  color: EcoTheme.emeraldBright,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),

                        Slider(
                          min: 0.5,
                          max: 50.0,
                          divisions: 99,
                          value: _pesoSlider.clamp(0.5, 50.0),
                          onChanged: _onPesoSliderCambiado,
                        ),

                        TextField(
                          controller: pesoCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
                          ],
                          style: const TextStyle(color: EcoTheme.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Peso verificado (kg)',
                            prefixIcon: Icon(
                              Icons.scale_outlined,
                              color: EcoTheme.textSecondary,
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        SizedBox(
                          height: 50,
                          child: ElevatedButton.icon(
                            icon: _enviando
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Color(0xFF052016),
                                    ),
                                  )
                                : const Icon(Icons.qr_code),
                            label: Text(
                              _enviando
                                  ? 'Registrando...'
                                  : 'Registrar entrega y generar QR',
                            ),
                            onPressed: _enviando ? null : registrarEntrega,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (ultimoCodigoQr != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: EcoTheme.panelDecoration(highlighted: true),
                      child: Column(
                        children: [
                          if (ultimoResumen != null)
                            Text(
                              ultimoResumen!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: EcoTheme.emeraldBright,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          const SizedBox(height: 6),
                          SelectableText(
                            'Código registrado: $ultimoCodigoQr',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: EcoTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          if (qrReciclajeBytes != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  qrReciclajeBytes!,
                                  width: 170,
                                  height: 170,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ],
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