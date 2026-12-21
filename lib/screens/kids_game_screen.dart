import 'dart:math';
import 'package:flutter/material.dart';
import '../services/edge_ai_service.dart';
import '../services/context_engine.dart';
import '../services/local_storage_service.dart';

class KidsGameScreen extends StatefulWidget {
  const KidsGameScreen({super.key});

  @override
  State<KidsGameScreen> createState() => _KidsGameScreenState();
}

class _KidsGameScreenState extends State<KidsGameScreen> {
  // Complejidad adaptativa interna (1: Básica, 2: Intermedia, 3: Avanzada, 4: Experta)
  int nivelActual = 1;
  int complejidadSuma = 1;
  int preguntaA = 2;
  int preguntaB = 3;
  List<int> opciones = [4, 5, 6];

  int erroresConsecutivos = 0;

  // Servicios Edge AI y Contexto (silenciosos para telemetría)
  final EdgeAIService _aiService = EdgeAIService();
  late final ContextEngine _contextEngine;
  final Stopwatch _questionTimer = Stopwatch();
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _contextEngine = ContextEngine(_aiService);
    _initEdgePipeline();
  }

  Future<void> _initEdgePipeline() async {
    await _aiService.init();
    _contextEngine.startSensorPipeline();
    _questionTimer.start();
  }

  @override
  void dispose() {
    _questionTimer.stop();
    _contextEngine.dispose();
    _aiService.dispose();
    super.dispose();
  }

  String _nombreComplejidad(int nivel) {
    switch (nivel) {
      case 1:
        return 'Básica';
      case 2:
        return 'Intermedia';
      case 3:
        return 'Avanzada';
      default:
        return 'Experta';
    }
  }

  int _calcularSiguienteComplejidad({
    required ContextState contextState,
    required int elapsedMs,
    required bool esCorrecta,
  }) {
    // Si falla o hay agitación/frustración, reduce la complejidad sin dar la respuesta
    if (!esCorrecta || contextState.difficultyLevel == 0) {
      if (erroresConsecutivos >= 2 || contextState.currentShake > 6.0) {
        return 1;
      }
      return max(1, complejidadSuma - 1);
    }

    // Si responde correcto y rápido (< 3.5s) o en estado Fluido, sube la complejidad
    if (contextState.difficultyLevel == 2 || elapsedMs < 3500) {
      return min(4, complejidadSuma + 1);
    }

    // Si acierta pero tarda mucho (> 7.5s), baja un nivel para mantener comodidad
    if (elapsedMs > 7500) {
      return max(1, complejidadSuma - 1);
    }

    return complejidadSuma;
  }

  void _generarNuevaSuma(int tierComplejidad) {
    if (tierComplejidad == 1) {
      // Básica: 1 dígito (1 a 5)
      preguntaA = 1 + _random.nextInt(5);
      preguntaB = 1 + _random.nextInt(4);
    } else if (tierComplejidad == 2) {
      // Intermedia: hasta ~20
      preguntaA = 5 + _random.nextInt(10);
      preguntaB = 2 + _random.nextInt(8);
    } else if (tierComplejidad == 3) {
      // Avanzada: 2 dígitos con llevada
      preguntaA = 14 + _random.nextInt(35);
      preguntaB = 15 + _random.nextInt(30);
    } else {
      // Experta: números grandes de 2 dígitos
      preguntaA = 35 + _random.nextInt(65);
      preguntaB = 25 + _random.nextInt(65);
    }

    final correcta = preguntaA + preguntaB;
    final setOpciones = <int>{correcta};
    final deltas = tierComplejidad >= 3 ? [-10, -2, -1, 1, 2, 10] : [-2, -1, 1, 2];

    while (setOpciones.length < 3) {
      final delta = deltas[_random.nextInt(deltas.length)];
      final candidata = correcta + delta;
      if (candidata > 0) setOpciones.add(candidata);
    }
    opciones = setOpciones.toList()..shuffle();
  }

  Future<void> verificarRespuesta(int respuestaSeleccionada) async {
    ScaffoldMessenger.of(context).clearSnackBars();
    final elapsedMs = _questionTimer.elapsedMilliseconds;
    final esCorrecta = respuestaSeleccionada == (preguntaA + preguntaB);

    if (esCorrecta) {
      erroresConsecutivos = 0;
    } else {
      erroresConsecutivos++;
    }

    // Inferencia local Edge AI + lectura de sensores en segundo plano
    final newContext = _contextEngine.evaluateContext(
      responseTimeMs: elapsedMs,
      consecutiveErrors: erroresConsecutivos,
    );

    final prevComplejidad = complejidadSuma;
    final nextComplejidad = _calcularSiguienteComplejidad(
      contextState: newContext,
      elapsedMs: elapsedMs,
      esCorrecta: esCorrecta,
    );

    // Registro silencioso para el Panel de Padres
    await LocalStorageService.logEvent(
      contextState: '${newContext.contextLabel} (${_nombreComplejidad(nextComplejidad)})',
      difficulty: nextComplejidad,
      inferenceUs: newContext.inferenceMicros,
      isCorrect: esCorrecta,
    );

    if (!mounted) return;

    if (esCorrecta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '¡Excelente! 🎉',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 1),
        ),
      );

      setState(() {
        complejidadSuma = nextComplejidad;
        nivelActual++;
        _generarNuevaSuma(nextComplejidad);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '¡Casi! Inténtalo de nuevo 💪',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );

      setState(() {
        complejidadSuma = nextComplejidad;
        if (nextComplejidad < prevComplejidad) {
          _generarNuevaSuma(nextComplejidad);
        }
      });
    }

    _questionTimer
      ..reset()
      ..start();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1B4B),
      appBar: AppBar(
        title: Text(
          'Nivel $nivelActual',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26),
        ),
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
              // 1. Ilustración Interactiva
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                height: 240,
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

              const SizedBox(height: 22),

              // 2. Desafío Matemático
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  '$preguntaA + $preguntaB = ?',
                  style: const TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    color: Colors.amberAccent,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // 3. Botones de Respuesta (todos iguales, sin pistas visuales de respuesta)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: opciones.map((opcion) {
                  return ElevatedButton(
                    onPressed: () => verificarRespuesta(opcion),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      backgroundColor: const Color(0xFFFF9800),
                      elevation: 8,
                    ),
                    child: Text(
                      opcion.toString(),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}