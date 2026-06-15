import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../core/app_theme.dart';

class HistorialScreen extends StatefulWidget {
  final String placa;
  final int tripId; 

  const HistorialScreen({super.key, required this.placa, required this.tripId});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  bool _cargando = true;
  Map<String, dynamic>? datosViaje;
  bool _error = false;
  String _mensajeError = "No se pudo cargar el detalle del viaje."; // <-- NUEVO DETECTIVE

  @override
  void initState() {
    super.initState();
    _obtenerDetalleDeAPI();
  }

  Future<void> _obtenerDetalleDeAPI() async {
    try {
      final url = Uri.parse("https://gctsatelital.com/apis/catalogs/history_info/${widget.tripId}?token=Cns71cDRHuvzAFwWHAkvKSvtE");
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
        try {
          final jsonResponse = json.decode(respuesta.body);
          
          if (jsonResponse['status'] == 'error') {
            setState(() { 
              _error = true; 
              _mensajeError = "Servidor dice: ${jsonResponse['message']}"; 
              _cargando = false; 
            });
            return;
          }

          setState(() {
            datosViaje = jsonResponse;
            _cargando = false;
            _error = false;
          });
        } catch (e) {
          setState(() { 
            _error = true; 
            _mensajeError = "Error descifrando los datos (JSON): $e"; 
            _cargando = false; 
          });
        }
      } else {
        setState(() { 
          _error = true; 
          _mensajeError = "El servidor rechazó la conexión. Código de error: ${respuesta.statusCode}"; 
          _cargando = false; 
        });
      }
    } catch (e) {
      setState(() { 
        _error = true; 
        _mensajeError = "Error de red o internet: $e"; 
        _cargando = false; 
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.grisFondo,
      appBar: AppBar(
        title: Text("Historial: ${widget.placa}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.azulGCT,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _cargando 
        ? const Center(child: CircularProgressIndicator())
        : _error || datosViaje == null
            // --- AQUÍ MOSTRAMOS EL ERROR EXACTO EN PANTALLA ---
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Text(
                    _mensajeError, 
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                )
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCabecera(),
                    const SizedBox(height: 20),
                    const Text("Seguridad y RAG", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    const SizedBox(height: 10),
                    _buildAnaliticaSeguridad(),
                    const SizedBox(height: 20),
                    const Text("Eficiencia Operativa", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    const SizedBox(height: 10),
                    _buildEficiencia(),
                  ],
                ),
              ),
    );
  }

  Widget _buildCabecera() {
    final form = datosViaje!["formData"] ?? {};
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person, color: Colors.blueGrey),
              const SizedBox(width: 10),
              Expanded(child: Text(form["driver_edit"] ?? "Conductor no asignado", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            ],
          ),
          const Divider(height: 25),
          _buildFilaInfo(Icons.route, "Ruta", form["route_edit"] ?? "N/A"),
          const SizedBox(height: 8),
          _buildFilaInfo(Icons.business, "Cliente", form["customers_edit"] ?? "N/A"),
          const SizedBox(height: 8),
          _buildFilaInfo(Icons.calendar_today, "Cargue", "${form['load_date_edit'] ?? ''} ${form['load_time_edit'] ?? ''}"),
          const SizedBox(height: 8),
          _buildFilaInfo(Icons.check_circle, "Descargue", "${form['unload_date_edit'] ?? ''} ${form['unload_time_edit'] ?? ''}"),
        ],
      ),
    );
  }

  Widget _buildAnaliticaSeguridad() {
    final form = datosViaje!["formData"] ?? {};
    final stats = form["stats"] ?? {};
    
    double rag = 0.0;
    if (stats["rag_score"] != null) {
      rag = (stats["rag_score"] as num).toDouble();
    }
    
    Color ragColor = Colors.green;
    if (rag > 1.0 && rag <= 2.5) ragColor = Colors.orange;
    if (rag > 2.5) ragColor = Colors.red;

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(color: ragColor.withOpacity(0.1), borderRadius: BorderRadius.circular(15), border: Border.all(color: ragColor, width: 2)),
            child: Column(
              children: [
                Text("Score RAG", style: TextStyle(color: ragColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                Text(rag.toStringAsFixed(1), style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: ragColor)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Row(
                children: [
                  _miniCard(Icons.speed, "Max Vel", "${stats['top_speed'] ?? 0} km/h"),
                  const SizedBox(width: 10),
                  _miniCard(Icons.warning_amber, "Frenadas", "${stats['harsh_brake'] ?? 0}"),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _miniCard(Icons.turn_right, "Giros", "${stats['harsh_cornering'] ?? 0}"),
                  const SizedBox(width: 10),
                  _miniCard(Icons.bolt, "Acelerad.", "${stats['harsh_acc'] ?? 0}"),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEficiencia() {
    final form = datosViaje!["formData"] ?? {};
    final stats = form["stats"] ?? {};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _infoDato("Distancia", "${stats['distance'] ?? 0} km"),
              _infoDato("Combustible", "${stats['fuel'] ?? 0} gal"),
              _infoDato("Rendimiento", "${stats['km_gal'] ?? 0} km/g"),
            ],
          ),
          const Divider(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _infoDato("Tiempo Manejo", stats['drive_time'] ?? "--:--:--"),
              _infoDato("Tiempo Parado", stats['stop_time'] ?? "--:--:--"),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildFilaInfo(IconData icono, String titulo, String valor) {
    return Row(
      children: [
        Icon(icono, size: 18, color: Colors.blueGrey),
        const SizedBox(width: 10),
        Text("$titulo: ", style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(child: Text(valor, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
      ],
    );
  }

  Widget _miniCard(IconData icono, String titulo, String valor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)]),
        child: Column(
          children: [
            Icon(icono, size: 16, color: Colors.blueGrey),
            const SizedBox(height: 4),
            Text(titulo, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            Text(valor, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _infoDato(String titulo, String valor) {
    return Column(
      children: [
        Text(titulo, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(valor, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }
}