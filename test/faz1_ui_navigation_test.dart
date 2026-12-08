import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/app_visual_kit.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/core/widgets/app_svg_icons.dart';
import 'package:kissadan_ogren/core/widgets/brand_logo.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/navigation/main_shell.dart';
import 'package:kissadan_ogren/features/navigation/worship_hub_screen.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_screen.dart';
import 'package:kissadan_ogren/features/qada/qada_tracker_screen.dart';
import 'package:kissadan_ogren/features/qibla/qibla_mosques_tab.dart';
import 'package:kissadan_ogren/main.dart';

void main() {
  group('Faz 1 — Merkezi Tasarım Kilidi, SVG Varlıklar, 4 Dil/RTL ve 5 Sekmeli Yüzen Navigasyon', () {
    test('Kod tabanında yasaklı ikonlar yoktur ve tüm revize SVG dosyaları diskte hazırdır',
        () {
      final Directory libDir = Directory('lib');
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String code = entity.readAsStringSync();
          expect(
            code,
            isNot(contains('Icons.auto_awesome')),
            reason: 'Yasaklı AI sparkle ikonu: ${entity.path}',
          );
          expect(
            code,
            isNot(contains('Icons.tune_rounded')),
            reason: 'Özel SVG ikon kullanılmalı: ${entity.path}',
          );
        }
      }

      // Revize Rahle SVG logosu (#4F948A, #3E698C, #E4ECEA)
      final File logoSvg = File(BrandLogo.svgAssetPath);
      expect(logoSvg.existsSync(), isTrue);
      final String logoSrc = logoSvg.readAsStringSync();
      expect(logoSrc, contains('#4F948A'));
      expect(logoSrc, contains('#3E698C'));
      expect(logoSrc, contains('#E4ECEA'));

      // 15 adet özel iki tonlu SVG ikon dosyası
      for (final AppSvgIconName icon in AppSvgIconName.values) {
        final File svg = File(icon.assetPath);
        expect(svg.existsSync(), isTrue, reason: 'Eksik SVG: ${icon.assetPath}');
        final String content = svg.readAsStringSync();
        expect(content, contains('<svg'));
      }
    });

    test('0px Çerçeve Kuralı, UI bileşen standartları ve doğru Türkçe iyelik ekleri uyumludur',
        () {
      for (final ThemeData t in <ThemeData>[
        AppTheme.lightTheme,
        AppTheme.darkTheme,
      ]) {
        expect(t.useMaterial3, isTrue);
        final RoundedRectangleBorder cardShape =
            t.cardTheme.shape! as RoundedRectangleBorder;
        expect(cardShape.borderRadius, BorderRadius.circular(18));
        expect(cardShape.side, BorderSide.none);
        expect(t.bottomSheetTheme.dragHandleSize, const Size(36, 4));
      }
      expect(AppTheme.heroRadius, 24.0);
      expect(AppTheme.chipRadius, 24.0);
      expect(AppTheme.buttonRadius, 14.0);
      expect(AppTheme.pageHorizontalPadding, 16.0);

      // Türkçe iyelik eki doğrulaması (ASLA Ali'in değil!)
      expect(AppL10n.turkishPossessive('Ali'), "Ali'nin");
      expect(AppL10n.turkishPossessive('Ayşe'), "Ayşe'nin");
      expect(AppL10n.turkishPossessive('Mustafa'), "Mustafa'nın");
      expect(AppL10n.turkishPossessive('Arzu'), "Arzu'nun");
      expect(AppL10n.turkishPossessive('Öykü'), "Öykü'nün");
      expect(AppL10n.turkishPossessive('Ahmet'), "Ahmet'in");
      expect(AppL10n.turkishPossessive('Ramazan'), "Ramazan'ın");
      expect(AppL10n.turkishPossessive('Yusuf'), "Yusuf'un");
      expect(AppL10n.turkishPossessive('Gül'), "Gül'ün");
      expect(AppL10n.turkishPossessive('Kemal'), "Kemal'in");
      expect(
        const AppL10n(AppLanguage.tr).goodnessGardenTitle('Ali'),
        "Ali'nin İyilik Bahçesi",
      );
    });

    testWidgets(
      'Arapça (AR) tam RTL ve Almanca (DE) 1.30x 360px 5 sekmeli yüzen barda sıfır taşma ile çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // 1) Arapça RTL + 5 sekme
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_ar_rtl'),
            overrides: [
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              appDatabaseProvider.overrideWithValue(db),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 6, 14, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          Directionality.of(
            tester.element(find.byKey(const ValueKey<String>('tab_vakit'))),
          ),
          TextDirection.rtl,
        );
        for (int i = 0; i < 5; i++) {
          expect(
            find.byKey(ValueKey<String>('bottom_nav_item_$i')),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);

        // 2) Almanca (DE) + 1.30x büyük yazı boyutu + 5 sekmede sıfır overflow
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_de_large'),
            overrides: [
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              appDatabaseProvider.overrideWithValue(db),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialAppLanguageProvider.overrideWithValue(AppLanguage.de),
              initialTextScaleProvider.overrideWithValue(AppTextScale.large),
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 6, 14, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();
        for (int i = 0; i < 5; i++) {
          await tester.tap(find.byKey(ValueKey<String>('bottom_nav_item_$i')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'DE 1.30x tab $i taşması');
        }

        // İbadet sekmesinden 30 Günlük İmsakiye tam sayfa açılır
        await tester
            .tap(find.byKey(const ValueKey<String>('worship_card_imsakiye')));
        await tester.pumpAndSettle();
        expect(find.byType(MonthlyImsakiyeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kaza Namazı tam sayfa Scaffold açılır ve 6 vakit sayacı ilk ekranda görünür',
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
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              appDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const QadaTrackerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final String key in const <String>[
          'fajr',
          'dhuhr',
          'asr',
          'maghrib',
          'isha',
          'witr',
        ]) {
          final Finder rowFinder =
              find.byKey(ValueKey<String>('qada_count_$key'));
          expect(rowFinder, findsOneWidget);
          final Rect rect = tester.getRect(rowFinder);
          expect(
            rect.bottom,
            lessThanOrEqualTo(740),
            reason: '6 vakit sayacı ilk ekranda görünmeli: $key',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Hafıza kartları arka yüzünde AI yıldızı yerine İznik çini yıldızı vardır',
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

      // 12 hafıza kartının arka yüzünde özgün İznik çini yıldızı (`card_game_back.webp`) bulunur
      final Iterable<Image> backCards = tester
          .widgetList<Image>(find.byType(Image))
          .where((Image img) {
        final ImageProvider p = img.image;
        return p is AssetImage && p.assetName == AppVisualKit.cardGameBack;
      });
      expect(backCards.length, greaterThanOrEqualTo(6));
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Giriş (Onboarding) tek çerçevesiz cam kart, AR RTL IBM Plex Sans Arabic başlık ve anlık geçiş sunar',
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
            key: const ValueKey<String>('scope_onboarding_ar'),
            overrides: [
              secureStoreProvider.overrideWithValue(store),
              appDatabaseProvider.overrideWithValue(db),
              initialOnboardingCompletedProvider.overrideWithValue(false),
              initialTextScaleProvider.overrideWithValue(AppTextScale.large),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Arapça seç -> anlık RTL ve IBM Plex Sans Arabic başlık fontu, sıfır taşma
        await tester.tap(find.byKey(const ValueKey<String>('onboarding_lang_ar')));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('onboarding_setup_card')),
          findsOneWidget,
        );
        expect(
          Directionality.of(
            tester.element(find.byKey(const ValueKey<String>('onboarding_header_brand'))),
          ),
          TextDirection.rtl,
        );
        final Text brandText = tester.widget<Text>(
          find.byKey(const ValueKey<String>('onboarding_header_brand')),
        );
        expect(brandText.style?.fontFamily, AppTheme.arabicUiFontFamily);
        expect(tester.takeException(), isNull);

        final Finder startBtn =
            find.byKey(const ValueKey<String>('onboarding_complete_button'));
        await tester.ensureVisible(startBtn);
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();
        expect(find.byType(MainShell), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Vakit takvim yaprağı (çakışmasız alt köşeler, Bugüne Dön), Aa paneli (Dev -> 3x2, 3 desen), PageView ve Kıble merkez sekmesi çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final InMemorySecureStore store = InMemorySecureStore();

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_vakit_full'),
            overrides: [
              secureStoreProvider.overrideWithValue(store),
              appDatabaseProvider.overrideWithValue(db),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialUserDisplayNameProvider.overrideWithValue('Ali'),
              clockProvider
                  .overrideWithValue(() => DateTime(2026, 12, 6, 15, 15)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('vakit_ambient_backdrop')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ambient_geometric_pattern')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('vakit_leaf_perforation')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('vakit_prayers_row_6')),
          findsOneWidget,
        );

        // Alt kıvrık köşeler 6 vakit şeridinin kesinlikle ALTINDA olmalı (sıfır çakışma)
        final Rect prayersRect = tester.getRect(
          find.byKey(const ValueKey<String>('vakit_prayers_row_6')),
        );
        final Rect cornersRect = tester.getRect(
          find.byKey(const ValueKey<String>('vakit_leaf_corners_strip')),
        );
        expect(cornersRect.top, greaterThanOrEqualTo(prayersRect.bottom));

        // Sonraki güne yırt -> `Bugüne Dön` çipi görünür -> tıkla -> kaybolur
        await tester.tap(find.byKey(const ValueKey<String>('vakit_next_day_curl')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('vakit_back_to_today_chip')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('vakit_back_to_today_chip')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('vakit_back_to_today_chip')),
          findsNothing,
        );

        // Aa Paneli: `Dev` seç -> 6 vakit 3×2 ızgaraya döner + `Hat Esintisi` arka planı değişir
        await tester.tap(find.byKey(const ValueKey<String>('vakit_aa_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('vakit_aa_sheet')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('aa_size_giant')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('aa_bg_calligraphy')));
        await tester.pumpAndSettle();
        Navigator.of(
          tester.element(find.byKey(const ValueKey<String>('vakit_aa_sheet'))),
        ).pop();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('vakit_prayers_grid_3x2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ambient_calligraphy_pattern')),
          findsOneWidget,
        );

        // Ayet · Hadis · Dua kartına dokununca Arapça aslı ve açıklamalı detay çekmecesi açılır
        final Finder spiritualCard =
            find.byKey(const ValueKey<String>('vakit_spiritual_card_0'));
        await tester.ensureVisible(spiritualCard);
        await tester.pumpAndSettle();
        await tester.tap(spiritualCard);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('vakit_spiritual_detail_sheet')),
          findsOneWidget,
        );
        Navigator.of(
          tester.element(
            find.byKey(const ValueKey<String>('vakit_spiritual_detail_sheet')),
          ),
        ).pop();
        await tester.pumpAndSettle();

        // Doğru Türkçe iyelik eki: `Ali'nin İyilik Bahçesi`
        final Finder gardenTitle =
            find.byKey(const ValueKey<String>('vakit_goodness_title'));
        await tester.ensureVisible(gardenTitle);
        await tester.pumpAndSettle();
        expect(find.text("Ali'nin İyilik Bahçesi"), findsOneWidget);

        // 5'li yüzen alt menü merkez Kıble sekmesi
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_2')));
        await tester.pumpAndSettle();
        expect(find.byType(QiblaMosquesTab), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
