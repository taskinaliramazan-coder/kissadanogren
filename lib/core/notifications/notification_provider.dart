import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import '../../features/prayer_times/prayer_times_provider.dart';
import '../constants/turkey_cities.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../location/location_provider.dart';
import '../security/secure_prefs.dart';
import '../services/content_repository.dart';
import '../time/clock_provider.dart';
import 'local_prayer_notification_service.dart';
import 'notification_deep_link.dart';
import 'notification_models.dart';
import 'spark_fcm_service.dart';

final localNotificationGatewayProvider = Provider<LocalNotificationGateway>(
  (ref) => FlutterLocalNotificationsGateway(
    onNotificationTap: (String payload) {
      if (!ref.mounted) return;
      ref.read(notificationDeepLinkProvider.notifier).dispatchPayload(payload);
    },
  ),
);

final prayerNotificationSchedulerProvider =
    Provider<PrayerNotificationScheduler>((ref) {
  return PrayerNotificationScheduler(
    gateway: ref.watch(localNotificationGatewayProvider),
    clock: ref.watch(clockProvider),
  );
});

final sparkFcmGatewayProvider = Provider<SparkFcmGateway>(
  (ref) => FirebaseSparkFcmGateway(
    onMessageOpened: (Map<String, dynamic> data) {
      if (!ref.mounted) return;
      ref.read(notificationDeepLinkProvider.notifier).dispatchFcmData(data);
    },
  ),
);

final sparkFcmTopicManagerProvider = Provider<SparkFcmTopicManager>((ref) {
  return SparkFcmTopicManager(
    gateway: ref.watch(sparkFcmGatewayProvider),
    localGateway: ref.watch(localNotificationGatewayProvider),
  );
});

/// Başlangıçta şifreli depodan yüklenen bildirim tercihleri (`main.dart` override eder).
final initialNotificationPreferencesProvider =
    Provider<PrayerNotificationPreferences>(
  (ref) => const PrayerNotificationPreferences(),
);

/// Bildirim merkezi ve ücretsiz Spark FCM durum modeli.
@immutable
class NotificationCenterState {
  const NotificationCenterState({
    required this.preferences,
    this.scheduledNotifications = const <ScheduledPrayerNotification>[],
    this.lastSyncedCityName,
    this.fcmStatus = SparkFcmStatus.disabled,
    this.subscribedFcmTopics = const <SparkFcmTopic>{},
    this.fcmStatusMessage,
    this.isSyncing = false,
    this.permissionGranted = true,
  });

  final PrayerNotificationPreferences preferences;
  final List<ScheduledPrayerNotification> scheduledNotifications;
  final String? lastSyncedCityName;
  final SparkFcmStatus fcmStatus;
  final Set<SparkFcmTopic> subscribedFcmTopics;
  final String? fcmStatusMessage;
  final bool isSyncing;
  final bool permissionGranted;

  int get scheduledCount => scheduledNotifications.length;

  ScheduledPrayerNotification? get nextScheduled =>
      scheduledNotifications.isEmpty ? null : scheduledNotifications.first;

  NotificationCenterState copyWith({
    PrayerNotificationPreferences? preferences,
    List<ScheduledPrayerNotification>? scheduledNotifications,
    String? lastSyncedCityName,
    SparkFcmStatus? fcmStatus,
    Set<SparkFcmTopic>? subscribedFcmTopics,
    String? fcmStatusMessage,
    bool? isSyncing,
    bool? permissionGranted,
  }) {
    return NotificationCenterState(
      preferences: preferences ?? this.preferences,
      scheduledNotifications:
          scheduledNotifications ?? this.scheduledNotifications,
      lastSyncedCityName: lastSyncedCityName ?? this.lastSyncedCityName,
      fcmStatus: fcmStatus ?? this.fcmStatus,
      subscribedFcmTopics: subscribedFcmTopics ?? this.subscribedFcmTopics,
      fcmStatusMessage: fcmStatusMessage ?? this.fcmStatusMessage,
      isSyncing: isSyncing ?? this.isSyncing,
      permissionGranted: permissionGranted ?? this.permissionGranted,
    );
  }
}

