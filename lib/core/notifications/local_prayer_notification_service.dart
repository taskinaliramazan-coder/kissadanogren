import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/prayer_times/prayer_times_models.dart';
import 'notification_models.dart';

/// Çevrimdışı yerel bildirim kanalı kimlikleri.
abstract final class NotificationChannelIds {
  static const String prayerTimes = 'kissadan_prayer_times_v1';
  static const String prayerTimesName = 'Namaz Vakti Hatırlatmaları';
  static const String prayerTimesDescription =
      'Seçili şehir için çevrimdışı yerel namaz vakti bildirimleri.';

  static const String announcements = 'kissadan_announcements_v1';
  static const String announcementsName = 'Günlük İçerik ve Duyurular';
  static const String announcementsDescription =
      'Ücretsiz Firebase Spark konu duyuruları ve günlük manevi içerikler.';

  static const String newReleases = 'kissadan_yeni_icerikler_v1';
  static const String newReleasesName = 'Yeni Video & Reels';
  static const String newReleasesDescription =
      'Kıssadan Öğren YouTube ve Instagram yeni yayın bildirimleri.';
}

/// Platform yerel bildirim motoru soyutlaması (gerçek cihaz + test ortamı).
abstract interface class LocalNotificationGateway {
  Future<void> initialize();

  Future<bool> requestPermissions();

  Future<void> schedulePrayerNotification(
    ScheduledPrayerNotification notification, {
    required bool soundEnabled,
    required bool vibrationEnabled,
  });

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    String? payload,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
  });

  Future<void> cancelNotification(int id);

  Future<void> cancelAllPrayerNotifications();

  Future<List<int>> listPendingNotificationIds();
}

