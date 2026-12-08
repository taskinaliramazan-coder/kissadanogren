import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kissadan_ogren/core/audio/narration_audio_service.dart';
import 'package:kissadan_ogren/core/config/remote_urls.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/app_visual_kit.dart';
import 'package:material_ui/material_ui.dart';

Uint8List _fakeOggPayload({int size = 512}) {
  final Uint8List data = Uint8List(size);
  data[0] = 0x4F; // O
  data[1] = 0x67; // g
  data[2] = 0x67; // g
  data[3] = 0x53; // S
  for (int i = 4; i < size; i++) {
    data[i] = (i * 17) & 0xFF;
  }
  return data;
}

class _FakeNarrationPlaybackEngine implements NarrationPlaybackEngine {
  VoidCallback? onCompleted;
  String? lastPlayedPath;
  double lastSpeed = 1.0;
  int positionMs = 0;
  int durationMs = 45000;
  bool isPlaying = false;
  int playCount = 0;

  @override
  void setOnCompleted(VoidCallback? callback) {
    onCompleted = callback;
  }

  @override
  Future<int> playFile(String filePath, {double speed = 1.0}) async {
    lastPlayedPath = filePath;
    lastSpeed = speed;
    positionMs = 0;
    isPlaying = true;
    playCount++;
    return durationMs;
  }

  @override
  Future<bool> pause() async {
    isPlaying = false;
    return true;
  }

  @override
  Future<bool> resume() async {
    isPlaying = true;
    return true;
  }

  @override
  Future<bool> seekTo(int nextPosMs) async {
    positionMs = nextPosMs.clamp(0, durationMs);
    return true;
  }

  @override
  Future<bool> setSpeed(double speed) async {
    lastSpeed = speed;
    return true;
  }

  @override
  Future<void> stop() async {
    isPlaying = false;
    positionMs = 0;
  }

  @override
  Future<NarrationEngineSnapshot> getPlaybackState() async {
    return NarrationEngineSnapshot(
      positionMs: positionMs,
      durationMs: durationMs,
      isPlaying: isPlaying,
    );
  }
}