/// Çevrimdışı yerel namaz vakti bildirimleri ve ücretsiz Spark FCM konu aboneliklerini
/// yöneten Riverpod Notifier.
class NotificationCenterController extends Notifier<NotificationCenterState> {
  int _syncGeneration = 0;

  @override
  NotificationCenterState build() {
    final PrayerNotificationPreferences initial =
        ref.watch(initialNotificationPreferencesProvider);

    // Namaz vakitleri önbelleği güncellendiğinde yerel bildirimleri otomatik yeniden planla.
    ref.listen<PrayerTimesState>(
      prayerTimesControllerProvider,
      (PrayerTimesState? previous, PrayerTimesState next) {
        final PrayerTimesBundle? bundle = next.bundle;
        if (bundle == null) return;
        final String? prevCity = previous?.bundle?.today.cityName;
        final String? prevDate = previous?.bundle?.today.dateKey;
        final int prevCount = previous?.bundle?.upcomingDays.length ?? -1;
        if (prevCity == bundle.today.cityName &&
            prevDate == bundle.today.dateKey &&
            prevCount == bundle.upcomingDays.length) {
          return;
        }
        Future<void>.microtask(
          () => syncAll(cachedDaysOverride: bundle.upcomingDays),
        );
      },
    );

    Future<void>.microtask(_hydrateAndSync);
    return NotificationCenterState(preferences: initial);
  }

