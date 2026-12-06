import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Elif-Ba harf ve hece telaffuzu değerlendirme sonucu.
class PronunciationEvaluation {
  const PronunciationEvaluation({
    required this.letterId,
    required this.confidence,
    required this.isAccepted,
    required this.feedback,
    this.isLiveMicrophoneSupported = false,
  });

  final String letterId;
  final double confidence;
  final bool isAccepted;
  final String feedback;
  final bool isLiveMicrophoneSupported;
}

/// İleride cihaz içi mikrofonlu telaffuz tanıma modülüyle doğrudan değiştirilebilecek
/// soyut değerlendirici arayüzü (Şartname Bölüm 5.4 — Elif-Ba Modülü).
abstract interface class PronunciationEvaluator {
  bool get supportsLiveMicrophone;

  Future<PronunciationEvaluation> evaluateLetter({
    required String letterId,
    required String expectedPhonetic,
    String? spokenTranscript,
  });
}

/// Çevrimdışı varsayılan değerlendirici: harfi dinleyip kendi okumasını onaylayan
/// kullanıcıya mahreç rehberi ve pekiştirme geri bildirimi sunar.
class ManualCardPronunciationEvaluator implements PronunciationEvaluator {
  const ManualCardPronunciationEvaluator();

  @override
  bool get supportsLiveMicrophone => false;

  @override
  Future<PronunciationEvaluation> evaluateLetter({
    required String letterId,
    required String expectedPhonetic,
    String? spokenTranscript,
  }) async {
    final String cleaned = (spokenTranscript ?? '').trim().toLowerCase();
    final String target = expectedPhonetic.trim().toLowerCase();
    final bool matched = cleaned.isEmpty ||
        cleaned.contains(target) ||
        target.contains(cleaned);
    return PronunciationEvaluation(
      letterId: letterId,
      confidence: matched ? 1.0 : 0.65,
      isAccepted: matched,
      feedback: matched
          ? 'Güzel tekrar! "$expectedPhonetic" harfinin mahrecini dinleyerek pekiştirdin.'
          : 'Harfi bir kez daha dinleyip mahreç tarifine göre yavaşça tekrar edebilirsin.',
      isLiveMicrophoneSupported: false,
    );
  }
}

final pronunciationEvaluatorProvider = Provider<PronunciationEvaluator>(
  (ref) => const ManualCardPronunciationEvaluator(),
);
