import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Tek bir İslami Tabu kartı (1 Ana Kelime + 5 Yasaklı Kelime).
@immutable
class TabooCard {
  const TabooCard({
    required this.id,
    required this.category,
    required this.word,
    required this.forbidden,
  });

  final String id;
  final String category;
  final String word;
  final List<String> forbidden;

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
    );
  }
}

/// Çevrimdışı `assets/data/islamic_taboo_cards.json` kart destesi yükleyici.
abstract final class TabooDeckLoader {
  static const String defaultAssetPath = 'assets/data/islamic_taboo_cards.json';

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
    final String raw = await bundle.loadString(defaultAssetPath);
    return parseJson(raw);
  }
}
