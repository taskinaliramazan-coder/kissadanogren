import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;

/// Statik JSON şeması ayrıştırma veya doğrulama hatası.
class StaticContentSchemaException implements Exception {
  const StaticContentSchemaException(this.message);

  final String message;

  @override
  String toString() => 'StaticContentSchemaException: $message';
}

/// Günlük içerik türleri (Drift `daily_contents.type` ile birebir uyumlu).
enum DailyContentType {
  ayet(
    storageKey: 'ayet',
    label: 'Günün Ayeti',
    shortLabel: 'Ayet',
    icon: Icons.auto_stories_rounded,
  ),
  hadis(
    storageKey: 'hadis',
    label: 'Günün Hadisi',
    shortLabel: 'Hadis',
    icon: Icons.menu_book_rounded,
  ),
  soz(
    storageKey: 'soz',
    label: 'İlham Verici Söz',
    shortLabel: 'Söz',
    icon: Icons.format_quote_rounded,
  ),
  kissa(
    storageKey: 'kissa',
    label: 'Kıssadan Öğren',
    shortLabel: 'Kıssa',
    icon: Icons.history_edu_rounded,
  );

  const DailyContentType({
    required this.storageKey,
    required this.label,
    required this.shortLabel,
    required this.icon,
  });

  final String storageKey;
  final String label;
  final String shortLabel;
  final IconData icon;

  static DailyContentType? tryParse(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'ayet' => DailyContentType.ayet,
      'hadis' => DailyContentType.hadis,
      'soz' => DailyContentType.soz,
      'kissa' => DailyContentType.kissa,
      _ => null,
    };
  }
}

/// Hazır mesaj kategorileri (Cuma, Kandil, Bayram, Ramazan).
enum ReadyMessageCategory {
  cuma(
    storageKey: 'cuma',
    label: 'Cuma',
    icon: Icons.mosque_outlined,
  ),
  kandil(
    storageKey: 'kandil',
    label: 'Kandil',
    icon: Icons.nights_stay_outlined,
  ),
  bayram(
    storageKey: 'bayram',
    label: 'Bayram',
    icon: Icons.celebration_outlined,
  ),
  ramazan(
    storageKey: 'ramazan',
    label: 'Ramazan',
    icon: Icons.bedtime_outlined,
  );

  const ReadyMessageCategory({
    required this.storageKey,
    required this.label,
    required this.icon,
  });

  final String storageKey;
  final String label;
  final IconData icon;

  static ReadyMessageCategory? tryParse(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'cuma' => ReadyMessageCategory.cuma,
      'kandil' => ReadyMessageCategory.kandil,
      'bayram' => ReadyMessageCategory.bayram,
      'ramazan' => ReadyMessageCategory.ramazan,
      _ => null,
    };
  }
}

/// Tek bir günlük içerik kaydı (Ayet, Hadis, Söz veya Kıssa).
@immutable
class DailyContentItem {
  const DailyContentItem({
    required this.contentId,
    required this.type,
    required this.title,
    required this.body,
    required this.sourceRef,
    required this.contentDate,
    required this.cachedAt,
    this.audioAsset,
    this.audioUrl,
  });

  final String contentId;
  final DailyContentType type;
  final String title;
  final String body;
  final String sourceRef;
  final String contentDate; // YYYY-MM-DD
  final DateTime cachedAt;
  final String? audioAsset;
  final String? audioUrl;

  /// Drift önbelleğinden gelen kıssalar için de gömülü stüdyo MP3 yolunu çözer.
  String? get effectiveAudioAsset {
    if (audioAsset != null && audioAsset!.trim().isNotEmpty) {
      return audioAsset!.trim();
    }
    if (type == DailyContentType.kissa) {
      final int idx = contentId.indexOf('_20');
      final String baseId =
          (idx > 0 && contentId.length - idx == 11)
              ? contentId.substring(0, idx)
              : contentId;
      return 'assets/audio/kissa/$baseId.mp3';
    }
    return null;
  }

  /// Sesli okuma (TTS) yedeği için temiz Türkçe anlatım metni.
  String get spokenNarrationText => '$title. $body';

  DailyContentItem copyWith({
    String? contentId,
    String? contentDate,
    DateTime? cachedAt,
    String? audioAsset,
    String? audioUrl,
  }) {
    return DailyContentItem(
      contentId: contentId ?? this.contentId,
      type: type,
      title: title,
      body: body,
      sourceRef: sourceRef,
      contentDate: contentDate ?? this.contentDate,
      cachedAt: cachedAt ?? this.cachedAt,
      audioAsset: audioAsset ?? this.audioAsset,
      audioUrl: audioUrl ?? this.audioUrl,
    );
  }

