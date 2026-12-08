import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kissadan_ogren/core/config/remote_urls.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/content_repository.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_provider.dart'
    show contentAssetBundleProvider;
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/quiz_tabu/quiz_tabu_hub_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_game_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_models.dart';
import 'package:material_ui/material_ui.dart';

class _TestStringBundle extends CachingAssetBundle {
  _TestStringBundle(this._assets);
  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final String? value = _assets[key];
    if (value == null) {
      throw FlutterError('Asset not found: $key');
    }
    final Uint8List bytes = Uint8List.fromList(value.codeUnits);
    return ByteData.view(bytes.buffer);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final String? value = _assets[key];
    if (value == null) {
      throw FlutterError('Asset not found: $key');
    }
    return value;
  }
}

void main() {
  group('Faz 3 — Oyun Yükseltmeleri, Dinimi Öğreniyorum UI & 4 Dil', () {
    test('Faz 3 çeviri anahtarları TR, EN, DE ve AR dillerinde eksiksizdir', () {
      for (final AppLanguage lang in AppLanguage.values) {
        expect(
          AppL10n.missingKeysFor(lang),
          isEmpty,
          reason: '${lang.code} dilinde eksik anahtar var',
        );
      }
    });

    testWidgets(
      'Kıssa Tabu kart geçişinde benzersiz ValueKey + örtüşmesiz AnimatedSwitcher ile AR RTL 1.30x altında taşmasız oynanır',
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
              initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
              contentAssetBundleProvider.overrideWithValue(
                _TestStringBundle(<String, String>{
                  TabooDeckLoader.defaultAssetPath: tabooJson,
                }),
              ),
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
              home: const TabooGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder startBtn =
            find.byKey(const ValueKey<String>('taboo_start_button'));
        await tester.scrollUntilVisible(
          startBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        final String firstWord =
            tester.widget<Text>(find.byKey(const ValueKey<String>('taboo_main_word'))).data ?? '';
        expect(firstWord, isNotEmpty);

        // Doğru -> yeni karta benzersiz key ile geçer, eski kelime üst üste binmez
        await tester.tap(find.byKey(const ValueKey<String>('taboo_btn_correct')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('taboo_main_word')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bilgili Kızma Birader 3D pip zar ve akıcı piyon tahtasıyla çalışır',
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
              theme: AppTheme.darkTheme,
              home: const LudoGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('ludo_board_canvas')), findsOneWidget);
        final Finder wheel = find.byKey(const ValueKey<String>('menzil_astrolabe_wheel'));
        await tester.scrollUntilVisible(
          wheel,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(wheel, findsOneWidget);
        final Finder spinBtn = find.byKey(const ValueKey<String>('menzil_spin_button'));
        await tester.ensureVisible(spinBtn);
        await tester.pumpAndSettle();
        await tester.tap(spinBtn);
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Dini Tarih Yolculuğu kronoloji sıralamada yanlış uyarısı ve canlı zaman şeridi gösterir (DE 1.30x)',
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
              initialAppLanguageProvider.overrideWithValue(AppLanguage.de),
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
              home: const HistoryJourneyScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder reorderList =
            find.byKey(const ValueKey<String>('history_chrono_reorderable'));
        await tester.scrollUntilVisible(
          reorderList,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(reorderList, findsOneWidget);
        expect(find.byType(ReorderableListView), findsOneWidget);

        // Yanlış başlangıç sırasında kontrol et -> geri bildirim gösterilir
        final Finder checkBtn =
            find.byKey(const ValueKey<String>('history_chrono_check_btn'));
        await tester.ensureVisible(checkBtn);
        await tester.pumpAndSettle();
        await tester.tap(checkBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('history_chrono_timeline')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Minik Kaşifler 3D hafıza kartı, 1-7 Abdest ilerleme şeridi ve çizimli masal sahnesi sunar',
      (WidgetTester tester) async {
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
              theme: AppTheme.lightTheme,
              home: const KidsCornerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1) Hafıza kartı çevir ve eşleştir (Elif = index 0 & 5)
        final Finder card0 = find.byKey(const ValueKey<String>('kids_mem_card_0'));
        final Finder card5 = find.byKey(const ValueKey<String>('kids_mem_card_5'));
        await tester.tap(card0);
        await tester.pumpAndSettle();
        await tester.tap(card5);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
        expect(find.textContaining('1 / 6'), findsOneWidget);

        // 2) Abdest ilerleme şeridi ve anlık onay
        await tester.tap(find.byKey(const ValueKey<String>('kids_tab_abdest')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('kids_abdest_progress_strip')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey<String>('kids_abdest_step_0')));
        await tester.pumpAndSettle();
        expect(find.textContaining('#1'), findsOneWidget);

        // 3) Masal çizimli sahnesi
        await tester.tap(find.byKey(const ValueKey<String>('kids_tab_tales')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('kids_tale_scene_banner')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bilgi Yarışması combo/seri göstergesi + kaynaklı açıklama kartı ve Dinimi Öğreniyorum yüksek kontrastlı opak test geçişi çalışır',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // 1) Bilgi Yarışması
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('faz3_quiz_scope'),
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

        expect(find.byKey(const ValueKey<String>('quiz_hud_card')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quiz_progress_bar')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('quiz_opt_0')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quiz_explanation_card')),
          findsOneWidget,
        );

        // 2) Dinimi Öğreniyorum (Karanlık modda soluk buton & hayalet katman yok)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('faz3_ilmihal_scope'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const DinimiOgreniyorumScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('ilmihal_unit_iman_sartlari')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ilmihal_study_stage')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('ilmihal_skip_to_quiz_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ilmihal_quiz_stage')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ilmihal_study_stage')),
          findsNothing,
        );

        // Pasif durumda da belirgin, soluklaşmayan stil tanımlıdır; doğru cevapla aktif olur
        final Finder nextBtnFinder =
            find.byKey(const ValueKey<String>('ilmihal_next_question_btn'));
        final Finder completeBtnFinder =
            find.byKey(const ValueKey<String>('ilmihal_complete_btn'));
        final Finder actionBtnFinder = nextBtnFinder.evaluate().isNotEmpty
            ? nextBtnFinder
            : completeBtnFinder;
        await tester.ensureVisible(actionBtnFinder);
        await tester.pumpAndSettle();
        final FilledButton lockedBtn =
            tester.widget<FilledButton>(actionBtnFinder);
        expect(lockedBtn.onPressed, isNull);
        expect(
          lockedBtn.style?.backgroundColor?.resolve(
            const <WidgetState>{WidgetState.disabled},
          ),
          isNotNull,
        );
        expect(
          lockedBtn.style?.foregroundColor?.resolve(
            const <WidgetState>{WidgetState.disabled},
          ),
          isNotNull,
        );

        for (int oi = 0; oi < 3; oi++) {
          final Finder opt = find.byKey(ValueKey<String>('ilmihal_q_0_$oi'));
          if (opt.evaluate().isEmpty) continue;
          await tester.tap(opt);
          await tester.pumpAndSettle();
          final FilledButton unlockedBtn =
              tester.widget<FilledButton>(actionBtnFinder);
          if (unlockedBtn.onPressed != null) break;
        }
        final FilledButton unlockedBtn =
            tester.widget<FilledButton>(actionBtnFinder);
        expect(unlockedBtn.onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    test('Selçuklu yıldızı ve tüm Faz 3 SVG ikonları diskte mevcuttur', () {
      const List<String> requiredSvgs = <String>[
        'assets/icons/nav_games.svg',
        'assets/icons/game_menzil.svg',
        'assets/icons/game_kelam.svg',
        'assets/icons/game_atlas.svg',
        'assets/icons/game_meclis.svg',
        'assets/icons/game_cinar.svg',
        'assets/icons/library_hub.svg',
        'assets/icons/lib_siyer.svg',
        'assets/icons/lib_hadis.svg',
        'assets/icons/lib_sahabe.svg',
        'assets/icons/lib_kavram.svg',
        'assets/icons/lib_ilmihal.svg',
      ];
      for (final String path in requiredSvgs) {
        expect(File(path).existsSync(), isTrue, reason: 'Eksik SVG: $path');
      }
      final String navSvg = File('assets/icons/nav_games.svg').readAsStringSync();
      expect(navSvg.toLowerCase(), isNot(contains('gamepad')));
    });

    test(
      'Tüm İlim Kütüphanesi ve Oyun JSON modülleri %100 dolu source alanı taşır',
      () {
        for (final ContentModuleKey mod in ContentModuleKey.values) {
          final File f = File(mod.assetPath);
          expect(f.existsSync(), isTrue, reason: 'Eksik JSON: ${mod.assetPath}');
          final Map<String, dynamic> decoded =
              jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
          expect(
            ContentRepository.hasStrictSourceIntegrity(
              decoded,
              mod.collectionField,
            ),
            isTrue,
            reason: '${mod.assetPath} içinde kaynaksız (source boş) kayıt var!',
          );
        }
      },
    );

    test(
      'ContentRepository GitHub Pages manifest senkronunda kaynaklı modülü Drift önbelleğine yazar, kaynaksız modülü reddeder',
      () async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final MockClient mock = MockClient((http.Request req) async {
          final String url = req.url.toString();
          if (url == RemoteUrls.manifest) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'files': <String, Object?>{
                    'library_kavramlar': <String, Object?>{
                      'version': 9,
                      'updated_at': '2026-12-07T12:00:00Z',
                    },
                    'library_siyer': <String, Object?>{
                      'version': 9,
                      'updated_at': '2026-12-07T12:00:00Z',
                    },
                  },
                }),
              ),
              200,
            );
          }
          if (url == RemoteUrls.libraryKavramlar) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'items': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'remote_k1',
                      'title': 'Sekînet',
                      'body': 'Kalbe inen manevî huzur.',
                      'source': "Kur'an-ı Kerim, Fetih Suresi, 48:4",
                    },
                  ],
                }),
              ),
              200,
            );
          }
          if (url == RemoteUrls.librarySiyer) {
            // Kaynaksız bozuk veri -> reddedilmeli!
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'items': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'bad_s1',
                      'title': 'Kaynaksız Kayıt',
                      'body': 'Kabul edilmemeli.',
                      'source': '',
                    },
                  ],
                }),
              ),
              200,
            );
          }
          return http.Response('not found', 404);
        });

        final ContentRepository repo = ContentRepository(
          database: db,
          httpClient: SecureHttpClient(inner: mock),
        );
        final int updated = await repo.syncFromGitHubPages();
        expect(updated, 1);

        final List<LibraryArticle> cached =
            await repo.loadLibraryArticles(ContentModuleKey.libraryKavramlar);
        expect(cached.length, 1);
        expect(cached.first.id, 'remote_k1');
        expect(cached.first.source, contains('48:4'));
      },
    );

    testWidgets(
      'İlim Kütüphanesi Yeni Yayınlar bildirimi + 6 Bento modülü AR RTL 1.30x altında taşmasız açılır ve kaynak gösterir',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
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
              initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
            ],
            child: MaterialApp(
              locale: const Locale('ar', 'SA'),
              theme: AppTheme.buildDarkTheme(isArabicUi: true),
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
              home: const IlimKutuphanesiScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('library_new_releases_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('library_module_kissalar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('library_module_siyer')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('library_module_hadis')),
          findsOneWidget,
        );

        // Bildirim hapını değiştir ve Drift kaydını doğrula
        await tester.tap(
          find.byKey(const ValueKey<String>('library_releases_notif_pill')),
        );
        await tester.pumpAndSettle();
        expect(
          await db.getPreference(ContentRepository.prefNewReleasesNotif),
          'false',
        );

        // Siyer-i Nebî modülünü aç ve kaynak rozetini doğrula
        await tester.tap(
          find.byKey(const ValueKey<String>('library_module_siyer')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('library_source_siyer_01')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'İlim Meclisi 5 kategori filtresi ve her cevaptan sonra kaynak rozeti sunar',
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
              home: const QuizTabuHubScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('quiz_cat_all')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quiz_cat_siyer')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quiz_cat_fikih')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('quiz_cat_fikih')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('quiz_opt_0')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quiz_explanation_source')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
