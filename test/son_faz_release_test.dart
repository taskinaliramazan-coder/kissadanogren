import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/audio_player_service.dart';
import 'package:kissadan_ogren/core/config/ad_config.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/monetization/ad_slot.dart';
import 'package:kissadan_ogren/core/notifications/local_prayer_notification_service.dart';
import 'package:kissadan_ogren/core/notifications/social_notification_service.dart';
import 'package:kissadan_ogren/core/notifications/spark_fcm_service.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/prayer_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/namaz_ogren/namaz_ogren_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/goodness_garden_provider.dart';
import 'package:kissadan_ogren/features/library/yerli_rehber_screen.dart';
import 'package:kissadan_ogren/features/notes/besmele_defteri_screen.dart';
import 'package:kissadan_ogren/features/qibla/qibla_mosques_tab.dart';
import 'package:kissadan_ogren/features/surahs/surah_list_screen.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';
import 'package:kissadan_ogren/features/tools/goodness_garden_screen.dart';

class _SilentAudio implements ContentAudioService {
  @override
  void setOnCompleted(VoidCallback? callback) {}

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async =>
      AudioPlayMode.studioAudio;

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> stop() async {}
}

class _ThrowingFcmGateway implements SparkFcmGateway {
  @override
  Future<bool> ensureInitialized() async => throw StateError('No Firebase JSON');

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {}

  @override
  Future<void> subscribeToTopic(String topic) async {}

  @override
  Future<void> unsubscribeFromTopic(String topic) async {}

  @override
  void attachForegroundListener(LocalNotificationGateway localGateway) {}
}

