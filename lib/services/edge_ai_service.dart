import 'package:tflite_flutter/tflite_flutter.dart';

class EdgeAIService {
  Interpreter? _interpreter;
  int lastInferenceMicros = 0;

  Future<void> init() async {
    _interpreter = await Interpreter.fromAsset('assets/models/adaptive_difficulty.tflite');
  }

  /// Entradas normalizadas [0.0 - 1.0]: tiempo, errores, agitacion
  /// Retorna: 0 = Fácil (Apoyo), 1 = Medio, 2 = Difícil
  int predictDifficulty(double timeNorm, double errorsNorm, double shakeNorm) {
    if (_interpreter == null) return 1;

    final input = [[
      timeNorm.clamp(0.0, 1.0),
      errorsNorm.clamp(0.0, 1.0),
      shakeNorm.clamp(0.0, 1.0),
    ]];
    final output = List.filled(1 * 3, 0.0).reshape([1, 3]);

    final sw = Stopwatch()..start();
    _interpreter!.run(input, output);
    sw.stop();
    lastInferenceMicros = sw.elapsedMicroseconds;

    final probs = List<double>.from(output[0]);
    int maxIdx = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[maxIdx]) maxIdx = i;
    }
    return maxIdx;
  }

  void dispose() => _interpreter?.close();
}