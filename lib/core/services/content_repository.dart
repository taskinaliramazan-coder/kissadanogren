import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../features/taboo/taboo_models.dart';
import '../config/remote_urls.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../notifications/notification_deep_link.dart';
import '../security/secure_prefs.dart';
import 'remote_sync_service.dart';

/// Faz 3 — Çevrimdışı-öncelikli, GitHub Pages canlı senkronlu modüler içerik anahtarları.
enum ContentModuleKey {
  librarySiyer(
    key: 'library_siyer',
    remoteUrl: RemoteUrls.librarySiyer,
    assetPath: 'assets/data/library/siyer.json',
    collectionField: 'items',
  ),
  libraryHadis40(
    key: 'library_hadis_40',
    remoteUrl: RemoteUrls.libraryHadis40,
    assetPath: 'assets/data/library/hadis_40.json',
    collectionField: 'items',
  ),
  librarySahabeAlimler(
    key: 'library_sahabe_alimler',
    remoteUrl: RemoteUrls.librarySahabeAlimler,
    assetPath: 'assets/data/library/sahabe_alimler.json',
    collectionField: 'items',
  ),
  libraryKavramlar(
    key: 'library_kavramlar',
    remoteUrl: RemoteUrls.libraryKavramlar,
    assetPath: 'assets/data/library/kavramlar.json',
    collectionField: 'items',
  ),
  libraryIlmihalFikih(
    key: 'library_ilmihal_fikih',
    remoteUrl: RemoteUrls.libraryIlmihalFikih,
    assetPath: 'assets/data/library/ilmihal.json',
    collectionField: 'items',
  ),
  libraryKlasikKitaplar(
    key: 'library_klasik_kitaplar',
    remoteUrl: RemoteUrls.libraryKlasikKitaplar,
    assetPath: 'assets/data/library/klasik_kitaplar.json',
    collectionField: 'books',
  ),
  libraryYerliRehber(
    key: 'library_yerli_rehber',
    remoteUrl: RemoteUrls.libraryYerliRehber,
    assetPath: 'assets/data/library/yerli_rehber.json',
    collectionField: 'items',
  ),
  gameKelamCards(
    key: 'game_kelam_kavram',
    remoteUrl: RemoteUrls.gameKelamKavram,
    assetPath: 'assets/data/games/kelam_kavram_cards.json',
    collectionField: 'cards',
  ),
  gameTarihAtlas(
    key: 'game_tarih_atlasi',
    remoteUrl: RemoteUrls.gameTarihAtlasi,
    assetPath: 'assets/data/games/tarih_atlasi_events.json',
    collectionField: 'events',
  ),
  gameIlimMeclisi(
    key: 'game_ilim_meclisi',
    remoteUrl: RemoteUrls.gameIlimMeclisi,
    assetPath: 'assets/data/games/ilim_meclisi_questions.json',
    collectionField: 'questions',
  ),
  gameMenzilHikmet(
    key: 'game_menzil_hikmet',
    remoteUrl: RemoteUrls.gameMenzilHikmet,
    assetPath: 'assets/data/games/menzil_hikmet_questions.json',
    collectionField: 'questions',
  );

  const ContentModuleKey({
    required this.key,
    required this.remoteUrl,
    required this.assetPath,
    required this.collectionField,
  });

  final String key;
  final String remoteUrl;
  final String assetPath;
  final String collectionField;

  String get cachePrefKey => 'content_repo_json_$key';
  String get versionPrefKey => 'content_repo_ver_$key';
}

/// Yerli & Milli Üretim Rehberi — yalnızca pozitif, doğrulanmış tanıtım kaydı.
@immutable
class YerliBrandItem {
  const YerliBrandItem({
    required this.id,
    required this.brandName,
    required this.category,
    required this.cityOrOrigin,
    required this.summary,
    required this.websiteOrSource,
    required this.badge,
  });

  final String id;
  final String brandName;
  final String category;
  final String cityOrOrigin;
  final String summary;
  final String websiteOrSource;
  final String badge;

