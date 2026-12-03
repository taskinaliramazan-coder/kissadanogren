import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'content_models.dart';

/// Kaggle çok dilli anlamsal indeksindeki tek bir kavram kümesi.
@immutable
class SemanticConcept {
  const SemanticConcept({
    required this.id,
    required this.label,
    required this.featured,
    required this.aliases,
    required this.matches,
  });

  final String id;
  final String label;
  final bool featured;
  final List<String> aliases;

  /// `contentId -> cosine similarity (0..1)` haritası.
  final Map<String, double> matches;

  factory SemanticConcept.fromJson(Map<String, dynamic> json) {
    final Map<String, double> scoreMap = <String, double>{};
    final Object? rawMatches = json['matches'];
    if (rawMatches is List<dynamic>) {
      for (final Object? pair in rawMatches) {
        if (pair is List<dynamic> && pair.length >= 2) {
          final String cid = pair[0].toString().trim();
          final double? score = pair[1] is num
              ? (pair[1] as num).toDouble()
              : double.tryParse(pair[1].toString());
          if (cid.isNotEmpty && score != null) {
            scoreMap[cid] = score;
          }
        }
      }
    }

    final List<String> parsedAliases = <String>[];
    final Object? rawAliases = json['aliases'];
    if (rawAliases is List<dynamic>) {
      for (final Object? alias in rawAliases) {
        final String trimmed = alias.toString().trim();
        if (trimmed.isNotEmpty) {
          parsedAliases.add(trimmed);
        }
      }
    }

    return SemanticConcept(
      id: (json['id'] ?? '').toString().trim(),
      label: (json['label'] ?? '').toString().trim(),
      featured: json['featured'] == true,
      aliases: parsedAliases,
      matches: scoreMap,
    );
  }
}

/// Akıllı aramada dönen puanlı içerik sonucu.
@immutable
class SemanticSearchResult {
  const SemanticSearchResult({
    required this.item,
    required this.score,
    this.matchedConceptLabel,
  });

  final DailyContentItem item;
  final double score;
  final String? matchedConceptLabel;
}

/// Kaggle üzerinde çok dilli transformer modeliyle üretilmiş çevrimdışı anlamsal arama indeksi.
@immutable
class SemanticContentIndex {
  const SemanticContentIndex({
    required this.model,
    required this.concepts,
    required this.itemTags,
    required this.related,
  });

  static const String defaultAssetPath = 'assets/data/semantic_index.json';

  static const SemanticContentIndex empty = SemanticContentIndex(
    model: 'lexical-only',
    concepts: <SemanticConcept>[],
    itemTags: <String, List<String>>{},
    related: <String, List<String>>{},
  );

  final String model;
  final List<SemanticConcept> concepts;
  final Map<String, List<String>> itemTags;
  final Map<String, List<String>> related;

  bool get hasSemanticModel => concepts.isNotEmpty;

  /// Arama çubuğu altında gösterilecek öne çıkan kısa kavram çipleri.
  List<SemanticConcept> get featuredConcepts =>
      concepts.where((SemanticConcept c) => c.featured).toList();

  /// Tek bir içerik için Kaggle anlamsal etiketlerini döndürür (en fazla 2 etiket).
  List<String> tagsFor(String contentId) {
    final String baseId = _stripDateSuffix(contentId);
    return itemTags[contentId] ?? itemTags[baseId] ?? const <String>[];
  }

  /// Verilen içerikle anlamsal olarak en yakın diğer içerik kimliklerini döndürür.
  List<String> relatedIdsFor(String contentId) {
    final String baseId = _stripDateSuffix(contentId);
    return related[contentId] ?? related[baseId] ?? const <String>[];
  }

