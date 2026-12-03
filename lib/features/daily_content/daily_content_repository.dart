import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../core/database/app_database.dart';
import '../../core/security/secure_prefs.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;
import 'content_models.dart';

/// Statik JSON şeması, 14 günlük Drift (`daily_contents`) önbelleği ve
/// `assets/data/fallback_content.json` yedek paketiyle çalışan çevrimdışı öncelikli depo.
class DailyContentRepository {
  DailyContentRepository({
    required AppDatabase database,
    required this.httpClient,
    AssetBundle? assetBundle,
    Uri? remoteContentUri,
    bool enableRemoteFetch = true,
    DateTime Function()? clock,
  })  : _db = database,
        _assetBundle = assetBundle ?? rootBundle,
        remoteContentUri = enableRemoteFetch
            ? (remoteContentUri ?? defaultRemoteContentUri)
            : null,
        _clock = clock ?? DateTime.now;

  static const int cacheWindowDays = 14;
  static const Duration cacheMaxAge = Duration(days: 14);
  static const String fallbackAssetPath = 'assets/data/fallback_content.json';
  static const String _readyMessagesPrefKey = 'cached_ready_messages_v1';

  /// Ücretsiz statik JSON uç noktası (GitHub Pages HTTPS; erişilemezse yerel önbellek ve yedek JSON kullanılır).
  static final Uri defaultRemoteContentUri = Uri.https(
    'taskinaliramazan-coder.github.io',
    '/kissadanogren/content.json',
  );

  final AppDatabase _db;
  final SecureHttpClient httpClient;
  final AssetBundle _assetBundle;
  final Uri? remoteContentUri;
  final DateTime Function() _clock;

  /// `assets/data/fallback_content.json` yedek paketini yükler ve şema v1'e göre doğrular.
  Future<StaticContentPayload> loadBundledFallbackPayload() async {
    final String raw = await _assetBundle.loadString(fallbackAssetPath);
    return StaticContentPayload.parseJson(raw, fetchedAt: _clock());
  }

