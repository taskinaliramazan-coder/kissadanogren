import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/config/feature_flags.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/islamic_pattern_painter.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/core/widgets/brand_logo.dart';
import 'package:kissadan_ogren/features/calendar_leaf/calendar_leaf_provider.dart';
import 'package:kissadan_ogren/features/calendar_leaf/tear_off_calendar_card.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_provider.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_repository.dart';
import 'package:kissadan_ogren/features/daily_content/semantic_search_engine.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/features/streak/spiritual_streak_provider.dart';
import 'package:kissadan_ogren/features/taboo/taboo_game_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_models.dart';

class _StringBundle extends CachingAssetBundle {
  _StringBundle(this._files);
  final Map<String, String> _files;

  @override
  Future<ByteData> load(String key) async {
    final String? content = _files[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final String? content = _files[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    return content;
  }
}

void main() {
  group('Faz 6 — Altın Vurgu, Vakit Atmosferi, FeatureFlags ve Temiz Dil', () {
    test(
      'Mat pirinç, Newsreader + Plus Jakarta Sans ve tüm vakit atmosferleri WCAG AA sağlar',
      () {
        expect(AppColors.matteBrass, const Color(0xFF4F948A));
        expect(AppTheme.displayFontFamily, 'Plus Jakarta Sans');
        expect(AppTheme.bodyFontFamily, 'Plus Jakarta Sans');

        for (final Brightness brightness in Brightness.values) {
          for (final PrayerName prayer in PrayerName.values) {
            final PrayerAtmosphere atmos = PrayerAtmosphere.forPrayer(
              prayer: prayer,
              brightness: brightness,
            );
            for (final Color bg in atmos.gradientColors) {
              expect(
                AppContrast.meetsWcagAA(atmos.foregroundColor, bg),
                isTrue,
                reason:
                    'WCAG AA sağlanamadı: $brightness / $prayer ($bg)',
              );
            }
          }
        }
      },
    );

    test('FeatureFlags varsayılan olarak %100 ücretsiz ve reklamsız açıktır', () {
      const FeatureFlags flags = FeatureFlags();
      expect(flags.isMonetizationEnabled, isFalse);
      expect(flags.hasFullFreeAccess, isTrue);
      expect(flags.canAccessTabooDeck('core'), isTrue);
      expect(flags.canAccessTabooDeck('extra_prophets'), isTrue);
      expect(flags.canAccessThemePack('champagne'), isTrue);
    });

    test('Uygulama ekranlarında Yapay Zeka veya robotik etiket bulunmaz', () {
      final RegExp forbiddenLabels = RegExp(
        r'(Yapay Zeka|Otomatik üretildi|ChatGPT|OpenAI)',
        caseSensitive: false,
      );
      final Directory libDir = Directory('lib');
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String source = entity.readAsStringSync();
          expect(
            forbiddenLabels.hasMatch(source),
            isFalse,
            reason: 'Yasaklı etiket bulundu: ${entity.path}',
          );
        }
      }
    });
  });

  group('Faz 6 — Kıssa Tabu (105 Kart + Oyun Akışı)', () {
    test('islamic_taboo_cards.json >= 100 benzersiz kart ve 5 kategori içerir',
        () {
      final String raw =
          File(TabooDeckLoader.defaultAssetPath).readAsStringSync();
      final List<TabooCard> cards = TabooDeckLoader.parseJson(raw);
      expect(cards.length, greaterThanOrEqualTo(100));

      final Set<String> uniqueWords = cards.map((TabooCard c) => c.word).toSet();
      expect(uniqueWords.length, cards.length);

      final Set<String> categories =
          cards.map((TabooCard c) => c.category).toSet();
      expect(
        categories,
        containsAll(<String>[
          'Peygamberler',
          'Sahabeler',
          'İbadetler',
          'Kavramlar',
          'Kıssalar',
        ]),
      );

      for (final TabooCard card in cards) {
        expect(card.forbidden.length, 5);
      }
    });

    testWidgets(
      'TabooGameScreen kurulum, Doğru (+1), Tabu (-1), 3 Pas ve bitiş ekranını 360px 1.30x altında taşmasız oynatır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final String tabooJson =
            File(TabooDeckLoader.defaultAssetPath).readAsStringSync();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              contentAssetBundleProvider.overrideWithValue(
                _StringBundle(<String, String>{
                  TabooDeckLoader.defaultAssetPath: tabooJson,
                }),
              ),
            ],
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
              home: const TabooGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey<String>('taboo_setup_view')), findsOneWidget);