/// `flutter_local_notifications` + `timezone` tabanlı 100% çevrimdışı yerel bildirim motoru.
class FlutterLocalNotificationsGateway implements LocalNotificationGateway {
  FlutterLocalNotificationsGateway({
    FlutterLocalNotificationsPlugin? plugin,
    this.defaultTimeZoneName = 'Europe/Istanbul',
    this.onNotificationTap,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final String defaultTimeZoneName;
  final void Function(String payload)? onNotificationTap;
  bool _initialized = false;
  bool _timeZonesReady = false;

  void _ensureTimeZonesInitialized() {
    if (_timeZonesReady) return;
    tz_data.initializeTimeZones();
    final String resolvedName = resolveLocalTimeZoneNameForOffset(
      DateTime.now().timeZoneOffset,
      preferredName: defaultTimeZoneName,
    );
    try {
      tz.setLocalLocation(tz.getLocation(resolvedName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _timeZonesReady = true;
  }

  /// Cihazın yerel saat dilimi sapmasına (UTC offset) uygun IANA saat dilimini çevrimdışı seçer.
  /// Türkiye (UTC+3) için öncelikle `Europe/Istanbul` döner; farklı bölgelerde eşleşen yerel dilimi kullanır.
  static String resolveLocalTimeZoneNameForOffset(
    Duration localOffset, {
    String preferredName = 'Europe/Istanbul',
  }) {
    if (tz.timeZoneDatabase.locations.isEmpty) {
      tz_data.initializeTimeZones();
    }
    final tz.Location? preferred = tz.timeZoneDatabase.locations[preferredName];
    if (preferred != null && preferred.currentTimeZone.offset == localOffset) {
      return preferredName;
    }
    for (final MapEntry<String, tz.Location> entry
        in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == localOffset) {
        return entry.key;
      }
    }
    return preferred != null ? preferredName : 'UTC';
  }

  bool get _isSupportedMobilePlatform {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _ensureTimeZonesInitialized();
    if (!_isSupportedMobilePlatform) {
      _initialized = true;
      return;
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings darwinSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final String? payload = response.payload;
          if (payload != null && payload.trim().isNotEmpty) {
            onNotificationTap?.call(payload);
          }
        },
      );
      final NotificationAppLaunchDetails? launchDetails =
          await _plugin.getNotificationAppLaunchDetails();
      final String? initialPayload =
          launchDetails?.notificationResponse?.payload;
      if ((launchDetails?.didNotificationLaunchApp ?? false) &&
          initialPayload != null &&
          initialPayload.trim().isNotEmpty) {
        onNotificationTap?.call(initialPayload);
      }
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          NotificationChannelIds.prayerTimes,
          NotificationChannelIds.prayerTimesName,
          description: NotificationChannelIds.prayerTimesDescription,
          importance: Importance.high,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          NotificationChannelIds.announcements,
          NotificationChannelIds.announcementsName,
          description: NotificationChannelIds.announcementsDescription,
          importance: Importance.defaultImportance,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          NotificationChannelIds.newReleases,
          NotificationChannelIds.newReleasesName,
          description: NotificationChannelIds.newReleasesDescription,
          importance: Importance.high,
        ),
      );
    } catch (_) {
      // Kısıtlı veya başsız ortamlarda uygulama akışını kesmez.
    }
    _initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    if (!_isSupportedMobilePlatform) return true;
    try {
      if (Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final bool? granted =
            await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (Platform.isIOS) {
        final IOSFlutterLocalNotificationsPlugin? iosPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        final bool? granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      if (Platform.isMacOS) {
        final MacOSFlutterLocalNotificationsPlugin? macPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>();
        final bool? granted = await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (_) {
      return false;
    }
    return true;
  }

  @override
  Future<void> schedulePrayerNotification(
    ScheduledPrayerNotification notification, {
    required bool soundEnabled,
    required bool vibrationEnabled,
  }) async {
    await initialize();
    if (!_isSupportedMobilePlatform) return;

    final tz.TZDateTime scheduledTz = tz.TZDateTime(
      tz.local,
      notification.scheduledAt.year,
      notification.scheduledAt.month,
      notification.scheduledAt.day,
      notification.scheduledAt.hour,
      notification.scheduledAt.minute,
      notification.scheduledAt.second,
    );

    final NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        NotificationChannelIds.prayerTimes,
        NotificationChannelIds.prayerTimesName,
        channelDescription: NotificationChannelIds.prayerTimesDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: soundEnabled,
        enableVibration: vibrationEnabled,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: soundEnabled,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id: notification.id,
        title: notification.title,
        body: notification.body,
        scheduledDate: scheduledTz,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: notification.payload,
      );
    } catch (_) {
      // Android 12+ exact alarm izni kapalıysa inexact moda güvenli düşüş yapar.
      try {
        await _plugin.zonedSchedule(
          id: notification.id,
          title: notification.title,
          body: notification.body,
          scheduledDate: scheduledTz,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: notification.payload,
        );
      } catch (_) {
        // Test/başsız ortamda sessizce geçer.
      }
    }
  }

  @override
  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    String? payload,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
  }) async {
    await initialize();
    if (!_isSupportedMobilePlatform) return;

    final NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        playSound: soundEnabled,
        enableVibration: vibrationEnabled,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: soundEnabled,
      ),
    );

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {
      // Kısıtlı platformlarda sessizce devam eder.
    }
  }

  @override
  Future<void> cancelNotification(int id) async {
    await initialize();
    if (!_isSupportedMobilePlatform) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Sessizce geçer.
    }
  }

  @override
  Future<void> cancelAllPrayerNotifications() async {
    await initialize();
    if (!_isSupportedMobilePlatform) return;
    try {
      final List<PendingNotificationRequest> pending =
          await _plugin.pendingNotificationRequests();
      for (final PendingNotificationRequest req in pending) {
        if (req.id >= 10000 && req.id < 11000) {
          await _plugin.cancel(id: req.id);
        }
      }
    } catch (_) {
      // Sessizce geçer.
    }
  }

  @override
  Future<List<int>> listPendingNotificationIds() async {
    await initialize();
    if (!_isSupportedMobilePlatform) return const <int>[];
    try {
      final List<PendingNotificationRequest> pending =
          await _plugin.pendingNotificationRequests();
      return pending.map((PendingNotificationRequest r) => r.id).toList();
    } catch (_) {
      return const <int>[];
    }
  }
}

/// Çevrimdışı Drift namaz vakti önbelleğinden deterministik yerel bildirim planlayan servis.
/// İnternet bağlantısı olmadan çalışır ve iOS 64 planlı bildirim sınırını aşmaz.
class PrayerNotificationScheduler {
  PrayerNotificationScheduler({
    required this.gateway,
    DateTime Function()? clock,
    this.maxScheduledNotifications = 60,
  }) : _clock = clock ?? DateTime.now;

  final LocalNotificationGateway gateway;
  final DateTime Function() _clock;
  final int maxScheduledNotifications;

  static const int testNotificationId = 19999;