  /// Çevrimdışı öncelikli günlük içerikleri ve hazır mesajları getirir.
  ///
  /// 1) Drift `daily_contents` tablosunda bugünden itibaren taze (<= 14 gün) ve 4 türün
  ///    tamamını içeren 14 günlük önbellek varsa ve [forceRefresh] false ise ağ isteği yapmaz.
  /// 2) Aksi hâlde HTTPS statik JSON kaynağını dener, 14 günlük pencereyi Drift'e yazar.
  /// 3) İnternet yoksa önce yerel Drift önbelleğini, o da boşsa `assets/data/fallback_content.json`
  ///    yedek paketini 14 günlük pencereye projekte edip Drift'e kaydeder ve döner.
  Future<DailyContentBundle> loadContent({bool forceRefresh = false}) async {
    final DateTime now = _clock();
    final List<String> windowKeys = buildDateWindowKeys(now, cacheWindowDays);
    final String todayKey = windowKeys.first;
    final String endKey = windowKeys.last;

    List<DailyContentItem> cachedItems = const <DailyContentItem>[];
    List<ReadyMessageItem> cachedMessages = const <ReadyMessageItem>[];
    bool dbAvailable = true;

    try {
      final List<DailyContentEntry> rows =
          await _db.getDailyContentsInRange(todayKey, endKey);
      cachedItems = rows.map(DailyContentItem.fromCacheEntry).toList();
      cachedMessages = await _readCachedReadyMessages();
    } catch (_) {
      dbAvailable = false;
    }

    final Map<String, List<DailyContentItem>> cachedByDate =
        _groupAndSortByDate(cachedItems);
    final List<DailyContentItem> cachedToday =
        cachedByDate[todayKey] ?? const <DailyContentItem>[];
    final bool hasAll4Today = _hasAllFourTypes(cachedToday);
    final bool hasFull14DayWindow = cachedByDate.length >= cacheWindowDays;
    final bool isFresh = cachedToday.isNotEmpty &&
        now.difference(cachedToday.first.cachedAt).abs() < cacheMaxAge;

    if (!forceRefresh && hasAll4Today && hasFull14DayWindow && isFresh) {
      final List<ReadyMessageItem> messages = cachedMessages.isNotEmpty
          ? cachedMessages
          : (await loadBundledFallbackPayload()).readyMessages;
      return DailyContentBundle(
        todayDateKey: todayKey,
        cachedDateKeys: cachedByDate.keys.toList()..sort(),
        dailyItemsByDate: cachedByDate,
        readyMessages: messages,
        isFromCache: true,
        isOfflineFallback: false,
        isBundledFallback: false,
        statusMessage: '14 günlük çevrimdışı önbellekten yüklendi',
      );
    }

    // 2) Uzak HTTPS statik JSON kaynağını dene.
    if (remoteContentUri != null) {
      try {
        final http.Response response = await httpClient.get(remoteContentUri!);
        if (response.statusCode == 200) {
          final StaticContentPayload remotePayload =
              StaticContentPayload.parseJson(response.body, fetchedAt: now);
          final List<DailyContentItem> normalized14Days =
              _projectOnto14DayWindow(
            sourceItems: remotePayload.dailyContents,
            windowKeys: windowKeys,
            cachedAt: now,
          );

          if (dbAvailable) {
            await _persistWindowToDb(
              items: normalized14Days,
              messages: remotePayload.readyMessages,
              now: now,
            );
          }

          final Map<String, List<DailyContentItem>> grouped =
              _groupAndSortByDate(normalized14Days);
          return DailyContentBundle(
            todayDateKey: todayKey,
            cachedDateKeys: grouped.keys.toList()..sort(),
            dailyItemsByDate: grouped,
            readyMessages: remotePayload.readyMessages,
            isFromCache: false,
            isOfflineFallback: false,
            isBundledFallback: false,
            statusMessage:
                'Güncel statik arşiv senkronize edildi (${grouped.length} gün önbellekte)',
          );
        }
      } catch (_) {
        // Ağ hatası veya şema uyumsuzluğunda güvenli çevrimdışı yedeğe geçilir.
      }
    }

    // 3a) Yerel Drift önbelleğinde bugün için kayıt varsa çevrimdışı koruma olarak kullan.
    if (hasAll4Today) {
      final List<ReadyMessageItem> messages = cachedMessages.isNotEmpty
          ? cachedMessages
          : (await loadBundledFallbackPayload()).readyMessages;
      return DailyContentBundle(
        todayDateKey: todayKey,
        cachedDateKeys: cachedByDate.keys.toList()..sort(),
        dailyItemsByDate: cachedByDate,
        readyMessages: messages,
        isFromCache: true,
        isOfflineFallback: true,
        isBundledFallback: false,
        statusMessage:
            'Çevrimdışı mod — yerel 14 günlük önbellekten gösteriliyor',
      );
    }

    // 3b) İlk açılışta internet yoksa gömülü `assets/data/fallback_content.json` yedeğini yükle ve 14 gün önbelleğe yaz.
    final StaticContentPayload fallbackPayload =
        await loadBundledFallbackPayload();
    final List<DailyContentItem> fallback14Days = _projectOnto14DayWindow(
      sourceItems: fallbackPayload.dailyContents,
      windowKeys: windowKeys,
      cachedAt: now,
    );

    if (dbAvailable) {
      try {
        await _persistWindowToDb(
          items: fallback14Days,
          messages: fallbackPayload.readyMessages,
          now: now,
        );
      } catch (_) {
        // Test ortamında DB erişilemezse yine de yedek içerik sunulur.
      }
    }

    final Map<String, List<DailyContentItem>> groupedFallback =
        _groupAndSortByDate(fallback14Days);
    return DailyContentBundle(
      todayDateKey: todayKey,
      cachedDateKeys: groupedFallback.keys.toList()..sort(),
      dailyItemsByDate: groupedFallback,
      readyMessages: fallbackPayload.readyMessages,
      isFromCache: false,
      isOfflineFallback: true,
      isBundledFallback: true,
      statusMessage:
          'Çevrimdışı yedek paket yüklendi (${groupedFallback.length} gün önbelleğe alındı)',
    );
  }

