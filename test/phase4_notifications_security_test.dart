import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/location/location_provider.dart';
import 'package:kissadan_ogren/core/notifications/local_prayer_notification_service.dart';
import 'package:kissadan_ogren/core/notifications/notification_models.dart';
import 'package:kissadan_ogren/core/notifications/notification_provider.dart';
import 'package:kissadan_ogren/core/notifications/spark_fcm_service.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/security/tls_security_config.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/main.dart';

class _RecordingLocalNotificationGateway implements LocalNotificationGateway {
  bool initialized = false;
  int permissionRequests = 0;
  int cancelAllCalls = 0;
  final List<ScheduledPrayerNotification> scheduled =
      <ScheduledPrayerNotification>[];
  final List<({int id, String title, String body, String channelId})>
      immediateShown =
      <({int id, String title, String body, String channelId})>[];
  bool lastSoundEnabled = true;
  bool lastVibrationEnabled = true;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> schedulePrayerNotification(
    ScheduledPrayerNotification notification, {
    required bool soundEnabled,
    required bool vibrationEnabled,
  }) async {
    lastSoundEnabled = soundEnabled;
    lastVibrationEnabled = vibrationEnabled;
    scheduled.add(notification);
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
    immediateShown.add((
      id: id,
      title: title,
      body: body,
      channelId: channelId,
    ));
  }

  @override
  Future<void> cancelNotification(int id) async {
    scheduled.removeWhere((ScheduledPrayerNotification n) => n.id == id);
  }

  @override
  Future<void> cancelAllPrayerNotifications() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Future<List<int>> listPendingNotificationIds() async =>
      scheduled.map((ScheduledPrayerNotification n) => n.id).toList();
}

class _RecordingSparkFcmGateway implements SparkFcmGateway {
  _RecordingSparkFcmGateway({
    this.configured = true,
    this.throwOfflineOnSubscribe = false,
  });

  final bool configured;
  final bool throwOfflineOnSubscribe;

  bool? autoInitEnabled;
  bool foregroundAttached = false;
  final Set<String> activeTopics = <String>{};
  final List<String> subscribeLog = <String>[];
  final List<String> unsubscribeLog = <String>[];

  @override
  Future<bool> ensureInitialized() async => configured;

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    autoInitEnabled = enabled;
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    if (throwOfflineOnSubscribe) {
      throw const SocketException('Offline');
    }
    subscribeLog.add(topic);
    activeTopics.add(topic);
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    if (throwOfflineOnSubscribe) {
      throw const SocketException('Offline');
    }
    unsubscribeLog.add(topic);
    activeTopics.remove(topic);
  }

  @override
  void attachForegroundListener(LocalNotificationGateway localGateway) {
    foregroundAttached = true;
  }
}

List<DailyPrayerTimes> _buildSampleCachedDays({
  required String cityName,
  required DateTime startDate,
  int days = 15,
}) {
  return List<DailyPrayerTimes>.generate(days, (int index) {
    final DateTime d = DateTime(
      startDate.year,
      startDate.month,
      startDate.day + index,
    );
    return DailyPrayerTimes(
      cityName: cityName,
      dateKey: formatDateKey(d),
      hijriDate: '23 Cemâziyelâhir 1448',
      fajr: '06:34',
      sunrise: '08:05',
      dhuhr: '12:58',
      asr: '15:24',
      maghrib: '17:41',
      isha: '19:06',
      cachedAt: startDate,
    );
  });
}

