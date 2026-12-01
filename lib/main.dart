import 'package:flutter/material.dart';
import 'screens/kids_game_screen.dart';
import 'screens/parents_panel_screen.dart';

void main() {
  runApp(const InkogniaApp());
}

class InkogniaApp extends StatelessWidget {
  const InkogniaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inkognia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Nunito', 
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const MainMenuScreen(),
        '/game': (context) => const KidsGameScreen(),
        '/parents': (context) => const ParentsPanelScreen(),
      },
    );
  }
}

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Usamos Stack para apilar elementos uno sobre otro
      body: Stack(
        alignment: Alignment.center,
        children: [
          // CAPA 1: Fondo de Machu Picchu
          SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Image.asset(
              'assets/images/fondo_inkognia.jpg',
              fit: BoxFit.cover, // Hace que la imagen llene toda la pantalla
            ),
          ),
          
          // CAPA 2: Elementos de la interfaz
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 60), // Margen superior
                // Título principal
                const Text(
                  'Inkognia',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -1.0,
                  ),
                ),
                // Subtítulo
                const Text(
                  'tu compañero de aprendizaje',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                
                const Spacer(), // Empuja el botón hacia abajo
                
                // Botón circular inferior para "Jugar"
                Padding(
                  padding: const EdgeInsets.only(bottom: 60),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, '/game'),
                    style: ElevatedButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(20), // Tamaño del botón
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 10,
                      shadowColor: Colors.purpleAccent.withOpacity(0.5), // Brillo
                    ),
                    child: const Icon(Icons.arrow_forward_ios, size: 28, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
          
          // CAPA 3: Botón discreto para Padres en la esquina
          Positioned(
            top: 50,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.analytics, color: Colors.white54),
              onPressed: () => Navigator.pushNamed(context, '/parents'),
              tooltip: 'Zona para Padres',
            ),
          )
        ],
      ),
    );
  }
}