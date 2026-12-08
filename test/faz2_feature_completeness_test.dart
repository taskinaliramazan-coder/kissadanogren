import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/sharing/share_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/appearance_provider.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/alarm/alarm_hub_screen.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/mosques/nearby_mosques_view.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/qibla/qibla_calculator.dart';
import 'package:kissadan_ogren/features/qibla/qibla_compass_view.dart';
import 'package:kissadan_ogren/features/qibla/qibla_provider.dart';
import 'package:kissadan_ogren/main.dart';

class _ControlledCompassSource implements CompassHeadingSource {
  final StreamController<CompassSample> controller =
      StreamController<CompassSample>.broadcast();

  @override
  Stream<CompassSample> watchHeading() => controller.stream;

  void emit(double heading) {
    controller.add(CompassSample(headingDegrees: heading));
  }

  Future<void> close() => controller.close();
}

class _CountingHaptic implements QiblaHapticFeedback {
  int alignedCount = 0;

  @override
  Future<void> onAligned() async {
    alignedCount++;
  }
}

class _RecordingShareService extends ContentShareService {
  final List<String> copied = <String>[];
  final List<({String text, String? subject})> shared =
      <({String text, String? subject})>[];

  @override
  Future<void> copyText(String text) async {
    copied.add(text);
  }

  @override
  Future<ShareOutcome> shareText({
    required String text,
    String? subject,
  }) async {
    shared.add((text: text, subject: subject));
    return ShareOutcome.shared;
  }
}

class _BlankTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    return MemoryImage(_kTransparentPng);
  }
}

final _kTransparentPng = Uri.parse(
  'data:image/png;base64,'
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
).data!.contentAsBytes();

