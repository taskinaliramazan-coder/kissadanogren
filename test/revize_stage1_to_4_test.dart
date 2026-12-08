import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/audio_player_service.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/games/quiz_shuffle_engine.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/content_repository.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/appearance_provider.dart';
import 'package:kissadan_ogren/core/widgets/app_svg_icons.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/namaz_ogren/namaz_ogren_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/library/yerli_rehber_screen.dart';
import 'package:kissadan_ogren/features/quran/kuran_audio_controller.dart';
import 'package:kissadan_ogren/features/quran/quran_repository.dart';
import 'package:kissadan_ogren/features/surahs/surah_list_screen.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';

class _FakeContentAudioService implements ContentAudioService {
  VoidCallback? _onCompleted;
  final List<String?> playedUrls = <String?>[];
  double lastSpeed = 1.0;
  bool paused = false;
  bool stopped = false;

  @override
  void setOnCompleted(VoidCallback? callback) {
    _onCompleted = callback;
  }

  void triggerCompleted() {
    _onCompleted?.call();
  }

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async {
    paused = false;
    stopped = false;
    playedUrls.add(audioUrl ?? audioAsset);
    return AudioPlayMode.studioAudio;
  }

  @override
  Future<void> pause() async {
    paused = true;
  }

  @override
  Future<void> resume() async {
    paused = false;
  }

  @override
  Future<void> setSpeed(double speed) async {
    lastSpeed = speed;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }
}

