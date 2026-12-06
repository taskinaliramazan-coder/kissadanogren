import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/features/alarm/alarm_hub_screen.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'package:kissadan_ogren/features/mosques/mosque_models.dart';
import 'package:kissadan_ogren/features/mosques/mosques_repository.dart';

void main() {
  group('v1.1.0 Revizyon QA — Gerçek İnsan Sesleri, Yakın Camiler & Ayrı Test Akışı', () {
    test('PlatformContentAudioService içinde robotik speakText TTS çağrısı yoktur ve tüm gerçek MP3 varlıkları diskte hazırdır', () {
      final String audioSvcCode =
          File('lib/core/audio/audio_player_service.dart').readAsStringSync();
      expect(audioSvcCode, isNot(contains("'speakText'")));

      // Ezanlar (PDM 1.0 + akustik ton)
      for (final AdhanSoundOption opt in AdhanSoundOption.values) {
        if (opt.audioAsset != null) {
          final File f = File(opt.audioAsset!);
          expect(f.existsSync(), isTrue, reason: 'Eksik ezan: ${opt.audioAsset}');
          expect(f.lengthSync(), greaterThan(5000));
        }
      }

      // Sesli Tesbihat (6 gerçek insan kaydı)
      for (final String name in const <String>[
        'ayetel_kursi.mp3',
        'subhanallah.mp3',
        'elhamdulillah.mp3',
        'allahu_ekber.mp3',
        'tevhid.mp3',
        'subhane_rabbike.mp3',
      ]) {
        expect(File('assets/audio/tesbihat/$name').existsSync(), isTrue,
            reason: 'Eksik tesbihat: $name');
      }

      // Kısa Sureler & Dualar (Mişâri el-Afâsî)
      for (final String name in const <String>[
        'besmele.mp3',
        'fatiha.mp3',
        'ihlas.mp3',
        'kevser.mp3',
        'rabbena.mp3',
      ]) {
        expect(File('assets/audio/surahs/$name').existsSync(), isTrue,
            reason: 'Eksik sure: $name');
      }

      // 28/28 Elif-Ba gerçek insan harf kaydı
      final List<FileSystemEntity> letters =
          Directory('assets/audio/elifba').listSync();
      expect(letters.where((e) => e.path.endsWith('.mp3')).length, 28);
    });

    test('Çoklu modül vurgu paleti (ModuleAccent) neon yeşil içermez ve WCAG AA kontrast sunar', () {
      const List<ModuleAccent> all = <ModuleAccent>[
        AppColors.accentVakit,
        AppColors.accentQuran,
        AppColors.accentKissa,
        AppColors.accentAlarm,
        AppColors.accentDays,
        AppColors.accentGames,
        AppColors.accentQibla,
        AppColors.accentTasbih,
        AppColors.accentBlossom,
        AppColors.accentSky,
      ];
      for (final ModuleAccent acc in all) {
        expect(AppContrast.isBrightOrNeonGreen(acc.light), isFalse);
        expect(AppContrast.isBrightOrNeonGreen(acc.dark), isFalse);
        expect(
          AppContrast.meetsWcagAA(acc.light, acc.lightTint),
          isTrue,
          reason: 'Açık mod kontrast yetersiz: ${acc.light} / ${acc.lightTint}',
        );
        expect(
          AppContrast.meetsWcagAA(acc.dark, acc.darkTint),
          isTrue,
          reason: 'Koyu mod kontrast yetersiz: ${acc.dark} / ${acc.darkTint}',
        );
      }
    });

    test('Yakın Camiler: Overpass 502 verdiğinde otomatik olarak Nominatim ve Photon yedeklerinden camileri yükler', () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      // 1) Overpass 502 -> Nominatim 200
      final MockClient mockNom = MockClient((http.Request req) async {
        if (req.url.host.contains('overpass')) {
          return http.Response('Bad Gateway', 502);
        }
        if (req.url.host == 'nominatim.openstreetmap.org') {
          return http.Response.bytes(
            utf8.encode(jsonEncode(<Map<String, Object?>>[
              <String, Object?>{
                'osm_type': 'way',
                'osm_id': 12345,
                'name': 'Taksim Camii',
                'lat': '41.0369',
                'lon': '28.9847',
                'address': <String, String>{
                  'suburb': 'Beyoğlu',
                  'city': 'İstanbul',
                },
              },
            ])),
            200,
          );
        }
        return http.Response('', 500);
      });
      final SecureHttpClient c1 = SecureHttpClient(inner: mockNom);
      addTearDown(c1.close);
      final MosquesRepository repo1 = MosquesRepository(database: db, httpClient: c1);
      final NearbyMosquesResult resNom = await repo1.loadNearbyMosques(
        latitude: 41.0360,
        longitude: 28.9850,
        forceRefresh: true,
      );
      expect(resNom.mosques.length, 1);
      expect(resNom.mosques.first.name, 'Taksim Camii');
      expect(resNom.statusMessage, contains('Nominatim'));

      // 2) Overpass 502 + Nominatim 503 -> Photon 200
      final MockClient mockPhoton = MockClient((http.Request req) async {
        if (req.url.host == 'photon.komoot.io') {
          return http.Response.bytes(
            utf8.encode(jsonEncode(<String, Object?>{
              'features': <Map<String, Object?>>[
                <String, Object?>{
                  'geometry': <String, Object?>{
                    'coordinates': <double>[28.9790, 41.0090],
                  },
                  'properties': <String, Object?>{
                    'osm_type': 'N',
                    'osm_id': 98765,
                    'name': 'Cami',
                    'district': 'Sultanahmet',
                    'city': 'İstanbul',
                  },
                },
              ],
            })),
            200,
          );
        }
        return http.Response('Busy', 503);
      });
      final SecureHttpClient c2 = SecureHttpClient(inner: mockPhoton);
      addTearDown(c2.close);
      final MosquesRepository repo2 = MosquesRepository(database: db, httpClient: c2);
      final NearbyMosquesResult resPhoton = await repo2.loadNearbyMosques(
        latitude: 41.0082,
        longitude: 28.9784,
        forceRefresh: true,
      );
      expect(resPhoton.mosques.length, 1);
      expect(resPhoton.mosques.first.name, 'Sultanahmet Camii');
      expect(resPhoton.statusMessage, contains('Photon'));
    });

    testWidgets('Dinimi Öğreniyorum & Minik Kâşifler masallarında konu anlatımı ve test tamamen ayrıdır', (WidgetTester tester) async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      // 1) Dinimi Öğreniyorum: Önce sadece Bilgi Kartı görünür, sorular gizli
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DinimiOgreniyorumScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('ilmihal_unit_iman_sartlari')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('ilmihal_study_stage')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ilmihal_quiz_stage')), findsNothing);

      // Teste geç -> Bilgi kartları gizlenir, sorular açılır
      await tester.tap(find.byKey(const ValueKey<String>('ilmihal_skip_to_quiz_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('ilmihal_quiz_stage')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ilmihal_study_stage')), findsNothing);

      // 2) Minik Kâşifler Masallar: Önce sadece masal okuma, sonra ayrı 3 soru
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('kids_sep_scope'),
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const KidsCornerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('kids_tab_tales')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('kids_tale_read_stage')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('kids_tale_quiz_stage')), findsNothing);
      final Finder startTaleQuiz =
          find.byKey(const ValueKey<String>('kids_start_tale_quiz'));
      await tester.ensureVisible(startTaleQuiz);
      await tester.pumpAndSettle();
      await tester.tap(startTaleQuiz);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('kids_tale_quiz_stage')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('kids_tale_read_stage')), findsNothing);
    });
  });
}
