import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Soru tipi sınıflandırması (5 farklı soru formatı desteği).
enum QuizQuestionType {
  senaryo('senaryo', 'Günlük Hayat Senaryosu'),
  boslukDoldurma('bosluk_doldurma', 'Boşluk Doldurma'),
  dogruYanlis('dogru_yanlis', 'Doğru / Yanlış'),
  kimdirOlay('kimdir_olay', 'Kimdir / Hangi Olay?'),
  kavramKaynak('kavram_kaynak', 'Kavram & Kaynak');

  const QuizQuestionType(this.key, this.labelTr);
  final String key;
  final String labelTr;

  static QuizQuestionType fromRaw(String? raw) {
    final String low = (raw ?? '').trim().toLowerCase();
    for (final QuizQuestionType t in QuizQuestionType.values) {
      if (t.key == low) return t;
    }
    return QuizQuestionType.kavramKaynak;
  }
}

/// Şıkları dinamik olarak karıştırılmış ve `correctIndex`'i güncellenmiş tekil soru kaydı.
@immutable
class ShuffledQuizItem<T> {
  const ShuffledQuizItem({
    required this.original,
    required this.id,
    required this.options,
    required this.correctIndex,
    this.questionType = QuizQuestionType.kavramKaynak,
  });

  final T original;
  final String id;
  final List<String> options;
  final int correctIndex;
  final QuizQuestionType questionType;
}

/// Tüm oyunlar ve Akademi testleri için merkezi soru & şık karıştırma motoru.
/// - Her oturumda hem soru sırasını hem her sorunun şık sırasını karıştırır.
/// - Yeni `correctIndex` değerini otomatik ve hatasız günceller.
/// - Havuz bazlı `non-repeating deck` tutarak havuz bitmeden aynı soruyu tekrar etmez.
class QuizShuffleEngine {
  QuizShuffleEngine({math.Random? random}) : _random = random ?? math.Random();

  /// Uygulama genelinde paylaşılan oturum belleği (havuz bitene kadar tekrar önler).
  static final QuizShuffleEngine instance = QuizShuffleEngine();

  final math.Random _random;
  final Map<String, Set<String>> _seenByPool = <String, Set<String>>{};

  /// Tek bir sorunun şıklarını karıştırıp yeni `correctIndex` konumunu döndürür.
  ShuffledQuizItem<T> shuffleOptions<T>({
    required T item,
    required String id,
    required List<String> options,
    required int correctIndex,
    String? questionTypeRaw,
  }) {
    if (options.isEmpty) {
      return ShuffledQuizItem<T>(
        original: item,
        id: id,
        options: const <String>[],
        correctIndex: 0,
        questionType: QuizQuestionType.fromRaw(questionTypeRaw),
      );
    }
    final int safeCorrect = correctIndex.clamp(0, options.length - 1);
    final List<MapEntry<int, String>> indexed = <MapEntry<int, String>>[
      for (int i = 0; i < options.length; i++) MapEntry<int, String>(i, options[i]),
    ];
    indexed.shuffle(_random);

    final List<String> shuffledOptions = <String>[
      for (final MapEntry<int, String> e in indexed) e.value,
    ];
    final int newCorrectIndex = indexed.indexWhere(
      (MapEntry<int, String> e) => e.key == safeCorrect,
    );

    return ShuffledQuizItem<T>(
      original: item,
      id: id,
      options: shuffledOptions,
      correctIndex: newCorrectIndex < 0 ? 0 : newCorrectIndex,
      questionType: QuizQuestionType.fromRaw(questionTypeRaw),
    );
  }

  /// Havuzdaki soruları tekrarsız (`non-repeating deck`) olarak seçer,
  /// soru sırasını ve her sorunun şıklarını dinamik olarak karıştırır.
  List<ShuffledQuizItem<T>> prepareSession<T>({
    required String poolKey,
    required List<T> items,
    required String Function(T item) idOf,
    required List<String> Function(T item) optionsOf,
    required int Function(T item) correctIndexOf,
    String? Function(T item)? questionTypeOf,
    int? limit,
    bool recordAsSeen = true,
  }) {
    if (items.isEmpty) return const <Never>[];

    final Set<String> seen = _seenByPool.putIfAbsent(poolKey, () => <String>{});
    final List<T> unseen = items
        .where((T item) => !seen.contains(idOf(item)))
        .toList();

    final int targetCount = limit == null
        ? items.length
        : limit.clamp(1, items.length);

    final List<T> chosen = <T>[];
    if (unseen.length >= targetCount) {
      unseen.shuffle(_random);
      chosen.addAll(unseen.take(targetCount));
    } else {
      // Önce görülmemiş kalanları al, sonra havuzu sıfırlayıp kalan açığı kapat.
      unseen.shuffle(_random);
      chosen.addAll(unseen);
      final Set<String> pickedIds = chosen.map(idOf).toSet();
      seen.clear();
      final List<T> refill = items
          .where((T item) => !pickedIds.contains(idOf(item)))
          .toList()
        ..shuffle(_random);
      final int needed = targetCount - chosen.length;
      chosen.addAll(refill.take(needed));
    }

    if (recordAsSeen) {
      for (final T item in chosen) {
        seen.add(idOf(item));
      }
      if (seen.length >= items.length) {
        seen.clear();
      }
    }

    return chosen
        .map(
          (T item) => shuffleOptions<T>(
            item: item,
            id: idOf(item),
            options: optionsOf(item),
            correctIndex: correctIndexOf(item),
            questionTypeRaw: questionTypeOf?.call(item),
          ),
        )
        .toList();
  }

  /// Havuzdan tekil bir sonraki tekrarsız soruyu çeker (ör. Menzil & Hikmet durakları).
  ShuffledQuizItem<T> drawNext<T>({
    required String poolKey,
    required List<T> items,
    required String Function(T item) idOf,
    required List<String> Function(T item) optionsOf,
    required int Function(T item) correctIndexOf,
    String? Function(T item)? questionTypeOf,
  }) {
    return prepareSession<T>(
      poolKey: poolKey,
      items: items,
      idOf: idOf,
      optionsOf: optionsOf,
      correctIndexOf: correctIndexOf,
      questionTypeOf: questionTypeOf,
      limit: 1,
    ).first;
  }

  /// Belirli bir havuzun geçmişini temizler.
  void resetPool(String poolKey) {
    _seenByPool.remove(poolKey);
  }

  /// Tüm havuz geçmişini temizler.
  void resetAll() {
    _seenByPool.clear();
  }

  /// Test ve tanılama için havuzda görülmüş soru adedi.
  int seenCount(String poolKey) => _seenByPool[poolKey]?.length ?? 0;
}
