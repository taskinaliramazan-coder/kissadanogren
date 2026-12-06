import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_map/flutter_map.dart';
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
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/core/widgets/brand_logo.dart';
import 'package:kissadan_ogren/features/mosques/nearby_mosques_view.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_screen.dart';
import 'package:kissadan_ogren/features/prayers_duas/duas_and_adhan_screen.dart';
import 'package:kissadan_ogren/features/qada/qada_tracker_screen.dart';
import 'package:kissadan_ogren/features/qibla/qibla_compass_view.dart';
import 'package:kissadan_ogren/features/qibla/qibla_provider.dart';
import 'package:kissadan_ogren/features/religious_days/religious_days_screen.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/features/surahs/surah_list_screen.dart';
import 'package:kissadan_ogren/main.dart';

class _StubLocationService extends DeviceLocationService {
  _StubLocationService(this.result);

  final LocationLookupResult result;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  @override
  Future<GeoCoordinate?> getCurrentCoordinate() async => result.coordinate;

  @override
  Future<LocationLookupResult> fetchCurrentLocation({
    bool requestPermissionIfDenied = true,
  }) async =>
      result;

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

class _NoSensorCompassSource implements CompassHeadingSource {
  @override
  Stream<CompassSample> watchHeading() => const Stream<CompassSample>.empty();
}

class _DeniedNotificationGateway implements LocalNotificationGateway {
  int cancelAllCalls = 0;
  int permissionRequests = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return false;
  }

  @override
  Future<void> schedulePrayerNotification(
    ScheduledPrayerNotification notification, {
    required bool soundEnabled,
    required bool vibrationEnabled,
  }) async {}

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
  }) async {}

  @override
  Future<void> cancelNotification(int id) async {}

  @override
  Future<void> cancelAllPrayerNotifications() async {
    cancelAllCalls++;
  }

  @override
  Future<List<int>> listPendingNotificationIds() async => const <int>[];
}

class _OfflineSparkGateway implements SparkFcmGateway {
  @override
  Future<bool> ensureInitialized() async => false;

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {}

  @override
  Future<void> subscribeToTopic(String topic) async {}

  @override
  Future<void> unsubscribeFromTopic(String topic) async {}

  @override
  void attachForegroundListener(LocalNotificationGateway localGateway) {}
}

class _RecordingSettingsLauncher implements SettingsExternalLauncher {
  int privacyCalls = 0;
  int feedbackCalls = 0;
  int settingsCalls = 0;

  @override
  Future<bool> openPrivacyPolicy() async {
    privacyCalls++;
    return true;
  }

  @override
  Future<bool> openFeedbackEmail() async {
    feedbackCalls++;
    return true;
  }

  @override
  Future<bool> openSystemSettings() async {
    settingsCalls++;
    return true;
  }
}

class _OfflineMemoryTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    return MemoryImage(_kTransparentPngBytes);
  }
}