  /// Paylaşım ve kopyalama için düzgün biçimlendirilmiş Türkçe metin.
  String get formattedShareText =>
      '$title\n\n$body\n\nKaynak: $sourceRef\n— Kıssadan Öğren';

  factory DailyContentItem.fromJson(
    Map<String, dynamic> json, {
    required DateTime cachedAt,
  }) {
    final String id = (json['id'] ?? '').toString().trim();
    final DailyContentType? parsedType =
        DailyContentType.tryParse(json['type']?.toString());
    final String title = (json['title'] ?? '').toString().trim();
    final String body = (json['body'] ?? '').toString().trim();
    final String sourceRef = (json['source_ref'] ?? '').toString().trim();
    final String date = (json['date'] ?? '').toString().trim();
    final String? audioAssetRaw = json['audio_asset']?.toString().trim();
    final String? audioUrlRaw = json['audio_url']?.toString().trim();

    if (id.isEmpty ||
        parsedType == null ||
        title.isEmpty ||
        body.isEmpty ||
        sourceRef.isEmpty ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
      throw StaticContentSchemaException(
        'Geçersiz daily_contents kaydı: id="$id", type="${json['type']}", date="$date".',
      );
    }

    return DailyContentItem(
      contentId: id,
      type: parsedType,
      title: title,
      body: body,
      sourceRef: sourceRef,
      contentDate: date,
      cachedAt: cachedAt,
      audioAsset: (audioAssetRaw == null || audioAssetRaw.isEmpty)
          ? null
          : audioAssetRaw,
      audioUrl:
          (audioUrlRaw == null || audioUrlRaw.isEmpty) ? null : audioUrlRaw,
    );
  }

  factory DailyContentItem.fromCacheEntry(DailyContentEntry entry) {
    return DailyContentItem(
      contentId: entry.contentId,
      type: DailyContentType.tryParse(entry.type) ?? DailyContentType.soz,
      title: entry.title,
      body: entry.body,
      sourceRef: entry.sourceRef,
      contentDate: entry.contentDate,
      cachedAt: entry.cachedAt,
    );
  }

  DailyContentsCompanion toCacheCompanion() {
    return DailyContentsCompanion.insert(
      contentId: contentId,
      type: type.storageKey,
      title: title,
      body: body,
      sourceRef: sourceRef,
      contentDate: contentDate,
      cachedAt: Value(cachedAt),
    );
  }
}

/// Tek bir paylaşılabilir hazır mesaj (Cuma, Kandil, Bayram, Ramazan).
@immutable
class ReadyMessageItem {
  const ReadyMessageItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    this.sourceRef,
    this.imageAsset,
    this.imageUrl,
  });

  final String id;
  final ReadyMessageCategory category;
  final String title;
  final String body;
  final String? sourceRef;
  final String? imageAsset;
  final String? imageUrl;

  bool get hasVisualCard =>
      (imageAsset != null && imageAsset!.trim().isNotEmpty) ||
      (imageUrl != null && imageUrl!.trim().isNotEmpty);

  String get formattedShareText => body;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'category': category.storageKey,
      'title': title,
      'body': body,
      if (sourceRef != null) 'source_ref': sourceRef,
      if (imageAsset != null) 'image_asset': imageAsset,
      if (imageUrl != null) 'image_url': imageUrl,
    };
  }

  factory ReadyMessageItem.fromJson(Map<String, dynamic> json) {
    final String id = (json['id'] ?? '').toString().trim();
    final ReadyMessageCategory? category =
        ReadyMessageCategory.tryParse(json['category']?.toString());
    final String title = (json['title'] ?? '').toString().trim();
    final String body = (json['body'] ?? '').toString().trim();
    final String? sourceRefRaw = json['source_ref']?.toString().trim();
    final String? imageAssetRaw = json['image_asset']?.toString().trim();
    final String? imageUrlRaw = json['image_url']?.toString().trim();

    if (id.isEmpty || category == null || title.isEmpty || body.isEmpty) {
      throw StaticContentSchemaException(
        'Geçersiz ready_messages kaydı: id="$id", category="${json['category']}".',
      );
    }

    return ReadyMessageItem(
      id: id,
      category: category,
      title: title,
      body: body,
      sourceRef:
          (sourceRefRaw == null || sourceRefRaw.isEmpty) ? null : sourceRefRaw,
      imageAsset: (imageAssetRaw == null || imageAssetRaw.isEmpty)
          ? null
          : imageAssetRaw,
      imageUrl:
          (imageUrlRaw == null || imageUrlRaw.isEmpty) ? null : imageUrlRaw,
    );
  }
}

