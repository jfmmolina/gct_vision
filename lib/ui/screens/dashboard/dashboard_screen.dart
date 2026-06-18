import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/app_theme.dart';
import '../historial/historial_screen.dart';
import '../flota/flota_screen.dart';
import '../flota/mapa_webview_screen.dart'; // IMPORTACIÓN CONFIRMADA
import '../login/login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool cargando = true;
  int totalMes = 0;
  int alertas = 0;
  int flotaActiva = 0;
  
  List<double> graficaDatos = [];
  List<String> graficaLabels = [];
  List<FlSpot> trendSpots = [];
  List<String> trendLabels = [];
  List<Map<String, dynamic>> topConductoresExcesos = [];

  // --- NUEVAS VARIABLES INTEGRADAS PARA GRÁFICA DE RUTAS ---
  List<double> rutasDatos = [];
  List<String> rutasLabels = [];

  @override
  void initState() {
    super.initState();
    _obtenerDatosDeAPI();
  }

  String _traducirMes(String mes) {
    Map<String, String> meses = {
      'January': 'Ene', 'February': 'Feb', 'March': 'Mar', 
      'April': 'Abr', 'May': 'May', 'June': 'Jun', 
      'July': 'Jul', 'August': 'Ago', 'September': 'Sep', 
      'October': 'Oct', 'November': 'Nov', 'December': 'Dic'
    };
    return meses[mes] ?? mes;
  }

  Future<void> _obtenerDatosDeAPI() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '14';
      final token = prefs.getString('token') ?? 'Cns71cDRHuvzAFwWHAkvKSvtE';

      final urlKpi = Uri.parse("https://gctsatelital.com/apis/catalogs/kpi/all?user_id=$userId&token=$token");
      final urlFlota = Uri.parse("https://gctsatelital.com/apis/catalogs/trips_history?token=$token");

      final respuestas = await Future.wait([http.get(urlKpi), http.get(urlFlota)]);

      if (respuestas[0].statusCode == 200 && respuestas[1].statusCode == 200) {
        final kpiData = json.decode(respuestas[0].body)['data'] as List;
        final flotaData = json.decode(respuestas[1].body);

        setState(() {
          totalMes = (kpiData[1]['data'] as List).fold(0, (sum, item) => sum + (item as num).toInt());
          List<dynamic> excesosValores = kpiData[5]['data'];
          List<dynamic> excesosNombres = kpiData[5]['labels'];
          alertas = excesosValores.fold(0, (sum, item) => sum + (item as num).toInt());
          
          topConductoresExcesos = [];
          for (int i = 0; i < excesosValores.length && i < 5; i++) {
            topConductoresExcesos.add({'nombre': excesosNombres[i], 'cantidad': excesosValores[i]});
          }

          graficaDatos = (kpiData[0]['data'] as List).map<double>((e) => (e as num).toDouble()).toList();
          graficaLabels = (kpiData[0]['labels'] as List).map<String>((e) => e.toString()).toList();

          List<dynamic> trendValores = kpiData[2]['data'];
          trendLabels = (kpiData[2]['labels'] as List).map<String>((e) => _traducirMes(e.toString())).toList();
          trendSpots = [];
          for (int i = 0; i < trendValores.length; i++) {
            trendSpots.add(FlSpot(i.toDouble(), (trendValores[i] as num).toDouble()));
          }

          // --- MAESTRÍA DE EXTRACCIÓN DE RUTAS [3] ---
          rutasDatos = (kpiData[3]['data'] as List).map<double>((e) => (e as num).toDouble()).toList();
          rutasLabels = (kpiData[3]['labels'] as List).map<String>((e) => e.toString()).toList();

          flotaActiva = 0;
          if (flotaData['status'] == 'success') {
            final listaTrips = List<Map<String, dynamic>>.from(flotaData['trips']);
            flotaActiva = listaTrips.length; 
          }

          cargando = false;
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => cargando = false);
    }
  }

  Future<void> _cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');   
    await prefs.remove('user_id'); 
    
    if (!mounted) return;
    
    Navigator.pushAndRemoveUntil(
      context, 
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false
    );
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: AppTheme.grisFondo,
      appBar: AppBar(
        title: const Text("Control Gerencial", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.azulGCT,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                _cerrarSesion();
              }
            },
            offset: const Offset(0, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            icon: Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(6),
              child: const Icon(Icons.person, color: Colors.white, size: 22),
            ),
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'info',
                enabled: false,
                child: Row(
                  children: [
                    Icon(Icons.business, color: Colors.blueGrey, size: 18),
                    SizedBox(width: 10),
                    Text("Usuario Activo", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.redAccent, size: 18),
                    SizedBox(width: 10),
                    Text("Cerrar Sesión", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _obtenerDatosDeAPI,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderUsuario("COOPERATIVA DE TRANSPORTADORES DEL SUR COTRASUR"),
              const SizedBox(height: 20),
              _buildBuscador(),
              const SizedBox(height: 25),
              _buildResumenCards(),
              const SizedBox(height: 30),
              _sectionTitle("Tendencia de Viajes (Histórico)"),
              _buildGraficaTendencia(), 
              const SizedBox(height: 30),
              _sectionTitle("Viajes por Cliente (Mes Actual)"),
              _buildGraficaClientes(), 
              const SizedBox(height: 30),
              
              // --- INTEGRACIÓN DE LA NUEVA GRÁFICA DE RUTAS ABAJO DEL 
              _sectionTitle("Viajes por Ruta (Mes Actual)"),
              _buildGraficaRutas(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(padding: const EdgeInsets.only(bottom: 15), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)));
  Widget _buildHeaderUsuario(String nombreEmpresa) => Text(nombreEmpresa, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey));
  
  Widget _buildBuscador() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: TextField(
        textInputAction: TextInputAction.search,
        onSubmitted: (v) => _mostrarPanelVehiculo(v.toUpperCase()),
        decoration: const InputDecoration(hintText: "Buscar placa o conductor...", border: InputBorder.none, prefixIcon: Icon(Icons.search, color: Colors.blueGrey), contentPadding: EdgeInsets.symmetric(vertical: 15)),
      ),
    );
  }

  Widget _buildResumenCards() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _kpiCard("Total Mes", totalMes.toString(), Colors.blue, null),
        _kpiCard("Flota en Vivo", flotaActiva.toString(), Colors.green, _irAFlota),
        _kpiCard("Alertas", alertas.toString(), Colors.red, () => _mostrarDetalleAlertas()),
      ],
    );
  }

  void _irAFlota() => Navigator.push(context, MaterialPageRoute(builder: (context) => const FlotaScreen()));

  Widget _kpiCard(String titulo, String valor, Color color, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border(left: BorderSide(color: color, width: 4)), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3)]),
          child: Column(
            children: [
              Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
              if (onTap != null) const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.touch_app, size: 12, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGraficaTendencia() {
    return Container(
      height: 220,
      padding: const EdgeInsets.only(right: 20, top: 20, bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: LineChart(LineChartData(
        gridData: const FlGridData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: Colors.blueGrey.shade900, 
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) => LineTooltipItem(spot.y.toInt().toString(), const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))).toList(),
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, interval: 1, getTitlesWidget: (val, meta) {
            if (val.toInt() >= trendLabels.length || val.toInt() < 0) return const Text("");
            return SideTitleWidget(axisSide: meta.axisSide, child: Text(trendLabels[val.toInt()], style: const TextStyle(fontSize: 10)));
          })),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 35)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [LineChartBarData(spots: trendSpots, isCurved: true, color: AppTheme.azulGCT, barWidth: 4, isStrokeCapRound: true, dotData: const FlDotData(show: true), belowBarData: BarAreaData(show: true, gradient: LinearGradient(colors: [AppTheme.azulGCT.withOpacity(0.3), AppTheme.azulGCT.withOpacity(0.0)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))],
      )),
    );
  }

  Widget _buildGraficaClientes() {
    if (graficaDatos.isEmpty) return const SizedBox();

    // 1. BUSCAMOS EL VALOR MÁS ALTO DE LA API
    double valorMaximo = graficaDatos.reduce((a, b) => a > b ? a : b);
    
    // 2. TRUCO MATEMÁTICO TRUNCADO: Forzamos a que el techo sea el siguiente múltiplo de 50
    // Si la barra más alta es 217, (217 * 1.15) = ~249.5. Al dividir entre 50, da 4.99. 
    // .ceil() lo sube a 5, y 5 * 50 = 250 exactos. ¡Adiós números montados!
    double limiteSuperiorY = valorMaximo > 0 ? ((valorMaximo * 1.15) / 50).ceil() * 50.0 : 100;

    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: BarChart(BarChartData(
        maxY: limiteSuperiorY, 
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: Colors.blueGrey.shade900, 
            getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(rod.toY.toInt().toString(), const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true, 
              reservedSize: 40,
              interval: 50, // Escala limpia de 50 en 50
              getTitlesWidget: (value, meta) {
                // Evitamos pintar números flotantes intermedios fuera de la escala de 50
                if (value % 50 != 0) return const SizedBox();
                
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    value.toInt().toString(), 
                    style: const TextStyle(fontSize: 10, color: Colors.blueGrey, fontWeight: FontWeight.w500)
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, meta) {
            if (val.toInt() >= graficaLabels.length || val.toInt() < 0) return const Text("");
            String label = graficaLabels[val.toInt()];
            if (label.contains(' ')) label = label.split(' ')[0];
            return SideTitleWidget(axisSide: meta.axisSide, child: Text(label.length > 5 ? label.substring(0, 5) : label, style: const TextStyle(fontSize: 9)));
          })),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: graficaDatos.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: e.value, color: Colors.blue.shade800, width: 18, borderRadius: BorderRadius.circular(4))])).toList(),
      )),
    );
  }

  Widget _buildGraficaRutas() {
    if (rutasDatos.isEmpty) return const SizedBox();

    double maxValor = rutasDatos.reduce((a, b) => a > b ? a : b);
    if (maxValor == 0) maxValor = 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
      child: Column(
        children: List.generate(rutasDatos.length, (index) {
          String ruta = rutasLabels[index];
          double cantidad = rutasDatos[index];
          double porcentajeAncho = cantidad / maxValor;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 65,
                  child: Text(ruta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 18,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
                      ),
                      FractionallySizedBox(
                        widthFactor: porcentajeAncho,
                        child: Container(
                          height: 18,
                          decoration: BoxDecoration(color: Colors.blue.shade400, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                      Positioned.fill(
                        left: 8,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text("${cantidad.toInt()}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  void _mostrarDetalleAlertas() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Top Riesgo: Excesos de Velocidad", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
            const SizedBox(height: 15),
            ...topConductoresExcesos.map((c) => ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.red, child: Icon(Icons.speed, color: Colors.white, size: 18)),
              title: Text(c['nombre'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              trailing: Text("${c['cantidad']} alertas", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            )).toList(),
            const SizedBox(height: 10),
            const Center(child: Text("Información operativa del mes actual", style: TextStyle(fontSize: 11, color: Colors.grey))),
          ],
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _buscarViajesPorPlaca(String placaBuscada) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? 'Cns71cDRHuvzAFwWHAkvKSvtE';
      
      final url = Uri.parse("https://gctsatelital.com/apis/catalogs/trips_history?token=$token");
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
        final jsonResponse = json.decode(respuesta.body);
        if (jsonResponse['status'] == 'success') {
          final listaTrips = List<Map<String, dynamic>>.from(jsonResponse['trips']);
          return listaTrips.where((trip) {
            String plate = (trip['plate'] ?? "").toString().toUpperCase().trim();
            return plate == placaBuscada;
          }).toList();
        }
      }
      return [];
    } catch (e) {
      print("Error buscando placa: $e");
      return [];
    }
  }

  void _mostrarPanelVehiculo(String placa) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: 450,
          decoration: const BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25))
          ),
          padding: const EdgeInsets.only(top: 15, left: 20, right: 20, bottom: 20),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _buscarViajesPorPlaca(placa),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Column(
                  children: [
                    Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 50),
                    const Icon(Icons.directions_car_filled_outlined, size: 60, color: Colors.grey),
                    const SizedBox(height: 15),
                    Text("No se encontraron registros para la placa $placa", textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                );
              }

              final todosLosViajes = snapshot.data!;
              final estadosConMapa = [
                "PROGRAMADO", 
                "ENTURNE CARGA", 
                "ENTURNE DESCARGA", 
                "ON ROUTE", 
                "ZONA DE CARGA", 
                "ZONA DE DESCARGA"
              ];

              Map<String, dynamic>? viajeEnVivo;
              try {
                viajeEnVivo = todosLosViajes.firstWhere((t) {
                  String estadoTrip = t['current_state'].toString().toUpperCase().trim();
                  return estadosConMapa.contains(estadoTrip);
                });
              } catch (_) {
                viajeEnVivo = null;
              }

              final historialViajes = todosLosViajes.where((t) {
                String estadoTrip = t['current_state'].toString().toUpperCase().trim();
                return estadoTrip == "FINALIZADO" || estadoTrip == "CANCELADO";
              }).toList();

              Color colorFondoTarjeta = Colors.orange.shade50;
              Color colorBordeTarjeta = Colors.orange.shade300;
              Color colorTextoTarjeta = Colors.orange.shade900;
              IconData iconoEstado = Icons.pending_actions;

              if (viajeEnVivo != null) {
                String est = viajeEnVivo['current_state'].toString().toUpperCase().trim();
                if (est == "ON ROUTE") {
                  colorFondoTarjeta = Colors.green.shade50;
                  colorBordeTarjeta = Colors.green.shade300;
                  colorTextoTarjeta = Colors.green.shade900;
                  iconoEstado = Icons.location_on;
                } else if (est.contains("CARGA") || est.contains("DESCARGA") || est.contains("ENTURNE")) {
                  colorFondoTarjeta = Colors.blue.shade50;
                  colorBordeTarjeta = Colors.blue.shade300;
                  colorTextoTarjeta = Colors.blue.shade900;
                  iconoEstado = Icons.local_shipping;
                }
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                  const SizedBox(height: 15),
                  Text("Vehículo: $placa", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 15),

                  if (viajeEnVivo != null) ...[
                    InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        
                        // CORRECCIÓN PERFECTA: Llamamos exactamente a la misma variable limpia que usa flota_screen
                        String idViaje = viajeEnVivo!["id"].toString();
                        String urlFinalMapa = viajeEnVivo ["url_map_iframe"] ?? "https://gctsatelital.com/public/map_espejo/$idViaje";

                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (context) => MapaWebViewScreen(
                              placa: placa,
                              urlMapa: urlFinalMapa, 
                            )
                          )
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorFondoTarjeta,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: colorBordeTarjeta),
                        ),
                        child: Row(
                          children: [
                            Icon(iconoEstado, size: 32, color: colorTextoTarjeta),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "📌 ESTADO: ${viajeEnVivo['current_state'].toString().toUpperCase()}",
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colorTextoTarjeta),
                                      ),
                                      const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.black45),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text("Ruta: ${viajeEnVivo['route_name'] ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500)),
                                  Text("Cliente: ${viajeEnVivo['client_name'] ?? 'ECOPETROL'}", style: const TextStyle(fontSize: 11, color: Colors.black54)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  const Text("Historial de viajes recientes (7 días)", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  const SizedBox(height: 10),

                  Expanded(
                    child: historialViajes.isEmpty
                        ? const Center(child: Text("No registra viajes finalizados o cancelados recientemente.", style: TextStyle(color: Colors.grey, fontSize: 12)))
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: historialViajes.length,
                            itemBuilder: (context, index) {
                              final viaje = historialViajes[index];
                              String estado = (viaje["current_state"] ?? "").toString().toUpperCase();
                              String fechaCargue = viaje["loading_schedule"] ?? "N/A";
                              if (fechaCargue.length > 10) fechaCargue = fechaCargue.substring(0, 10);
                              String ruta = viaje["route_name"] ?? "Ruta N/A";

                              bool esCancelado = estado == "CANCELADO";

                              int idViaje = 0;
                              if (viaje["id"] is num) {
                                idViaje = (viaje["id"] as num).toInt();
                              } else if (viaje["id"] is String) {
                                idViaje = int.tryParse(viaje["id"]) ?? 0;
                              }

                              return Container(
                                width: 220,
                                margin: const EdgeInsets.only(right: 15, bottom: 5),
                                decoration: BoxDecoration(color: AppTheme.grisFondo, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text("Cargue: $fechaCargue", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87))),
                                          Icon(
                                            esCancelado ? Icons.cancel : Icons.check_circle, 
                                            color: esCancelado ? Colors.red : Colors.green, 
                                            size: 18
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.route, size: 14, color: Colors.blueGrey),
                                          const SizedBox(width: 6),
                                          Expanded(child: Text(ruta, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black87))),
                                        ],
                                      ),
                                      const Spacer(),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 36,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.azulGCT, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                          onPressed: () {
                                            Navigator.pop(context); 
                                            Navigator.push(context, MaterialPageRoute(builder: (context) => HistorialScreen(placa: placa, tripId: idViaje)));
                                          },
                                          child: Text(
                                            esCancelado ? "Ver Reporte" : "Ver Analítica RAG", 
                                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  )
                ],
              );
            },
          ),
        );
      }
    );
  }
}