        // Oyunu başlat
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('taboo_start_button')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('taboo_start_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('taboo_playing_view')),
          findsOneWidget,
        );

        // Doğru (+1) -> Takım A: 1
        await tester.tap(find.byKey(const ValueKey<String>('taboo_btn_correct')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Takım A: 1'), findsOneWidget);

        // Tabu (-1) -> Takım A: 0
        await tester.tap(find.byKey(const ValueKey<String>('taboo_btn_taboo')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Takım A: 0'), findsOneWidget);

        // 3 Pas hakkını kullan -> 0 kalınca devre dışı olur
        for (int i = 0; i < 3; i++) {
          await tester.tap(find.byKey(const ValueKey<String>('taboo_btn_pass')));
          await tester.pumpAndSettle();
        }
        expect(find.text('Pas (0)'), findsOneWidget);
        final ButtonStyleButton passBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const ValueKey<String>('taboo_btn_pass')),
        );
        expect(passBtn.onPressed, isNull);

        // Oyunu bitir -> Kazanan/Sonuç ekranı açılır
        await tester
            .tap(find.byKey(const ValueKey<String>('taboo_end_game_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('taboo_game_over_view')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Faz 6 — Yırtmalı Takvim Yaprağı, Saklanan Yapraklar & Manevi Seri', () {
    testWidgets(
      'TearOffCalendarCard 3D arka yüz çevirme, Saklanan Yapraklar ve yaprak yırtma serisini Drift’te kalıcı saklar',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        final String fallbackJson =
            File('assets/data/fallback_content.json').readAsStringSync();
        final String semanticJson =
            File('assets/data/semantic_index.json').readAsStringSync();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAssetBundleProvider.overrideWithValue(
                _StringBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath: fallbackJson,
                  SemanticContentIndex.defaultAssetPath: semanticJson,
                }),
              ),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 14, 0)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TearOffCalendarCard(cityName: 'İstanbul'),
                      SizedBox(height: 16),
                      SpiritualStreakCard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(BrandLogo), findsWidgets);
        expect(find.text('03'), findsOneWidget);

        // 1) 3D Arka Yüzü Çevir -> Günün Kıssası & Ayeti görünür
        await tester.tap(find.byKey(const ValueKey<String>('calendar_flip_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('calendar_back_face')),
          findsOneWidget,
        );

        // 2) Yaprağı Sakla -> Drift'e kalıcı yazılır
        await tester
            .tap(find.byKey(const ValueKey<String>('calendar_save_leaf_button')));
        await tester.pumpAndSettle();
        final String? savedRaw =
            await db.getPreference(SavedCalendarLeavesController.prefKey);
        expect(savedRaw, isNotNull);
        expect(savedRaw, contains('2026-12-03'));

        // 3) Yaprağı Yırt -> sıradaki güne (04) geçer ve Manevi Seri Drift'e yazılır
        final Finder tearBtn = find.byKey(
          const ValueKey<String>('calendar_tear_next_button'),
        );
        await tester.ensureVisible(tearBtn);
        await tester.pumpAndSettle();
        await tester.tap(tearBtn);
        await tester.pumpAndSettle();
        expect(find.text('04'), findsOneWidget);

        final String? streakRaw =
            await db.getPreference(SpiritualStreakController.prefKey);
        expect(streakRaw, isNotNull);
        expect(streakRaw, contains('"currentStreak":1'));
        expect(streakRaw, contains('"totalTornLeaves":1'));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
