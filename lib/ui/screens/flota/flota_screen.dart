import 'package:flutter/material.dart';
import 'package:gct_vision/ui/screens/flota/mapa_webview_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/app_theme.dart';
import '../historial/historial_screen.dart'; // <-- PUENTE HACIA LA ANALÍTICA


class FlotaScreen extends StatefulWidget {
  const FlotaScreen({super.key});

  @override
  State<FlotaScreen> createState() => _FlotaScreenState();
}

class _FlotaScreenState extends State<FlotaScreen> {
  bool _cargando = true;
  
  List<Map<String, dynamic>> _todosLosViajes = [];
  List<Map<String, dynamic>> _viajesFiltrados = [];
  
  List<String> _estadosDisponibles = ['TODOS'];
  List<String> _clientesDisponibles = ['TODOS'];
  
  String _estadoSeleccionado = 'TODOS';
  String _clienteSeleccionado = 'TODOS';

  @override
  void initState() {
    super.initState();
    _cargarFlotaReal();
  }

  Future<void> _cargarFlotaReal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? 'Cns71cDRHuvzAFwWHAkvKSvtE';
      
      final url = Uri.parse("https://gctsatelital.com/apis/catalogs/trips_history?token=$token");
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
        final jsonResponse = json.decode(respuesta.body);
        if (jsonResponse['status'] == 'success') {
          final listaTrips = List<Map<String, dynamic>>.from(jsonResponse['trips']);
          
          Set<String> estadosUnicos = {};
          Set<String> clientesUnicos = {};

          for (var trip in listaTrips) {
            String estado = (trip['current_state'] ?? "SIN ESTADO").toString().toUpperCase();
            estadosUnicos.add(estado);

            String cliente = (trip['customer_name'] ?? "SIN CLIENTE").toString().toUpperCase();
            clientesUnicos.add(cliente);
          }

          // ORDENAMOS EL CARRUSEL (Enviando FINALIZADO y CANCELADO al final)
          List<String> estadosOrdenados = estadosUnicos.toList();
          estadosOrdenados.sort((a, b) {
            bool aEsFinal = a == 'FINALIZADO' || a == 'CANCELADO';
            bool bEsFinal = b == 'FINALIZADO' || b == 'CANCELADO';
            if (aEsFinal && !bEsFinal) return 1;
            if (!aEsFinal && bEsFinal) return -1;
            return a.compareTo(b);
          });

          setState(() {
            _todosLosViajes = listaTrips;
            
            _estadosDisponibles = ['TODOS', ...estadosOrdenados];
            _clientesDisponibles = ['TODOS', ...clientesUnicos.toList()..sort()];
            
            _filtrarFlota();
            _cargando = false;
          });
        }
      }
    } catch (e) {
      debugPrint("Error cargando flota: $e");
      setState(() => _cargando = false);
    }
  }

  void _filtrarFlota() {
    List<Map<String, dynamic>> auxFiltrados = [];

    for (var trip in _todosLosViajes) {
      String estTrip = (trip['current_state'] ?? "SIN ESTADO").toString().toUpperCase();
      String cliTrip = (trip['customer_name'] ?? "SIN CLIENTE").toString().toUpperCase();

      bool coincideEstado = _estadoSeleccionado == 'TODOS' || estTrip == _estadoSeleccionado;
      bool coincideCliente = _clienteSeleccionado == 'TODOS' || cliTrip == _clienteSeleccionado;

      if (coincideEstado && coincideCliente) {
        auxFiltrados.add(trip);
      }
    }

    setState(() {
      _viajesFiltrados = auxFiltrados;
    });
  }

  // --- INTERRUPTOR INTELIGENTE AL TOCAR LA TARJETA ---
  void _abrirDetalleVehiculo(Map<String, dynamic> trip) {
    String estado = (trip['current_state'] ?? "").toString().toUpperCase();
    String placa = trip['plate'] ?? 'N/A';
    int viajeId = trip['id'] ?? trip['trip_id'] ?? 0; 
    
    if (estado == 'FINALIZADO' || estado == 'CANCELADO') {
      // Si ya terminó, abrimos la pantalla de Historial/Analítica
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => HistorialScreen(placa: placa, tripId: viajeId)),
      );
    } else {
      // Si está activo, abrimos el Mapa en Vivo
      // ¡AQUÍ ESTÁ EL CAMBIO! Actualizamos al nombre exacto que mandó el ingeniero: 'url_map_iframe'
      String urlMapa = trip['url_map_iframe'] ?? 'https://gctsatelital.com'; 
      
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MapaWebViewScreen(placa: placa, urlMapa: urlMapa)),
      );
    }
  }

  Widget _buildCarruselFiltros(String titulo, List<String> opciones, String valorSeleccionado, Function(String) alSeleccionar) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(titulo, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: opciones.map((opcion) {
                  bool seleccionado = opcion == valorSeleccionado;
                  return GestureDetector(
                    onTap: () => alSeleccionar(opcion),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: seleccionado ? AppTheme.azulGCT : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: seleccionado ? AppTheme.azulGCT : Colors.grey.shade300),
                        boxShadow: seleccionado ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))] : [],
                      ),
                      child: Text(
                        opcion,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: seleccionado ? Colors.white : Colors.blueGrey),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRagBadge(String valorRag) {
    double rag = double.tryParse(valorRag) ?? 0.0;
    Color colorBadge = Colors.green;
    if (rag > 1.0 && rag <= 2.5) colorBadge = Colors.orange;
    if (rag > 2.5) colorBadge = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorBadge.withAlpha(25), 
        border: Border.all(color: colorBadge),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        "RAG: $valorRag",
        style: TextStyle(color: colorBadge, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.grisFondo,
      appBar: AppBar(
        title: const Text("Flota en Vivo", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.azulGCT,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                
                _buildCarruselFiltros("ESTADOS", _estadosDisponibles, _estadoSeleccionado, (val) {
                  setState(() => _estadoSeleccionado = val);
                  _filtrarFlota();
                }),
                _buildCarruselFiltros("CLIENTES", _clientesDisponibles, _clienteSeleccionado, (val) {
                  setState(() => _clienteSeleccionado = val);
                  _filtrarFlota();
                }),
                
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Divider(color: Colors.black12, thickness: 1),
                ),
                
                Expanded(
                  child: _viajesFiltrados.isEmpty 
                  ? const Center(child: Text("No se encontraron vehículos", style: TextStyle(color: Colors.blueGrey)))
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _viajesFiltrados.length,
                      itemBuilder: (context, index) {
                        final trip = _viajesFiltrados[index];
                        String placa = trip['plate'] ?? 'N/A';
                        String conductor = trip['driver_name'] ?? 'No asignado';
                        String ruta = trip['route_name'] ?? 'Ruta N/A';
                        String cliente = trip['customer_name'] ?? 'Sin Cliente';
                        String estado = trip['current_state'] ?? 'Sin Estado';
                        String rag = trip['rag']?.toString() ?? '0.0'; 
                        String restante = trip['remaining_time']?.toString() ?? '--'; 

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))],
                          ),
                          child: InkWell(
                            onTap: () => _abrirDetalleVehiculo(trip),
                            borderRadius: BorderRadius.circular(15),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.local_shipping, color: Colors.indigo, size: 24),
                                          const SizedBox(width: 10),
                                          Text(placa, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                                        ],
                                      ),
                                      _buildRagBadge(rag),
                                    ],
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Divider(color: Colors.black12, thickness: 1),
                                  ),
                                  
                                  Row(
                                    children: [
                                      const Icon(Icons.person, color: Colors.blueGrey, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(conductor, style: const TextStyle(fontSize: 13, color: Colors.black87))),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  
                                  Row(
                                    children: [
                                      const Icon(Icons.alt_route, color: Colors.blueGrey, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          "Ruta: $ruta | Cliente: $cliente", 
                                          maxLines: 1, 
                                          overflow: TextOverflow.ellipsis, 
                                          style: const TextStyle(fontSize: 13, color: Colors.black87)
                                        )
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time, color: Colors.blueGrey, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          "Estado: $estado | Restante: $restante", 
                                          style: const TextStyle(fontSize: 13, color: Colors.black87)
                                        )
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ),
              ],
            ),
    );
  }
}