  bool get hasValidSource => websiteOrSource.trim().isNotEmpty;

  factory YerliBrandItem.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    final String summaryText =
        RemoteSyncService.pickLocalized(json['summary'], langCode).trim();
    final String site = (json['websiteOrSource'] ?? json['source'] ?? '')
        .toString()
        .trim();
    return YerliBrandItem(
      id: (json['id'] ?? '').toString().trim(),
      brandName: (json['brandName'] ?? '').toString().trim(),
      category: (json['category'] ?? '').toString().trim(),
      cityOrOrigin: (json['cityOrOrigin'] ?? '').toString().trim(),
      summary: summaryText,
      websiteOrSource: site,
      badge: (json['badge'] ?? 'Yerli & Milli').toString().trim(),
    );
  }
}

/// İlim Kütüphanesi modül kaydı — %100 zorunlu `source` (birincil kaynak) alanlı.
@immutable
class LibraryArticle {
  const LibraryArticle({
    required this.id,
    required this.title,
    required this.body,
    required this.source,
    this.summary = '',
    this.arabic = '',
    this.commentary = '',
    this.era = '',
    this.year = '',
    this.category = '',
    this.number,
    this.rootMeaning = '',
    this.scriptureBasis = '',
    this.dailyExample = '',
    this.relatedIds = const <String>[],
  });

  final String id;
  final String title;
  final String body;
  final String source;
  final String summary;
  final String arabic;
  final String commentary;
  final String era;
  final String year;
  final String category;
  final int? number;
  final String rootMeaning;
  final String scriptureBasis;
  final String dailyExample;
  final List<String> relatedIds;

  bool get hasValidSource => source.trim().isNotEmpty;

  factory LibraryArticle.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    final List<String> relIds =
        (json['related_ids'] as List<dynamic>? ?? const <dynamic>[])
            .map((Object? e) => e.toString().trim())
            .where((String s) => s.isNotEmpty)
            .toList();
    return LibraryArticle(
      id: (json['id'] ?? '').toString().trim(),
      title: readStr('title'),
      summary: readStr('summary'),
      body: readStr('body'),
      arabic: (json['arabic'] ?? '').toString().trim(),
      commentary: readStr('commentary'),
      era: readStr('era'),
      year: (json['year'] ?? '').toString().trim(),
      category: readStr('category'),
      number: (json['number'] as num?)?.toInt(),
      source: readStr('source'),
      rootMeaning: readStr('root_meaning'),
      scriptureBasis: readStr('scripture_basis'),
      dailyExample: readStr('daily_example'),
      relatedIds: relIds,
    );
  }
}

/// Tarih-i İslâm Atlası doğrulanmış kronolojik olay kaydı.
@immutable
class AtlasHistoryEvent {
  const AtlasHistoryEvent({
    required this.id,
    required this.year,
    required this.yearLabel,
    required this.era,
    required this.title,
    required this.summary,
    required this.source,
  });

  final String id;
  final int year;
  final String yearLabel;
  final String era;
  final String title;
  final String summary;
  final String source;

  factory AtlasHistoryEvent.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    final int y = (json['year'] as num?)?.toInt() ?? 0;
    final String yLabel = (json['year_label'] ?? '').toString().trim();
    return AtlasHistoryEvent(
      id: (json['id'] ?? '').toString().trim(),
      year: y,
      yearLabel: yLabel.isEmpty ? '$y' : yLabel,
      era: readStr('era'),
      title: readStr('title'),
      summary: readStr('summary'),
      source: readStr('source'),
    );
  }
}

/// İlim Meclisi ve Menzil & Hikmet ortak kaynaklı soru modeli.
@immutable
class SourcedQuizQuestion {
  const SourcedQuizQuestion({
    required this.id,
    required this.category,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.source,
    this.questionType = 'kavram_kaynak',
  });

  final String id;
  final String category;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String source;
  final String questionType;