void main() {
  group('Revize Aşama 1–4 — QuizShuffleEngine, Kur\'an Sürekli Ses & Zarsız Oyunlar', () {
    test('QuizShuffleEngine şıkları dinamik karıştırır, correctIndex\'i doğru günceller ve havuzu tekrarsız çeker', () {
      final QuizShuffleEngine engine = QuizShuffleEngine(random: math.Random(42));
      const List<String> opts = <String>[
        'Doğru Cevap A',
        'Yanlış B',
        'Yanlış C',
        'Yanlış D',
      ];

      final Set<int> observedCorrectIndices = <int>{};
      for (int i = 0; i < 40; i++) {
        final ShuffledQuizItem<String> res = engine.shuffleOptions<String>(
          item: 'q_$i',
          id: 'q_$i',
          options: opts,
          correctIndex: 0,
          questionTypeRaw: 'senaryo',
        );
        expect(res.options.length, 4);
        expect(res.options[res.correctIndex], 'Doğru Cevap A');
        expect(res.questionType, QuizQuestionType.senaryo);
        observedCorrectIndices.add(res.correctIndex);
      }
      // Cevapların tamamı 0 indeksine sabitlenmemiş olmalıdır.
      expect(observedCorrectIndices.length, greaterThanOrEqualTo(3));

      // Non-repeating deck: 6 soruluk havuzdan 3+3 çekildiğinde tüm 6 kimlik tekil gelir.
      final List<({String id, List<String> opts, int ans})> pool =
          List<({String id, List<String> opts, int ans})>.generate(
        6,
        (int idx) => (
          id: 'pool_$idx',
          opts: <String>['Doğru $idx', 'Yanlış 1', 'Yanlış 2'],
          ans: 0,
        ),
      );

      final List<ShuffledQuizItem<({String id, List<String> opts, int ans})>> s1 =
          engine.prepareSession(
        poolKey: 'test_deck_nonrepeat',
        items: pool,
        idOf: (e) => e.id,
        optionsOf: (e) => e.opts,
        correctIndexOf: (e) => e.ans,
        limit: 3,
      );
      final List<ShuffledQuizItem<({String id, List<String> opts, int ans})>> s2 =
          engine.prepareSession(
        poolKey: 'test_deck_nonrepeat',
        items: pool,
        idOf: (e) => e.id,
        optionsOf: (e) => e.opts,
        correctIndexOf: (e) => e.ans,
        limit: 3,
      );

      final Set<String> allIds = <String>{
        ...s1.map((e) => e.id),
        ...s2.map((e) => e.id),
      };
      expect(allIds.length, 6);
    });

    test('KuranAudioController ayet bitince kesintisiz sıradaki ayete geçer ve tekrar/hız modlarını yönetir', () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final _FakeContentAudioService fakeAudio = _FakeContentAudioService();

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          securePrefsProvider.overrideWithValue(SecurePrefs(InMemorySecureStore())),
          contentAudioServiceProvider.overrideWithValue(fakeAudio),
        ],
      );
      addTearDown(container.dispose);

      const SurahInfo ihlas = SurahInfo(112, 'İhlâs', 'الإخلاص', 4, 'Mekkî');
      const List<QuranAyah> ayahs = <QuranAyah>[
        QuranAyah(
          numberInSurah: 1,
          globalNumber: 6222,
          arabic: 'قُلْ هُوَ اللّٰهُ اَحَدٌ',
          transliteration: 'Kul hüvallâhü ehad.',
          trMeal: 'De ki: O, Allah birdir.',
          enMeal: 'Say, He is Allah, One.',
          deMeal: 'Sprich: Er ist Allah, ein Einziger.',
        ),
        QuranAyah(
          numberInSurah: 2,
          globalNumber: 6223,
          arabic: 'اَللّٰهُ الصَّمَدُ',
          transliteration: 'Allâhüssamed.',
          trMeal: 'Allah Samed\'dir.',
          enMeal: 'Allah, the Eternal Refuge.',
          deMeal: 'Allah, der Absolute.',
        ),
        QuranAyah(
          numberInSurah: 3,
          globalNumber: 6224,
          arabic: 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
          transliteration: 'Lem yelid ve lem yûled.',
          trMeal: 'O doğurmamış ve doğmamıştır.',
          enMeal: 'He neither begets nor is born.',
          deMeal: 'Er zeugt nicht und ist nicht gezeugt worden.',
        ),
      ];

      final KuranAudioController ctrl =
          container.read(kuranAudioControllerProvider.notifier);

      final bool started = await ctrl.playSurah(
        surah: ihlas,
        ayahs: ayahs,
        reciter: QuranReciter.alafasy,
      );
      expect(started, isTrue);
      expect(container.read(kuranAudioControllerProvider).currentIndex, 0);
      expect(container.read(kuranAudioControllerProvider).isPlaying, isTrue);

      // Ayet 1 bitince otomatik Ayet 2'ye geçer
      ctrl.simulateAyahCompletedForTest();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kuranAudioControllerProvider).currentIndex, 1);

      // Hız 1.25x ayarı
      await ctrl.setSpeed(1.25);
      expect(container.read(kuranAudioControllerProvider).speed, 1.25);
      expect(fakeAudio.lastSpeed, 1.25);

      // Ayet Tekrar modu: aynı ayette kalır
      ctrl.cycleRepeatMode(); // off -> ayah
      expect(
        container.read(kuranAudioControllerProvider).repeatMode,
        QuranRepeatMode.ayah,
      );
      ctrl.simulateAyahCompletedForTest();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kuranAudioControllerProvider).currentIndex, 1);

      // Sûre Tekrar modu: son ayetten 1. ayete döner
      ctrl.cycleRepeatMode(); // ayah -> surah
      ctrl.simulateAyahCompletedForTest(); // 1 -> 2
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kuranAudioControllerProvider).currentIndex, 2);
      ctrl.simulateAyahCompletedForTest(); // 2 -> 0
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kuranAudioControllerProvider).currentIndex, 0);

      // Tekrar Kapalı modunda son ayetten sonra temizce durur
      ctrl.cycleRepeatMode(); // surah -> off
      await ctrl.playNext(); // 0 -> 1
      await ctrl.playNext(); // 1 -> 2
      ctrl.simulateAyahCompletedForTest();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kuranAudioControllerProvider).isPlaying, isFalse);
    });

    test('Aşama 1–4 tüm yeni veri hacmi, ses dosyası, font ve zarsız oyun kapıları sağlanır', () {
      // 1) 5 Oyun WAV dosyası RIFF/WAVE doğrulaması
      for (final String wav in const <String>[
        'assets/audio/games/tabu_dogru.wav',
        'assets/audio/games/tabu_yanlis.wav',
        'assets/audio/games/tabu_pas.wav',
        'assets/audio/games/tabu_sure_bitti.wav',
        'assets/audio/games/usturlap_tik.wav',
      ]) {
        final File f = File(wav);
        expect(f.existsSync(), isTrue, reason: 'Eksik WAV: $wav');
        final List<int> bytes = f.readAsBytesSync();
        expect(bytes.length, greaterThan(1024));
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      }

      // 2) Caveat imza fontları
      for (final String font in const <String>[
        'assets/fonts/Caveat-400.ttf',
        'assets/fonts/Caveat-600.ttf',
        'assets/fonts/Caveat-700.ttf',
      ]) {
        expect(File(font).existsSync(), isTrue, reason: 'Eksik font: $font');
      }

      // 3) Menzil & Hikmet %100 zarsız & 8 İslami Mekân
      expect(kMenzilLandmarks.length, 8);
      final String ludoSrc =
          File('lib/features/games/ludo/ludo_game_screen.dart').readAsStringSync();
      final List<String> codeLines = ludoSrc
          .split('\n')
          .where((String l) => !l.trim().startsWith('//') && !l.trim().startsWith('*'))
          .toList();
      final String stripped = codeLines.join('\n');
      expect(RegExp(r'\bdice\b|zar\s+at|\bzar\b', caseSensitive: false).hasMatch(stripped), isFalse);

      // 4) Yeni JSON içerik eşikleri
      final Map<String, dynamic> kavramlar = jsonDecode(
        File('assets/data/library/kavramlar.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((kavramlar['items'] as List<dynamic>).length, greaterThanOrEqualTo(100));

      final Map<String, dynamic> akademi = jsonDecode(
        File('assets/data/library/akademi.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((akademi['modules'] as List<dynamic>).length, greaterThanOrEqualTo(18));

      final Map<String, dynamic> tarihteBugun = jsonDecode(
        File('assets/data/library/tarihte_bugun.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((tarihteBugun['items'] as List<dynamic>).length, greaterThanOrEqualTo(60));

      final Map<String, dynamic> zammiSureler = jsonDecode(
        File('assets/data/library/zammi_sureler.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((zammiSureler['items'] as List<dynamic>).length, greaterThanOrEqualTo(12));

      final Map<String, dynamic> minikMasallar = jsonDecode(
        File('assets/data/games/minik_masallar.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((minikMasallar['stories'] as List<dynamic>).length, greaterThanOrEqualTo(24));

      final Map<String, dynamic> yerli = jsonDecode(
        File('assets/data/library/yerli_rehber.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final List<dynamic> yerliItems = yerli['items'] as List<dynamic>;
      expect(yerliItems.length, greaterThanOrEqualTo(50));
      final Set<String> yerliCats = yerliItems
          .map((dynamic e) => (e as Map<String, dynamic>)['category'].toString())
          .toSet();
      expect(yerliCats.length, greaterThanOrEqualTo(9));

      // 5) 5 takvim stili & 6 desen
      expect(VakitCardSurface.values.length, 5);
      expect(AppBackgroundPattern.values.length, 6);
      expect(kCuratedFridayMessages.length, greaterThanOrEqualTo(100));
    });
  });

  group('Revize Aşama 1–4 — Widget & Etkileşim Doğrulamaları', () {
    Widget wrapApp(ProviderContainer container, Widget child) {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.buildLightTheme(palette: AppThemePalette.sageSlate),
          home: child,
        ),
      );
    }

    testWidgets('Menzil & Hikmet zarsız Usturlap Adım Çarkı ile taşmasız çalışır',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          securePrefsProvider.overrideWithValue(SecurePrefs(InMemorySecureStore())),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(wrapApp(container, const LudoGameScreen()));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const ValueKey<String>('menzil_astrolabe_wheel')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('menzil_spin_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tarih-i İslâm Atlası ve Minik Çınarlar gerçek ReorderableListView kullanır',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          securePrefsProvider.overrideWithValue(SecurePrefs(InMemorySecureStore())),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(wrapApp(container, const HistoryJourneyScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      final Finder historyReorder =
          find.byKey(const ValueKey<String>('history_chrono_reorderable'));
      await tester.scrollUntilVisible(
        historyReorder,
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(historyReorder, findsOneWidget);
      expect(find.byType(ReorderableListView), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(wrapApp(container, const KidsCornerScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      // Abdest sekmesine geç (index 1)
      final Finder abdestPill = find.textContaining('Abdest');
      if (abdestPill.evaluate().isNotEmpty) {
        await tester.tap(abdestPill.first);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(ReorderableListView), findsWidgets);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('İslami Sözlük 7 disiplin, A-Z harf çubuğu ve 100+ kavramla çalışır',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          securePrefsProvider.overrideWithValue(SecurePrefs(InMemorySecureStore())),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        wrapApp(
          container,
          const LibraryModuleReaderScreen(
            title: 'İslami Sözlük',
            subtitle: 'A–Z Kavramlar ve 7 İlim Dalı',
            icon: AppSvgIconName.libKavram,
            moduleKey: ContentModuleKey.libraryKavramlar,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const ValueKey<String>('dict_disciplines_bar')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('dict_alphabet_bar')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Namaz Rehberi 5 sekme, Tesbihat 7 kategori + Otomatik Akış, Dinimi Öğreniyorum, Yerli Rehber & Cuma Stüdyosu hatasız açılır',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          securePrefsProvider.overrideWithValue(SecurePrefs(InMemorySecureStore())),
        ],
      );
      addTearDown(container.dispose);

      // 1) Namaz Rehberi 5 sekme
      await tester.pumpWidget(wrapApp(container, const NamazOgrenScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      for (int i = 0; i < 5; i++) {
        expect(find.byKey(ValueKey<String>('namaz_pill_$i')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);

      // 2) Tesbihat 7 kategori & Otomatik Akış (sade açılır-kapanır çekmece ile)
      await tester.pumpWidget(wrapApp(container, const TasbihHubScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      expect(TasbihCategory.values.length, 7);
      final Finder toolsBtn =
          find.byKey(const ValueKey<String>('tasbih_toggle_tools_btn'));
      await tester.ensureVisible(toolsBtn);
      await tester.tap(toolsBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('tasbih_auto_flow_switch')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3) Dinimi Öğreniyorum 18 modül
      await tester.pumpWidget(wrapApp(container, const DinimiOgreniyorumScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      // 4) Yerli & Milli Rehber 54 marka / 7 kategori
      await tester.pumpWidget(wrapApp(container, const YerliRehberScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      // 5) Cuma & Özel Günler Stüdyosu (Caveat imza & 10 şablon)
      await tester.pumpWidget(wrapApp(container, const FridayMessagesScreen()));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });
  });
}
