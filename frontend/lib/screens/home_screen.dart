import 'package:flutter/material.dart';
import '../services/api_service.dart';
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

  Future<void> cargarDatosServidor() async {
    setState(() => cargando = true);
    try {
      final dataUser = await ApiService.obtenerCiudadano(widget.idCiudadano);
      final dataPremios = await ApiService.obtenerRecompensas();
      final dataHistorial = await ApiService.obtenerHistorial(widget.idCiudadano);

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
        const SnackBar(content: Text('Error al sincronizar con el servidor')),
      );
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  void cerrarSesion() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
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
            BottomNavigationBarItem(icon: Icon(Icons.scale), label: 'Registrar Entrega'),
            BottomNavigationBarItem(icon: Icon(Icons.verified_user), label: 'Validar QR'),
          ]
        : const [
            BottomNavigationBarItem(icon: Icon(Icons.card_giftcard), label: 'Canjear'),
            BottomNavigationBarItem(icon: Icon(Icons.verified_user), label: 'Validar QR'),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
          ];

    final int indiceSeguro = indiceActual >= vistas.length ? 0 : indiceActual;

    return Scaffold(
      appBar: AppBar(
        title: Text('Eco-Puntos • ${esAcopio ? 'Centro de Acopio' : 'Ciudadano'}'),
        backgroundColor: const Color(0xFF1E1E1E),
        actions: [
          IconButton(
            tooltip: 'Actualizar datos',
            icon: const Icon(Icons.refresh),
            onPressed: cargarDatosServidor,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: cerrarSesion,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: esAcopio
                    ? const [Color(0xFF1A2A3A), Color(0xFF2563EB)]
                    : const [Color(0xFF1E3C2F), Color(0xFF28A745)],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                Text(
                  esAcopio ? 'Operador: $nombreUsuario' : 'Hola, $nombreUsuario',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  esAcopio ? 'Modo Auditoría Activo' : '$saldoPuntos pts',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                Text(
                  esAcopio
                      ? 'Registro verificado de entregas por ciudadano'
                      : 'Eco-Puntos acumulados ($emailUsuario)',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
          Expanded(child: vistas[indiceSeguro]),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: indiceSeguro,
        backgroundColor: const Color(0xFF1E1E1E),
        selectedItemColor: const Color(0xFF4ADE80),
        unselectedItemColor: Colors.white60,
        onTap: (index) => setState(() => indiceActual = index),
        items: itemsBarra,
      ),
    );
  }
}