  Future<void> _persistWindowToDb({
    required List<DailyContentItem> items,
    required List<ReadyMessageItem> messages,
    required DateTime now,
  }) async {
    await _db.upsertDailyContentsBatch(
      items.map((DailyContentItem i) => i.toCacheCompanion()).toList(),
    );
    final String pruneCutoff =
        formatDateKey(now.subtract(const Duration(days: cacheWindowDays)));
    await _db.deleteDailyContentsBefore(pruneCutoff);
    await _db.upsertPreference(
      _readyMessagesPrefKey,
      jsonEncode(messages.map((ReadyMessageItem m) => m.toJson()).toList()),
    );
  }

  Future<List<ReadyMessageItem>> _readCachedReadyMessages() async {
    final String? raw = await _db.getPreference(_readyMessagesPrefKey);
    if (raw == null || raw.trim().isEmpty) return const <ReadyMessageItem>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <ReadyMessageItem>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ReadyMessageItem.fromJson)
          .toList();
    } catch (_) {
      return const <ReadyMessageItem>[];
    }
  }

  /// Verilen içerik havuzunu bugünden itibaren 14 güne deterministik biçimde dağıtır.
  /// Her günde 4 kategori (`ayet`, `hadis`, `soz`, `kissa`) eksiksiz bulunur.
  static List<DailyContentItem> _projectOnto14DayWindow({
    required List<DailyContentItem> sourceItems,
    required List<String> windowKeys,
    required DateTime cachedAt,
  }) {
    final Map<String, Map<DailyContentType, DailyContentItem>> exactByDate =
        <String, Map<DailyContentType, DailyContentItem>>{};
    final Map<DailyContentType, List<DailyContentItem>> poolByType =
        <DailyContentType, List<DailyContentItem>>{
      for (final DailyContentType t in DailyContentType.values)
        t: <DailyContentItem>[],
    };

    for (final DailyContentItem item in sourceItems) {
      poolByType[item.type]!.add(item);
      exactByDate.putIfAbsent(
        item.contentDate,
        () => <DailyContentType, DailyContentItem>{},
      )[item.type] = item;
    }

    final List<DailyContentItem> result = <DailyContentItem>[];
    final Set<String> usedIds = <String>{};

    for (int dayIndex = 0; dayIndex < windowKeys.length; dayIndex++) {
      final String dateKey = windowKeys[dayIndex];
      final Map<DailyContentType, DailyContentItem>? exactForDay =
          exactByDate[dateKey];

      for (final DailyContentType type in DailyContentType.values) {
        final DailyContentItem? exact = exactForDay?[type];
        if (exact != null) {
          final String id = usedIds.contains(exact.contentId)
              ? '${exact.contentId}_$dateKey'
              : exact.contentId;
          usedIds.add(id);
          result.add(
            exact.copyWith(
              contentId: id,
              contentDate: dateKey,
              cachedAt: cachedAt,
            ),
          );
          continue;
        }

        final List<DailyContentItem> pool = poolByType[type]!;
        if (pool.isEmpty) continue;
        final DailyContentItem picked = pool[dayIndex % pool.length];
        final String id = usedIds.contains(picked.contentId)
            ? '${picked.contentId}_$dateKey'
            : picked.contentId;
        usedIds.add(id);
        result.add(
          picked.copyWith(
            contentId: id,
            contentDate: dateKey,
            cachedAt: cachedAt,
          ),
        );
      }
    }

    return result;
  }

  static bool _hasAllFourTypes(List<DailyContentItem> items) {
    final Set<DailyContentType> present =
        items.map((DailyContentItem e) => e.type).toSet();
    return present.length == DailyContentType.values.length;
  }

  static Map<String, List<DailyContentItem>> _groupAndSortByDate(
    List<DailyContentItem> items,
  ) {
    final Map<String, List<DailyContentItem>> grouped =
        <String, List<DailyContentItem>>{};
    for (final DailyContentItem item in items) {
      grouped.putIfAbsent(item.contentDate, () => <DailyContentItem>[]).add(item);
    }
    for (final List<DailyContentItem> dayList in grouped.values) {
      dayList.sort(
        (DailyContentItem a, DailyContentItem b) =>
            a.type.index.compareTo(b.type.index),
      );
    }
    return grouped;
  }
}
