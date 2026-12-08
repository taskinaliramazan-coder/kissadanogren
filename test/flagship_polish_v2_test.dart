import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/explore/explore_hub_screen.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/tools/goodness_garden_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Flagship Polish v2 — Veri, Ses, Cuma Kartları & İyilik Bahçesi', () {
    test('Genişletilmiş JSON hacimleri ve temiz kategoriler doğrulanır', () {
      final Map<String, dynamic> kavramlar = jsonDecode(
        File('assets/data/library/kavramlar.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final List<dynamic> kItems = kavramlar['items'] as List<dynamic>;
      expect(kItems.length, greaterThanOrEqualTo(160));
      // Birleştirici nokta hatası (`i\u0307`) sıfır olmalı
      expect(
        File('assets/data/library/kavramlar.json')
            .readAsStringSync()
            .contains('i\u0307'),
        isFalse,
      );

      final Map<String, dynamic> yerli = jsonDecode(
        File('assets/data/library/yerli_rehber.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final List<dynamic> yItems = yerli['items'] as List<dynamic>;
      expect(yItems.length, greaterThanOrEqualTo(90));
      final Set<String> yCats = yItems
          .map((dynamic e) => (e as Map<String, dynamic>)['category'].toString())
          .toSet();
      expect(yCats, contains('Sağlık & Bebek'));
      expect(yCats, contains('Otomotiv & Sanayi'));

      final Map<String, dynamic> zamanAynasi = jsonDecode(
        File('assets/data/library/tarihte_bugun.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final List<dynamic> tItems = zamanAynasi['items'] as List<dynamic>;
      expect(tItems.length, greaterThanOrEqualTo(126));
      final Set<String> tCats = tItems
          .map((dynamic e) => (e as Map<String, dynamic>)['category'].toString())
          .toSet();
      expect(tCats.length, lessThanOrEqualTo(6));
      for (final dynamic it in tItems) {
        final Map<String, dynamic> m = it as Map<String, dynamic>;
        expect((m['reflection'] ?? '').toString().trim(), isNotEmpty);
      }

      final Map<String, dynamic> atlas = jsonDecode(
        File('assets/data/games/tarih_atlasi_events.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((atlas['events'] as List<dynamic>).length, greaterThanOrEqualTo(40));
      expect(
        (atlas['chronology_rounds'] as List<dynamic>).length,
        greaterThanOrEqualTo(6),
      );
    });

    test('Oyun doğru ve yanlış ses dosyaları farklı ve eksiksizdir', () {
      final File dogru = File('assets/audio/games/tabu_dogru.wav');
      final File yanlis = File('assets/audio/games/tabu_yanlis.wav');
      final File flip = File('assets/audio/games/oyun_kart_cevir.wav');
      final File zafer = File('assets/audio/games/oyun_zafer.wav');
      final File tap = File('assets/audio/games/oyun_secim_tik.wav');
      for (final File f in <File>[dogru, yanlis, flip, zafer, tap]) {
        expect(f.existsSync(), isTrue, reason: '${f.path} bulunmalı');
        expect(f.lengthSync(), greaterThan(2048));
      }
      expect(dogru.readAsBytesSync(), isNot(equals(yanlis.readAsBytesSync())));
    });

    test('Cuma kartı imza çözümleyici çift "Hayırlı Cumalar" yazımını engeller',
        () {
      // 1) Gövde "Hayırlı Cumalar." ile bitiyorsa gövdeden ayırır, imzada tek kez gösterir
      final r1 = resolveFridayCardCopy(
        'Gönlünüz huzurla, eviniz bereketle dolsun. Hayırlı Cumalar.',
        'Hayırlı Cumalar',
      );
      expect(r1.displayBody, 'Gönlünüz huzurla, eviniz bereketle dolsun.');
      expect(r1.displaySignature, 'Hayırlı Cumalar');
      expect(
        r1.displayBody.toLowerCase().contains('hayırlı cumalar'),
        isFalse,
      );

      // 2) Gövde içinde zaten "Hayırlı Cumalar" geçiyorsa alt imzayı gizler
      final r2 = resolveFridayCardCopy(
        'Hayırlı Cumalar dilerim, kalbiniz ferah olsun.',
        'Hayırlı Cumalar',
      );
      expect(r2.displaySignature, isNull);

      // 3) Gövde farklıysa imza tek kez uyumlu şekilde gösterilir
      final r3 = resolveFridayCardCopy(
        'Rabbimiz gönlünüze sekînet ve bereket ihsan eylesin.',
        'Hayırlı Cumalar',
      );
      expect(r3.displayBody, 'Rabbimiz gönlünüze sekînet ve bereket ihsan eylesin.');
      expect(r3.displaySignature, 'Hayırlı Cumalar');
    });

    test('4 dilde Zaman Aynası ve güncel sayaç çevirileri eksiksizdir', () {
      expect(AppL10n(AppLanguage.tr).t('tarihteBugunTitle'), 'Zaman Aynası');
      expect(AppL10n(AppLanguage.en).t('tarihteBugunTitle'), 'Mirror of Time');
      expect(AppL10n(AppLanguage.de).t('tarihteBugunTitle'), 'Spiegel der Zeit');
      expect(AppL10n(AppLanguage.ar).t('tarihteBugunTitle'), 'مرآة الزمن');
      expect(AppL10n(AppLanguage.tr).t('yerliGuideCardSub'), contains('90'));
    });

    testWidgets(
      'İyilik Bahçesi anlık niyet seçildiğinde üst kartta hemen görünür',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const GoodnessGardenScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('garden_active_intention_card')),
          findsOneWidget,
        );

        final Finder deedChip =
            find.byKey(const ValueKey<String>('garden_deed_family_0'));
        await tester.scrollUntilVisible(
          deedChip,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(deedChip);
        await tester.pumpAndSettle();

        final Finder activeTextFinder =
            find.byKey(const ValueKey<String>('garden_active_intention_text'));
        await tester.scrollUntilVisible(
          activeTextFinder,
          -260,
          scrollable: find.byType(Scrollable).first,
        );
        final Text activeText = tester.widget<Text>(activeTextFinder);
        expect(activeText.data, contains('Anne veya babamın'));
      },
    );

    testWidgets('Keşfet ekranında İslami Sözlük vitrin kartı görünürdür',
        (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: ExploreHubScreen()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final Finder dictCard =
          find.byKey(const ValueKey<String>('explore_open_dictionary_card'));
      await tester.scrollUntilVisible(
        dictCard,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(dictCard, findsOneWidget);
    });
  });
}
