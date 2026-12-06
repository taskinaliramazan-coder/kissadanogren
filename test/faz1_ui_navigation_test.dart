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
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/core/widgets/custom_icons.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/navigation/worship_hub_screen.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/qada/qada_tracker_screen.dart';
import 'package:kissadan_ogren/main.dart';

void main() {
  group('Faz 1 — İznik Lapis, 4 Dil/RTL, İkonografi ve 4 Sekmeli Navigasyon', () {
    test('Kod tabanında AI sparkle (auto_awesome) ve ayar slider (tune_rounded) kullanılmaz',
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
            reason: 'Ayarlar için dişli çark kullanılmalı: ${entity.path}',
          );
        }
      }
    });

    test('UI bileşen standartları (Card 18, Chip 24, Button 48/14, BottomSheet 24) uyumludur',
        () {
      for (final ThemeData t in <ThemeData>[
        AppTheme.lightTheme,
        AppTheme.darkTheme,
      ]) {
        expect(t.useMaterial3, isTrue);
        final RoundedRectangleBorder cardShape =
            t.cardTheme.shape! as RoundedRectangleBorder;
        expect(cardShape.borderRadius, BorderRadius.circular(18));
        expect(t.bottomSheetTheme.dragHandleSize, const Size(36, 4));
      }
      expect(AppTheme.heroRadius, 24.0);
      expect(AppTheme.chipRadius, 24.0);
      expect(AppTheme.buttonRadius, 14.0);
      expect(AppTheme.pageHorizontalPadding, 16.0);
    });

    testWidgets(
      'Arapça (AR) tam RTL ve IBM Plex Sans Arabic, Almanca (DE) 1.30x 360px sıfır taşma ile çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // 1) Arapça RTL + 4 sekme + üst Kur'an/Kıssa barı yok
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
        expect(find.byKey(const ValueKey<String>('top_pill_quran')), findsNothing);
        expect(find.byKey(const ValueKey<String>('top_pill_kissa')), findsNothing);
        expect(find.byKey(const ValueKey<String>('bottom_nav_item_0')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('bottom_nav_item_3')),
            findsOneWidget);
        expect(find.byKey(const ValueKey<String>('bottom_nav_item_4')),
            findsNothing);
        expect(tester.takeException(), isNull);

        // 2) Almanca (DE) + 1.30x büyük yazı boyutu + 4 sekmede sıfır overflow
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
        for (int i = 0; i < 4; i++) {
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

      final Iterable<KoCustomIcon> tileIcons = tester
          .widgetList<KoCustomIcon>(find.byType(KoCustomIcon))
          .where((KoCustomIcon w) => w.type == KoIconType.tileStar);
      expect(tileIcons.length, greaterThanOrEqualTo(6));
      expect(tester.takeException(), isNull);
    });
  });
}