  Future<void> _hydrateAndSync() async {
    if (!ref.mounted) return;
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      final PrayerNotificationPreferences loaded =
          await prefs.getPrayerNotificationPreferences();
      if (!ref.mounted) return;
      state = state.copyWith(preferences: loaded);
    } catch (_) {
      // Şifreli depo okunamazsa mevcut varsayılanlarla devam edilir.
    }
    if (!ref.mounted) return;
    await syncAll();
  }

  Future<void> _persistPreferences(PrayerNotificationPreferences next) async {
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      await prefs.savePrayerNotificationPreferences(next);
    } catch (_) {
      // Kısıtlı test ortamında sessizce devam eder.
    }
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference(
        'notifications_enabled',
        next.masterEnabled.toString(),
      );
      await db.upsertPreference(
        'prayer_lead_minutes',
        next.leadMinutes.toString(),
      );
      await db.upsertPreference(
        'fcm_topics',
        PrayerNotificationPreferences.encodeTopicSet(next.subscribedTopics),
      );
      await db.upsertPreference(
        ContentRepository.prefNewReleasesNotif,
        (next.masterEnabled &&
                next.subscribedTopics.contains(SparkFcmTopic.newReleases))
            .toString(),
      );
    } catch (_) {
      // DB override edilmemiş izole testlerde sessizce geçer.
    }
  }

  Future<List<DailyPrayerTimes>> _resolveCachedDays(
    List<DailyPrayerTimes>? override,
  ) async {
    if (override != null && override.isNotEmpty) {
      return override;
    }
    try {
      final TurkeyCity city = ref.read(selectedCityProvider);
      final AppDatabase db = ref.read(appDatabaseProvider);
      final DateTime now = ref.read(clockProvider)();
      final List<PrayerTimeCacheEntry> entries =
          await db.getPrayerTimesForCityFromDate(
        city.name,
        formatDateKey(now),
        limit: 30,
      );
      return entries.map(DailyPrayerTimes.fromCacheEntry).toList();
    } catch (_) {
      return const <DailyPrayerTimes>[];
    }
  }

  /// Yerel namaz vakti bildirimlerini (çevrimdışı önbellekten) ve ücretsiz Spark FCM
  /// konu aboneliklerini birlikte eşitler.
  Future<void> syncAll({
    List<DailyPrayerTimes>? cachedDaysOverride,
    bool requestPermissionIfNeeded = false,
  }) async {
    if (!ref.mounted) return;
    final int gen = ++_syncGeneration;
    state = state.copyWith(isSyncing: true);

    final PrayerNotificationPreferences prefs = state.preferences;
    final PrayerNotificationScheduler scheduler =
        ref.read(prayerNotificationSchedulerProvider);
    final SparkFcmTopicManager fcmManager =
        ref.read(sparkFcmTopicManagerProvider);

    bool granted = state.permissionGranted;
    if (requestPermissionIfNeeded && prefs.masterEnabled) {
      granted = await scheduler.requestPermissions();
      if (!ref.mounted || gen != _syncGeneration) return;
    }

    final List<DailyPrayerTimes> cachedDays =
        await _resolveCachedDays(cachedDaysOverride);
    if (!ref.mounted || gen != _syncGeneration) return;

    final List<ScheduledPrayerNotification> scheduled =
        await scheduler.rescheduleFromCache(
      cachedDays: cachedDays,
      preferences: prefs,
    );
    if (!ref.mounted || gen != _syncGeneration) return;

    final SparkFcmSyncResult fcmResult = await fcmManager.syncTopics(prefs);
    if (!ref.mounted || gen != _syncGeneration) return;

    final String cityName = cachedDays.isNotEmpty
        ? cachedDays.first.cityName
        : ref.read(selectedCityProvider).name;

    state = state.copyWith(
      scheduledNotifications: scheduled,
      lastSyncedCityName: cityName,
      fcmStatus: fcmResult.status,
      subscribedFcmTopics: fcmResult.subscribedTopics,
      fcmStatusMessage: fcmResult.statusMessage,
      isSyncing: false,
      permissionGranted: granted,
    );
  }

  Future<void> _updateAndSync(
    PrayerNotificationPreferences next, {
    bool requestPermissionIfNeeded = false,
  }) async {
    state = state.copyWith(preferences: next);
    await _persistPreferences(next);
    await syncAll(requestPermissionIfNeeded: requestPermissionIfNeeded);
  }

  Future<void> setMasterEnabled(bool enabled) {
    final PrayerNotificationPreferences next = state.preferences.copyWith(
      masterEnabled: enabled,
    );
    return _updateAndSync(next, requestPermissionIfNeeded: enabled);
  }

  Future<void> setPrayerAlertsEnabled(bool enabled) {
    final PrayerNotificationPreferences next = state.preferences.copyWith(
      prayerAlertsEnabled: enabled,
      masterEnabled: enabled ? true : state.preferences.masterEnabled,
    );
    return _updateAndSync(next, requestPermissionIfNeeded: enabled);
  }

  Future<void> togglePrayer(PrayerName prayer) {
    final Set<PrayerName> updated =
        Set<PrayerName>.from(state.preferences.enabledPrayers);
    if (updated.contains(prayer)) {
      updated.remove(prayer);
    } else {
      updated.add(prayer);
    }
    return _updateAndSync(
      state.preferences.copyWith(enabledPrayers: updated),
    );
  }

  Future<void> setLeadMinutes(int minutes) {
    final int safe =
        kSupportedPrayerLeadMinutes.contains(minutes) ? minutes : 0;
    return _updateAndSync(state.preferences.copyWith(leadMinutes: safe));
  }

  Future<void> setSoundEnabled(bool enabled) {
    return _updateAndSync(state.preferences.copyWith(soundEnabled: enabled));
  }

  Future<void> setVibrationEnabled(bool enabled) {
    return _updateAndSync(
      state.preferences.copyWith(vibrationEnabled: enabled),
    );
  }

  Future<void> toggleFcmTopic(SparkFcmTopic topic) {
    final Set<SparkFcmTopic> updated =
        Set<SparkFcmTopic>.from(state.preferences.subscribedTopics);
    if (updated.contains(topic)) {
      updated.remove(topic);
    } else {
      updated.add(topic);
    }
    final bool dailyAlerts = updated.contains(SparkFcmTopic.dailyContent);
    return _updateAndSync(
      state.preferences.copyWith(
        subscribedTopics: updated,
        dailyContentAlertsEnabled: dailyAlerts,
        masterEnabled: updated.isNotEmpty
            ? true
            : state.preferences.masterEnabled,
      ),
      requestPermissionIfNeeded: updated.isNotEmpty,
    );
  }

  /// İlk açılış adım 3 tercihlerini bildirim merkezine aktarır ve hemen eşitler.
  Future<void> applyOnboardingPreferences({
    required bool masterEnabled,
    required bool prayerAlertsEnabled,
    required bool dailyContentAlertsEnabled,
  }) {
    final Set<SparkFcmTopic> topics = Set<SparkFcmTopic>.from(
      state.preferences.subscribedTopics,
    );
    if (dailyContentAlertsEnabled) {
      topics.add(SparkFcmTopic.dailyContent);
    } else {
      topics.remove(SparkFcmTopic.dailyContent);
    }
    return _updateAndSync(
      state.preferences.copyWith(
        masterEnabled: masterEnabled,
        prayerAlertsEnabled: prayerAlertsEnabled,
        dailyContentAlertsEnabled: dailyContentAlertsEnabled,
        subscribedTopics: topics,
      ),
      requestPermissionIfNeeded: masterEnabled,
    );
  }

  /// `İlim Kütüphanesi` ve `Ayarlar` anahtarlarını `yeni_icerikler` FCM konusu ile
  /// çift yönlü senkronize eder.
  Future<void> setNewReleasesEnabled(bool enabled) {
    final Set<SparkFcmTopic> updated =
        Set<SparkFcmTopic>.from(state.preferences.subscribedTopics);
    if (enabled) {
      updated.add(SparkFcmTopic.newReleases);
    } else {
      updated.remove(SparkFcmTopic.newReleases);
    }
    return _updateAndSync(
      state.preferences.copyWith(
        subscribedTopics: updated,
        masterEnabled: enabled ? true : state.preferences.masterEnabled,
      ),
      requestPermissionIfNeeded: enabled,
    );
  }

  /// Ayarlar ekranından anlık yerel test bildirimi tetikler.
  Future<void> sendTestNotification() async {
    final TurkeyCity city = ref.read(selectedCityProvider);
    final PrayerNotificationScheduler scheduler =
        ref.read(prayerNotificationSchedulerProvider);
    await scheduler.sendTestNotification(
      cityName: city.name,
      preferences: state.preferences,
    );
  }

  /// Yönetici & Denetim Paneli için tür bazlı yerel test bildirimi gönderir
  /// (Ezan / Cuma Mesajı / YouTube & Instagram Yeni İçerik).
  Future<void> sendTypedTestNotification(TestNotificationKind kind) async {
    final LocalNotificationGateway gateway =
        ref.read(localNotificationGatewayProvider);
    final TurkeyCity city = ref.read(selectedCityProvider);
    final PrayerNotificationPreferences prefs = state.preferences;

    switch (kind) {
      case TestNotificationKind.prayer:
        await gateway.showImmediateNotification(
          id: 29101,
          title: 'Vakit Hatırlatması (Test) · ${city.name}',
          body: 'Akşam vakti yaklaştı. Hayırlı ve huzurlu vakitler.',
          channelId: NotificationChannelIds.prayerTimes,
          channelName: NotificationChannelIds.prayerTimesName,
          payload: 'route:prayer_times',
          soundEnabled: prefs.soundEnabled,
          vibrationEnabled: prefs.vibrationEnabled,
        );
      case TestNotificationKind.friday:
        await gateway.showImmediateNotification(
          id: 29102,
          title: 'Hayırlı Cumalar (Test)',
          body: 'Gönlünüz huzurla, eviniz bereketle dolsun. Yeni kartlar hazır.',
          channelId: NotificationChannelIds.announcements,
          channelName: NotificationChannelIds.announcementsName,
          payload: 'route:friday_messages',
          soundEnabled: prefs.soundEnabled,
          vibrationEnabled: prefs.vibrationEnabled,
        );
      case TestNotificationKind.newRelease:
        const NotificationDeepLink link = NotificationDeepLink(
          kind: NotificationDeepLinkKind.libraryNewReleases,
          platform: 'youtube',
          title: 'Kıssadan Öğren · Yeni Video & Reels',
        );
        await gateway.showImmediateNotification(
          id: 29103,
          title: 'Yeni Video & Reels Yayında (Test)',
          body: 'Kıssadan Öğren kanalında yeni bir kıssa paylaşıldı. Açmak için dokunun.',
          channelId: NotificationChannelIds.newReleases,
          channelName: NotificationChannelIds.newReleasesName,
          payload: link.encodePayload(),
          soundEnabled: prefs.soundEnabled,
          vibrationEnabled: prefs.vibrationEnabled,
        );
    }
  }
}

final notificationCenterProvider =
    NotifierProvider<NotificationCenterController, NotificationCenterState>(
  NotificationCenterController.new,
);
