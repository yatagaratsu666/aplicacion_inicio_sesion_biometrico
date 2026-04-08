import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passController = TextEditingController();
  String baseUrl = "http://192.168.1.9:1882/api/auth";

  bool biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    checkBiometric();
  }

  Future<void> checkBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    });
  }

  Future<void> login() async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': emailController.text,
        'contrasena': passController.text,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);

      await obtenerUsuario();

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BiometricSetupScreen()),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text("Error"),
          content: Text("Credenciales incorrectas"),
        ),
      );
    }
  }

  Future<void> obtenerUsuario() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  final response = await http.get(
    Uri.parse('$baseUrl/me'),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);

    await prefs.setString('nombre_usuario', data['nombre_usuario']);
  } else {
    print("Error obteniendo usuario");
  }
}

  Future<void> loginBiometrico() async {
    final auth = LocalAuthentication();

bool authenticated = await auth.authenticate(
  localizedReason: 'Autentícate para iniciar sesión',
);

    if (authenticated) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token != null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BiometricSetupScreen()),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Inicia sesión",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Usuario"),
            ),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Clave"),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: login,
              child: const Text("Iniciar sesión"),
            ),

            const SizedBox(height: 20),

            if (biometricEnabled)
              ElevatedButton(
                onPressed: loginBiometrico,
                child: const Text("Iniciar con datos biométricos"),
              ),
          ],
        ),
      ),
    );
  }
}

class BiometricSetupScreen extends StatefulWidget {

  
  const BiometricSetupScreen({super.key});


  Future<void> cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('nombre_usuario');
    await prefs.remove('biometric_enabled');

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  State<BiometricSetupScreen> createState() => _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends State<BiometricSetupScreen> {

  String nombre = "";

  @override
  void initState() {
    super.initState();
    cargarNombre();
  }

  Future<void> cargarNombre() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      nombre = prefs.getString('nombre_usuario') ?? "Usuario";
    });
  }

  Future<void> enableBiometric(BuildContext context) async {
    final auth = LocalAuthentication();

    bool canCheck = await auth.canCheckBiometrics;
    if (!canCheck) return;

    bool authenticated = await auth.authenticate(
      localizedReason: 'Confirma para habilitar biometría',
    );

    if (authenticated) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_enabled', true);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

    Future<void> cerrarSesion(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();

  await prefs.remove('token');
  await prefs.remove('nombre_usuario');
  await prefs.remove('biometric_enabled');

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}

  @override
  Widget build(BuildContext context) {
        return Scaffold(
      appBar: AppBar(
        title: const Text("Inicio"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => cerrarSesion(context),
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Text(
              "Bienvenido $nombre, dale al botón para habilitar login con huella :3",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: () => enableBiometric(context),
              child: const Text("Habilitar"),
            ),
          ],
        ),
      ),
    );
  }
}