void main() {
  group('Faz 4 — Çevrimdışı Yerel Namaz Vakti Bildirimleri', () {
    test(
      'Yerel önbellekten yalnızca gelecekteki vakitleri planlar, ön hatırlatma dakikasını uygular ve 60 bildirim sınırına uyar',
      () async {
        final _RecordingLocalNotificationGateway gateway =
            _RecordingLocalNotificationGateway();
        final DateTime fixedNow = DateTime(2026, 12, 3, 14, 0);
        final PrayerNotificationScheduler scheduler =
            PrayerNotificationScheduler(
          gateway: gateway,
          clock: () => fixedNow,
        );

        final List<DailyPrayerTimes> cached15Days = _buildSampleCachedDays(
          cityName: 'İstanbul',
          startDate: DateTime(2026, 12, 3),
          days: 15,
        );

        const PrayerNotificationPreferences prefs =
            PrayerNotificationPreferences(
          masterEnabled: true,
          prayerAlertsEnabled: true,
          enabledPrayers: kDefaultNotifiedPrayers,
          leadMinutes: 15,
          soundEnabled: true,
          vibrationEnabled: false,
        );

        final List<ScheduledPrayerNotification> scheduled =
            await scheduler.rescheduleFromCache(
          cachedDays: cached15Days,
          preferences: prefs,
        );

        expect(gateway.initialized, isTrue);
        expect(gateway.cancelAllCalls, 1);
        expect(gateway.lastSoundEnabled, isTrue);
        expect(gateway.lastVibrationEnabled, isFalse);

        // 15 gün x 5 vakit = 75 potansiyel bildirim; iOS 64 sınırı güvenliği için 60 ile sınırlanır.
        expect(scheduled.length, 60);
        expect(gateway.scheduled.length, 60);

        // Saat 14:00 olduğu için bugünün İmsak ve Öğle vakitleri atlanır; ilk bildirim İkindi (15:24 - 15dk = 15:09).
        final ScheduledPrayerNotification first = scheduled.first;
        expect(first.dateKey, '2026-12-03');
        expect(first.prayer, PrayerName.asr);
        expect(first.scheduledAt, DateTime(2026, 12, 3, 15, 9));
        expect(first.title, contains('15 Dakika'));
        expect(first.body, contains('İstanbul'));

        // Tüm planlı bildirimler şimdiki zamandan ileridedir ve kimlikleri benzersizdir.
        final Set<int> ids = <int>{};
        for (final ScheduledPrayerNotification item in scheduled) {
          expect(item.scheduledAt.isAfter(fixedNow), isTrue);
          expect(item.id, inInclusiveRange(10000, 10999));
          expect(ids.add(item.id), isTrue);
        }
      },
    );

    test(
      'Ana bildirim veya vakit bildirimleri kapatıldığında tüm yerel vakit bildirimleri temizlenir',
      () async {
        final _RecordingLocalNotificationGateway gateway =
            _RecordingLocalNotificationGateway();
        final PrayerNotificationScheduler scheduler =
            PrayerNotificationScheduler(
          gateway: gateway,
          clock: () => DateTime(2026, 12, 3, 10, 0),
        );
        final List<DailyPrayerTimes> cached = _buildSampleCachedDays(
          cityName: 'Ankara',
          startDate: DateTime(2026, 12, 3),
          days: 3,
        );

        await scheduler.rescheduleFromCache(
          cachedDays: cached,
          preferences: const PrayerNotificationPreferences(),
        );
        expect(gateway.scheduled, isNotEmpty);

        final List<ScheduledPrayerNotification> afterDisable =
            await scheduler.rescheduleFromCache(
          cachedDays: cached,
          preferences: const PrayerNotificationPreferences(
            masterEnabled: false,
          ),
        );
        expect(afterDisable, isEmpty);
        expect(gateway.scheduled, isEmpty);
        expect(gateway.cancelAllCalls, 2);
      },
    );

    test('Yerel test bildirimi anında doğru kanal kimliğiyle gösterilir',
        () async {
      final _RecordingLocalNotificationGateway gateway =
          _RecordingLocalNotificationGateway();
      final PrayerNotificationScheduler scheduler = PrayerNotificationScheduler(
        gateway: gateway,
      );

      await scheduler.sendTestNotification(
        cityName: 'Konya',
        preferences: const PrayerNotificationPreferences(leadMinutes: 10),
      );

      expect(gateway.immediateShown.length, 1);
      expect(
        gateway.immediateShown.first.channelId,
        NotificationChannelIds.prayerTimes,
      );
      expect(gateway.immediateShown.first.body, contains('Konya'));
      expect(gateway.immediateShown.first.body, contains('10 dk önce'));
    });
  });

  group('Faz 4 — Ücretsiz Firebase Spark FCM Konu Abonelikleri', () {
    test(
      'Etkin konulara abone olur, kapalı konuları çıkarır ve ana anahtar kapatılınca auto-init kapatır',
      () async {
        final _RecordingLocalNotificationGateway localGateway =
            _RecordingLocalNotificationGateway();
        final _RecordingSparkFcmGateway fcmGateway =
            _RecordingSparkFcmGateway(configured: true);
        final SparkFcmTopicManager manager = SparkFcmTopicManager(
          gateway: fcmGateway,
          localGateway: localGateway,
        );

        final SparkFcmSyncResult synced = await manager.syncTopics(
          const PrayerNotificationPreferences(
            masterEnabled: true,
            dailyContentAlertsEnabled: true,
            subscribedTopics: <SparkFcmTopic>{
              SparkFcmTopic.dailyContent,
              SparkFcmTopic.fridayMessages,
            },
          ),
        );

        expect(synced.status, SparkFcmStatus.synced);
        expect(fcmGateway.autoInitEnabled, isTrue);
        expect(fcmGateway.foregroundAttached, isTrue);
        expect(
          fcmGateway.activeTopics,
          <String>{
            SparkFcmTopic.dailyContent.topicKey,
            SparkFcmTopic.fridayMessages.topicKey,
          },
        );
        expect(
          fcmGateway.unsubscribeLog,
          containsAll(<String>[
            SparkFcmTopic.blessedNights.topicKey,
            SparkFcmTopic.appAnnouncements.topicKey,
          ]),
        );

        // Ana anahtar kapatılınca tüm konular bırakılır ve auto-init kapatılır.
        final SparkFcmSyncResult disabled = await manager.syncTopics(
          const PrayerNotificationPreferences(masterEnabled: false),
        );
        expect(disabled.status, SparkFcmStatus.disabled);
        expect(fcmGateway.activeTopics, isEmpty);
        expect(fcmGateway.autoInitEnabled, isFalse);
      },
    );

    test(
      'Firebase yapılandırılmadığında (FOSS/yerel derleme) veya çevrimdışı modda çökmeden güvenli durum döner',
      () async {
        final _RecordingLocalNotificationGateway localGateway =
            _RecordingLocalNotificationGateway();

        final SparkFcmTopicManager unconfiguredManager = SparkFcmTopicManager(
          gateway: _RecordingSparkFcmGateway(configured: false),
          localGateway: localGateway,
        );
        final SparkFcmSyncResult unconfiguredResult =
            await unconfiguredManager.syncTopics(
          const PrayerNotificationPreferences(),
        );
        expect(unconfiguredResult.status, SparkFcmStatus.notConfigured);
        expect(unconfiguredResult.subscribedTopics, isNotEmpty);

        final SparkFcmTopicManager offlineManager = SparkFcmTopicManager(
          gateway: _RecordingSparkFcmGateway(
            configured: true,
            throwOfflineOnSubscribe: true,
          ),
          localGateway: localGateway,
        );
        final SparkFcmSyncResult offlineResult =
            await offlineManager.syncTopics(
          const PrayerNotificationPreferences(),
        );
        expect(offlineResult.status, SparkFcmStatus.offlineDeferred);
      },
    );
  });

  group('Faz 4 — HTTPS / TLS 1.3 Güvenlik ve Sıfır Ücretli/İzleme SDK Denetimi',
      () {
    test(
      'Android network_security_config.xml ve AndroidManifest.xml şifresiz HTTP trafiğini tamamen engeller ve bildirim izinlerini içerir',
      () {
        final File nscFile = File(
          'android/app/src/main/res/xml/network_security_config.xml',
        );
        expect(nscFile.existsSync(), isTrue);
        final String nscXml = nscFile.readAsStringSync();
        expect(nscXml, contains('cleartextTrafficPermitted="false"'));
        expect(nscXml, contains('<certificates src="system" />'));
        expect(nscXml, contains('api.aladhan.com'));
        expect(nscXml, contains('overpass-api.de'));
        expect(nscXml, contains('fcm.googleapis.com'));
        expect(nscXml, isNot(contains('cleartextTrafficPermitted="true"')));

        final File manifestFile = File(
          'android/app/src/main/AndroidManifest.xml',
        );
        final String manifest = manifestFile.readAsStringSync();
        expect(
          manifest,
          contains('android:networkSecurityConfig="@xml/network_security_config"'),
        );
        expect(manifest, contains('android:usesCleartextTraffic="false"'));
        expect(manifest, contains('android:allowBackup="false"'));
        expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
        expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
        expect(manifest, contains('ScheduledNotificationBootReceiver'));
        expect(
          manifest,
          contains('firebase_analytics_collection_deactivated'),
        );
      },
    );

    test(
      'iOS Info.plist App Transport Security (ATS) ile şifresiz yüklemeyi kapatır ve TLSv1.3 zorunlu kılar',
      () {
        final File plistFile = File('ios/Runner/Info.plist');
        expect(plistFile.existsSync(), isTrue);
        final String plist = plistFile.readAsStringSync();

        expect(plist, contains('<key>NSAppTransportSecurity</key>'));
        expect(plist, contains('<key>NSAllowsArbitraryLoads</key>'));
        expect(plist, contains('<string>TLSv1.3</string>'));
        expect(plist, contains('<key>NSExceptionMinimumTLSVersion</key>'));
        expect(plist, contains('api.aladhan.com'));
        expect(plist, contains('fcm.googleapis.com'));
        expect(
          plist,
          contains('<key>FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED</key>'),
        );
        expect(plist, isNot(contains('<key>NSAllowsArbitraryLoads</key>\n\t\t<true/>')));
      },
    );

    test(
      'pubspec.yaml içinde hiçbir ücretli servis, reklam ağı veya izleme/analitik SDK bulunmaz',
      () {
        final String pubspecContent = File('pubspec.yaml').readAsStringSync();
        final DependencyAuditResult audit =
            DependencyPolicy.auditPubspecYaml(pubspecContent);

        expect(
          audit.forbiddenMatches,
          isEmpty,
          reason:
              'Yasaklı ücretli/izleme SDK tespit edildi: ${audit.forbiddenMatches}',
        );
        expect(
          audit.missingRequiredPackages,
          isEmpty,
          reason:
              'Eksik Faz 4 paketi: ${audit.missingRequiredPackages}',
        );
        expect(audit.isClean, isTrue);

        // pubspec.lock içinde de hiçbir izleme veya reklam paketi yer almamalı.
        final String pubspecLock = File('pubspec.lock').readAsStringSync();
        for (final String forbidden in DependencyPolicy.forbiddenPackages) {
          expect(
            RegExp('^  $forbidden:', multiLine: true).hasMatch(pubspecLock),
            isFalse,
            reason: 'pubspec.lock içinde yasaklı paket bulundu: $forbidden',
          );
        }
      },
    );

    test('SecureHttpClient yalnızca HTTPS kabul eder ve HTTP isteklerini reddeder',
        () async {
      final SecureHttpClient client = SecureHttpClient(
        inner: MockClient((_) async => throw StateError('Ulaşılmamalı')),
      );
      addTearDown(client.close);

      expect(
        () => client.get(Uri.parse('http://api.aladhan.com/v1/timings')),
        throwsA(isA<InsecureHttpException>()),
      );
      expect(
        TlsSecurityPolicy.isSecureUri(
          Uri.parse('https://api.aladhan.com/v1/calendarByCity/2026/12'),
        ),
        isTrue,
      );
      expect(
        TlsSecurityPolicy.isSecureUri(Uri.parse('http://example.com')),
        isFalse,
      );
    });
  });

  group('Faz 4 — Ayarlar Ekranı Bildirim & Spark FCM Etkileşimi ve Taşma Kontrolü',
      () {
    testWidgets(
      'Ayarlar ekranında çevrimdışı vakit bildirimi ve Spark FCM konu tercihleri yönetilir, 1.30x dar 360px ekranda taşma oluşmaz',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemorySecureStore secureStore = InMemorySecureStore();
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final _RecordingLocalNotificationGateway localGateway =
            _RecordingLocalNotificationGateway();
        final _RecordingSparkFcmGateway fcmGateway =
            _RecordingSparkFcmGateway(configured: true);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        // 5 günlük çevrimdışı vakit önbelleği yaz (hiç ağ çağrısı olmadan planlama yapılsın)
        final List<DailyPrayerTimes> cached5Days = _buildSampleCachedDays(
          cityName: 'İstanbul',
          startDate: DateTime(2026, 12, 3),
          days: 5,
        );
        await db.upsertPrayerTimesBatch(
          cached5Days.map((DailyPrayerTimes d) => d.toCacheCompanion()).toList(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              localNotificationGatewayProvider.overrideWithValue(localGateway),
              sparkFcmGatewayProvider.overrideWithValue(fcmGateway),
              initialThemeModeProvider.overrideWithValue(ThemeMode.light),
              initialTextScaleProvider.overrideWithValue(
                AppTextScale.extraLarge,
              ),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialSelectedCityProvider.overrideWithValue(kDefaultTurkeyCity),
              clockProvider.overrideWithValue(
                () => DateTime(2026, 12, 3, 14, 0),
              ),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Ayarlar ekranını aç
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_action_settings')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Yerel bildirimler çevrimdışı önbellekten otomatik planlanmış olmalı
        expect(localGateway.scheduled, isNotEmpty);

        // Ön hatırlatma süresini 15 dk önce seç
        final Finder settingsScrollable = find.descendant(
          of: find.byKey(const ValueKey<String>('settings_list')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('settings_lead_chip_15')),
          200,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_lead_chip_15')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final PrayerNotificationPreferences savedAfterLead =
            await SecurePrefs(secureStore).getPrayerNotificationPreferences();
        expect(savedAfterLead.leadMinutes, 15);
        expect(localGateway.scheduled.first.leadMinutes, 15);

        // Yerel test bildirimi gönder
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('settings_test_notif_button')),
          200,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_test_notif_button')),
        );
        await tester.pumpAndSettle();
        expect(localGateway.immediateShown.length, 1);

        // Spark FCM Duyurular konusunu aç
        final Finder announcementsSwitch = find.byKey(
          ValueKey<String>(
            'settings_fcm_topic_${SparkFcmTopic.appAnnouncements.topicKey}',
          ),
        );
        await tester.scrollUntilVisible(
          announcementsSwitch,
          200,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(announcementsSwitch);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(
          fcmGateway.activeTopics,
          contains(SparkFcmTopic.appAnnouncements.topicKey),
        );

        // En alttaki Güvenlik kartına kadar kaydır ve jargon temizliğini + sıfır taşmayı doğrula
        await tester.scrollUntilVisible(
          find.text('Güvenli şifreli bağlantı'),
          200,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Güvenli şifreli bağlantı'), findsOneWidget);
        expect(find.textContaining('TLSv1.3'), findsNothing);
        expect(find.textContaining('Ücretsiz Spark'), findsNothing);
        expect(find.textContaining('method=13'), findsNothing);
        expect(find.textContaining('JSON Yedek'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
