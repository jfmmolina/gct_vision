import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/app_theme.dart';
import '../dashboard/dashboard_screen.dart'; 

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _ocultarPassword = true;
  bool _cargando = false;
  bool _recordarUsuario = false; // Mapeado directamente con remember_me

  Future<void> _iniciarSesion() async {
    if (_usuarioController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Por favor, ingrese su usuario corporativo y contraseña", style: TextStyle(fontWeight: FontWeight.bold)), 
          backgroundColor: Colors.redAccent
        ),
      );
      return;
    }

    setState(() => _cargando = true);

    try {
      // -------------------------------------------------------------
      // PASO ÚNICO Y SEGURO: CONSUMIR LA NUEVA API DE AUTENTICACIÓN
      // -------------------------------------------------------------
      final url = Uri.parse("https://gctsatelital.com/apis/auth/login");
      
      final respuesta = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: json.encode({
          "username": _usuarioController.text.trim(),
          "password": _passwordController.text,
          "remember_me": _recordarUsuario
        }),
      );

      if (respuesta.statusCode == 200) {
        final jsonResponse = json.decode(respuesta.body);
        
        // Validamos si la autenticación fue exitosa según la estructura del Ing.
        if (jsonResponse['success'] == true && jsonResponse['authenticated'] == true) {
          
          // Extracción segura del mapa interno 'user'
          final userData = jsonResponse['user'];
          String userIdDB = userData['id'].toString();
          String tokenReal = userData['token'].toString();

          // Guardamos las credenciales localmente para los requests de los KPIs
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', tokenReal);
          await prefs.setString('user_id', userIdDB);

          if (!mounted) return;
          
          // Navegación limpia hacia el Dashboard verificado
          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(builder: (context) => const DashboardScreen())
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Usuario o contraseña incorrectos."), backgroundColor: Colors.redAccent)
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error de comunicación con el servidor de autenticación."), backgroundColor: Colors.redAccent)
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error de red o conexión: $e"), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.grisFondo,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppTheme.azulGCT.withAlpha(25), shape: BoxShape.circle),
                  child: const Icon(Icons.security, size: 80, color: AppTheme.azulGCT),
                ),
                const SizedBox(height: 20),
                Text("GCT Vision", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.azulGCT, letterSpacing: 1.2)),
                const SizedBox(height: 5),
                const Text("Executive Control Hub", style: TextStyle(fontSize: 14, color: Colors.blueGrey, letterSpacing: 2.0)),
                const SizedBox(height: 50),

                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, 5))]),
                  child: Column(
                    children: [
                      TextField(
                        controller: _usuarioController,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: "Usuario Corporativo", prefixIcon: const Icon(Icons.person_outline, color: Colors.blueGrey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.azulGCT, width: 2), borderRadius: BorderRadius.circular(10))),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _passwordController,
                        obscureText: _ocultarPassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _iniciarSesion(),
                        decoration: InputDecoration(
                          labelText: "Contraseña", 
                          prefixIcon: const Icon(Icons.lock_outline, color: Colors.blueGrey), 
                          suffixIcon: IconButton(icon: Icon(_ocultarPassword ? Icons.visibility_off : Icons.visibility, color: Colors.blueGrey), onPressed: () => setState(() => _ocultarPassword = !_ocultarPassword)), 
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), 
                          focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.azulGCT, width: 2), borderRadius: BorderRadius.circular(10))
                        ),
                      ),
                      
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: _recordarUsuario, 
                                activeColor: AppTheme.azulGCT, 
                                onChanged: (value) => setState(() => _recordarUsuario = value ?? false)
                              ),
                              const Text("Recordar usuario", style: TextStyle(color: Colors.blueGrey, fontSize: 13)),
                            ],
                          ),
                          TextButton(
                            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Contacte a soporte TI para restablecer credenciales."))),
                            child: const Text("¿Olvidó su clave?", style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),

                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.azulGCT, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 2),
                          onPressed: _cargando ? null : _iniciarSesion,
                          child: _cargando ? const SizedBox(height: 25, width: 25, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) : const Text("INICIAR SESIÓN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                const Icon(Icons.fingerprint, size: 40, color: Colors.blueGrey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}