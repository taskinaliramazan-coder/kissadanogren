import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/navigation/deep_link_router.dart';
import 'package:kissadan_ogren/core/services/home_widget_service.dart';
import 'package:kissadan_ogren/core/services/remote_sync_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/widgets/safe_3d_asset.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/features/widgets_studio/widget_studio_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Blender 3D Studio WebP Assets & Safe3DAsset', () {
    test('all 9 Blender 3D WebP renders exist, valid RIFF/WEBP, under 160 KB',
        () {
      expect(Safe3DAsset.allAssets.length, 9);
      for (final String path in Safe3DAsset.allAssets) {
        final File file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing 3D asset: $path');
        final List<int> bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(1024), reason: '$path too small');
        expect(bytes.length, lessThan(160 * 1024),
            reason: '$path exceeds 160 KB budget');
        // RIFF .... WEBP magic bytes
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
      }
    });

    test('Safe3DAsset index & progress mappers cover all stages cleanly', () {
      expect(Safe3DAsset.tasbihBeadForIndex(0), Safe3DAsset.tasbihBead1);
      expect(Safe3DAsset.tasbihBeadForIndex(3), Safe3DAsset.tasbihBead4);
      expect(Safe3DAsset.tasbihBeadForIndex(99), Safe3DAsset.tasbihBead4);

      expect(Safe3DAsset.quranLevelForProgress(0.0), Safe3DAsset.quranLevel1);
      expect(Safe3DAsset.quranLevelForProgress(0.30), Safe3DAsset.quranLevel2);
      expect(Safe3DAsset.quranLevelForProgress(0.75), Safe3DAsset.quranLevel3);
      expect(Safe3DAsset.quranLevelForProgress(1.0), Safe3DAsset.quranLevel4);
    });

    testWidgets('Safe3DAsset renders fallback cleanly on invalid path',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Safe3DAsset(
              assetPath: 'assets/images/3d/nonexistent_asset.webp',
              width: 48,
              height: 48,
              fallbackBuilder: (_) => const Icon(
                Icons.verified_outlined,
                key: ValueKey<String>('safe3d_fallback_icon'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('safe3d_fallback_icon')),
          findsOneWidget);
    });
  });

  group('DeepLinkRouter (Cold & Warm Start)', () {
    test('parses all 6 kissadanogren:// routes and rejects unsafe URIs', () {
      expect(
        AppDeepLinkRoute.parse('kissadanogren://vakit').target,
        AppDeepLinkTarget.vakit,
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://quran/36').target,
        AppDeepLinkTarget.quran,
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://quran/36').parameter,
        '36',
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://kissa/today').target,
        AppDeepLinkTarget.kissaToday,
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://tasbih').target,
        AppDeepLinkTarget.tasbih,
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://garden').target,
        AppDeepLinkTarget.garden,
      );
      expect(
        AppDeepLinkRoute.parse('kissadanogren://qibla').target,
        AppDeepLinkTarget.qibla,
      );

      // Invalid / untrusted URIs must fail closed without throwing
      expect(AppDeepLinkRoute.parse('').isValid, isFalse);
      expect(AppDeepLinkRoute.parse(null).isValid, isFalse);
      expect(AppDeepLinkRoute.parse('https://example.com/vakit').isValid,
          isFalse);
      expect(AppDeepLinkRoute.parse('kissadanogren://unknown_xyz').isValid,
          isFalse);
    });
  });

  group('Android 4-Widget Package Manifest & XML Verification', () {
    test('all 4 native widget layouts, infos, providers & deep-link registered',
        () {
      const List<String> requiredFiles = <String>[
        'android/app/src/main/kotlin/com/kissadanogren/app/WidgetDataStore.kt',
        'android/app/src/main/kotlin/com/kissadanogren/app/PrayerHomeWidgetProvider.kt',
        'android/app/src/main/kotlin/com/kissadanogren/app/PrayerStripWidgetProvider.kt',
        'android/app/src/main/kotlin/com/kissadanogren/app/EditorialDailyWidgetProvider.kt',
        'android/app/src/main/kotlin/com/kissadanogren/app/QuickTasbihWidgetProvider.kt',
        'android/app/src/main/kotlin/com/kissadanogren/app/WidgetRefreshReceiver.kt',
        'android/app/src/main/res/layout/prayer_home_widget.xml',
        'android/app/src/main/res/layout/prayer_strip_widget.xml',
        'android/app/src/main/res/layout/editorial_daily_widget.xml',
        'android/app/src/main/res/layout/quick_tasbih_widget.xml',
        'android/app/src/main/res/xml/prayer_home_widget_info.xml',
        'android/app/src/main/res/xml/prayer_strip_widget_info.xml',
        'android/app/src/main/res/xml/editorial_daily_widget_info.xml',
        'android/app/src/main/res/xml/quick_tasbih_widget_info.xml',
      ];
      for (final String path in requiredFiles) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing file: $path');
      }

      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:scheme="kissadanogren"'));
      expect(manifest, contains('.PrayerHomeWidgetProvider'));
      expect(manifest, contains('.PrayerStripWidgetProvider'));
      expect(manifest, contains('.EditorialDailyWidgetProvider'));
      expect(manifest, contains('.QuickTasbihWidgetProvider'));
      expect(manifest, contains('.WidgetRefreshReceiver'));
      expect(manifest, contains('ACTION_CYCLE_EDITORIAL'));
      expect(manifest, contains('ACTION_INCREMENT_TASBIH'));
      // Kullanılmayan SCHEDULE_EXACT_ALARM izni Android 14+ Play Store sürtünmesi için kaldırılmış olmalı
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
    });

    test('RemoteSyncService downgrade guard blocks older/equal remote manifests',
        () {
      const Map<String, dynamic> bundled = <String, dynamic>{
        'version': 2,
        'updated_at': '2026-12-08T09:00:00Z',
      };
      expect(
        RemoteSyncService.isStampNewerThanBundled(
          '1|2026-12-06T09:00:00Z',
          bundled,
        ),
        isFalse,
      );
      expect(
        RemoteSyncService.isStampNewerThanBundled(
          '2|2026-12-08T09:00:00Z',
          bundled,
        ),
        isFalse,
      );
      expect(
        RemoteSyncService.isStampNewerThanBundled(
          '2|2026-12-09T09:00:00Z',
          bundled,
        ),
        isTrue,
      );
      expect(
        RemoteSyncService.isStampNewerThanBundled(
          '3|2026-12-08T09:00:00Z',
          bundled,
        ),
        isTrue,
      );
    });
  });

  group('WidgetStudioScreen UI, RTL 360px 1.30x & Settings Entry', () {
    testWidgets('switches all 4 widget previews, 4 themes & applies cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const WidgetStudioScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch all 4 widget kinds
      for (final String k in const <String>[
        'strip',
        'editorial',
        'tasbih',
        'prayer',
      ]) {
        final Finder f = find.byKey(ValueKey<String>('widget_kind_$k'));
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      // Switch theme to paper & glass
      await tester
          .tap(find.byKey(const ValueKey<String>('widget_theme_paper')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey<String>('widget_theme_glass')));
      await tester.pumpAndSettle();

      // Scroll to Apply button and tap
      final Finder applyBtn =
          find.byKey(const ValueKey<String>('widget_studio_apply_btn'));
      await tester.scrollUntilVisible(
        applyBtn,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(applyBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('WidgetStudioScreen zero overflow on 360x640 1.30x Arabic RTL',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppLanguageProvider.overrideWithValue(AppLanguage.ar),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (BuildContext ctx, Widget? child) => Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: const TextScaler.linear(1.30),
                ),
                child: child!,
              ),
            ),
            home: const WidgetStudioScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen opens WidgetStudioScreen from studio tile',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder tile =
          find.byKey(const ValueKey<String>('settings_widget_studio_tile'));
      await tester.scrollUntilVisible(
        tile,
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tile, findsOneWidget);

      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(WidgetStudioScreen), findsOneWidget);
      expect(WidgetThemePreset.values.length, 4);
    });
  });
}
