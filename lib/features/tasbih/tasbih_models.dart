import 'package:flutter/foundation.dart';

/// Zikirmatik geri bildirim çalışma modları (Drift `tasbih_sessions.feedback_mode`).
enum TasbihFeedbackMode {
  sound('sound', 'Sesli'),
  haptic('haptic', 'Titreşimli'),
  silent('silent', 'Sessiz');

  const TasbihFeedbackMode(this.storageValue, this.turkishLabel);

  final String storageValue;
  final String turkishLabel;

  static TasbihFeedbackMode fromStorage(String? raw) {
    return switch (raw?.toLowerCase().trim()) {
      'sound' => TasbihFeedbackMode.sound,
      'silent' => TasbihFeedbackMode.silent,
      _ => TasbihFeedbackMode.haptic,
    };
  }
}

/// Varsayılan zikir şablonu.
@immutable
class TasbihPreset {
  const TasbihPreset({
    required this.title,
    required this.targetCount,
    this.subtitle,
  });

  final String title;
  final int targetCount;
  final String? subtitle;
}

/// İlk kurulumda `tasbih_sessions` tablosuna eklenen sahih zikir listesi.
const List<TasbihPreset> kDefaultTasbihPresets = <TasbihPreset>[
  TasbihPreset(
    title: 'Sübhanallah',
    targetCount: 33,
    subtitle: 'Allah tüm noksan sıfatlardan münezzehtir',
  ),
  TasbihPreset(
    title: 'Elhamdülillah',
    targetCount: 33,
    subtitle: 'Hamd yalnızca Allah’a mahsustur',
  ),
  TasbihPreset(
    title: 'Allahu Ekber',
    targetCount: 33,
    subtitle: 'Allah en büyüktür',
  ),
  TasbihPreset(
    title: 'Lâ ilâhe illallah',
    targetCount: 99,
    subtitle: 'Allah’tan başka ilah yoktur',
  ),
  TasbihPreset(
    title: 'Estağfirullah',
    targetCount: 99,
    subtitle: 'Allah’tan bağışlanma dilerim',
  ),
];

/// Hızlı hedef seçenekleri.
const List<int> kTasbihQuickTargets = <int>[33, 99, 100, 1000];
