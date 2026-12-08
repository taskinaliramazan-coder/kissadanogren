import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/audio_player_service.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/kissa/kissa_library_screen.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/quran/quran_repository.dart';
import 'package:kissadan_ogren/features/quran/surah_reader_screen.dart';
import 'package:kissadan_ogren/features/surahs/surah_list_screen.dart';
import 'package:kissadan_ogren/features/tasbih/esmaul_husna_data.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';
import 'package:kissadan_ogren/main.dart';

class _FakeAudioService implements ContentAudioService {
  VoidCallback? _onCompleted;
  double lastSpeed = 1.0;
  bool paused = false;
  int playCount = 0;

  @override
  void setOnCompleted(VoidCallback? callback) => _onCompleted = callback;

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async {
    playCount++;
    paused = false;
    return AudioPlayMode.studioAudio;
  }

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<void> setSpeed(double speed) async => lastSpeed = speed;

  @override
  Future<void> stop() async {
    paused = false;
    _onCompleted?.call();
  }
}

void main() {
  group('v2.0 Faz 2 — Kıssa Kütüphanesi, 114 Sure Kur’an, Mini Oynatıcı & Taşlı Tesbih',
      () {
    test('Sureler ekranı sıfır dış Diyanet/web yönlendirmesi içerir', () {
      final String surahCode =
          File('lib/features/surahs/surah_list_screen.dart').readAsStringSync();
      expect(surahCode, isNot(contains('kuran.diyanet.gov.tr')));
      expect(surahCode, isNot(contains('launchUrl')));
      expect(kAllSurahs.length, 114);
      expect(kEsmaulHusna99.length, 99);
    });

    testWidgets(
      '114 Sure doğrudan uygulama içinde açılır, 30 Cüz Hatim kaydedilir ve Mini Oynatıcı sekmeler arası kalır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _FakeAudioService fakeAudio = _FakeAudioService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              appDatabaseProvider.overrideWithValue(db),
              contentAudioServiceProvider.overrideWithValue(fakeAudio),
              initialOnboardingCompletedProvider.overrideWithValue(true),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // İbadet -> Kur'an-ı Kerim Bento kartından 114 sure listesini aç
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_4')));
        await tester.pumpAndSettle();
        final Finder quranCard =
            find.byKey(const ValueKey<String>('worship_card_quran'));
        await tester.ensureVisible(quranCard);
        await tester.pumpAndSettle();
        await tester.tap(quranCard);
        await tester.pumpAndSettle();

        // 30 Cüz Hatim Takibini açıp 1. cüzü işaretle
        await tester
            .tap(find.byKey(const ValueKey<String>('quran_hatim_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('hatim_juz_1')));
        await tester.pumpAndSettle();
        expect(find.text('1 / 30 cüz tamamlandı'), findsOneWidget);
        Navigator.of(tester.element(find.text('1 / 30 cüz tamamlandı'))).pop();
        await tester.pumpAndSettle();

        // Fâtiha Suresine dokun → doğrudan uygulama içi SurahReaderScreen açılır
        await tester.tap(find.byKey(const ValueKey<String>('surah_item_1')));
        await tester.pumpAndSettle();
        expect(find.byType(SurahReaderScreen), findsOneWidget);
        expect(QuranReciter.values.length, greaterThanOrEqualTo(3));

        // 1. ayeti oynat ve geri dön → Kalıcı Mini Oynatıcı alt bar üstünde görünür
        await tester.tap(find.byKey(const ValueKey<String>('ayah_play_1')));
        await tester.pumpAndSettle();
        expect(fakeAudio.playCount, 1);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('persistent_mini_player')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kıssa Kütüphanesi Hâl Rehberi, 3 okuma modu, 3 Hisse, 2 mini test (Öğrenildi) ve Tefekkür Notu çalışır',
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
              contentAudioServiceProvider.overrideWithValue(_FakeAudioService()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: KissaLibraryScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tekrarlı ruh hâli şeridi Kıssa Kütüphanesi'nden kaldırılıp yalnızca Tefekkür & Hâl'e toplanmıştır
        expect(
          find.byKey(const ValueKey<String>('mood_chip_huzursuz')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey<String>('kissa_card_kissa_01')));
        await tester.pumpAndSettle();

        expect(find.byType(KissaReaderScreen), findsOneWidget);

        // Sepya moduna geç
        await tester.tap(find.byKey(const ValueKey<String>('reader_mode_sepia')));
        await tester.pumpAndSettle();

        final Finder hisseHeading = find.text('Bu Kıssadan 3 Hisse');
        await tester.scrollUntilVisible(
          hisseHeading,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(hisseHeading, findsOneWidget);

        // Ayrı ekranda açılan 2 mini soruyu doğru yanıtla → Öğrenildi rozeti belirir
        final Finder openQuiz =
            find.byKey(const ValueKey<String>('kissa_open_quiz_button'));
        await tester.scrollUntilVisible(
          openQuiz,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(openQuiz);
        await tester.pumpAndSettle();

        // Ayrı quiz ekranında metin gizlidir; QuizShuffleEngine ile karışan şıklardan doğrular seçilir
        final Finder finishBtn =
            find.byKey(const ValueKey<String>('kissa_quiz_finish_button'));
        for (int oi0 = 0; oi0 < 3; oi0++) {
          final Finder b0 = find.byKey(ValueKey<String>('kissa_quiz_0_$oi0'));
          if (b0.evaluate().isEmpty) continue;
          await tester.ensureVisible(b0);
          await tester.tap(b0);
          await tester.pumpAndSettle();
          for (int oi1 = 0; oi1 < 3; oi1++) {
            final Finder b1 = find.byKey(ValueKey<String>('kissa_quiz_1_$oi1'));
            if (b1.evaluate().isEmpty) continue;
            await tester.ensureVisible(b1);
            await tester.tap(b1);
            await tester.pumpAndSettle();
            final FilledButton btn = tester.widget<FilledButton>(finishBtn);
            if (btn.onPressed != null) break;
          }
          final FilledButton btn = tester.widget<FilledButton>(finishBtn);
          if (btn.onPressed != null) break;
        }
        await tester.ensureVisible(finishBtn);
        await tester.pumpAndSettle();
        await tester.tap(finishBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('kissa_learned_badge')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tesbih Hub: Zikir Taşları, eşzamanlı Sesli Tesbihat (üst oynatıcı + alt kayan taşlar) ve 99 Esma aktarımı çalışır',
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
              contentAudioServiceProvider.overrideWithValue(_FakeAudioService()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: TasbihHubScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Zikir taşlarına dokununca sayaç artar
        await tester.tap(find.byKey(const ValueKey<String>('sliding_beads_panel')));
        await tester.pumpAndSettle();
        expect(find.text('1'), findsWidgets);

        // Sesli Tesbihat sekmesi: üstte oynatıcı, altta sabit kayan taşlar
        await tester.tap(find.text('Sesli Tesbihat'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('voice_tesbihat_play_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('voice_tesbihat_sliding_beads')),
          findsOneWidget,
        );

        // 99 Esma sekmesi: tek dokunuşla Zikir Taşlarına aktar
        await tester.tap(find.text('99 Esma'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('esma_transfer_2')));
        await tester.pumpAndSettle();
        expect(find.text('Er-Rahmân'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