void main() {
  group('Görsel Sistem 74 WebP Varlık Doğrulaması', () {
    test('AppVisualKit tam 74 benzersiz ve geçerli WebP varlığı tanımlar', () {
      expect(PremiumIconId.values.length, 45);
      expect(ShareBackgroundId.values.length, 9);
      expect(AppVisualKit.all74AssetPaths.length, 74);
      expect(AppVisualKit.all74AssetPaths.toSet().length, 74);

      for (final String relPath in AppVisualKit.all74AssetPaths) {
        final File f = File(relPath);
        expect(f.existsSync(), isTrue, reason: 'Eksik WebP varlığı: $relPath');
        final Uint8List bytes = f.readAsBytesSync();
        expect(bytes.length, greaterThan(100), reason: 'Boş WebP: $relPath');
        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          'RIFF',
          reason: 'Geçersiz RIFF başlığı: $relPath',
        );
        expect(
          String.fromCharCodes(bytes.sublist(8, 12)),
          'WEBP',
          reason: 'Geçersiz WEBP imzası: $relPath',
        );
      }
    });
  });

  group('Kişisel Sesli Anlatım İzolasyonu ve Çevrimdışı Önbellek', () {
    test("Kur'an, Zamm-ı Sûre ve Namaz kimlikleri kesin olarak reddedilir", () {
      for (final String blocked in const <String>[
        'namaz_01',
        'zammi_fatiha',
        'surah_1',
        'kuran_yasin',
        'ezan_aksam',
        'subhaneke_tr',
      ]) {
        expect(
          NarrationAudioService.isRestrictedAudioId(blocked),
          isTrue,
          reason: '$blocked engellenmeliydi',
        );
      }
      expect(NarrationAudioService.isRestrictedAudioId('kissa_01'), isFalse);
      expect(NarrationAudioService.isRestrictedAudioId('siyer_05'), isFalse);
      expect(NarrationAudioService.isRestrictedAudioId('tb_01'), isFalse);

      // Manifest ayrıştırıcısı da kısıtlı veya dış sunuculu kayıtları otomatik eler
      final NarrationManifest manifest = NarrationManifest.parse(
        jsonEncode(<String, Object?>{
          'items': <String, Object?>{
            'kissa_01': <String, Object?>{
              'category': 'kissalar',
              'path': 'kissalar/kissa_01.ogg',
              'url': '${RemoteUrls.narrationBaseUrl}/kissalar/kissa_01.ogg',
              'duration_sec': 42.5,
              'size_bytes': 256000,
            },
            'namaz_01': <String, Object?>{
              'category': 'kissalar',
              'path': 'kissalar/namaz_01.ogg',
              'url': '${RemoteUrls.narrationBaseUrl}/kissalar/namaz_01.ogg',
              'duration_sec': 18.0,
              'size_bytes': 120000,
            },
            'kissa_untrusted': <String, Object?>{
              'category': 'kissalar',
              'path': 'kissalar/kissa_untrusted.ogg',
              'url': 'https://evil.example.com/kissa_untrusted.ogg',
              'duration_sec': 12.0,
              'size_bytes': 80000,
            },
          },
        }),
      );
      expect(manifest.contains('kissa_01'), isTrue);
      expect(manifest.contains('namaz_01'), isFalse);
      expect(manifest.contains('kissa_untrusted'), isFalse);
    });

    test(
      'İlk oynatmada sessizce indirir, ikinci oynatmada %100 çevrimdışı çalar ve temizlenir',
      () async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'kissadan_narration_test_',
        );
        addTearDown(() async {
          try {
            if (tempDir.existsSync()) {
              await tempDir.delete(recursive: true);
            }
          } catch (_) {}
        });

        int audioDownloads = 0;
        final Uint8List oggBytes = _fakeOggPayload(size: 2048);
        final String manifestBody = jsonEncode(<String, Object?>{
          'schema_version': 1,
          'language': 'tr',
          'base_url': RemoteUrls.narrationBaseUrl,
          'items': <String, Object?>{
            'kissa_01': <String, Object?>{
              'category': 'kissalar',
              'path': 'kissalar/kissa_01.ogg',
              'url': '${RemoteUrls.narrationBaseUrl}/kissalar/kissa_01.ogg',
              'duration_sec': 45.0,
              'size_bytes': oggBytes.length,
            },
          },
        });

        final MockClient mockHttp = MockClient((http.Request req) async {
          if (req.url.toString() == RemoteUrls.narrationManifest) {
            return http.Response(manifestBody, 200);
          }
          if (req.url.toString().endsWith('/kissalar/kissa_01.ogg')) {
            audioDownloads++;
            return http.Response.bytes(oggBytes, 200);
          }
          return http.Response('not found', 404);
        });

        final _FakeNarrationPlaybackEngine fakeEngine =
            _FakeNarrationPlaybackEngine();
        final NarrationAudioService service = NarrationAudioService(
          httpClient: mockHttp,
          cacheRootResolver: () async => tempDir,
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            narrationAudioServiceProvider.overrideWithValue(service),
            narrationPlaybackEngineProvider.overrideWithValue(fakeEngine),
          ],
        );
        addTearDown(container.dispose);

        final NarrationAudioController ctrl =
            container.read(narrationAudioControllerProvider.notifier);
        await ctrl.initialize(refreshRemote: true);

        final NarrationPlaybackState afterInit =
            container.read(narrationAudioControllerProvider);
        expect(afterInit.isAvailable('kissa_01', category: 'kissalar'), isTrue);
        expect(
          afterInit.isAvailable('kissa_missing', category: 'kissalar'),
          isFalse,
        );
        expect(afterInit.cachedBytes, 0);

        // 1. Oynatma: sessiz indirme + yerel oynatma
        await ctrl.togglePlay(
          itemId: 'kissa_01',
          category: 'kissalar',
          title: 'Aynı Gemideyiz',
        );
        expect(audioDownloads, 1);
        expect(fakeEngine.playCount, 1);
        expect(
          container.read(narrationAudioControllerProvider).isPlaying,
          isTrue,
        );
        expect(
          container.read(narrationAudioControllerProvider).cachedBytes,
          oggBytes.length,
        );

        // İleri/geri sarma ve hız döngüsü (1x -> 1.25x -> 0.85x -> 1x)
        await ctrl.seekBy(const Duration(seconds: 10));
        expect(
          container.read(narrationAudioControllerProvider).position,
          const Duration(seconds: 10),
        );
        await ctrl.seekBy(const Duration(seconds: -10));
        expect(
          container.read(narrationAudioControllerProvider).position,
          Duration.zero,
        );

        await ctrl.cycleSpeed();
        expect(container.read(narrationAudioControllerProvider).speed, 1.25);
        await ctrl.cycleSpeed();
        expect(container.read(narrationAudioControllerProvider).speed, 0.85);
        await ctrl.cycleSpeed();
        expect(container.read(narrationAudioControllerProvider).speed, 1.0);

        // 2. Oynatma: durdurup yeniden açıldığında İKİNCİ HTTP isteği atmaz (%100 çevrimdışı)
        await ctrl.stop();
        await ctrl.playItem(
          itemId: 'kissa_01',
          category: 'kissalar',
          title: 'Aynı Gemideyiz',
        );
        expect(audioDownloads, 1);
        expect(fakeEngine.playCount, 2);

        // Depolama önbellek temizliği
        final int removed = await ctrl.clearDownloadedCache();
        expect(removed, 1);
        expect(
          container.read(narrationAudioControllerProvider).cachedBytes,
          0,
        );
        expect(
          container.read(narrationAudioControllerProvider).isPlaying,
          isFalse,
        );
      },
    );
  });

  group('NarrationPlayerBar Widget Davranışı', () {
    testWidgets(
      'Ses kaydı yoksa tamamen gizlenir; manifestte varsa Sesli Dinle çubuğu açılır',
      (WidgetTester tester) async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'kissadan_narration_widget_',
        );
        addTearDown(() async {
          try {
            if (tempDir.existsSync()) {
              await tempDir.delete(recursive: true);
            }
          } catch (_) {}
        });

        final Uint8List oggBytes = _fakeOggPayload(size: 1024);
        final String manifestBody = jsonEncode(<String, Object?>{
          'schema_version': 1,
          'language': 'tr',
          'base_url': RemoteUrls.narrationBaseUrl,
          'items': <String, Object?>{
            'kissa_01': <String, Object?>{
              'category': 'kissalar',
              'path': 'kissalar/kissa_01.ogg',
              'url': '${RemoteUrls.narrationBaseUrl}/kissalar/kissa_01.ogg',
              'duration_sec': 60.0,
              'size_bytes': oggBytes.length,
            },
          },
        });

        final MockClient mockHttp = MockClient((http.Request req) async {
          if (req.url.toString() == RemoteUrls.narrationManifest) {
            return http.Response(manifestBody, 200);
          }
          if (req.url.toString().endsWith('/kissalar/kissa_01.ogg')) {
            return http.Response.bytes(oggBytes, 200);
          }
          return http.Response('not found', 404);
        });

        final _FakeNarrationPlaybackEngine fakeEngine =
            _FakeNarrationPlaybackEngine();
        final NarrationAudioService service = NarrationAudioService(
          httpClient: mockHttp,
          cacheRootResolver: () async => tempDir,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              narrationAudioServiceProvider.overrideWithValue(service),
              narrationPlaybackEngineProvider.overrideWithValue(fakeEngine),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: Column(
                  children: <Widget>[
                    NarrationPlayerBar(
                      itemId: 'kissa_unvoiced_99',
                      category: 'kissalar',
                      title: 'Sessiz Kayıt',
                    ),
                    NarrationPlayerBar(
                      itemId: 'kissa_01',
                      category: 'kissalar',
                      title: 'Aynı Gemideyiz',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold)),
        );
        await tester.runAsync(
          () => container
              .read(narrationAudioControllerProvider.notifier)
              .initialize(refreshRemote: true),
        );
        await tester.pumpAndSettle();

        // Manifestte olmayan kayıt için sıfır kırık buton (tamamen gizli)
        expect(
          find.byKey(const ValueKey<String>('narration_player_bar_kissa_unvoiced_99')),
          findsNothing,
        );

        // Manifestteki kayıt için zarif oynatıcı çubuğu görünür
        expect(
          find.byKey(const ValueKey<String>('narration_player_bar_kissa_01')),
          findsOneWidget,
        );
        expect(find.text('Sesli Dinle'), findsOneWidget);
        expect(find.text('1x'), findsOneWidget);

        // Oynata basınca ses iner, çalmaya başlar ve -10s / +10s düğmeleri görünür
        await tester.tap(
          find.byKey(const ValueKey<String>('narration_play_btn_kissa_01')),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('narration_rewind_kissa_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('narration_forward_kissa_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('narration_slider_kissa_01')),
          findsOneWidget,
        );

        // Test bitiminde timer sızıntısı olmaması için durdur
        await tester.tap(
          find.byKey(const ValueKey<String>('narration_play_btn_kissa_01')),
        );
        await tester.pump();

        // 4 dilde de sıfır AI/Klon/TTS ifadesi doğrulaması
        for (final AppLanguage lang in AppLanguage.values) {
          final AppL10n l10n = AppL10n(lang);
          final String joined = <String>[
            l10n.t('narrationListenTitle'),
            l10n.t('narrationSubtitle'),
            l10n.t('narrationClearCacheTitle'),
          ].join(' ').toLowerCase();
          expect(joined, isNot(contains('tts')));
          expect(joined, isNot(contains('klon')));
          expect(joined, isNot(contains('yapay')));
        }
      },
    );
  });
}
