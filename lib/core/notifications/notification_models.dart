import 'package:flutter/foundation.dart';

import '../../features/prayer_times/prayer_times_models.dart';

/// Ücretsiz Firebase Spark katmanı FCM konu abonelikleri.
/// Kişisel veri, reklam kimliği veya kullanıcı profili toplamaz; yalnızca anonim konu yayını kullanır.
enum SparkFcmTopic {
  dailyContent(
    topicKey: 'kissadan_gunluk_icerik',
    title: 'Günlük Ayet, Hadis ve Kıssa',
    subtitle: 'Her gün yeni manevi içerik yayınlandığında hatırlatma al.',
    defaultSubscribed: true,
  ),
  fridayMessages(
    topicKey: 'kissadan_cuma_mesajlari',
    title: 'Cuma Hatırlatmaları',
    subtitle: 'Cuma günleri yeni tebrik ve tefekkür mesajları.',
    defaultSubscribed: true,
  ),
  blessedNights(
    topicKey: 'kissadan_kandil_bayram',
    title: 'Kandil ve Bayram Günleri',
    subtitle: 'Mübarek geceler ve bayramlar için özel duyurular.',
    defaultSubscribed: true,
  ),
  newReleases(
    topicKey: 'yeni_icerikler',
    title: 'Yeni Video & Reels Bildirimleri',
    subtitle: 'YouTube ve Instagram kanalında yeni yayın paylaşıldığında haber al.',
    defaultSubscribed: true,
  ),
  appAnnouncements(
    topicKey: 'kissadan_duyurular',
    title: 'Uygulama Duyuruları',
    subtitle: 'Önemli çevrimdışı veri güncellemesi ve sürüm notları.',
    defaultSubscribed: false,
  );

  const SparkFcmTopic({
    required this.topicKey,
    required this.title,
    required this.subtitle,
    required this.defaultSubscribed,
  });

  final String topicKey;
  final String title;
  final String subtitle;
  final bool defaultSubscribed;

  static SparkFcmTopic? fromTopicKey(String raw) {
    for (final SparkFcmTopic topic in SparkFcmTopic.values) {
      if (topic.topicKey == raw.trim()) return topic;
    }
    return null;
  }

  static Set<SparkFcmTopic> get defaults => SparkFcmTopic.values
      .where((SparkFcmTopic t) => t.defaultSubscribed)
      .toSet();
}

/// Desteklenen namaz vakti ön hatırlatma dakikaları.
const List<int> kSupportedPrayerLeadMinutes = <int>[0, 10, 15, 30];

/// Varsayılan olarak bildirim gönderilen 5 farz namaz vakti.
const Set<PrayerName> kDefaultNotifiedPrayers = <PrayerName>{
  PrayerName.fajr,
  PrayerName.dhuhr,
  PrayerName.asr,
  PrayerName.maghrib,
  PrayerName.isha,
};

/// Çevrimdışı yerel namaz vakti bildirimleri ve ücretsiz Spark FCM konu tercihleri.
@immutable
class PrayerNotificationPreferences {
  const PrayerNotificationPreferences({
    this.masterEnabled = true,
    this.prayerAlertsEnabled = true,
    this.dailyContentAlertsEnabled = true,
    this.enabledPrayers = kDefaultNotifiedPrayers,
    this.leadMinutes = 0,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.subscribedTopics = const <SparkFcmTopic>{
      SparkFcmTopic.dailyContent,
      SparkFcmTopic.fridayMessages,
      SparkFcmTopic.blessedNights,
      SparkFcmTopic.newReleases,
    },
  });

  final bool masterEnabled;
  final bool prayerAlertsEnabled;
  final bool dailyContentAlertsEnabled;
  final Set<PrayerName> enabledPrayers;
  final int leadMinutes;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final Set<SparkFcmTopic> subscribedTopics;

  /// Yerel namaz vakti bildirimi gerçekten aktif mi?
  bool get shouldScheduleLocalPrayers =>
      masterEnabled && prayerAlertsEnabled && enabledPrayers.isNotEmpty;

  /// Etkin Spark FCM konuları (ana bildirim anahtarı kapalıysa boş döner).
  Set<SparkFcmTopic> get effectiveFcmTopics {
    if (!masterEnabled) return const <SparkFcmTopic>{};
    final Set<SparkFcmTopic> result = Set<SparkFcmTopic>.from(subscribedTopics);
    if (!dailyContentAlertsEnabled) {
      result.remove(SparkFcmTopic.dailyContent);
    }
    return result;
  }

  String get leadMinutesLabel =>
      leadMinutes <= 0 ? 'Vaktinde' : '$leadMinutes dk önce';

  PrayerNotificationPreferences copyWith({
    bool? masterEnabled,
    bool? prayerAlertsEnabled,
    bool? dailyContentAlertsEnabled,
    Set<PrayerName>? enabledPrayers,
    int? leadMinutes,
    bool? soundEnabled,
    bool? vibrationEnabled,
    Set<SparkFcmTopic>? subscribedTopics,
  }) {
    return PrayerNotificationPreferences(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      prayerAlertsEnabled: prayerAlertsEnabled ?? this.prayerAlertsEnabled,
      dailyContentAlertsEnabled:
          dailyContentAlertsEnabled ?? this.dailyContentAlertsEnabled,
      enabledPrayers: enabledPrayers ?? this.enabledPrayers,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      subscribedTopics: subscribedTopics ?? this.subscribedTopics,
    );
  }

  static String encodePrayerSet(Set<PrayerName> prayers) =>
      prayers.map((PrayerName p) => p.name).join(',');

  static Set<PrayerName> decodePrayerSet(String? raw) {
    if (raw == null) return kDefaultNotifiedPrayers;
    if (raw.trim().isEmpty) return const <PrayerName>{};
    final Set<PrayerName> parsed = <PrayerName>{};
    for (final String token in raw.split(',')) {
      final String clean = token.trim();
      for (final PrayerName value in PrayerName.values) {
        if (value.name == clean) {
          parsed.add(value);
          break;
        }
      }
    }
    return parsed;
  }

  static String encodeTopicSet(Set<SparkFcmTopic> topics) =>
      topics.map((SparkFcmTopic t) => t.topicKey).join(',');

  static Set<SparkFcmTopic> decodeTopicSet(String? raw) {
    if (raw == null) return SparkFcmTopic.defaults;
    if (raw.trim().isEmpty) return const <SparkFcmTopic>{};
    final Set<SparkFcmTopic> parsed = <SparkFcmTopic>{};
    for (final String token in raw.split(',')) {
      final SparkFcmTopic? topic = SparkFcmTopic.fromTopicKey(token);
      if (topic != null) parsed.add(topic);
    }
    return parsed;
  }
}

/// Planlanmış tek bir çevrimdışı yerel namaz vakti bildirimi.
@immutable
class ScheduledPrayerNotification {
  const ScheduledPrayerNotification({
    required this.id,
    required this.cityName,
    required this.dateKey,
    required this.prayer,
    required this.prayerTimeText,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.payload,
    required this.leadMinutes,
  });

  final int id;
  final String cityName;
  final String dateKey;
  final PrayerName prayer;
  final String prayerTimeText;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final String payload;
  final int leadMinutes;
}

/// Çevrimdışı namaz vakti bildirimleri için deterministik kimlik üreticisi.
/// Aralık: 10000 – 10999 (iOS 64 planlı bildirim sınırıyla uyumlu).
int computePrayerNotificationId({
  required int dayOffset,
  required PrayerName prayer,
}) {
  return 10000 + (dayOffset * 10) + prayer.index;
}
