import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/reciclar_tab.dart';
import '../widgets/canjear_tab.dart';
import '../widgets/validar_tab.dart';
import '../widgets/historial_tab.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  final int idCiudadano;
  final String nombreInicial;
  final String emailInicial;
  final int puntosIniciales;
  final String rolInicial;

  const HomeScreen({
    super.key,
    required this.idCiudadano,
    required this.nombreInicial,
    required this.emailInicial,
    required this.puntosIniciales,
    required this.rolInicial,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int indiceActual = 0;
  late String nombreUsuario;
  late String emailUsuario;
  late int saldoPuntos;
  late String rolUsuario;
  List<dynamic> recompensas = [];
  List<dynamic> entregas = [];
  List<dynamic> canjes = [];
  bool cargando = true;

  final TextEditingController codigoValidarCtrl = TextEditingController();

  bool get esAcopio => rolUsuario.toUpperCase() == 'ACOPIO';

  @override
  void initState() {
    super.initState();
    nombreUsuario = widget.nombreInicial;
    emailUsuario = widget.emailInicial;
    saldoPuntos = widget.puntosIniciales;
    rolUsuario = widget.rolInicial;
    cargarDatosServidor();
  }

  @override
  void dispose() {
    codigoValidarCtrl.dispose();
    super.dispose();
  }

  Future<void> cargarDatosServidor() async {
    setState(() => cargando = true);
    try {
      final dataUser = await ApiService.obtenerCiudadano(widget.idCiudadano);
      final dataPremios = await ApiService.obtenerRecompensas();
      final dataHistorial = await ApiService.obtenerHistorial(widget.idCiudadano);

      if (!mounted) return;

      if (dataUser != null) {
        setState(() {
          nombreUsuario = dataUser['nombre'] ?? nombreUsuario;
          emailUsuario = dataUser['email'] ?? emailUsuario;
          saldoPuntos = dataUser['eco_puntos_acumulados'] ?? saldoPuntos;
          rolUsuario = (dataUser['rol'] ?? rolUsuario).toString();
          recompensas = dataPremios;
          entregas = dataHistorial['entregas'] ?? [];
          canjes = dataHistorial['canjes'] ?? [];
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al sincronizar con el servidor'),
        ),
      );
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('usuario_sesion');
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  Widget _construirTarjetaPrincipal(bool pantallaAncha) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(
        pantallaAncha ? 24 : 16,
        10,
        pantallaAncha ? 24 : 16,
        8,
      ),
      padding: EdgeInsets.all(pantallaAncha ? 24 : 20),
      decoration: EcoTheme.heroCardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    esAcopio ? 'CENTRO DE ACOPIO' : 'TUS ECO-PUNTOS',
                    style: const TextStyle(
                      color: Color(0xFFD1FAE5),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  esAcopio ? 'Modo Auditoría' : '$saldoPuntos pts',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: pantallaAncha ? 36 : 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  esAcopio
                      ? 'Operador: $nombreUsuario'
                      : '$nombreUsuario • $emailUsuario',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFECFDF5),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.24),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
            ),
            child: Icon(
              esAcopio ? Icons.warehouse_rounded : Icons.eco_rounded,
              color: Colors.white,
              size: pantallaAncha ? 42 : 36,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> vistas = esAcopio
        ? [
            ReciclarTab(
              idCiudadano: widget.idCiudadano,
              emailUsuario: emailUsuario,
              rolUsuario: rolUsuario,
              onPuntosActualizados: cargarDatosServidor,
            ),
            ValidarTab(codigoController: codigoValidarCtrl),
          ]
        : [
            CanjearTab(
              idCiudadano: widget.idCiudadano,
              saldoPuntos: saldoPuntos,
              recompensas: recompensas,
              cargando: cargando,
              onPuntosActualizados: cargarDatosServidor,
              onCuponGenerado: (codigo) => codigoValidarCtrl.text = codigo,
            ),
            ValidarTab(codigoController: codigoValidarCtrl),
            HistorialTab(
              entregas: entregas,
              canjes: canjes,
              cargando: cargando,
              onRefrescar: cargarDatosServidor,
            ),
          ];

    final List<BottomNavigationBarItem> itemsBarra = esAcopio
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.scale),
              label: 'Registrar Entrega',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_user),
              label: 'Validar QR',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.card_giftcard),
              label: 'Canjear',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_user),
              label: 'Validar QR',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              label: 'Historial',
            ),
          ];

    final int indiceSeguro = indiceActual >= vistas.length ? 0 : indiceActual;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool pantallaAncha = constraints.maxWidth >= 640;

        return Scaffold(
          backgroundColor: EcoTheme.bgDark,
          appBar: AppBar(
            backgroundColor: EcoTheme.bgDark,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: Row(
              children: [
                const Icon(Icons.eco, color: EcoTheme.emeraldPrimary, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Eco-Puntos • ${esAcopio ? 'Acopio' : 'Ciudadano'}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: EcoTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Actualizar datos',
                icon: cargando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: EcoTheme.emeraldPrimary,
                        ),
                      )
                    : const Icon(Icons.refresh, color: Color(0xFFD1D5DB)),
                onPressed: cargando ? null : cargarDatosServidor,
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                icon: const Icon(Icons.logout, color: Color(0xFFF87171)),
                onPressed: cerrarSesion,
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: EcoTheme.borderDark),
            ),
          ),
          body: Column(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: _construirTarjetaPrincipal(pantallaAncha),
                ),
              ),
              Expanded(child: vistas[indiceSeguro]),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: EcoTheme.borderDark, width: 1)),
            ),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: indiceSeguro,
              backgroundColor: EcoTheme.surfaceDark,
              selectedItemColor: EcoTheme.emeraldPrimary,
              unselectedItemColor: EcoTheme.textSecondary,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
              onTap: (index) => setState(() => indiceActual = index),
              items: itemsBarra,
            ),
          ),
        );
      },
    );
  }
}