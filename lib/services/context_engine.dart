import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'edge_ai_service.dart';

class ContextState {
  final int difficultyLevel; // 0: Fácil, 1: Medio, 2: Difícil
  final String contextLabel;
  final bool showVisualHint;
  final double currentShake;
  final int inferenceMicros;

  ContextState({
    required this.difficultyLevel,
    required this.contextLabel,
    required this.showVisualHint,
    required this.currentShake,
    required this.inferenceMicros,
  });
}

class ContextEngine {
  final EdgeAIService aiService;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  double _peakShake = 0.0;

  ContextEngine(this.aiService);

  void startSensorPipeline() {
    _accelSub = accelerometerEventStream().listen((event) {
      final mag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      final netShake = (mag - 9.8).abs();
      if (netShake > _peakShake) _peakShake = netShake;
    });
  }

  ContextState evaluateContext({
    required int responseTimeMs,
    required int consecutiveErrors,
  }) {
    final timeNorm = (responseTimeMs / 10000.0).clamp(0.0, 1.0);
    final errorsNorm = (consecutiveErrors / 3.0).clamp(0.0, 1.0);
    final shakeNorm = (_peakShake / 12.0).clamp(0.0, 1.0);

    final level = aiService.predictDifficulty(timeNorm, errorsNorm, shakeNorm);
    final recordedShake = _peakShake;
    _peakShake = 0.0;

    String label = 'Equilibrado';
    if (level == 0) label = 'Apoyo Activo (Frustrado/Distraído)';
    if (level == 2) label = 'Reto Alto (Fluido)';

    return ContextState(
      difficultyLevel: level,
      contextLabel: label,
      showVisualHint: level == 0,
      currentShake: recordedShake,
      inferenceMicros: aiService.lastInferenceMicros,
    );
  }

  void dispose() => _accelSub?.cancel();
}