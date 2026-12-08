import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/games/games_hub_screen.dart';
import 'package:kissadan_ogren/features/games/namaz_ogren/namaz_ogren_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/home_vakit_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/library/yerli_rehber_screen.dart';
import 'package:kissadan_ogren/features/notes/besmele_defteri_screen.dart';
import 'package:kissadan_ogren/features/qibla/qibla_mosques_tab.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';
import 'package:kissadan_ogren/features/tools/goodness_garden_screen.dart';

/// Google Play Store 8 Ham Ekran Görüntüsü Otomasyonu (`1080×1920`).
///
/// Çalıştırma (çevrimdışı / cihazsız):
///   `flutter test integration_test/play_store_screenshots_test.dart --no-pub`
///
/// Çıktı klasörü: `store_assets/raw_screenshots/`
///   1. Ana Ekran (`01_ana_ekran.png`)
///   2. Kıble & Camiler (`02_kible_camiler.png`)
///   3. 3D Namaz (`03_3d_namaz.png`)
///   4. Tesbih & Notlarım (`04_tesbih_notlarim.png`)
///   5. İlim Kütüphanesi (`05_ilim_kutuphanesi.png`)
///   6. İlim Oyunları (`06_ilim_oyunlari.png`)
///   7. Yerli & Milli Rehber (`07_yerli_milli_rehber.png`)
///   8. Cuma Mesajları & İyilik Bahçesi (`08_cuma_iyilik_bahcesi.png`)
void main() {
  final Directory outDir = Directory('store_assets/raw_screenshots');

  Future<void> captureShot(
    WidgetTester tester,
    GlobalKey boundaryKey,
    String fileName,
  ) async {
    await tester.runAsync(() async {
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ui.Image img = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      if (byteData != null) {
        final File out = File('${outDir.path}/$fileName');
        out.writeAsBytesSync(byteData.buffer.asUint8List());
      }
    });
  }

  Future<void> mountScreen(
    WidgetTester tester, {
    required AppDatabase db,
    required GlobalKey boundaryKey,
    required Widget child,
    ThemeMode mode = ThemeMode.dark,
  }) async {
    // 360×640 logical × 3.0 pixelRatio = tam 1080×1920 Play Store 9:16 PNG
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        ],
        child: RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: child,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('8 Google Play Store ham ekran görüntüsünü (1080x1920) üretir', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final List<({String file, Widget widget, String label})> shots =
        <({String file, Widget widget, String label})>[
      (
        file: '01_ana_ekran.png',
        label: 'Ana Ekran',
        widget: Scaffold(
          body: HomeVakitScreen(
            onOpenKissa: () {},
            onOpenQuran: () {},
            onOpenTasbih: () {},
          ),
        ),
      ),
      (
        file: '02_kible_camiler.png',
        label: 'Kıble & Camiler',
        widget: const Scaffold(body: SafeArea(child: QiblaMosquesTab())),
      ),
      (
        file: '03_3d_namaz.png',
        label: '3D Namaz',
        widget: const NamazOgrenScreen(initialTab: 1),
      ),
      (
        file: '04_tesbih_notlarim.png',
        label: 'Tesbih & Notlarım',
        widget: Scaffold(
          appBar: AppBar(title: const Text('Tesbih & Notlarım')),
          body: const SafeArea(child: TasbihHubScreen()),
        ),
      ),
      (
        file: '05_ilim_kutuphanesi.png',
        label: 'İlim Kütüphanesi',
        widget: const IlimKutuphanesiScreen(),
      ),
      (
        file: '06_ilim_oyunlari.png',
        label: 'İlim Oyunları',
        widget: const Scaffold(body: SafeArea(child: GamesHubScreen())),
      ),
      (
        file: '07_yerli_milli_rehber.png',
        label: 'Yerli & Milli Rehber',
        widget: const YerliRehberScreen(),
      ),
      (
        file: '08_cuma_iyilik_bahcesi.png',
        label: 'Cuma Mesajları & İyilik Bahçesi',
        widget: const GoodnessGardenScreen(),
      ),
    ];

    for (final s in shots) {
      final GlobalKey key = GlobalKey();
      await mountScreen(tester, db: db, boundaryKey: key, child: s.widget);
      await captureShot(tester, key, s.file);
      expect(
        File('${outDir.path}/${s.file}').existsSync(),
        isTrue,
        reason: '${s.label} ekran görüntüsü kaydedilmeli',
      );
    }

    // Ek olarak Besmele Defteri ve Cuma Mesajları da doğrulansın (sıfır hata).
    final GlobalKey notesKey = GlobalKey();
    await mountScreen(
      tester,
      db: db,
      boundaryKey: notesKey,
      child: const BesmeleDefteriScreen(),
    );
    await mountScreen(
      tester,
      db: db,
      boundaryKey: GlobalKey(),
      child: const FridayMessagesScreen(),
    );
    expect(tester.takeException(), isNull);
  });
}