void main() {
  group('Faz 2 — Seccadeli Kıble, Camiler, Cuma Mesajları, Paylaşım & 4 Dil', () {
    test('TR, EN, DE ve AR sözlüklerinde eksik veya boş çeviri anahtarı yoktur', () {
      for (final AppLanguage lang in AppLanguage.values) {
        final List<String> missing = AppL10n.missingKeysFor(lang);
        expect(
          missing,
          isEmpty,
          reason: '${lang.code} dilinde eksik anahtarlar: $missing',
        );
      }

      // 4 kategori × 4 dilde eksiksiz Cuma mesajı doğrulaması
      for (final FridayMessageCategory cat in FridayMessageCategory.values) {
        final List<CuratedFridayMessage> inCat = kCuratedFridayMessages
            .where((CuratedFridayMessage m) => m.category == cat)
            .toList();
        expect(inCat.length, greaterThanOrEqualTo(3));
        for (final CuratedFridayMessage msg in inCat) {
          for (final AppLanguage lang in AppLanguage.values) {
            expect(msg.titles[lang.code]?.trim().isNotEmpty, isTrue,
                reason: '${msg.id} başlık eksik: ${lang.code}');
            expect(msg.bodies[lang.code]?.trim().isNotEmpty, isTrue,
                reason: '${msg.id} gövde eksik: ${lang.code}');
          }
        }
      }
    });

    testWidgets(
      'Kıble ekranında mihrap kemerli/püsküllü seccade CustomPainter çalışır ve hizalanmada mediumImpact tetiklenir',
      (WidgetTester tester) async {
        final _ControlledCompassSource compass = _ControlledCompassSource();
        final _CountingHaptic haptic = _CountingHaptic();
        addTearDown(compass.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              compassHeadingSourceProvider.overrideWithValue(compass),
              qiblaHapticFeedbackProvider.overrideWithValue(haptic),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: QiblaCompassView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('qibla_prayer_rug_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('qibla_prayer_rug_painter')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('qibla_kaaba_medallion')),
          findsOneWidget,
        );

        // İstanbul için ±5° tolerans içinde Kıble açısını hizala -> mediumImpact + onay rozeti
        final double istanbulQibla = QiblaCalculator.calculateQiblaBearing(
          latitude: 41.0082,
          longitude: 28.9784,
        );
        compass.emit(istanbulQibla + 4.2);
        await tester.pumpAndSettle();

        expect(haptic.alignedCount, 1);
        expect(find.text('Kıbleye Hizalandı'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('qibla_distance_label')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Yakındaki Camiler ağ hatasında boş gri ekran yerine kılavuz ızgaralı harita ve anlaşılır durum kartı sunar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offline = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offline.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              secureHttpClientProvider.overrideWithValue(offline),
              osmTileProviderProvider.overrideWithValue(_BlankTileProvider()),
              initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: NearbyMosquesView()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('mosques_map_grid_backdrop')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('mosques_recenter_button')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('mosques_error_status_card')),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('mosques_error_status_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('mosques_error_retry_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('mosques_error_city_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Hazır Cuma Mesajları 4 kategori filtreler, kopyalar, paylaşır ve QuickShare ikonu 3 seçeneği açar (AR RTL 1.30x taşmasız)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final _RecordingShareService shareSvc = _RecordingShareService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              contentShareServiceProvider.overrideWithValue(shareSvc),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
              initialTextScaleProvider.overrideWithValue(AppTextScale.large),
            ],
            child: MaterialApp(
              locale: const Locale('ar', 'SA'),
              theme: AppTheme.buildLightTheme(isArabicUi: true),
              builder: (BuildContext context, Widget? child) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: const TextScaler.linear(1.30),
                    ),
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
              home: const FridayMessagesScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('friday_cards_pageview')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('friday_cat_shortConcise')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('friday_cat_withDua')),
          findsOneWidget,
        );

        // Desen seçici (`Geometrik`, `Hat Esintisi`, `Sade Işık`) canlı çalışır
        await tester.tap(
          find.byKey(const ValueKey<String>('friday_pattern_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('friday_pattern_calligraphy')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ambient_calligraphy_pattern')),
          findsOneWidget,
        );

        // Dualı kategorisine yatay kaydırarak filtrele
        final Finder duaCat =
            find.byKey(const ValueKey<String>('friday_cat_withDua'));
        await tester.ensureVisible(duaCat);
        await tester.pumpAndSettle();
        await tester.tap(duaCat);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('friday_msg_card_cuma_dua_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('friday_msg_card_cuma_short_1')),
          findsNothing,
        );

        // 3 net hap aksiyon: Kopyala · Paylaş · PNG Kaydet
        await tester.tap(
          find.byKey(const ValueKey<String>('friday_action_copy')),
        );
        await tester.pumpAndSettle();
        expect(shareSvc.copied.length, 1);

        // 2 sn'lik SnackBar kendiliğinden kapanınca Paylaş aksiyonuna dokun
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('friday_action_share')),
        );
        await tester.pumpAndSettle();
        expect(shareSvc.shared.length, 1);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('friday_action_png')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('friday_export_studio_sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('friday_ratio_4x5')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('friday_ratio_9x16')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Vakit ana ekranından Cuma Mesajları kolay erişim kartı ve Günün Kıssası paylaşım ikonu çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _RecordingShareService shareSvc = _RecordingShareService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              contentShareServiceProvider.overrideWithValue(shareSvc),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 6, 14, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('vakit_spiritual_pageview')),
        );
        await tester.pumpAndSettle();
        final Finder spiritualShare =
            find.byKey(const ValueKey<String>('vakit_spiritual_share_0'));
        await tester.tap(spiritualShare);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_share_copy')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey<String>('quick_share_copy')));
        await tester.pumpAndSettle();
        expect(shareSvc.copied.length, 1);

        final Finder fridayTile =
            find.byKey(const ValueKey<String>('vakit_friday_messages_card'));
        await tester.ensureVisible(fridayTile);
        await tester.pumpAndSettle();
        await tester.tap(fridayTile);
        await tester.pumpAndSettle();
        expect(find.byType(FridayMessagesScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Faz 2 Keşfet (Hero + 2×2 Bento), İbadet (Tesbih dairesel halka + 6 Bento + mat Ezan Alarmları) ve tüm yeni SVG dosyaları eksiksiz çalışır',
      (WidgetTester tester) async {
        // Tüm yeni Faz 2 SVG varlıkları diskte mevcuttur
        for (final String asset in const <String>[
          'assets/icons/seccade.svg',
          'assets/icons/kaaba.svg',
          'assets/icons/friday_cards.svg',
          'assets/icons/lantern.svg',
          'assets/icons/book_star.svg',
          'assets/icons/elifba_scroll.svg',
          'assets/icons/wudu_prayer.svg',
          'assets/icons/qada_check.svg',
          'assets/icons/zakat_scale.svg',
          'assets/icons/alarm_bell.svg',
        ]) {
          expect(File(asset).existsSync(), isTrue, reason: 'Eksik SVG: $asset');
        }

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
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialAppearanceProvider.overrideWithValue(
                const AppAppearanceState(
                  backgroundPattern: AppBackgroundPattern.geometric,
                ),
              ),
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 6, 14, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1) Keşfet sekmesi: filtreler + Günün Kıssası Hero + 2×2 Bento
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_1')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('explore_search_button')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_daily_story_hero')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_hero_share_icon')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_bento_friday')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_bento_reflection')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_bento_dinimi')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('explore_bento_elifba')),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2) İbadet sekmesi: Tesbih Hero + dairesel ilerleme halkası + 6 Bento
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_4')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('worship_hero_tasbih')),
            findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('worship_tasbih_progress_ring')),
          findsOneWidget,
        );
        for (final String k in const <String>[
          'worship_card_quran',
          'worship_card_wudu',
          'worship_card_qada',
          'worship_card_zakat',
          'worship_card_imsakiye',
          'worship_card_alarms',
        ]) {
          final Finder card = find.byKey(ValueKey<String>(k));
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          expect(card, findsOneWidget);
        }

        // Ezan Alarmları mat paletle açılır ve sıfır taşma ile çalışır
        await tester.tap(
          find.byKey(const ValueKey<String>('worship_card_alarms')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlarmHubScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
