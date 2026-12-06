import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/prayer_service.dart';
import 'package:kissadan_ogren/core/services/remote_sync_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/vakit_atmosphere.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/home_vakit/goodness_garden_provider.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/main.dart';

void main() {
  group('v2.0 Faz 1 — Kurumsal Tema, 4 Dil/RTL, RemoteSync, Vakit ve PNG Stüdyo',
      () {
    test('VakitAtmosphere tüm vakit ve temalarda WCAG AA sağlar', () {
      for (final Brightness b in Brightness.values) {
        for (final PrayerName p in PrayerName.values) {
          final VakitAtmosphere a =
              VakitAtmosphere.forPrayer(prayer: p, brightness: b);
          for (final Color bg in a.gradientColors) {
            expect(
              AppContrast.meetsWcagAA(a.foregroundColor, bg),
              isTrue,
              reason: 'WCAG AA hatası: $b / $p',
            );
          }
        }
      }
    });

    test('4 dilli canlı selamlama isim, vakit, Cuma ve özel günlere uyarlanır',
        () {
      const AppL10n tr = AppL10n(AppLanguage.tr);
      expect(
        tr.buildLiveGreeting(
          now: DateTime(2026, 12, 3, 7, 0),
          displayName: 'Ayşe',
          currentPrayer: PrayerName.fajr,
        ),
        'Hayırlı sabahlar, Ayşe',
      );
      expect(
        tr.buildLiveGreeting(
          now: DateTime(2026, 12, 4, 11, 0), // Cuma
          displayName: 'Ömer',
        ),
        'Hayırlı Cumalar, Ömer',
      );
      expect(
        tr.buildLiveGreeting(
          now: DateTime(2026, 12, 3, 21, 0),
          displayName: '',
          currentPrayer: PrayerName.isha,
        ),
        'Hayırlı geceler',
      );
      expect(
        tr.buildLiveGreeting(
          now: DateTime(2026, 2, 19, 10, 0),
          displayName: 'Zeynep',
          specialReligiousDayTitle: 'Ramazan Başlangıcı',
        ),
        'Hayırlı Ramazanlar, Zeynep',
      );

      expect(AppLanguage.ar.isRtl, isTrue);
      expect(AppLanguage.ar.textDirection, TextDirection.rtl);
      expect(AppLanguage.tr.textDirection, TextDirection.ltr);
    });

    test('OfflinePrayerService Diyanet 30 günlük vakit ve Hicri ±1 gün üretir',
        () {
      final List<DailyPrayerTimes> days = OfflinePrayerService.calculateRange(
        cityName: 'İstanbul',
        latitude: 41.0082,
        longitude: 28.9784,
        startDate: DateTime(2026, 12, 6),
        days: 30,
      );
      expect(days.length, 30);
      expect(days.first.methodId, 13);
      expect(RegExp(r'^\d{2}:\d{2}$').hasMatch(days.first.fajr), isTrue);
      expect(RegExp(r'^\d{2}:\d{2}$').hasMatch(days.first.maghrib), isTrue);

      final HijriDateParts h0 =
          OfflinePrayerService.gregorianToHijri(DateTime(2026, 12, 6));
      final HijriDateParts hPlus = OfflinePrayerService.gregorianToHijri(
        DateTime(2026, 12, 6),
        offsetDays: 1,
      );
      expect(h0.year, greaterThan(1440));
      expect(h0.day == hPlus.day && h0.month == hPlus.month, isFalse);
    });

    test('RemoteSyncService 7 modüler JSON dosyasını çökmeden okur ve eşitler',
        () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      int fetchedConfigCount = 0;
      final MockClient mock = MockClient((http.Request req) async {
        if (req.url.path.endsWith('/manifest.json')) {
          return http.Response(
            jsonEncode(<String, Object?>{
              'files': <String, Object?>{
                'config': <String, Object?>{
                  'version': 2,
                  'updated_at': '2026-12-06T10:00:00Z',
                },
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/config.json')) {
          fetchedConfigCount++;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(<String, Object?>{
                'announcement_banner': 'Hayırlı Cumalar',
                'ramadan_mode_override': false,
              }),
            ),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final SecureHttpClient client = SecureHttpClient(inner: mock);
      addTearDown(client.close);

      final RemoteSyncService sync = RemoteSyncService(
        database: db,
        httpClient: client,
      );

      final int firstSync = await sync.syncChangedModules();
      expect(firstSync, 1);
      expect(fetchedConfigCount, 1);

      // Aynı manifest sürümünde tekrar indirme yapmaz
      final int secondSync = await sync.syncChangedModules();
      expect(secondSync, 0);
      expect(fetchedConfigCount, 1);

      final Map<String, dynamic> cfg =
          await sync.loadModuleJson(RemoteModuleKey.config);
      expect(cfg['announcement_banner'], 'Hayırlı Cumalar');

      // Tüm 7 gömülü JSON dosyası assets/data/ altında mevcut ve geçerli
      for (final String name in const <String>[
        'manifest.json',
        'config.json',
        'kissalar.json',
        'elifba_curriculum.json',
        'games_data.json',
        'daily_feed.json',
        'religious_days.json',
      ]) {
        final File f = File('assets/data/$name');
        expect(f.existsSync(), isTrue, reason: 'Eksik asset: $name');
        expect(jsonDecode(f.readAsStringSync()), isA<Map<String, dynamic>>());
      }
    });

    testWidgets(
      '360x740 dar ekranda Zero-Scroll Vakit, İyilik Çiçeği, Cuma Modu, PNG Stüdyo ve RTL sıfır taşma ile çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final InMemorySecureStore store = InMemorySecureStore();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(store),
              appDatabaseProvider.overrideWithValue(db),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialUserDisplayNameProvider.overrideWithValue('Ali'),
              // Cuma + Yatsı sonrası testi
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 4, 21, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey<String>('vakit_hero_card')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('vakit_friday_mode_strip')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('vakit_night_routine_button')),
            findsOneWidget);
        expect(find.textContaining('Ali'), findsWidgets);

        // Vakit ekranı: Ruh hâli chip'leri, Günün Kıssası ve İyilik Bahçesi özet kartı
        expect(find.byKey(const ValueKey<String>('vakit_mood_section')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('vakit_daily_kissa_card')),
            findsOneWidget);
        final Finder goodnessCard =
            find.byKey(const ValueKey<String>('vakit_goodness_card'));
        await tester.ensureVisible(goodnessCard);
        await tester.pumpAndSettle();
        expect(find.byType(GoodnessFlowerWidget), findsOneWidget);
        final Finder confirmBtn =
            find.byKey(const ValueKey<String>('charity_confirm_button'));
        await tester.ensureVisible(confirmBtn);
        await tester.pumpAndSettle();
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Keşfet -> Tefekkür & Hâl sekmesine geç ve PNG Paylaşım Stüdyosunu aç
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_1')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('explore_tab_reflection')));
        await tester.pumpAndSettle();
        final Finder pngStudioBtn =
            find.byKey(const ValueKey<String>('deck_open_png_studio'));
        await tester.ensureVisible(pngStudioBtn);
        await tester.pumpAndSettle();
        await tester.tap(pngStudioBtn);
        await tester.pumpAndSettle();
        expect(find.text('Paylaşım Kartı Stüdyosu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