/// Statik JSON şeması v1 kök paketi (`daily_contents` + `ready_messages`).
@immutable
class StaticContentPayload {
  const StaticContentPayload({
    required this.schemaVersion,
    required this.updatedAt,
    required this.dailyContents,
    required this.readyMessages,
  });

  static const int supportedSchemaVersion = 1;

  final int schemaVersion;
  final String updatedAt;
  final List<DailyContentItem> dailyContents;
  final List<ReadyMessageItem> readyMessages;

  /// Statik JSON metnini şema v1 sözleşmesine göre doğrular ve ayrıştırır.
  factory StaticContentPayload.parseJson(
    String rawJson, {
    required DateTime fetchedAt,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw StaticContentSchemaException('JSON biçimi hatalı: ${e.message}');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const StaticContentSchemaException(
        'Kök JSON nesne (Map) biçiminde olmalıdır.',
      );
    }

    final Object? versionRaw = decoded['schema_version'];
    final int? schemaVersion =
        versionRaw is int ? versionRaw : int.tryParse('$versionRaw');
    if (schemaVersion != supportedSchemaVersion) {
      throw StaticContentSchemaException(
        'Desteklenmeyen schema_version: $versionRaw (beklenen: $supportedSchemaVersion).',
      );
    }

    final String updatedAt = (decoded['updated_at'] ?? '').toString().trim();
    final Object? rawDaily = decoded['daily_contents'];
    final Object? rawMessages = decoded['ready_messages'];
    if (rawDaily is! List<dynamic> || rawMessages is! List<dynamic>) {
      throw const StaticContentSchemaException(
        'daily_contents ve ready_messages dizileri zorunludur.',
      );
    }

    final List<DailyContentItem> dailyItems = <DailyContentItem>[];
    for (final Object? entry in rawDaily) {
      if (entry is! Map<String, dynamic>) {
        throw const StaticContentSchemaException(
          'daily_contents elemanı JSON nesnesi olmalıdır.',
        );
      }
      dailyItems.add(DailyContentItem.fromJson(entry, cachedAt: fetchedAt));
    }

    final List<ReadyMessageItem> messageItems = <ReadyMessageItem>[];
    for (final Object? entry in rawMessages) {
      if (entry is! Map<String, dynamic>) {
        throw const StaticContentSchemaException(
          'ready_messages elemanı JSON nesnesi olmalıdır.',
        );
      }
      messageItems.add(ReadyMessageItem.fromJson(entry));
    }

    if (dailyItems.isEmpty) {
      throw const StaticContentSchemaException(
        'daily_contents en az bir günlük içerik barındırmalıdır.',
      );
    }

    return StaticContentPayload(
      schemaVersion: schemaVersion!,
      updatedAt: updatedAt,
      dailyContents: dailyItems,
      readyMessages: messageItems,
    );
  }
}

/// Günlük içerikler ve hazır mesajların çalışma anındaki birleşik paketi.
@immutable
class DailyContentBundle {
  const DailyContentBundle({
    required this.todayDateKey,
    required this.cachedDateKeys,
    required this.dailyItemsByDate,
    required this.readyMessages,
    required this.isFromCache,
    required this.isOfflineFallback,
    required this.isBundledFallback,
    this.statusMessage,
  });

  final String todayDateKey;
  final List<String> cachedDateKeys;
  final Map<String, List<DailyContentItem>> dailyItemsByDate;
  final List<ReadyMessageItem> readyMessages;
  final bool isFromCache;
  final bool isOfflineFallback;
  final bool isBundledFallback;
  final String? statusMessage;

  List<DailyContentItem> itemsForDate(String dateKey) {
    return dailyItemsByDate[dateKey] ?? const <DailyContentItem>[];
  }

  List<DailyContentItem> get todayItems => itemsForDate(todayDateKey);
}

/// `YYYY-MM-DD` anahtarını Türkçe kısa okunabilir tarihe çevirir (ör. `3 Aralık 2026`).
String formatTurkishShortDate(String dateKey) {
  final List<String> parts = dateKey.split('-');
  if (parts.length != 3) return dateKey;
  final int? year = int.tryParse(parts[0]);
  final int? month = int.tryParse(parts[1]);
  final int? day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null || month < 1 || month > 12) {
    return dateKey;
  }
  const List<String> months = <String>[
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  return '$day ${months[month - 1]} $year';
}

/// Başlangıç tarihinden itibaren `count` günlük `YYYY-MM-DD` anahtar dizisi üretir.
List<String> buildDateWindowKeys(DateTime start, int count) {
  final DateTime base = DateTime(start.year, start.month, start.day);
  return List<String>.generate(
    count,
    (int i) => formatDateKey(base.add(Duration(days: i))),
  );
}
