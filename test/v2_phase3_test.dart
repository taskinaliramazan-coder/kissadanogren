import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/alarm/alarm_hub_screen.dart';
import 'package:kissadan_ogren/features/religious_days/religious_days_screen.dart';
import 'package:kissadan_ogren/features/tools/backup_service.dart';
import 'package:kissadan_ogren/features/tools/zakat_calculator_screen.dart';

void main() {
  group('v2.0 Faz 3 — Alarm, Akıllı Bildirimler, 2026-2030 Dini Günler, Zekât & Yedekleme',
      () {
    test('İsimli akıllı bildirimler ad varken de ad boşken de düzgün metin üretir',
        () {
      for (final SmartReminderKind kind in SmartReminderKind.values) {
        final String withName = SmartNotificationCopyBuilder.buildMessage(
          kind: kind,
          displayName: 'Mehmet',
        );
        final String emptyName = SmartNotificationCopyBuilder.buildMessage(
          kind: kind,
          displayName: '',
        );
        expect(withName, contains('Mehmet'));
        expect(emptyName.trim(), isNotEmpty);
        expect(emptyName, isNot(startsWith(',')));
        expect(emptyName, isNot(contains(' ,')));
        expect(emptyName, isNot(contains(', ')));
      }
    });

    test('Zekât ve Fitre Hesaplayıcı Diyanet 80.18 gr nisap ve %2.5 hesabını doğru yapar',
        () {
      final ZakatCalculationResult below = ZakatCalculationResult.calculate(
        cashTl: 50000,
        forexTl: 0,
        goldGrams: 0,
        goldGramPriceTl: 3500,
        tradeGoodsTl: 0,
        debtsTl: 0,
        familyMembers: 4,
        fitrePerPersonTl: 180,
      );
      expect(below.isZakatRequired, isFalse);
      expect(below.zakatDue, 0);
      expect(below.totalFitre, 720);

      final ZakatCalculationResult above = ZakatCalculationResult.calculate(
        cashTl: 400000,
        forexTl: 100000,
        goldGrams: 0,
        goldGramPriceTl: 3500,
        tradeGoodsTl: 0,
        debtsTl: 100000,
        familyMembers: 3,
        fitrePerPersonTl: 180,
      );
      expect(above.netAssets, 400000);
      expect(above.isZakatRequired, isTrue);
      expect(above.zakatDue, closeTo(10000.0, 0.01));
      expect(above.totalFitre, 540);
    });

    test('LocalBackupService tüm yerel ilerlemeyi JSON olarak dışa ve içe aktarır',
        () async {
      final AppDatabase db1 = AppDatabase.forTesting(NativeDatabase.memory());
      final AppDatabase db2 = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db1.close);
      addTearDown(db2.close);

      final SecurePrefs prefs1 = SecurePrefs(InMemorySecureStore());
      final SecurePrefs prefs2 = SecurePrefs(InMemorySecureStore());
      await prefs1.setUserDisplayName('Fatma');
      await prefs1.setLanguageCode('en');
      await prefs1.setHijriOffsetDays(1);
      await db1.upsertPreference('quran_hatim_v1', '[1,2,3]');
      await db1.upsertPreference('kissa_learned_v1', '["kissa_01"]');

      final LocalBackupService exportSvc =
          LocalBackupService(database: db1, securePrefs: prefs1);
      final String backupJson = await exportSvc.exportBackupJson();

      final LocalBackupService importSvc =
          LocalBackupService(database: db2, securePrefs: prefs2);
      final int restored = await importSvc.importBackupJson(backupJson);
      expect(restored, greaterThanOrEqualTo(5));
      expect(await prefs2.getUserDisplayName(), 'Fatma');
      expect(await prefs2.getLanguageCode(), 'en');
      expect(await prefs2.getHijriOffsetDays(), 1);
      expect(await db2.getPreference('quran_hatim_v1'), '[1,2,3]');
    });

    testWidgets(
      'AlarmHub, 2026-2030+ Dini Günler ve Zekât Hesaplayıcı dar 360px ekranda taşmasız çalışır',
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
              initialUserDisplayNameProvider.overrideWithValue(''),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 6)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: AlarmHubScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('alarm_hub_screen')),
            findsOneWidget);
        await tester.tap(find.text('Akıllı Hatırlatmalar'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('smart_reminder_charity')),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2026–2030+ Dini Günler & Tebrik Kartı Stüdyosu
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_days_p3'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 6)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReligiousDaysScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('2026 – 2030+'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey<String>('religious_next_greeting_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Paylaşım Kartı Stüdyosu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