  /// Verilen önbellekteki günler ve kullanıcı tercihlerine göre yalnızca gelecekteki
  /// yerel bildirim kayıtlarını saf (yan etkisiz) olarak hesaplar.
  List<ScheduledPrayerNotification> buildOfflineSchedule({
    required List<DailyPrayerTimes> cachedDays,
    required PrayerNotificationPreferences preferences,
    DateTime? referenceNow,
  }) {
    if (!preferences.shouldScheduleLocalPrayers || cachedDays.isEmpty) {
      return const <ScheduledPrayerNotification>[];
    }

    final DateTime now = referenceNow ?? _clock();
    final List<DailyPrayerTimes> sortedDays = List<DailyPrayerTimes>.from(
      cachedDays,
    )..sort((DailyPrayerTimes a, DailyPrayerTimes b) =>
        a.dateKey.compareTo(b.dateKey));

    final List<ScheduledPrayerNotification> planned =
        <ScheduledPrayerNotification>[];

    for (int dayIndex = 0; dayIndex < sortedDays.length; dayIndex++) {
      final DailyPrayerTimes day = sortedDays[dayIndex];
      for (final PrayerName prayer in PrayerName.values) {
        if (!preferences.enabledPrayers.contains(prayer)) continue;

        final DateTime prayerMoment = day.dateTimeFor(prayer);
        final DateTime fireAt = prayerMoment.subtract(
          Duration(minutes: preferences.leadMinutes),
        );
        if (!fireAt.isAfter(now)) continue;

        final String prayerTimeText = sanitizePrayerTime(day.timeFor(prayer));
        final String title = preferences.leadMinutes <= 0
            ? '${prayer.turkishLabel} Vakti Girdi'
            : '${prayer.turkishLabel} Vaktine ${preferences.leadMinutes} Dakika Kaldı';
        final String body = preferences.leadMinutes <= 0
            ? '${day.cityName} için ${prayer.turkishLabel} vakti ($prayerTimeText).'
            : '${day.cityName} • ${prayer.turkishLabel} vakti $prayerTimeText itibarıyla başlayacak.';

        planned.add(
          ScheduledPrayerNotification(
            id: computePrayerNotificationId(
              dayOffset: dayIndex,
              prayer: prayer,
            ),
            cityName: day.cityName,
            dateKey: day.dateKey,
            prayer: prayer,
            prayerTimeText: prayerTimeText,
            scheduledAt: fireAt,
            title: title,
            body: body,
            payload: 'prayer:${day.cityName}:${day.dateKey}:${prayer.name}',
            leadMinutes: preferences.leadMinutes,
          ),
        );

        if (planned.length >= maxScheduledNotifications) {
          return List<ScheduledPrayerNotification>.unmodifiable(planned);
        }
      }
    }

    return List<ScheduledPrayerNotification>.unmodifiable(planned);
  }

  /// Önceki namaz vakti bildirimlerini temizler ve güncel önbellek için yeniden planlar.
  Future<List<ScheduledPrayerNotification>> rescheduleFromCache({
    required List<DailyPrayerTimes> cachedDays,
    required PrayerNotificationPreferences preferences,
    DateTime? referenceNow,
  }) async {
    await gateway.initialize();
    await gateway.cancelAllPrayerNotifications();

    final List<ScheduledPrayerNotification> planned = buildOfflineSchedule(
      cachedDays: cachedDays,
      preferences: preferences,
      referenceNow: referenceNow,
    );

    for (final ScheduledPrayerNotification item in planned) {
      await gateway.schedulePrayerNotification(
        item,
        soundEnabled: preferences.soundEnabled,
        vibrationEnabled: preferences.vibrationEnabled,
      );
    }
    return planned;
  }

  /// Kullanıcının bildirim izinlerini ister.
  Future<bool> requestPermissions() => gateway.requestPermissions();

  /// Ayarlar ekranından anlık çevrimdışı test bildirimi gönderir.
  Future<void> sendTestNotification({
    required String cityName,
    required PrayerNotificationPreferences preferences,
  }) async {
    await gateway.showImmediateNotification(
      id: testNotificationId,
      title: 'Kıssadan Öğren • Test Bildirimi',
      body:
          '$cityName için çevrimdışı yerel namaz vakti bildirimleri hazır (${preferences.leadMinutesLabel}).',
      channelId: NotificationChannelIds.prayerTimes,
      channelName: NotificationChannelIds.prayerTimesName,
      payload: 'test:prayer_notification',
      soundEnabled: preferences.soundEnabled,
      vibrationEnabled: preferences.vibrationEnabled,
    );
  }
}