  factory SourcedQuizQuestion.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    final List<String> opts = (json['options'] as List<dynamic>? ??
            const <dynamic>[])
        .map(
          (Object? e) => RemoteSyncService.pickLocalized(e, langCode).trim(),
        )
        .where((String s) => s.isNotEmpty)
        .toList();
    final String expl = readStr('explanation').isNotEmpty
        ? readStr('explanation')
        : readStr('note');
    final String qType = (json['question_type'] ?? 'kavram_kaynak')
        .toString()
        .trim();
    return SourcedQuizQuestion(
      id: (json['id'] ?? '').toString().trim(),
      category: readStr('category'),
      question: readStr('question'),
      options: opts,
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      explanation: expl,
      source: readStr('source'),
      questionType: qType.isEmpty ? 'kavram_kaynak' : qType,
    );
  }
}

/// Tarih-i İslâm Atlası kademe bölümü.
@immutable
class AtlasChapterData {
  const AtlasChapterData({
    required this.id,
    required this.title,
    required this.period,
    required this.summary,
    required this.source,
    required this.questions,
  });

  final String id;
  final String title;
  final String period;
  final String summary;
  final String source;
  final List<SourcedQuizQuestion> questions;

  factory AtlasChapterData.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    final List<SourcedQuizQuestion> qs =
        (json['questions'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> q) =>
                  SourcedQuizQuestion.fromJson(q, langCode: langCode),
            )
            .where(
              (SourcedQuizQuestion q) =>
                  q.question.isNotEmpty &&
                  q.options.length >= 2 &&
                  q.source.isNotEmpty,
            )
            .toList();
    return AtlasChapterData(
      id: (json['id'] ?? '').toString().trim(),
      title: readStr('title'),
      period: readStr('period'),
      summary: readStr('summary'),
      source: readStr('source'),
      questions: qs,
    );
  }
}

/// Telifsiz İslâm Klasiği bölüm modeli.
@immutable
class ClassicalChapter {
  const ClassicalChapter({
    required this.id,
    required this.number,
    required this.title,
    required this.body,
    required this.source,
    this.arabic = '',
  });

  final String id;
  final int number;
  final String title;
  final String body;
  final String source;
  final String arabic;

  bool get hasValidSource => source.trim().isNotEmpty;

  factory ClassicalChapter.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    return ClassicalChapter(
      id: (json['id'] ?? '').toString().trim(),
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: readStr('title'),
      arabic: (json['arabic'] ?? '').toString().trim(),
      body: readStr('body'),
      source: readStr('source'),
    );
  }
}

/// Telifsiz İslâm Klasiği eser modeli (kamu malı klasik risale / seçki).
@immutable
class ClassicalBook {
  const ClassicalBook({
    required this.id,
    required this.title,
    required this.author,
    required this.era,
    required this.category,
    required this.summary,
    required this.source,
    required this.chapters,
  });

  final String id;
  final String title;
  final String author;
  final String era;
  final String category;
  final String summary;
  final String source;
  final List<ClassicalChapter> chapters;

  bool get hasValidSource => source.trim().isNotEmpty && chapters.isNotEmpty;

  factory ClassicalBook.fromJson(
    Map<String, dynamic> json, {
    String langCode = 'tr',
  }) {
    String readStr(String field) =>
        RemoteSyncService.pickLocalized(json[field], langCode).trim();
    final List<ClassicalChapter> chs =
        (json['chapters'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> c) =>
                  ClassicalChapter.fromJson(c, langCode: langCode),
            )
            .where(
              (ClassicalChapter c) => c.title.isNotEmpty && c.hasValidSource,
            )
            .toList()
          ..sort((ClassicalChapter a, ClassicalChapter b) =>
              a.number.compareTo(b.number));
    return ClassicalBook(
      id: (json['id'] ?? '').toString().trim(),
      title: readStr('title'),
      author: readStr('author'),
      era: readStr('era'),
      category: readStr('category'),
      summary: readStr('summary'),
      source: readStr('source'),
      chapters: chs,
    );
  }
}

