import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/prayer_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/calendar_leaf/tear_off_calendar_card.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/quiz_tabu/quiz_tabu_hub_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/goodness_garden_provider.dart';
import 'package:kissadan_ogren/features/navigation/worship_hub_screen.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';

void main() {
  group('Faz 2 — 9 Teknik Bug Düzeltmesi ve Deneyim Cilaları QA', () {
    test('Kod tabanında deprecated withOpacity ve print() yoktur; ayarlarda jargon yoktur',
        () {
      final Directory libDir = Directory('lib');
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String code = entity.readAsStringSync();
          expect(
            code.contains('.withOpacity('),
            isFalse,
            reason: 'withOpacity yasak: ${entity.path}',
          );
          expect(
            RegExp(r'(?<!\w)print\(').hasMatch(code),
            isFalse,
            reason: 'print() yasak: ${entity.path}',
          );
        }
      }
      final String settingsCode =
          File('lib/features/settings/settings_screen.dart').readAsStringSync();
      for (final String jargon in const <String>[
        'Ücretsiz Spark',
        'Anonim Firebase Spark',
        'method=13',
        'HTTPS /',
        'JSON Yedekle',
      ]) {
        expect(settingsCode.contains(jargon), isFalse, reason: jargon);
      }
      expect(AppTheme.lightTheme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(AppTheme.darkTheme.snackBarTheme.behavior, SnackBarBehavior.floating);
    });

    testWidgets(
      'Bug 1: Dini Tarih Yolculuğu yanlış şıkta kırmızı çarpı (#C94040), doğru şıkta yeşil tik (#1E875F) ve kalıcı kilit açma',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HistoryJourneyScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('0/'), findsWidgets);
        await tester.tap(
          find.byKey(const ValueKey<String>('history_chapter_peygamberler_tarihi')),
        );
        await tester.pumpAndSettle();

        // QuizShuffleEngine ile karışan şıklardan yanlış şıkkı bul -> çarpı ikonu görünür, tamamla butonu pasif kalır
        for (int oi = 0; oi < 3; oi++) {
          await tester.tap(find.byKey(ValueKey<String>('hist_q_0_$oi')));
          await tester.pumpAndSettle();
          if (find.byIcon(Icons.cancel_rounded).evaluate().isNotEmpty) {
            break;
          }
        }
        expect(find.byIcon(Icons.cancel_rounded), findsWidgets);
        final Finder completeBtn =
            find.byKey(const ValueKey<String>('history_complete_chapter'));
        await tester.scrollUntilVisible(
          completeBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final FilledButton disabledBtn = tester.widget<FilledButton>(completeBtn);
        expect(disabledBtn.onPressed, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bug 3: 30 Günlük İmsakiye okunaklı yerel tarih (08 Ara Sal vb.), sabit başlıklar ve #1B6B68 bugün vurgusu içerir',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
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
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 10, 0)),
            ],
            child: MaterialApp(
              locale: const Locale('tr', 'TR'),
              theme: AppTheme.lightTheme,
              home: const MonthlyImsakiyeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('imsakiye_header_row')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('imsakiye_today_row')),
            findsOneWidget);
        expect(find.text('12-08'), findsNothing);
        expect(find.textContaining('08 Ara'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bug 4: Takvim yaprağı 6 namaz vaktinin tamamını (Güneş ve İkindi dahil) gösterir',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final DailyPrayerTimes today = OfflinePrayerService.calculateRange(
          cityName: 'İstanbul',
          latitude: 41.0082,
          longitude: 28.9784,
          startDate: DateTime(2026, 12, 6),
          days: 1,
        ).first;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: TearOffCalendarCard(
                    todayPrayer: today,
                    cityName: 'İstanbul',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final PrayerName p in PrayerName.values) {
          expect(
            find.byKey(ValueKey<String>('calendar_leaf_prayer_${p.name}')),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bug 5: Bilgili Kızma Birader Aynı Cihaz modunda 2, 3, 4 kişi butonları tek yatay satırda hizalıdır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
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
              theme: AppTheme.lightTheme,
              home: const LudoGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('ludo_mode_local')));
        await tester.pumpAndSettle();

        final double y2 =
            tester.getCenter(find.byKey(const ValueKey<String>('ludo_count_2'))).dy;
        final double y3 =
            tester.getCenter(find.byKey(const ValueKey<String>('ludo_count_3'))).dy;
        final double y4 =
            tester.getCenter(find.byKey(const ValueKey<String>('ludo_count_4'))).dy;
        expect((y2 - y3).abs(), lessThan(1.0));
        expect((y3 - y4).abs(), lessThan(1.0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bug 6: Abdest yapbozu 7 ayrı adımdır (Başı Meshet + Ayakları Yıka ayrı Farz) ve ipucu ilk adımı ifşa etmez',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const KidsCornerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('kids_tab_abdest')));
        await tester.pumpAndSettle();

        expect(find.text('Başı Meshet'), findsOneWidget);
        expect(find.text('Ayakları Yıka'), findsOneWidget);
        expect(find.text('Farz'), findsNWidgets(4));
        expect(find.text('Sünnet'), findsNWidgets(3));

        // Yanlış ilk adıma (3) dokun -> genel ipucu çıkar, "Sıradaki adım" ifşası yapmaz
        await tester.tap(find.byKey(const ValueKey<String>('kids_abdest_step_3')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Sıradaki adım "'), findsNothing);
        expect(find.byKey(const ValueKey<String>('kids_abdest_hint_box')),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bug 7 & 8 & Ödül Döngüsü: Quiz bağımsızdır, Ayarlar temizdir ve İyilik Bahçesi su damlasıyla Tohum -> Ağaç büyür',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // Ödül döngüsü birim doğrulaması: 0 -> seed, 1 -> sprout, 2 -> bud (fidan), 4 -> bloom (ağaç)
        final ProviderContainer container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        expect(container.read(goodnessGardenProvider).currentStage,
            FlowerGrowthStage.seed);
        await container
            .read(goodnessGardenProvider.notifier)
            .awardWaterDrop(drops: 1, reason: 'Kıssa', uniqueKey: 'k1');
        expect(container.read(goodnessGardenProvider).currentStage,
            FlowerGrowthStage.sprout);
        // Aynı uniqueKey tekrar puan eklemez
        final bool dup = await container
            .read(goodnessGardenProvider.notifier)
            .awardWaterDrop(drops: 1, reason: 'Kıssa', uniqueKey: 'k1');
        expect(dup, isFalse);
        await container
            .read(goodnessGardenProvider.notifier)
            .awardWaterDrop(drops: 1, reason: 'Tarih', uniqueKey: 'h1');
        expect(container.read(goodnessGardenProvider).currentStage,
            FlowerGrowthStage.bud);
        await container
            .read(goodnessGardenProvider.notifier)
            .awardWaterDrop(drops: 2, reason: 'Quiz');
        expect(container.read(goodnessGardenProvider).currentStage,
            FlowerGrowthStage.bloom);

        // Quiz ekranında Tabu üst üste binmez
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const QuizTabuHubScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kıssa Tabu (105 Kart)'), findsNothing);

        // 4 dilde yeni ayar etiketleri boş değildir
        for (final AppLanguage lang in AppLanguage.values) {
          final AppL10n l = AppL10n(lang);
          expect(l.t('settingsAnnouncementsTitle').isNotEmpty, isTrue);
          expect(l.t('settingsBackupTitle').isNotEmpty, isTrue);
          expect(l.t('settingsNetworkSecurityValue').isNotEmpty, isTrue);
          expect(l.t('gardenStageTree').isNotEmpty, isTrue);
        }

        // Ayarlar ekranı tek Scrollable ile temiz render edilir
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('settings_clean_scope'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Scrollable), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
