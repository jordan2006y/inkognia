import 'package:flutter/material.dart';

class KidsGameScreen extends StatefulWidget {
  const KidsGameScreen({super.key});

  @override
  State<KidsGameScreen> createState() => _KidsGameScreenState();
}

class _KidsGameScreenState extends State<KidsGameScreen> {
  // 1. Variables del juego (Memoria de la pantalla)
  int nivelActual = 1;
  int preguntaA = 2;
  int preguntaB = 3;
  List<int> opciones = [4, 5, 6];

  // 2. Lógica: ¿Qué pasa cuando el niño toca un botón?
  void verificarRespuesta(int respuestaSeleccionada) {
    // ¡LA SOLUCIÓN! Limpiamos cualquier mensaje anterior de la pantalla de inmediato
    ScaffoldMessenger.of(context).clearSnackBars();

    if (respuestaSeleccionada == (preguntaA + preguntaB)) {
      // ¡Acertó! Mostramos el mensaje verde
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Correcto! 🎉', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), 
          backgroundColor: Colors.green,
          duration: Duration(seconds: 1),
        ),
      );

      // MAGIA DE FLUTTER: setState obliga a la pantalla a redibujarse con nuevos datos
      setState(() {
        nivelActual++; // Subimos de nivel
        preguntaA = preguntaA + 1; // Hacemos la suma un poco distinta
        preguntaB = preguntaB + 2; 
        
        // Calculamos la nueva respuesta correcta
        int respuestaCorrecta = preguntaA + preguntaB;
        
        // Creamos nuevas opciones y las mezclamos para que la correcta no esté en el mismo lugar
        opciones = [respuestaCorrecta - 2, respuestaCorrecta, respuestaCorrecta + 1];
        opciones.shuffle(); 
      });

    } else {
      // Se equivocó. Mostramos el mensaje naranja
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Intenta de nuevo 💡', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), 
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1B4B), // Noche andina oscura para que combinen las pantallas
      appBar: AppBar(
        title: Text('Nivel $nivelActual', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white70, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 1. Ilustración Interactiva de la Vicuñita en Machu Picchu
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                height: 250, // Altura adecuada para dar espacio a todo en móviles
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, offset: Offset(0, 10), blurRadius: 15),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    'assets/images/kids_game_illustration.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              
              const SizedBox(height: 20),

              // 2. Desafío Matemático (Estilo tablero de piedra del Imperio)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  '$preguntaA + $preguntaB = ?',
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.amberAccent),
                ),
              ),
              
              const SizedBox(height: 35),
              
              // 3. Botones de Respuesta (Naranja vibrante y grandes para niños)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: opciones.map((opcion) {
                  return ElevatedButton(
                    onPressed: () => verificarRespuesta(opcion),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                      backgroundColor: const Color(0xFFFF9800), // Botones llamativos
                      elevation: 8,
                    ),
                    child: Text(
                      opcion.toString(),
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}