/// Tarih-i İslâm Atlası kronoloji sıralama turu öğesi.
@immutable
class AtlasChronoItem {
  const AtlasChronoItem({
    required this.year,
    required this.label,
    required this.source,
  });

  final int year;
  final String label;
  final String source;

  factory AtlasChronoItem.fromJson(Map<String, dynamic> m) {
    return AtlasChronoItem(
      year: (m['year'] as num?)?.toInt() ?? 0,
      label: (m['label'] ?? '').toString().trim(),
      source: (m['source'] ?? '').toString().trim(),
    );
  }
}

/// Tarih-i İslâm Atlası kronoloji sıralama turu.
@immutable
class AtlasChronoRound {
  const AtlasChronoRound({
    required this.id,
    required this.title,
    required this.eraBadge,
    required this.items,
  });

  final String id;
  final String title;
  final String eraBadge;
  final List<AtlasChronoItem> items;

  factory AtlasChronoRound.fromJson(Map<String, dynamic> m) {
    final List<AtlasChronoItem> parsed =
        (m['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(AtlasChronoItem.fromJson)
            .where((AtlasChronoItem e) => e.label.isNotEmpty)
            .toList()
          ..sort((AtlasChronoItem a, AtlasChronoItem b) =>
              a.year.compareTo(b.year));
    final String span = (m['era_badge'] ?? '').toString().trim().isNotEmpty
        ? (m['era_badge'] ?? '').toString().trim()
        : (parsed.length >= 2
            ? '${parsed.first.year} – ${parsed.last.year}'
            : '');
    return AtlasChronoRound(
      id: (m['id'] ?? '').toString().trim(),
      title: (m['title'] ?? '').toString().trim(),
      eraBadge: span,
      items: parsed,
    );
  }
}

/// Tarih-i İslâm Atlası tam yükleme paketi.
@immutable
class AtlasBundle {
  const AtlasBundle({
    required this.events,
    required this.chapters,
    this.chronologyRounds = const <AtlasChronoRound>[],
  });

  final List<AtlasHistoryEvent> events;
  final List<AtlasChapterData> chapters;
  final List<AtlasChronoRound> chronologyRounds;
}

/// Çevrimdışı-öncelikli, Drift önbellekli ve GitHub Pages canlı senkronlu
/// merkezi İlim Kütüphanesi & İlim Oyunları içerik deposu.
///
/// **%100 Kaynak Kuralı:** `source` alanı boş olan hiçbir kayıt UI'a veya uzak
/// önbelleğe kabul edilmez.
class ContentRepository {
  ContentRepository({
    required AppDatabase database,
    required SecureHttpClient httpClient,
    AssetBundle? assetBundle,
  })  : _db = database,
        _http = httpClient,
        _bundle = assetBundle ?? rootBundle;

  static const String prefNewReleasesNotif = 'library_releases_notif_enabled';
  static const String prefLastSyncIso = 'content_repo_last_sync_iso';
  static const String prefSocialFeedJson = 'content_repo_social_feed_json';
  static const String socialFeedAssetPath = 'assets/data/social_feed.json';

  final AppDatabase _db;
  final SecureHttpClient _http;
  final AssetBundle _bundle;

  /// Belirli modülü önce güncel Drift önbelleğinden, yoksa gömülü `assets/data/`'dan okur.
  Future<Map<String, dynamic>> loadRawModule(ContentModuleKey module) async {
    try {
      final String? cached = await _db.getPreference(module.cachePrefKey);
      if (cached != null && cached.trim().isNotEmpty) {
        final String? cachedStamp =
            await _db.getPreference(module.versionPrefKey);
        final Map<String, dynamic> bundledFiles =
            await RemoteSyncService.loadBundledManifestFiles(_bundle);
        final Object? bundledMetaObj = bundledFiles[module.key];
        final Map<String, dynamic>? bundledMeta =
            bundledMetaObj is Map<String, dynamic> ? bundledMetaObj : null;
        final bool cacheIsFresh = cachedStamp == null ||
            cachedStamp.trim().isEmpty ||
            bundledMeta == null ||
            RemoteSyncService.isStampNewerThanBundled(cachedStamp, bundledMeta);
        if (cacheIsFresh) {
          final Object? decoded = jsonDecode(cached);
          if (decoded is Map<String, dynamic> &&
              hasStrictSourceIntegrity(decoded, module.collectionField)) {
            return decoded;
          }
        }
      }
    } catch (_) {
      // Bozuk yerel önbellekte gömülü asset yedeğine düşer.
    }

    try {
      final ByteData bytes = await _bundle.load(module.assetPath);
      final String raw = utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        allowMalformed: true,
      );
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Kısıtlı test asset bundle ortamında sessiz boş harita döner.
    }
    return const <String, dynamic>{};
  }

  /// Koleksiyondaki tüm kayıtların boş olmayan `source` alanı taşıdığını doğrular.
  static bool hasStrictSourceIntegrity(
    Map<String, dynamic> json,
    String collectionField,
  ) {
    final Object? listObj = json[collectionField];
    if (listObj is! List<dynamic> || listObj.isEmpty) return false;
    for (final Object? entry in listObj) {
      if (entry is! Map<String, dynamic>) return false;
      final String src = RemoteSyncService.pickLocalized(
        entry['source'] ?? entry['websiteOrSource'],
        'tr',
      ).trim();
      if (src.isEmpty) return false;
    }
    return true;
  }

  /// İlim Kütüphanesi makalelerini (yalnızca `source` alanı dolu olanları) yükler.
  Future<List<LibraryArticle>> loadLibraryArticles(
    ContentModuleKey module, {
    String langCode = 'tr',
  }) async {
    final Map<String, dynamic> raw = await loadRawModule(module);
    final List<dynamic> list =
        raw['items'] as List<dynamic>? ?? const <dynamic>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> m) =>
            LibraryArticle.fromJson(m, langCode: langCode))
        .where(
          (LibraryArticle a) => a.title.isNotEmpty && a.hasValidSource,
        )
        .toList();
  }

  /// Kelâm & Kavram (eski Kıssa Tabu) kaynaklı kart destesini yükler.
  Future<List<TabooCard>> loadKelamCards({AssetBundle? fallbackBundle}) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.gameKelamCards);
    final List<dynamic> list =
        raw['cards'] as List<dynamic>? ?? const <dynamic>[];
    final List<TabooCard> sourced = list
        .whereType<Map<String, dynamic>>()
        .map(TabooCard.fromJson)
        .where(
          (TabooCard c) =>
              c.word.isNotEmpty &&
              c.forbidden.length == 5 &&
              c.source.trim().isNotEmpty,
        )
        .toList();
    if (sourced.isNotEmpty) return sourced;
    return TabooDeckLoader.loadFromAssetBundle(fallbackBundle ?? _bundle);
  }

  /// Tarih-i İslâm Atlası olaylarını ve kademelerini yükler.
  Future<AtlasBundle> loadTarihAtlas({String langCode = 'tr'}) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.gameTarihAtlas);
    final List<AtlasHistoryEvent> events =
        (raw['events'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> m) =>
                  AtlasHistoryEvent.fromJson(m, langCode: langCode),
            )
            .where(
              (AtlasHistoryEvent e) =>
                  e.title.isNotEmpty && e.source.isNotEmpty,
            )
            .toList()
          ..sort((AtlasHistoryEvent a, AtlasHistoryEvent b) =>
              a.year.compareTo(b.year));
    final List<AtlasChapterData> chapters =
        (raw['chapters'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> m) =>
                  AtlasChapterData.fromJson(m, langCode: langCode),
            )
            .where(
              (AtlasChapterData c) => c.title.isNotEmpty && c.source.isNotEmpty,
            )
            .toList();
    final List<AtlasChronoRound> rounds =
        (raw['chronology_rounds'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(AtlasChronoRound.fromJson)
            .where((AtlasChronoRound r) => r.title.isNotEmpty && r.items.length >= 3)
            .toList();
    return AtlasBundle(
      events: events,
      chapters: chapters,
      chronologyRounds: rounds,
    );
  }

  /// İlim Meclisi 5 kategorili kaynaklı soru bankasını yükler.
  Future<List<SourcedQuizQuestion>> loadIlimMeclisiQuestions({
    String langCode = 'tr',
  }) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.gameIlimMeclisi);
    return (raw['questions'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> m) =>
              SourcedQuizQuestion.fromJson(m, langCode: langCode),
        )
        .where(
          (SourcedQuizQuestion q) =>
              q.question.isNotEmpty &&
              q.options.length >= 2 &&
              q.source.isNotEmpty,
        )
        .toList();
  }

  /// Menzil & Hikmet `İlim Kalkanı` sorularını yükler.
  Future<List<SourcedQuizQuestion>> loadMenzilQuestions({
    String langCode = 'tr',
  }) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.gameMenzilHikmet);
    return (raw['questions'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> m) =>
              SourcedQuizQuestion.fromJson(m, langCode: langCode),
        )
        .where(
          (SourcedQuizQuestion q) =>
              q.question.isNotEmpty &&
              q.options.length >= 2 &&
              q.source.isNotEmpty,
        )
        .toList();
  }

  /// İlim Kütüphanesi 7. modül: Telifsiz Klasik Kitaplar seçkisini yükler.
  Future<List<ClassicalBook>> loadClassicalBooks({
    String langCode = 'tr',
  }) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.libraryKlasikKitaplar);
    final List<dynamic> list =
        raw['books'] as List<dynamic>? ?? const <dynamic>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> m) =>
              ClassicalBook.fromJson(m, langCode: langCode),
        )
        .where(
          (ClassicalBook b) =>
              b.id.isNotEmpty && b.title.isNotEmpty && b.hasValidSource,
        )
        .toList();
  }

  /// Yerli & Milli Üretim Rehberi pozitif marka listesini yükler.
  Future<List<YerliBrandItem>> loadYerliRehber({String langCode = 'tr'}) async {
    final Map<String, dynamic> raw =
        await loadRawModule(ContentModuleKey.libraryYerliRehber);
    return (raw['items'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> m) =>
              YerliBrandItem.fromJson(m, langCode: langCode),
        )
        .where(
          (YerliBrandItem b) =>
              b.id.isNotEmpty &&
              b.brandName.isNotEmpty &&
              b.hasValidSource,
        )
        .toList();
  }

  /// GitHub Pages `manifest.json` sürüm damgalarını kontrol edip yalnızca değişen
  /// ve %100 `source` doğrulamasından geçen modülleri Drift önbelleğine yazar.
  Future<int> syncFromGitHubPages() async {
    try {
      final http.Response manifestRes =
          await _http.get(Uri.parse(RemoteUrls.manifest));
      if (manifestRes.statusCode != 200) return 0;

      final Object? decoded = jsonDecode(
        utf8.decode(manifestRes.bodyBytes, allowMalformed: true),
      );
      if (decoded is! Map<String, dynamic>) return 0;
      final Object? filesObj = decoded['files'];
      if (filesObj is! Map<String, dynamic>) return 0;

      final Map<String, dynamic> bundledFiles =
          await RemoteSyncService.loadBundledManifestFiles(_bundle);

      int updated = 0;
      for (final ContentModuleKey module in ContentModuleKey.values) {
        final Object? metaObj = filesObj[module.key];
        if (metaObj is! Map<String, dynamic>) continue;
        final String remoteStamp =
            '${metaObj['version'] ?? ''}|${metaObj['updated_at'] ?? ''}';
        if (remoteStamp == '|') continue;

        final Object? bundledMetaObj = bundledFiles[module.key];
        final Map<String, dynamic>? bundledMeta =
            bundledMetaObj is Map<String, dynamic> ? bundledMetaObj : null;
        if (!RemoteSyncService.isStampNewerThanBundled(
          remoteStamp,
          bundledMeta,
        )) {
          continue;
        }

        final String? localStamp =
            await _db.getPreference(module.versionPrefKey);
        if (localStamp == remoteStamp) continue;

        final http.Response res =
            await _http.get(Uri.parse(module.remoteUrl));
        if (res.statusCode != 200) continue;

        final String body = utf8.decode(res.bodyBytes, allowMalformed: true);
        final Object? parsed = jsonDecode(body);
        if (parsed is Map<String, dynamic> &&
            hasStrictSourceIntegrity(parsed, module.collectionField)) {
          await _db.upsertPreference(module.cachePrefKey, body);
          await _db.upsertPreference(module.versionPrefKey, remoteStamp);
          updated++;
        }
      }

      await _db.upsertPreference(
        prefLastSyncIso,
        DateTime.now().toUtc().toIso8601String(),
      );
      return updated;
    } catch (_) {
      return 0;
    }
  }

  /// `Yeni Yayınlar` bildirim çipi tercihi (varsayılan açık).
  Future<bool> getNewReleasesNotifEnabled() async {
    try {
      final String? raw = await _db.getPreference(prefNewReleasesNotif);
      if (raw == null) return true;
      return raw == 'true' || raw == '1';
    } catch (_) {
      return true;
    }
  }

  Future<void> setNewReleasesNotifEnabled(bool enabled) async {
    try {
      await _db.upsertPreference(prefNewReleasesNotif, enabled ? 'true' : 'false');
    } catch (_) {}
  }

  /// Son GitHub Pages senkronizasyon ISO zaman damgasını döndürür.
  Future<String?> getLastSyncIso() async {
    try {
      return await _db.getPreference(prefLastSyncIso);
    } catch (_) {
      return null;
    }
  }

  /// Tüm yerel sürüm damgalarını temizleyerek GitHub Pages modüllerini ve
  /// `social_feed.json` akışını zorla yeniden indirir.
  Future<int> forceRefreshAll() async {
    try {
      for (final ContentModuleKey module in ContentModuleKey.values) {
        await _db.upsertPreference(module.versionPrefKey, '');
      }
    } catch (_) {}
    final int mods = await syncFromGitHubPages();
    final bool socialOk = await syncSocialFeed();
    return mods + (socialOk ? 1 : 0);
  }

  /// `docs/data/social_feed.json` YouTube & Instagram yayın akışını uzak uçtan eşitler.
  Future<bool> syncSocialFeed() async {
    try {
      final http.Response res = await _http.get(Uri.parse(RemoteUrls.socialFeed));
      if (res.statusCode != 200) return false;
      final String body = utf8.decode(res.bodyBytes, allowMalformed: true);
      final Object? parsed = jsonDecode(body);
      if (parsed is Map<String, dynamic> &&
          parsed['items'] is List<dynamic>) {
        await _db.upsertPreference(prefSocialFeedJson, body);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// YouTube & Instagram yeni yayınlarını (Drift önbellek -> gömülü yedek) yükler.
  Future<List<SocialFeedItem>> loadSocialFeed() async {
    Map<String, dynamic>? raw;
    try {
      final String? cached = await _db.getPreference(prefSocialFeedJson);
      if (cached != null && cached.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(cached);
        if (decoded is Map<String, dynamic>) raw = decoded;
      }
    } catch (_) {}

    if (raw == null) {
      try {
        final ByteData bytes = await _bundle.load(socialFeedAssetPath);
        final String assetStr = utf8.decode(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          allowMalformed: true,
        );
        final Object? decoded = jsonDecode(assetStr);
        if (decoded is Map<String, dynamic>) raw = decoded;
      } catch (_) {}
    }

    final List<dynamic> list =
        raw?['items'] as List<dynamic>? ?? const <dynamic>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SocialFeedItem.fromJson)
        .where(
          (SocialFeedItem item) =>
              item.title.isNotEmpty &&
              item.source.isNotEmpty &&
              NotificationDeepLink.parseAllowedSocialUri(item.url) != null,
        )
        .toList();
  }
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return ContentRepository(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
  );
});
