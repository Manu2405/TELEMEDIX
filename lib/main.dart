import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // Initialize Firebase
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sensor App',
      home: const WelcomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF9FDCDE), // Fondo verde suave
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20.0,
          ), // Agregamos espaciado horizontal
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment
                    .start, // Cambiar a start para alineación al principio
            children: [
              const SizedBox(height: 40), // Espaciado adicional arriba
              Column(
                children: [
                  const SizedBox(height: 30), // Espacio antes del texto
                  const Text(
                    '¡Bienvenido a la App de Sensores!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat', // Fuente Montserrat
                      fontSize: 32, // Aumentar el tamaño del título
                      fontWeight: FontWeight.bold,
                      color:
                          Colors
                              .black, // Texto en color negro para mayor contraste
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ), // Aumento de espacio entre el título y la descripción
                  const Text(
                    'Controla y monitorea todos tus dispositivos conectados de forma fácil y eficiente.\n'
                    '¡Explora el mundo de los sensores ahora mismo!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat', // Fuente Montserrat
                      fontSize: 18, // Aumentar el tamaño del texto
                      fontWeight:
                          FontWeight
                              .w400, // Texto más liviano para la descripción
                      color:
                          Colors
                              .black54, // Texto gris oscuro para la descripción
                    ),
                  ),
                  const SizedBox(
                    height: 40,
                  ), // Más espacio debajo de la descripción
                  Center(
                    // Asegura que la imagen esté centrada
                    child: Image.asset(
                      'assets/images/cap.png', // Ruta correcta de la imagen
                      height: 150,
                      width:
                          MediaQuery.of(context).size.width *
                          0.5, // Ajusta el tamaño de la imagen según el ancho de la pantalla
                      fit:
                          BoxFit
                              .contain, // Ajusta la imagen para que se vea bien
                    ),
                  ),
                ],
              ),
              const Spacer(), // Este Spacer empuja el contenido del botón y texto hacia el fondo
              Column(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      // Navegar a la pantalla de Login
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6DA7CA),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 80,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'EMPECEMOS!',
                      style: TextStyle(
                        fontFamily: 'Montserrat', // Fuente Montserrat
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Aquí hemos cambiado el texto como lo pediste
                  Column(
                    children: [
                      const Text(
                        "Proyecto Biomédica",
                        style: TextStyle(
                          fontFamily: 'Montserrat', // Fuente Montserrat
                          fontSize: 14,
                          color: Color(0xFF007BFF), // Azul más fuerte
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        "Elaborado por Brayan Mejía!",
                        style: TextStyle(
                          fontFamily: 'Montserrat', // Fuente Montserrat
                          fontSize: 18, // Más grande
                          color: Colors.black, // Negro
                          fontWeight: FontWeight.bold, // Negrita
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
