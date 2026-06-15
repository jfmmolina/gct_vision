import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/app_theme.dart';

class MapaWebViewScreen extends StatefulWidget {
  final String placa;
  final String urlMapa;

  const MapaWebViewScreen({
    super.key,
    required this.placa,
    required this.urlMapa,
  });

  @override
  State<MapaWebViewScreen> createState() => _MapaWebViewScreenState();
}

class _MapaWebViewScreenState extends State<MapaWebViewScreen> {
  late final WebViewController _controller;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();

    // Configuramos el navegador interno
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // --- CANAL DE COMUNICACIÓN WEB -> FLUTTER ---
      ..addJavaScriptChannel(
        'GCTChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (message.message == 'comentar_tocado') {
            _mostrarMensajeEducativo();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            // --- ESPÍA INYECTADO EN LA PÁGINA WEB ---
            // Este código vigila los clics dentro del mapa web
            _controller.runJavaScript('''
              document.addEventListener('click', function(e) {
                var target = e.target;
                while (target != null) {
                  if (target.innerText && target.innerText.includes('Comentar')) {
                    e.preventDefault();
                    e.stopPropagation();
                    // Le avisa a Flutter que tocaron el botón
                    GCTChannel.postMessage('comentar_tocado');
                    return;
                  }
                  target = target.parentElement;
                }
              }, true);
            ''');

            if (mounted) {
              setState(() {
                _cargando = false;
              });
            }
          },
          // --- ESCUDO INTERCEPTOR DE WHATSAPP ---
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.startsWith('whatsapp://') || request.url.contains('whatsapp.com')) {
              _mostrarMensajeEducativo();
              return NavigationDecision.prevent; 
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.urlMapa));
  }

  // --- VENTANA EMERGENTE EDUCATIVA ---
  void _mostrarMensajeEducativo() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Row(
            children: [
              Icon(Icons.shield_outlined, color: AppTheme.azulGCT, size: 28),
              const SizedBox(width: 10),
              const Expanded(
                child: Text("Central de Monitoreo", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: const Text(
            "Esta función es para los operadores de la central.\n\n"
            "Les permite enviar un mensaje muy rápido y fácil al conductor, o registrar comentarios que quedan guardados en la bitácora del viaje.",
            style: TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(), // Cierra el mensaje
              child: Text("Entendido", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.azulGCT)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Ubicación: ${widget.placa}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.azulGCT,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_cargando)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}