  /// Türkçe büyük/küçük (`İ/i`, `I/ı`) ve aksan farklarına dayanıklı normalizasyon.
  static String foldTurkish(String input) {
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
        case 'î':
        case 'Î':
          out.write('i');
        case 'Ç':
        case 'ç':
          out.write('c');
        case 'Ğ':
        case 'ğ':
          out.write('g');
        case 'Ö':
        case 'ö':
          out.write('o');
        case 'Ş':
        case 'ş':
          out.write('s');
        case 'Ü':
        case 'ü':
        case 'û':
        case 'Û':
          out.write('u');
        case 'Â':
        case 'â':
          out.write('a');
        default:
          out.write(ch.toLowerCase());
      }
    }
    return out.toString();
  }

  /// Tüm önbellekteki içerikler içinde çevrimdışı hibrit (anlamsal + Türkçe kelime) arama yapar.
  List<SemanticSearchResult> search({
    required String query,
    required Iterable<DailyContentItem> items,
    DailyContentType? typeFilter,
  }) {
    final String foldedQuery = foldTurkish(query.trim());
    if (foldedQuery.isEmpty) return const <SemanticSearchResult>[];

    final List<String> tokens = foldedQuery
        .split(RegExp(r'\s+'))
        .where((String t) => t.length >= 2)
        .toList();

    // 1) Kavram eşleşmelerini bul (ör. "daraldım" -> "Sabır ve Ferahlık")
    final Map<String, double> semanticScores = <String, double>{};
    final Map<String, String> semanticReasons = <String, String>{};

    for (final SemanticConcept concept in concepts) {
      final String labelFold = foldTurkish(concept.label);
      final List<String> aliasFolds =
          concept.aliases.map(foldTurkish).toList(growable: false);

      final bool conceptMatched = labelFold.contains(foldedQuery) ||
          aliasFolds.any(
            (String alias) =>
                alias == foldedQuery ||
                (foldedQuery.length >= 3 &&
                    (alias.contains(foldedQuery) ||
                        foldedQuery.contains(alias))),
          ) ||
          tokens.any(
            (String tok) =>
                labelFold.contains(tok) ||
                aliasFolds.any((String alias) => alias == tok),
          );

      if (!conceptMatched) continue;

      for (final MapEntry<String, double> entry in concept.matches.entries) {
        final double boosted = entry.value * 1.15;
        final double prev = semanticScores[entry.key] ?? 0.0;
        if (boosted > prev) {
          semanticScores[entry.key] = boosted;
          semanticReasons[entry.key] = concept.label;
        }
      }
    }

    // 2) Her içerik için anlamsal + Türkçe kelime skorunu birleştir
    final List<SemanticSearchResult> results = <SemanticSearchResult>[];
    final Set<String> seenIds = <String>{};

    for (final DailyContentItem item in items) {
      if (typeFilter != null && item.type != typeFilter) continue;
      final String baseId = _stripDateSuffix(item.contentId);
      if (!seenIds.add(baseId)) continue;

      double totalScore =
          semanticScores[item.contentId] ?? semanticScores[baseId] ?? 0.0;
      final String? conceptLabel =
          semanticReasons[item.contentId] ?? semanticReasons[baseId];

      final String titleFold = foldTurkish(item.title);
      final String bodyFold = foldTurkish(item.body);
      final String srcFold = foldTurkish(item.sourceRef);

      double lexical = 0.0;
      if (titleFold.contains(foldedQuery)) lexical += 1.0;
      if (bodyFold.contains(foldedQuery)) lexical += 0.65;
      if (srcFold.contains(foldedQuery)) lexical += 0.50;

      for (final String tok in tokens) {
        if (titleFold.contains(tok)) {
          lexical += 0.35;
        } else if (bodyFold.contains(tok)) {
          lexical += 0.15;
        } else if (srcFold.contains(tok)) {
          lexical += 0.12;
        }
      }

      totalScore += lexical;
      if (totalScore > 0.0) {
        results.add(
          SemanticSearchResult(
            item: item,
            score: totalScore,
            matchedConceptLabel: conceptLabel,
          ),
        );
      }
    }

    results.sort(
      (SemanticSearchResult a, SemanticSearchResult b) =>
          b.score.compareTo(a.score),
    );
    return results;
  }

  static String _stripDateSuffix(String id) {
    final int idx = id.indexOf('_20');
    if (idx > 0 && id.length - idx == 11) {
      return id.substring(0, idx);
    }
    return id;
  }

  factory SemanticContentIndex.parseJson(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      return SemanticContentIndex.empty;
    }

    final List<SemanticConcept> parsedConcepts = <SemanticConcept>[];
    final Object? rawConcepts = decoded['concepts'];
    if (rawConcepts is List<dynamic>) {
      for (final Object? entry in rawConcepts) {
        if (entry is Map<String, dynamic>) {
          parsedConcepts.add(SemanticConcept.fromJson(entry));
        }
      }
    }

    final Map<String, List<String>> parsedTags = <String, List<String>>{};
    final Object? rawTags = decoded['item_tags'];
    if (rawTags is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> e in rawTags.entries) {
        if (e.value is List<dynamic>) {
          parsedTags[e.key] = (e.value as List<dynamic>)
              .map((Object? x) => x.toString().trim())
              .where((String s) => s.isNotEmpty)
              .toList();
        }
      }
    }

    final Map<String, List<String>> parsedRelated = <String, List<String>>{};
    final Object? rawRelated = decoded['related'];
    if (rawRelated is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> e in rawRelated.entries) {
        if (e.value is List<dynamic>) {
          parsedRelated[e.key] = (e.value as List<dynamic>)
              .map((Object? x) => x.toString().trim())
              .where((String s) => s.isNotEmpty)
              .toList();
        }
      }
    }

    return SemanticContentIndex(
      model: (decoded['model'] ?? 'unknown').toString(),
      concepts: parsedConcepts,
      itemTags: parsedTags,
      related: parsedRelated,
    );
  }

  /// Asset paketinden güvenli biçimde yükler; test veya eksik dosya durumunda sessizce `empty` döner.
  static Future<SemanticContentIndex> loadFromAssetBundle(
    AssetBundle bundle, {
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final String raw = await bundle.loadString(assetPath);
      return SemanticContentIndex.parseJson(raw);
    } catch (_) {
      return SemanticContentIndex.empty;
    }
  }
}
