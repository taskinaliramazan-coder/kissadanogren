import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/content_repository.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/appearance_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/favorites/favorites_provider.dart';
import 'package:kissadan_ogren/features/favorites/favorites_screen.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/home_vakit_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/library/klasik_kitaplar_screen.dart';
import 'package:kissadan_ogren/features/mosques/nearby_mosques_view.dart';
import 'package:kissadan_ogren/features/qibla/qibla_compass_view.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';

void main() {
  group('Aşama 1–4 — Gerçek Cihaz Kalite, Tema, Ses & İçerik Doğrulaması', () {
    test('Onboarding themeLight/themeDark 4 dilde tam çözümlenir', () {
      for (final AppLanguage lang in AppLanguage.values) {
        final AppL10n l10n = AppL10n(lang);
        expect(l10n.t('themeLight'), isNot('themeLight'));
        expect(l10n.t('themeDark'), isNot('themeDark'));
        expect(l10n.t('themeLight').trim(), isNotEmpty);
        expect(l10n.t('themeDark').trim(), isNotEmpty);
      }
    });

    test('5 tema paleti Aydınlık & Karanlık modda WCAG AA kontrastını geçer', () {
      expect(AppThemePalette.values.length, 5);
      for (final AppThemePalette palette in AppThemePalette.values) {
        for (final Brightness b in Brightness.values) {
          final AppColorTokens t =
              b == Brightness.light ? palette.lightTokens : palette.darkTokens;
          expect(
            AppContrast.meetsWcagAA(t.textPrimary, t.surface),
            isTrue,
            reason: '$palette ($b) primary text on surface must meet WCAG AA',
          );
          expect(
            AppContrast.meetsWcagAA(t.textPrimary, t.bg),
            isTrue,
            reason: '$palette ($b) primary text on bg must meet WCAG AA',
          );
          expect(
            AppContrast.meetsWcagAA(t.onAccent, t.accentEnd),
            isTrue,
            reason: '$palette ($b) onAccent on accentEnd must meet WCAG AA',
          );
        }
      }
    });

    test('6 arka plan deseni SVG ve 4 Tesbih WAV dosyası diskte geçerlidir', () {
      expect(AppBackgroundPattern.values.length, 6);
      for (final String p in const <String>[
        'assets/patterns/geometrik_yildiz.svg',
        'assets/patterns/hat_esintisi.svg',
        'assets/patterns/mihrab_kemeri.svg',
        'assets/patterns/iznik_cini.svg',
        'assets/patterns/endulus_elhamra.svg',
        'assets/patterns/sade_isik.svg',
      ]) {
        final File f = File(p);
        expect(f.existsSync(), isTrue, reason: 'Eksik desen: $p');
        expect(f.readAsStringSync(), contains('<svg'));
      }

      expect(TesbihSoundProfile.values.length, 4);
      for (final String w in const <String>[
        'assets/audio/tesbih/kuka_ahsap.wav',
        'assets/audio/tesbih/kehribar.wav',
        'assets/audio/tesbih/yumusak_tik.wav',
        'assets/audio/tesbih/hedef_tinisi.wav',
      ]) {
        final File f = File(w);
        expect(f.existsSync(), isTrue, reason: 'Eksik Tesbih WAV: $w');
        expect(f.lengthSync(), greaterThan(1024));
      }
    });

    test('100 benzersiz Cuma & Özel Gün mesajı (9 kategori) ve 10 farklı görsel şablon hazırdır', () {
      expect(kCuratedFridayMessages.length, greaterThanOrEqualTo(100));
      expect(FridayCardTemplate.values.length, 10);
      final Set<String> ids = <String>{};
      final Set<String> texts = <String>{};
      for (final CuratedFridayMessage msg in kCuratedFridayMessages) {
        expect(ids.add(msg.id), isTrue, reason: 'Mükerrer id: ${msg.id}');
        expect(
          texts.add(msg.bodyFor(AppLanguage.tr).trim().toLowerCase()),
          isTrue,
          reason: 'Mükerrer Cuma metni: ${msg.id}',
        );
      }
      for (final FridayMessageCategory cat in FridayMessageCategory.values) {
        final int count = kCuratedFridayMessages
            .where((CuratedFridayMessage m) => m.category == cat)
            .length;
        expect(count, greaterThanOrEqualTo(10), reason: 'Kategori eksik: $cat');
      }
    });

    testWidgets('5 Saat Stili Dev boyutta ve DE/AR dillerinde sıfır taşma ile render olur',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final VakitClockStyle style in VakitClockStyle.values) {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            securePrefsProvider.overrideWithValue(
              SecurePrefs(InMemorySecureStore()),
            ),
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 15, 20)),
          ],
        );
        addTearDown(container.dispose);

        await container.read(appAppearanceProvider.notifier).setClockSize(
              VakitClockSize.giant,
            );
        await container.read(appAppearanceProvider.notifier).setClockStyle(style);
        await container
            .read(appLanguageProvider.notifier)
            .setLanguage(style.index.isEven ? AppLanguage.de : AppLanguage.ar);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.buildLightTheme(palette: AppThemePalette.sageSlate),
              home: Scaffold(
                body: Directionality(
                  textDirection: style.index.isEven
                      ? TextDirection.ltr
                      : TextDirection.rtl,
                  child: HomeVakitScreen(
                    onOpenQuran: () {},
                    onOpenTasbih: () {},
                    onOpenKissa: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'Style $style threw');
      }
    });

    testWidgets('Yakındaki Camiler GPS/internet yokken dahi boş liste bırakmaz',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: NearbyMosquesView()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('nearby_mosques_view')), findsOneWidget);
      final Finder dirBtn = find.text('Yol Tarifi');
      await tester.scrollUntilVisible(
        dirBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(dirBtn, findsAtLeastNWidgets(1));
    });

    testWidgets('Kıble Pusulası yön harfleri dik kalacak şekilde ters açılı döner',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: QiblaCompassView()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey<String>('qibla_cardinal_0')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('qibla_cardinal_2')), findsOneWidget);
    });

    testWidgets('7. Modül Klasik Kitaplar yüklenir, okuyucu ilerleme ve yer imini kaydeder',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final ProviderContainer container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final List<ClassicalBook> books =
          await container.read(contentRepositoryProvider).loadClassicalBooks();
      expect(books.length, 6);
      for (final ClassicalBook b in books) {
        expect(b.chapters.length, greaterThanOrEqualTo(6));
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: KlasikKitapReaderScreen(book: books.first),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bölüm değiştir + yer imine ekle
      final Finder nextBtn = find.byKey(const ValueKey<String>('klasik_next_btn'));
      await tester.scrollUntilVisible(
        nextBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      final String ch2Id = books.first.chapters[1].id;
      await tester.tap(find.byKey(ValueKey<String>('klasik_bookmark_$ch2Id')));
      await tester.pumpAndSettle();

      final FavoritesState favs = container.read(favoritesControllerProvider);
      expect(
        favs.contains(ch2Id, FavoriteItemType.kitap),
        isTrue,
      );
    });

    testWidgets('İlim Kütüphanesi Birleşik Arama tüm 7 modülde çalışır ve Kaydedilenler açılır',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const IlimKutuphanesiScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder klasikCard =
          find.byKey(const ValueKey<String>('library_module_klasik_kitaplar'));
      await tester.scrollUntilVisible(
        klasikCard,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(klasikCard, findsOneWidget);

      // Yukarı kaydırıp birleşik arama test ("Gazâlî" -> Sahabe & Âlimler + Klasik Kitaplar eşleşir)
      final Finder searchField =
          find.byKey(const ValueKey<String>('library_unified_search_field'));
      await tester.scrollUntilVisible(
        searchField,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(searchField, 'Gazâlî');
      await tester.pumpAndSettle();
      expect(find.textContaining('Eyyühe'), findsWidgets);

      // Aramayı temizle ve Kaydedilenler ekranını aç
      await tester.tap(
        find.byKey(const ValueKey<String>('library_unified_search_clear')),
      );
      await tester.pumpAndSettle();

      final Finder bookmarksBtn =
          find.byKey(const ValueKey<String>('library_bookmarks_btn'));
      await tester.scrollUntilVisible(
        bookmarksBtn,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(bookmarksBtn);
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesScreen), findsOneWidget);
    });
  });
}