// 1x1 şeffaf PNG (çevrimdışı harita testleri için)
final Uint8List _kTransparentPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('Yayın Öncesi Denetim — Kimlik, R8/ProGuard, Gizlilik ve KVKK', () {
    test(
      'Android ve iOS kimlikleri com.kissadanogren.app, sürüm 1.0.0+1, R8/ProGuard ve resmi logo hazır',
      () {
        final String gradle =
            File('android/app/build.gradle.kts').readAsStringSync();
        expect(gradle, contains('namespace = "com.kissadanogren.app"'));
        expect(gradle, contains('applicationId = "com.kissadanogren.app"'));
        expect(gradle, contains('isMinifyEnabled = true'));
        expect(gradle, contains('isShrinkResources = true'));
        expect(gradle, contains('"proguard-rules.pro"'));
        expect(gradle, isNot(contains('com.example')));

        final File mainActivity = File(
          'android/app/src/main/kotlin/com/kissadanogren/app/MainActivity.kt',
        );
        expect(mainActivity.existsSync(), isTrue);
        expect(
          mainActivity.readAsStringSync(),
          contains('package com.kissadanogren.app'),
        );

        final File proguard = File('android/app/proguard-rules.pro');
        expect(proguard.existsSync(), isTrue);
        final String proguardText = proguard.readAsStringSync();
        expect(proguardText, contains('com.dexterous.**'));
        expect(proguardText, contains('com.google.firebase.**'));
        expect(proguardText, contains('sqlite3_flutter_libs'));
        expect(proguardText, contains('fluttersecurestorage'));

        final String pbxproj =
            File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
        expect(
          pbxproj,
          contains('PRODUCT_BUNDLE_IDENTIFIER = com.kissadanogren.app;'),
        );
        expect(pbxproj, isNot(contains('com.example')));

        final String pubspec = File('pubspec.yaml').readAsStringSync();
        expect(pubspec, contains('version: 1.1.0+3'));

        expect(File('assets/icon/app_logo.png').existsSync(), isTrue);
      },
    );

    test('Kaynak kodda gömülü gizli anahtar bulunmaz ve KVKK / Store belgeleri eksiksizdir',
        () {
      final RegExp secretPattern = RegExp(
        r'(AIza[0-9A-Za-z\-_]{20,}|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|BEGIN PRIVATE KEY)',
      );
      final Directory libDir = Directory('lib');
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String content = entity.readAsStringSync();
          expect(
            secretPattern.hasMatch(content),
            isFalse,
            reason: 'Gömülü gizli anahtar şüphesi: ${entity.path}',
          );
        }
      }

      final String privacyHtml = File('docs/privacy.html').readAsStringSync();
      expect(privacyHtml, contains('Kıssadan Öğren'));
      expect(privacyHtml, contains('kissadaogren@gmail.com'));
      expect(privacyHtml, isNot(contains('[Geliştirici/Marka Adınız]')));
      expect(privacyHtml, isNot(contains('[destek@eposta.com]')));
      expect(privacyHtml, contains('com.kissadanogren.app'));
      expect(privacyHtml, contains('AlAdhan API'));
      expect(privacyHtml, contains('OpenStreetMap Overpass API'));
      expect(privacyHtml, contains('RECEIVE_BOOT_COMPLETED'));
      expect(privacyHtml, contains('KVKK'));

      final String storeListing = File('STORE_LISTING.md').readAsStringSync();
      expect(storeListing, contains('com.kissadanogren.app'));
      expect(storeListing, contains('kissadaogren@gmail.com'));
      expect(
        storeListing,
        contains('https://taskinaliramazan-coder.github.io/kissadanogren/privacy.html'),
      );
      expect(storeListing, isNot(contains('[Geliştirici/Marka Adınız]')));
      expect(storeListing, isNot(contains('[destek@eposta.com]')));
      expect(storeListing, contains('Veri Güvenliği'));
      expect(storeListing, contains('© OpenStreetMap contributors'));
    });

    test('Yerel saat dilimi çözümlemesi UTC+3 için Europe/Istanbul ve diğer dilimler için geçerli IANA adı döner',
        () {
      final String istanbul =
          FlutterLocalNotificationsGateway.resolveLocalTimeZoneNameForOffset(
        const Duration(hours: 3),
      );
      expect(istanbul, 'Europe/Istanbul');

      final String utcPlusOne =
          FlutterLocalNotificationsGateway.resolveLocalTimeZoneNameForOffset(
        const Duration(hours: 1),
      );
      expect(utcPlusOne, isNotEmpty);
    });
  });

  group('Yayın Öncesi Denetim — Gerçek Cihaz Kenar Durumları & Ayarlar', () {
    testWidgets(
      'Manyetometre yokken ve GPS kapalıyken Kıble ekranı çökmez, net Türkçe uyarı ve Ayarlara Git / Manuel Şehir Seç / Tekrar Dene sunar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final _StubLocationService locationService = _StubLocationService(
          const LocationLookupResult(
            status: LocationLookupStatus.serviceDisabled,
            message:
                'GPS / konum servisi kapalı. Ayarlardan konumu açabilir veya manuel şehir seçebilirsiniz.',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              compassHeadingSourceProvider.overrideWithValue(
                _NoSensorCompassSource(),
              ),
              deviceLocationServiceProvider.overrideWithValue(locationService),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: const Scaffold(body: QiblaCompassView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sensör yok'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('qibla_manual_city_button')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const ValueKey<String>('qibla_gps_refresh_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('qibla_location_alert_card')),
          findsOneWidget,
        );
        expect(find.text('Ayarlara Git'), findsOneWidget);
        expect(find.text('Tekrar Dene'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('qibla_open_settings_button')),
        );
        await tester.pumpAndSettle();
        expect(locationService.openLocationSettingsCalls, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Yakındaki Camiler ekranında © OpenStreetMap contributors görünür ve konum reddedilince uyarı aksiyonları çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        final _StubLocationService locationService = _StubLocationService(
          const LocationLookupResult(
            status: LocationLookupStatus.permissionDeniedForever,
            message:
                'Konum izni kalıcı olarak kapatılmış. Uygulama ayarlarından izin verebilir veya manuel şehir seçebilirsiniz.',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              deviceLocationServiceProvider.overrideWithValue(locationService),
              osmTileProviderProvider.overrideWithValue(
                _OfflineMemoryTileProvider(),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: NearbyMosquesView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('mosques_gps_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('mosques_location_alert_card')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('mosques_open_settings_button')),
        );
        await tester.pumpAndSettle();
        expect(locationService.openAppSettingsCalls, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Ayarlar ekranında karanlık mod + 1.30x 360px altında gizlilik bağlantısı, geri bildirim, lisanslar ve yerel veri sıfırlama sorunsuz çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemorySecureStore secureStore = InMemorySecureStore();
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        // Sıfırlama öncesi örnek yerel favori ekle
        await db.upsertFavorite(
          FavoritesCompanion.insert(
            itemId: 'ayet_01',
            itemType: 'ayet',
            title: 'Örnek Ayet',
            body: 'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
            sourceRef: const Value('İnşirah Suresi, 5'),
          ),
        );
        expect((await db.getAllFavorites()).length, 1);

        final _DeniedNotificationGateway notifGateway =
            _DeniedNotificationGateway();
        final _RecordingSettingsLauncher launcher =
            _RecordingSettingsLauncher();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              localNotificationGatewayProvider.overrideWithValue(notifGateway),
              sparkFcmGatewayProvider.overrideWithValue(_OfflineSparkGateway()),
              settingsExternalLauncherProvider.overrideWithValue(launcher),
              initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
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

        await tester.tap(
          find.byKey(const ValueKey<String>('quick_action_settings')),
        );
        await tester.pumpAndSettle();

        final Finder settingsScrollable = find.descendant(
          of: find.byKey(const ValueKey<String>('settings_list')),
          matching: find.byType(Scrollable),
        );

        // Gizlilik Politikası ve Geri Bildirim satırlarını test et
        final Finder privacyTile = find.byKey(
          const ValueKey<String>('settings_privacy_policy_tile'),
        );
        await tester.scrollUntilVisible(
          privacyTile,
          220,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(privacyTile);
        await tester.pumpAndSettle();
        expect(launcher.privacyCalls, 1);

        final Finder feedbackTile = find.byKey(
          const ValueKey<String>('settings_feedback_email_tile'),
        );
        await tester.scrollUntilVisible(
          feedbackTile,
          220,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('kissadaogren@gmail.com'), findsOneWidget);
        await tester.tap(feedbackTile);
        await tester.pumpAndSettle();
        expect(launcher.feedbackCalls, 1);

        // Açık Kaynak Lisansları ekranını aç ve geri dön
        final Finder licensesTile = find.byKey(
          const ValueKey<String>('settings_licenses_tile'),
        );
        await tester.scrollUntilVisible(
          licensesTile,
          220,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(licensesTile);
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);
        Navigator.of(tester.element(find.byType(LicensePage))).pop();
        await tester.pumpAndSettle();

        // Yerel Verileri Sıfırla akışını doğrula
        final Finder resetTile = find.byKey(
          const ValueKey<String>('settings_reset_local_data_tile'),
        );
        await tester.scrollUntilVisible(
          resetTile,
          220,
          scrollable: settingsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(resetTile);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_reset_confirm_button')),
        );
        await tester.pumpAndSettle();

        expect(await db.getAllFavorites(), isEmpty);
        expect(notifGateway.cancelAllCalls, greaterThanOrEqualTo(1));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('UX Revizyonu — Yeni Modüller, Resmi Logo ve Taşmasız Görünümler', () {
    test('Vakit selamlaması günün saatine göre doğru Türkçe dileği üretir', () {
      expect(
        buildTimeGreeting(DateTime(2026, 12, 3, 6, 30)).greeting,
        'Hayırlı Sabahlar',
      );
      expect(
        buildTimeGreeting(DateTime(2026, 12, 3, 13, 0)).greeting,
        'Hayırlı Günler',
      );
      expect(
        buildTimeGreeting(DateTime(2026, 12, 3, 16, 0)).greeting,
        'Hayırlı İkindiler',
      );
      expect(
        buildTimeGreeting(DateTime(2026, 12, 3, 19, 0)).greeting,
        'Hayırlı Akşamlar',
      );
      expect(
        buildTimeGreeting(DateTime(2026, 12, 3, 23, 30)).greeting,
        'Hayırlı Geceler',
      );
    });

    testWidgets(
      'Sureler ekranı 114 sureyi listeler, Türkçe arama yapar ve dar 360px 1.30x altında taşmaz',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        expect(kAllSurahs.length, 114);
        expect(kAllSurahs.first.turkishName, 'Fâtiha');
        expect(kAllSurahs.last.turkishName, 'Nâs');

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (BuildContext context, Widget? child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(1.30),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const Scaffold(body: SurahListScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey<String>('surah_item_1')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('surah_search_field')),
          'Yasin',
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('surah_item_36')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Dualar ve Ezanlar, Kaza Namazı Hesaplayıcısı, Dini Günler ve Resmi BrandLogo taşmasız çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // 1) Dualar & Ezanlar
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_duas'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (BuildContext context, Widget? child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(1.30),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const DuasAndAdhanScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Ezan ve Kamet'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Ezan-ı Muhammedî'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2) Kaza Namazları Hesaplayıcısı & Drift kalıcılığı
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_qada'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const QadaTrackerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final Finder fajrInc = find.byKey(
          const ValueKey<String>('qada_inc_fajr'),
        );
        await tester.scrollUntilVisible(
          fajrInc,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(fajrInc);
        await tester.pumpAndSettle();
        expect(
          await db.getPreference('qada_prayer_counts_v1'),
          contains('"fajr":1'),
        );

        // 3) Dini Gün ve Geceler + Resmi BrandLogo
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_religious_days'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: Column(
                  children: [
                    BrandLogo(size: 32),
                    Expanded(child: ReligiousDaysScreen()),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BrandLogo), findsOneWidget);
        expect(find.textContaining('Dini Gün ve Geceler'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
