import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tasbih_models.dart';

/// Zikirmatik sesli / titreşimli / sessiz geri bildirim soyutlaması (testte doğrulanabilir).
abstract interface class TasbihFeedbackService {
  Future<void> onStep(TasbihFeedbackMode mode);
  Future<void> onTargetCompleted(TasbihFeedbackMode mode);
}

/// Gerçek cihazda Flutter sistem sesi ve dokunsal titreşim motorunu kullanan servis.
class PlatformTasbihFeedbackService implements TasbihFeedbackService {
  const PlatformTasbihFeedbackService();

  @override
  Future<void> onStep(TasbihFeedbackMode mode) async {
    switch (mode) {
      case TasbihFeedbackMode.sound:
        await SystemSound.play(SystemSoundType.click);
      case TasbihFeedbackMode.haptic:
        await HapticFeedback.lightImpact();
      case TasbihFeedbackMode.silent:
        return;
    }
  }

  @override
  Future<void> onTargetCompleted(TasbihFeedbackMode mode) async {
    switch (mode) {
      case TasbihFeedbackMode.sound:
        await SystemSound.play(SystemSoundType.alert);
        await SystemSound.play(SystemSoundType.click);
      case TasbihFeedbackMode.haptic:
        await HapticFeedback.heavyImpact();
      case TasbihFeedbackMode.silent:
        return;
    }
  }
}

final tasbihFeedbackServiceProvider = Provider<TasbihFeedbackService>(
  (ref) => const PlatformTasbihFeedbackService(),
);
