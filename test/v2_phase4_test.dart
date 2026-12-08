import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/audio_player_service.dart';
import 'package:kissadan_ogren/core/config/ad_config.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/ad_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'package:kissadan_ogren/features/games/elifba/elifba_screen.dart';
import 'package:kissadan_ogren/features/games/elifba/pronunciation_evaluator.dart';
import 'package:kissadan_ogren/features/games/games_hub_screen.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/namaz_ogren/namaz_ogren_screen.dart';
import 'package:kissadan_ogren/features/games/quiz_tabu/quiz_tabu_hub_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';

class _NoOpAudioService implements ContentAudioService {
  @override
  void setOnCompleted(VoidCallback? callback) {}

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async =>
      AudioPlayMode.deviceTts;

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  group('v2.0 Faz 4 — 7 Modüllü Oyun Merkezi, Kapalı AdMob ve Güvenlik QA', () {
    test(
      'Alpha kuralı: AdConfig.adsEnabled=false, manifestte AD_ID yok ve çocuk/ibadet bölgeleri daima reklamsız kilitli',
      () async {
        expect(AdConfig.adsEnabled, isFalse);

        final String manifest =
            File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
        expect(manifest, isNot(contains('AD_ID')));
        expect(manifest, isNot(contains('com.google.android.gms.ads')));

        final String pubspec = File('pubspec.yaml').readAsStringSync();
        expect(pubspec, isNot(contains('google_mobile_ads')));
        expect(File('ASSETS_CHECKLIST.md').existsSync(), isTrue);

        // Alpha'da tüm reklam çağrıları kapalıdır
        final AdService alphaSvc = AdService();
        expect(alphaSvc.canShowBanner(AdPolicyZone.gamesHubFooter), isFalse);
        expect(
          alphaSvc.canShowInterstitial(AdPolicyZone.adultGameRoundEnd),
          isFalse,
        );
        expect(
          await alphaSvc.requestUmpConsentIfRequired(),
          UmpConsentStatus.disabled,
        );

        // İleride adsEnabled=true açılsa bile çocuk & ibadet bölgeleri ASLA açılmaz
        final AdService simulatedEnabled = AdService(adsEnabledOverride: true);
        for (final AdPolicyZone protected in const <AdPolicyZone>[
          AdPolicyZone.kidsCorner,
          AdPolicyZone.elifbaActiveLesson,
          AdPolicyZone.quranReadingOrAudio,
          AdPolicyZone.kissaReadingOrAudio,
          AdPolicyZone.tasbihAndTesbihat,
          AdPolicyZone.sukunetMode,
          AdPolicyZone.alarmScreen,
        ]) {
          expect(simulatedEnabled.canShowBanner(protected), isFalse);
          expect(simulatedEnabled.canShowInterstitial(protected), isFalse);
          expect(simulatedEnabled.canShowRewarded(protected), isFalse);
        }

        // Yetişkin oyun tur sonu 300sn (5dk) soğuma kuralı çalışır
        final DateTime t0 = DateTime(2026, 12, 6, 14, 0, 0);
        expect(
          await simulatedEnabled.showInterstitialIfAllowed(
            AdPolicyZone.adultGameRoundEnd,
            now: t0,
          ),
          isTrue,
        );
        expect(
          simulatedEnabled.canShowInterstitial(
            AdPolicyZone.adultGameRoundEnd,
            now: t0.add(const Duration(seconds: 120)),
          ),
          isFalse,
        );
        expect(
          simulatedEnabled.canShowInterstitial(
            AdPolicyZone.adultGameRoundEnd,
            now: t0.add(const Duration(seconds: 301)),
          ),
          isTrue,
        );
      },
    );

    test('PronunciationEvaluator soyut arayüzü gelecek mikrofon geçişine hazırdır',
        () async {
      const PronunciationEvaluator evaluator =
          ManualCardPronunciationEvaluator();
      final PronunciationEvaluation res = await evaluator.evaluateLetter(
        letterId: 'elif',
        expectedPhonetic: 'Elif',
      );
      expect(res.isAccepted, isTrue);
      expect(res.confidence, 1.0);
      expect(res.feedback, contains('Elif'));
    });

    testWidgets(
      'GamesHubScreen (tekrarsız 5 İlim Oyunu) dar 360px ekranda çift başlık ve Akademi sekmesi olmadan açılır',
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
              contentAudioServiceProvider.overrideWithValue(_NoOpAudioService()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: GamesHubScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Akademi/Oyunlar ikili sekmesi ve tekrarlı modüller kaldırıldı
        expect(find.byKey(const ValueKey<String>('games_hub_segmented')),
            findsNothing);
        expect(find.byKey(const ValueKey<String>('game_card_elifba')),
            findsNothing);
        expect(find.byKey(const ValueKey<String>('game_card_namaz')),
            findsNothing);
        expect(find.byKey(const ValueKey<String>('game_card_dinimi')),
            findsNothing);

        // Doğrudan 5 İlim Oyunu açılır
        expect(find.byKey(const ValueKey<String>('game_card_ludo')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('game_card_taboo')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('game_card_history')),
            findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('game_card_kids')),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const ValueKey<String>('game_card_quiz')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('game_card_kids')),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Elif-Ba (büyüyen Mushaf yolu), Dinimi Öğreniyorum, Minik Kâşifler ve Namaz Öğren taşmasız çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final overrides = [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          contentAudioServiceProvider.overrideWithValue(_NoOpAudioService()),
        ];

        // 1) Elif-Ba
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_elifba'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ElifbaScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('elifba_mushaf_progress')),
            findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('elifba_mark_practiced')));
        await tester.pumpAndSettle();
        expect(find.text('Pekiştirildi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2) Dinimi Öğreniyorum
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_dinimi'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DinimiOgreniyorumScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('dinimi_ogreniyorum_screen')),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3) Çocuk Oyunları (Minik Kâşifler)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_kids'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const KidsCornerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('%100 Reklamsız'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('kids_tab_abdest')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('kids_abdest_step_0')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 4) Namaz Öğren (4 üst hap + Erkek/Kadın geçişi)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_namaz'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const NamazOgrenScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final Finder namazPill1 = find.byKey(const ValueKey<String>('namaz_pill_1'));
        await tester.ensureVisible(namazPill1);
        await tester.pumpAndSettle();
        await tester.tap(namazPill1);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kadın'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Hanımlar için'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bilgili Kızma Birader (Bot modu), Dini Tarih Yolculuğu ve Bilgi Yarışması / Tabu taşmasız çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final overrides = [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ];

        // 5) Bilgili Kızma Birader
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_ludo'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LudoGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 Oyuncu + 3 Bot'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('ludo_board_canvas')),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        // 6) Dini Tarih Yolculuğu
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_history'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HistoryJourneyScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('history_journey_screen')),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        // 7) Bağımsız Bilgi Yarışması (Tabu ile üst üste binmez)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('p4_quiz'),
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const QuizTabuHubScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('launch_islamic_taboo_tile')),
            findsNothing);
        expect(find.byKey(const ValueKey<String>('quiz_opt_0')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