void main() {
  group('Son Faz — 3D Varlıklar, 5 Modül, Güvenlik & Reklam Kilidi', () {
    test('Yerli & Milli Rehber 50+ tartışmasız Türk markasını ve pozitif kaynakları içerir', () {
      final File f = File('assets/data/library/yerli_rehber.json');
      expect(f.existsSync(), isTrue);
      final Map<String, dynamic> decoded =
          jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final List<dynamic> items = decoded['items'] as List<dynamic>;
      expect(items.length, greaterThanOrEqualTo(50));

      final Set<String> expected = <String>{
        'Torku',
        'Çaykur',
        'Tariş',
        'Fiskobirlik',
        'Eyüp Sabri Tuncer',
        'Evyap (Duru, Arko)',
        'Hayat Kimya (Bingo, Papia, Familia, Molfix, Molped)',
        'Arçelik',
        'Vestel',
        'Kütahya Porselen',
        'Paşabahçe',
        'LC Waikiki',
        'Koton',
        'Mavi',
        'Karaca',
      };
      final Set<String> actual = <String>{};
      for (final Object? raw in items) {
        final Map<String, dynamic> m = raw! as Map<String, dynamic>;
        actual.add(m['brandName'].toString());
        expect(m['badge'], 'Yerli & Milli');
        expect(m['websiteOrSource'].toString(), startsWith('https://'));
      }
      expect(actual, containsAll(expected));

      final String text = f.readAsStringSync().toLowerCase();
      expect(text, isNot(contains('boykot')));
      expect(text, isNot(contains('alınamaz')));
      expect(text, isNot(contains('kara liste')));
    });

    test('Namaz 4-ses dinamik eşleştirme mevcut sesleri bağlar, gelecekteki selam sesini otomatik açar', () {
      final Map<String, String> current = resolveNamazStepAudioMap(<String>[
        'assets/audio/namaz/01_iftitah_tekbiri.mp3',
        'assets/audio/namaz/05_ruku_tesbihi.mp3',
        'assets/audio/namaz/06_kavme_tesmi.mp3',
        'assets/audio/namaz/07_secde_tesbihi.mp3',
        'assets/images/garden/stage_1.webp',
      ]);
      expect(current.keys, containsAll(<String>['iftitah', 'ruku', 'kavme', 'secde']));
      expect(current.containsKey('kiyam'), isFalse);
      expect(current.containsKey('celse'), isFalse);
      expect(current.containsKey('kade'), isFalse);
      expect(current.containsKey('selam'), isFalse);

      // İleride `selam.ogg` eklenirse otomatik eşlenir
      final Map<String, String> withSelam = resolveNamazStepAudioMap(<String>[
        ...current.values,
        'assets/audio/namaz/08_selam.ogg',
      ]);
      expect(withSelam['selam'], 'assets/audio/namaz/08_selam.ogg');
    });

    test('7 evreli zeytin ağacı eşikleri ve hasat/yeni fidan döngüsü doğru çalışır', () async {
      expect(OliveGrowthStage.fromPoints(0), OliveGrowthStage.seed);
      expect(OliveGrowthStage.fromPoints(3), OliveGrowthStage.seed);
      expect(OliveGrowthStage.fromPoints(4), OliveGrowthStage.germination);
      expect(OliveGrowthStage.fromPoints(8), OliveGrowthStage.sprout);
      expect(OliveGrowthStage.fromPoints(13), OliveGrowthStage.sapling);
      expect(OliveGrowthStage.fromPoints(19), OliveGrowthStage.youngTree);
      expect(OliveGrowthStage.fromPoints(26), OliveGrowthStage.blossom);
      expect(OliveGrowthStage.fromPoints(33), OliveGrowthStage.fruiting);
      expect(OliveGrowthStage.fromPoints(42), OliveGrowthStage.fruiting);

      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final ProviderContainer container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await container
          .read(goodnessGardenProvider.notifier)
          .awardWaterDrop(drops: 35, reason: 'Seri İyilik');
      expect(container.read(goodnessGardenProvider).oliveStage,
          OliveGrowthStage.fruiting);
      expect(container.read(goodnessGardenProvider).canHarvestTree, isTrue);

      final bool harvested =
          await container.read(goodnessGardenProvider.notifier).harvestAndPlantNew();
      expect(harvested, isTrue);
      final GoodnessGardenState after = container.read(goodnessGardenProvider);
      expect(after.harvestedTrees.length, 1);
      expect(after.activeTreePoints, 0);
      expect(after.oliveStage, OliveGrowthStage.seed);
    });

    test('6 kutsal/aile ekranında allowAds == false kilidi ve SDK-siz AdSlot kapalıdır', () {
      expect(KuranScreen.allowAds, isFalse);
      expect(NamazRukunlariScreen.allowAds, isFalse);
      expect(QiblaScreen.allowAds, isFalse);
      expect(TesbihScreen.allowAds, isFalse);
      expect(BesmeleDefteriScreen.allowAds, isFalse);
      expect(MinikCinarlarScreen.allowAds, isFalse);

      const RemoteAdConfig remoteOn = RemoteAdConfig(adsEnabled: true);
      expect(
        remoteOn.allowsSlot(
          zone: AdPolicyZone.gamesHubFooter,
          screenAllowsAds: true,
        ),
        isFalse,
      );
      expect(
        remoteOn.allowsSlot(
          zone: AdPolicyZone.quranReadingOrAudio,
          screenAllowsAds: false,
        ),
        isFalse,
      );
    });

    test('SocialNotificationService google-services.json yokken asla çökmez', () async {
      final SocialNotificationService svc =
          SocialNotificationService(_ThrowingFcmGateway());
      expect(await svc.safeInitialize(), isFalse);
      expect(
        await svc.syncNewReleasesTopic(enabled: true),
        SparkFcmStatus.notConfigured,
      );
    });

    test('Diyanet varsayılan kalibrasyonu ve bölgesel dil yöntemleri doğru hesaplanır', () {
      expect(
        PrayerCalculationMethod.defaultForLanguage('tr'),
        PrayerCalculationMethod.diyanet,
      );
      expect(
        PrayerCalculationMethod.defaultForLanguage('ar'),
        PrayerCalculationMethod.ummAlQura,
      );
      expect(
        PrayerCalculationMethod.defaultForLanguage('de'),
        PrayerCalculationMethod.mwl,
      );
      final diyanet = OfflinePrayerService.calculateDay(
        cityName: 'Niğde',
        latitude: 37.9667,
        longitude: 34.6833,
        date: DateTime(2026, 12, 7),
        method: PrayerCalculationMethod.diyanet,
      );
      final umm = OfflinePrayerService.calculateDay(
        cityName: 'Makkah',
        latitude: 21.4225,
        longitude: 39.8262,
        date: DateTime(2026, 12, 7),
        utcOffsetHours: 3.0,
        method: PrayerCalculationMethod.ummAlQura,
      );
      int toMin(String hhmm) {
        final List<String> p = hhmm.split(':');
        return int.parse(p[0]) * 60 + int.parse(p[1]);
      }

      expect(toMin(diyanet.fajr), lessThan(toMin(diyanet.sunrise)));
      expect(toMin(diyanet.maghrib), lessThan(toMin(diyanet.isha)));
      expect(
        toMin(umm.isha) - toMin(umm.maghrib),
        inInclusiveRange(89, 91),
      );
    });

    testWidgets('Besmele Defteri otomatik Arapça Besmele ile not ekler, sabitler ve arar', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const BesmeleDefteriScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('besmele_new_note_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('besmele_editor_header')), findsOneWidget);
      expect(find.text(kBesmeleArabic), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey<String>('besmele_title_input')),
        'Cuma Hutbesi',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('besmele_body_input')),
        'Merhamet ve emanet üzerine kısa not.',
      );
      await tester.tap(find.byKey(const ValueKey<String>('besmele_save_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Cuma Hutbesi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Yerli & Milli Rehber arama ve sektör filtresi sorunsuz çalışır', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const YerliRehberScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Torku'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey<String>('yerli_search_field')),
        'Paşabahçe',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('yerli_brand_yr_11_pasabahce')),
        findsOneWidget,
      );
      expect(find.text('Torku'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('3D Namaz ekranı, İyilik Bahçesi ve Kısa/Uzun Tesbihat taşmasız açılır', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final overrides = [
        appDatabaseProvider.overrideWithValue(db),
        contentAudioServiceProvider.overrideWithValue(_SilentAudio()),
      ];

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('sf_namaz'),
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const NamazOgrenScreen(initialTab: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Şâfiî farkı açılır
      await tester.tap(find.byKey(const ValueKey<String>('namaz_shafii_info_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('namaz_shafii_note_box')), findsOneWidget);
      // 2. adım (Kıyam) ses dosyası olmadığı için oynatıcı çubuğu göstermez
      await tester.tap(find.byKey(const ValueKey<String>('namaz_step_chip_kiyam')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('namaz_audio_bar_kiyam')), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('sf_garden'),
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const GoodnessGardenScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('olive_tree_3d_widget')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('sf_tasbih'),
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: TasbihHubScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tasbih_toggle_filters_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tasbih_mode_long')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tasbih_long_long_ayetel_kursi')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
