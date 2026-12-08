import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/constants/turkey_cities.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/location/location_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/features/navigation/main_shell.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_screen.dart';
import 'package:kissadan_ogren/main.dart';

class _FakeLocationPermissionHandler implements LocationPermissionHandler {
  _FakeLocationPermissionHandler(this.outcome);

  final LocationRequestOutcome outcome;
  int callCount = 0;

  @override
  Future<LocationRequestOutcome> requestOptionalPermission() async {
    callCount++;
    return outcome;
  }
}

class _StubDeviceLocationService extends DeviceLocationService {
  @override
  Future<GeoCoordinate?> getCurrentCoordinate() async => null;
}

void main() {
  group('Faz 1 — Pastel Tema Tokenları, WCAG AA Kontrast ve Tipografi', () {
    test('Mat Adaçayı & Sisli Gece Mavisi renk tokenları birebir eşleşir, sarı/altın ve neon yeşil içermez', () {
      expect(AppColors.nightGround, const Color(0xFF0D1317));
      expect(AppColors.darkMistSage, const Color(0xFF1D3534));
      expect(AppColors.darkMistBlue, const Color(0xFF1A2B38));
      expect(AppColors.nightCard, const Color(0xFF151E24));
      expect(AppColors.sagePrimary, const Color(0xFF4F948A));
      expect(AppColors.slateBluePrimary, const Color(0xFF3E698C));
      expect(AppColors.darkInkText, const Color(0xFFECEEEB));
      expect(AppColors.darkMutedText, const Color(0xFF96A5A9));

      expect(AppColors.marbleScaffold, const Color(0xFFF2F4F2));
      expect(AppColors.lightMistMint, const Color(0xFFDCEBE7));
      expect(AppColors.lightMistBlue, const Color(0xFFDCE6F0));
      expect(AppColors.cardSurface, const Color(0xFFFAFBFA));
      expect(AppColors.inkText, const Color(0xFF1E2A2E));
      expect(AppColors.success, const Color(0xFF1E875F));
      expect(AppColors.error, const Color(0xFFC94040));

      for (final Color color in AppColors.corePalette) {
        expect(
          AppContrast.isBrightOrNeonGreen(color),
          isFalse,
          reason: 'Parlak/neon yeşil kesinlikle yasaktır: $color',
        );
      }
    });

    test('Aydınlık ve karanlık mod metin-zemin çiftleri WCAG AA (>= 4.5:1) sağlar',
        () {
      expect(
        AppContrast.meetsWcagAA(AppColors.inkText, AppColors.aharPaper),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.inkText, AppColors.ivoryCard),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.lightMutedText, AppColors.aharPaper),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.lightMutedText, AppColors.ivoryCard),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.ivoryCard, AppColors.seljukTeal),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkInkText, AppColors.nightGround),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkInkText, AppColors.nightCard),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkAccent, AppColors.nightGround),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkAccent, AppColors.nightCard),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkMutedText, AppColors.nightGround),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.darkMutedText, AppColors.nightCard),
        isTrue,
      );
      expect(
        AppContrast.meetsWcagAA(AppColors.nightGround, AppColors.darkAccent),
        isTrue,
      );
    });

    test('Tipografi %100 tırnaksız (Plus Jakarta Sans + IBM Plex Sans Arabic) ve minimum 15sp gövde kuralına uyar',
        () {
      expect(AppTheme.displayFontFamily, 'Plus Jakarta Sans');
      expect(AppTheme.bodyFontFamily, 'Plus Jakarta Sans');
      expect(AppTheme.arabicUiFontFamily, 'IBM Plex Sans Arabic');
      expect(AppTheme.arabicFontFamily, 'IBM Plex Sans Arabic');
      expect(
        AppTheme.buildLightTheme(isArabicUi: true).textTheme.bodyLarge?.fontFamily,
        'IBM Plex Sans Arabic',
      );
      expect(AppTheme.arabicScriptStyle().height, greaterThanOrEqualTo(1.8));
      for (final ThemeData theme in <ThemeData>[
        AppTheme.lightTheme,
        AppTheme.darkTheme,
      ]) {
        expect(
          theme.textTheme.headlineMedium?.fontFamily,
          AppTheme.bodyFontFamily,
        );
        expect(theme.textTheme.bodyLarge?.fontFamily, AppTheme.bodyFontFamily);
        expect(
          theme.textTheme.bodyLarge!.fontSize,
          greaterThanOrEqualTo(15.0),
        );
        expect(
          theme.textTheme.bodyMedium!.fontSize,
          greaterThanOrEqualTo(15.0),
        );
        expect(
          theme.textTheme.bodySmall!.fontSize,
          greaterThanOrEqualTo(15.0),
        );
      }
    });
  });

  group('Faz 1 — Türkiye 81 İl Listesi ve Şifreli Depo / HTTPS Güvenliği', () {
    test('Türkiye 81 ili eksiksiz ve Türkçe aramayla filtrelenebilir', () {
      expect(kTurkeyCities.length, 81);
      final Set<int> plates = kTurkeyCities.map((c) => c.plateCode).toSet();
      expect(plates.length, 81);
      expect(plates.first, 1);
      expect(plates.last, 81);

      expect(
        filterTurkeyCities('istanbul').map((c) => c.name),
        contains('İstanbul'),
      );
      expect(
        filterTurkeyCities('İSTANBUL').map((c) => c.name),
        contains('İstanbul'),
      );
      expect(
        filterTurkeyCities('sanliurfa').map((c) => c.name),
        contains('Şanlıurfa'),
      );
      expect(
        filterTurkeyCities('06').map((c) => c.name),
        contains('Ankara'),
      );
      expect(
        filterTurkeyCities('81').map((c) => c.name),
        contains('Düzce'),
      );
    });

    test('SecureHttpClient şifresiz HTTP isteklerini engeller ve HTTPS kabul eder',
        () async {
      String? capturedUserAgent;
      final MockClient mockInner = MockClient((http.Request request) async {
        capturedUserAgent = request.headers['User-Agent'];
        return http.Response('{"ok": true}', 200);
      });
      final SecureHttpClient client = SecureHttpClient(inner: mockInner);
      addTearDown(client.close);

      expect(
        () => client.get(Uri.parse('http://example.com/vakitler')),
        throwsA(isA<InsecureHttpException>()),
      );

      final http.Response response =
          await client.get(Uri.parse('https://api.aladhan.com/v1/test'));
      expect(response.statusCode, 200);
      expect(capturedUserAgent, 'KissadanOgrenApp/1.0');
    });

    test('SecurePrefs ilk açılış bayrağı, tema ve tercihleri kalıcı saklar',
        () async {
      final InMemorySecureStore store = InMemorySecureStore();
      final SecurePrefs prefs = SecurePrefs(store);

      expect(await prefs.isOnboardingCompleted(), isFalse);
      await prefs.setOnboardingCompleted(true);
      await prefs.setThemeMode(ThemeMode.dark);
      await prefs.setSelectedCity(
        cityName: 'Konya',
        plateCode: 42,
        latitude: 37.8746,
        longitude: 32.4932,
      );
      await prefs.setNotificationPreferences(
        enabled: true,
        prayerAlerts: true,
        dailyContentAlerts: false,
      );

      final BootstrapPrefs loaded = await prefs.loadBootstrap();
      expect(loaded.onboardingCompleted, isTrue);
      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.selectedCity, 'Konya');
      expect(loaded.selectedCityPlate, 42);
      expect(loaded.notificationsEnabled, isTrue);
    });
  });

  group('Faz 1 — 6 Tablolu Drift Veritabanı (Göç Sürümü 1)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('Göç sürümü 1 ile 6 zorunlu tablo oluşturulur ve CRUD çalışır',
        () async {
      expect(db.schemaVersion, 1);

      final List<String> tables = await db.listUserTableNames();
      expect(
        tables,
        containsAll(<String>[
          'tasbih_sessions',
          'prayer_times_cache',
          'nearby_mosques_cache',
          'daily_contents',
          'favorites',
          'user_preferences',
        ]),
      );
      expect(tables.length, 6);

      // 1) tasbih_sessions
      final int tasbihId = await db.insertTasbihSession(
        TasbihSessionsCompanion.insert(
          title: 'Sübhanallah',
          targetCount: const Value(33),
          currentCount: const Value(12),
          isActive: const Value(true),
        ),
      );
      expect(tasbihId, greaterThan(0));
      final List<TasbihSession> sessions = await db.getAllTasbihSessions();
      expect(sessions.single.title, 'Sübhanallah');
      expect(sessions.single.currentCount, 12);

      // 2) prayer_times_cache
      await db.upsertPrayerTime(
        PrayerTimesCacheCompanion.insert(
          cityName: 'İstanbul',
          dateKey: '2026-12-03',
          hijriDate: const Value('23 Cemâziyelâhir 1448'),
          fajr: '06:34',
          sunrise: '08:05',
          dhuhr: '12:58',
          asr: '15:24',
          maghrib: '17:41',
          isha: '19:06',
        ),
      );
      final List<PrayerTimeCacheEntry> prayers =
          await db.select(db.prayerTimesCache).get();
      expect(prayers.single.cityName, 'İstanbul');
      expect(prayers.single.methodId, 13);

      // 3) nearby_mosques_cache
      await db.upsertNearbyMosque(
        NearbyMosquesCacheCompanion.insert(
          osmId: 'node/123456',
          name: 'Sultanahmet Camii',
          latitude: 41.0054,
          longitude: 28.9768,
          queryLat: 41.0082,
          queryLng: 28.9784,
        ),
      );
      final List<NearbyMosqueCacheEntry> mosques =
          await db.select(db.nearbyMosquesCache).get();
      expect(mosques.single.name, 'Sultanahmet Camii');

      // 4) daily_contents
      await db.upsertDailyContent(
        DailyContentsCompanion.insert(
          contentId: 'ayet_001',
          type: 'ayet',
          title: 'Günün Ayeti',
          body: 'Allah, bir kimseyi ancak gücünün yettiği şeyle yükümlü kılar.',
          sourceRef: 'Bakara Suresi, 286',
          contentDate: '2026-12-03',
        ),
      );
      final List<DailyContentEntry> contents =
          await db.select(db.dailyContents).get();
      expect(contents.single.sourceRef, 'Bakara Suresi, 286');

      // 5) favorites
      await db.upsertFavorite(
        FavoritesCompanion.insert(
          itemId: 'ayet_001',
          itemType: 'ayet',
          title: 'Günün Ayeti',
          body: 'Allah, bir kimseyi ancak gücünün yettiği şeyle yükümlü kılar.',
          sourceRef: const Value('Bakara Suresi, 286'),
        ),
      );
      final List<FavoriteEntry> favs = await db.select(db.favorites).get();
      expect(favs.single.itemId, 'ayet_001');

      // 6) user_preferences
      await db.upsertPreference('selected_city', 'İstanbul');
      expect(await db.getPreference('selected_city'), 'İstanbul');
    });
  });

  group('Faz 1 — Tek Cam Kurulum Kartı, Anlık Tema, Kalıcılık ve 5 Sekmeli Yüzen Kabuk',
      () {
    testWidgets(
      'Tek cam kurulum ekranı tamamlanır, bayrak şifreli depoya yazılır ve yeniden başlatmada doğrudan ana kabuğa açılır',
      (WidgetTester tester) async {
        final InMemorySecureStore secureStore = InMemorySecureStore();
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _FakeLocationPermissionHandler fakeLocation =
            _FakeLocationPermissionHandler(LocationRequestOutcome.granted);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              locationPermissionHandlerProvider.overrideWithValue(fakeLocation),
              deviceLocationServiceProvider
                  .overrideWithValue(_StubDeviceLocationService()),
              initialThemeModeProvider.overrideWithValue(ThemeMode.light),
              initialOnboardingCompletedProvider.overrideWithValue(false),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Tek çerçevesiz cam kurulum kartı & anlık Aydınlık/Karanlık tema geçişi
        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('onboarding_setup_card')),
          findsOneWidget,
        );
        expect(find.text('Huzurlu bir başlangıç.'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('theme_option_dark')));
        await tester.pumpAndSettle();

        final MaterialApp appAfterDark =
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(appAfterDark.themeMode, ThemeMode.dark);
        expect(
          await SecurePrefs(secureStore).getThemeMode(),
          ThemeMode.dark,
        );

        // İsteğe bağlı isim girişi
        await tester.enterText(
          find.byKey(const ValueKey<String>('onboarding_name_field')),
          'Ali',
        );
        await tester.pumpAndSettle();

        // İsteğe bağlı konum izni butonu çalışır
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_location_button')),
        );
        await tester.pumpAndSettle();
        expect(fakeLocation.callCount, 1);

        // 81 il seçicisini aç ve Ankara'yı seç
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_city_selector')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('city_search_field')),
          'Ankara',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('city_item_6')));
        await tester.pumpAndSettle();
        expect(find.text('Ankara'), findsOneWidget);

        final Finder startBtn =
            find.byKey(const ValueKey<String>('onboarding_complete_button'));
        await tester.ensureVisible(startBtn);
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        // Ana kabuğa geçildi ve şifreli depoya kalıcı yazıldı
        expect(find.byType(MainShell), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);

        final SecurePrefs prefs = SecurePrefs(secureStore);
        expect(await prefs.isOnboardingCompleted(), isTrue);
        expect(await prefs.getSelectedCity(), 'Ankara');

        // Uygulama yeniden başlatma simülasyonu: aynı şifreli depodan bootstrap
        final BootstrapPrefs restarted = await prefs.loadBootstrap();
        expect(restarted.onboardingCompleted, isTrue);
        expect(restarted.themeMode, ThemeMode.dark);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('restarted_scope'),
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              initialThemeModeProvider.overrideWithValue(restarted.themeMode),
              initialOnboardingCompletedProvider
                  .overrideWithValue(restarted.onboardingCompleted),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Doğrudan 5 sekmeli ana kabuğa açılır ve Karanlık tema korunur
        expect(find.byType(MainShell), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);
        final MaterialApp restartedApp =
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(restartedApp.themeMode, ThemeMode.dark);
      },
    );

    testWidgets(
      '5 sekmeli yüzen alt menü (Kıble merkezde) ve üst cam aksiyonlar sorunsuz çalışır',
      (WidgetTester tester) async {
        final InMemorySecureStore secureStore = InMemorySecureStore();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              initialThemeModeProvider.overrideWithValue(ThemeMode.light),
              initialOnboardingCompletedProvider.overrideWithValue(true),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 5 alt sekmenin varlığı (Vakit, Keşfet, Kıble, Oyunlar, İbadet)
        expect(
          find.byKey(const ValueKey<String>('main_bottom_nav')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('main_indexed_stack')),
          findsOneWidget,
        );
        for (int i = 0; i < 5; i++) {
          expect(
            find.byKey(ValueKey<String>('bottom_nav_item_$i')),
            findsOneWidget,
          );
        }

        expect(
          find.byKey(const ValueKey<String>('tab_vakit')),
          findsOneWidget,
        );

        // Keşfet -> Günün Kıssası Hero + 2×2 Bento (`Tefekkür & Hâl` açılır)
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_1')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('explore_hub_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('explore_daily_story_hero')),
          findsOneWidget,
        );
        final Finder reflectionCard =
            find.byKey(const ValueKey<String>('explore_bento_reflection'));
        await tester.ensureVisible(reflectionCard);
        await tester.pumpAndSettle();
        await tester.tap(reflectionCard);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('explore_view_reflection')),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Kıble (Merkez sekme)
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_2')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('qibla_mosques_segmented')),
          findsOneWidget,
        );

        // Oyunlar
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_3')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('games_hub_screen')),
          findsOneWidget,
        );

        // İbadet
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_4')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('worship_hub_screen')),
          findsOneWidget,
        );

        // Vakit sekmesine dön ve üst cam Ayarlar butonuyla anlık tema geçişi yap
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_0')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('quick_action_settings')));
        await tester.pumpAndSettle();
        expect(find.text('Görünüm Teması'), findsOneWidget);

        await tester.tap(find.text('Karanlık'));
        await tester.pumpAndSettle();
        final MaterialApp appAfterSwitch =
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(appAfterSwitch.themeMode, ThemeMode.dark);
      },
    );
  });
}
