import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Tek bir Kelâm & Kavram (eski Kıssa Tabu) kartı:
/// 1 Ana Kavram + 5 Yasaklı Kelime + doğrulanmış birincil kaynak (`source`).
@immutable
class TabooCard {
  const TabooCard({
    required this.id,
    required this.category,
    required this.word,
    required this.forbidden,
    this.source = '',
  });

  final String id;
  final String category;
  final String word;
  final List<String> forbidden;
  final String source;

  factory TabooCard.fromJson(Map<String, dynamic> json) {
    final List<String> rawForbidden =
        (json['forbidden'] as List<dynamic>? ?? const <dynamic>[])
            .map((Object? e) => e.toString().trim())
            .where((String s) => s.isNotEmpty)
            .toList();
    return TabooCard(
      id: (json['id'] ?? '').toString().trim(),
      category: (json['category'] ?? '').toString().trim(),
      word: (json['word'] ?? '').toString().trim(),
      forbidden: rawForbidden,
      source: (json['source'] ?? '').toString().trim(),
    );
  }
}

/// Çevrimdışı `assets/data/islamic_taboo_cards.json` ve `kelam_kavram_cards.json`
/// kart destesi yükleyici.
abstract final class TabooDeckLoader {
  static const String defaultAssetPath = 'assets/data/islamic_taboo_cards.json';
  static const String sourcedAssetPath =
      'assets/data/games/kelam_kavram_cards.json';

  static List<TabooCard> parseJson(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Geçersiz Tabu kart JSON kök nesnesi.');
    }
    final List<dynamic> list =
        decoded['cards'] as List<dynamic>? ?? const <dynamic>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map(TabooCard.fromJson)
        .where((TabooCard c) => c.word.isNotEmpty && c.forbidden.length == 5)
        .toList();
  }

  static Future<List<TabooCard>> loadFromAssetBundle(
    AssetBundle bundle,
  ) async {
    try {
      final String sourcedRaw = await bundle.loadString(sourcedAssetPath);
      final List<TabooCard> parsed = parseJson(sourcedRaw);
      if (parsed.isNotEmpty) return parsed;
    } catch (_) {
      // Testlerde veya yalnızca legacy asset bulunan ortamlarda varsayılan desteye düşer.
    }
    final String raw = await bundle.loadString(defaultAssetPath);
    return parseJson(raw);
  }
}
