import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/audio_player_service.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/sharing/share_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/daily_content/content_models.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_provider.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_repository.dart';
import 'package:kissadan_ogren/features/daily_content/daily_contents_screen.dart';
import 'package:kissadan_ogren/features/daily_content/semantic_search_engine.dart';
import 'package:kissadan_ogren/features/ready_messages/ready_messages_screen.dart';

class _MapAssetBundle extends CachingAssetBundle {
  _MapAssetBundle(this._assets, {this.binaryAssets = const <String, Uint8List>{}});

  final Map<String, String> _assets;
  final Map<String, Uint8List> binaryAssets;

  @override
  Future<ByteData> load(String key) async {
    final Uint8List? bin = binaryAssets[key];
    if (bin != null) {
      return ByteData.sublistView(bin);
    }
    final String? content = _assets[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final String? content = _assets[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    return content;
  }
}

class _FakeAudioService implements ContentAudioService {
  final List<({String? audioAsset, String? audioUrl, String fallbackText})>
      played = <({String? audioAsset, String? audioUrl, String fallbackText})>[];
  int stopCount = 0;

  @override
  void setOnCompleted(VoidCallback? callback) {}

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async {
    played.add((
      audioAsset: audioAsset,
      audioUrl: audioUrl,
      fallbackText: fallbackText,
    ));
    return (audioAsset != null && audioAsset.isNotEmpty)
        ? AudioPlayMode.studioAudio
        : AudioPlayMode.deviceTts;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

class _FakeShareService extends ContentShareService {
  final List<({String fileName, int bytes})> sharedImages =
      <({String fileName, int bytes})>[];
  final List<String> sharedTexts = <String>[];

  @override
  Future<void> copyText(String text) async {}

  @override
  Future<ShareOutcome> shareText({required String text, String? subject}) async {
    sharedTexts.add(text);
    return ShareOutcome.shared;
  }

  @override
  Future<ShareOutcome> shareImage({
    required Uint8List bytes,
    required String fileName,
    String? text,
    String? subject,
  }) async {
    sharedImages.add((fileName: fileName, bytes: bytes.length));
    return ShareOutcome.shared;
  }
}

void main() {
  group('Faz 5 — Kaggle Anlamsal Arama, Geniş Görsel Kütüphanesi ve Sesli Kıssa', () {
    test('assets/data/semantic_index.json geçerli ve his/kavram aramalarını bulur', () {
      final String rawIndex =
          File('assets/data/semantic_index.json').readAsStringSync();
      final String rawFallback =
          File('assets/data/fallback_content.json').readAsStringSync();

      final SemanticContentIndex index = SemanticContentIndex.parseJson(rawIndex);
      final StaticContentPayload payload = StaticContentPayload.parseJson(
        rawFallback,
        fetchedAt: DateTime(2026, 12, 3),
      );

      expect(index.hasSemanticModel, isTrue);
      expect(index.concepts.length, greaterThanOrEqualTo(10));
      expect(index.featuredConcepts.length, greaterThanOrEqualTo(4));

      final List<SemanticSearchResult> feelResults = index.search(
        query: 'daraldım',
        items: payload.dailyContents,
      );
      expect(feelResults, isNotEmpty);
      expect(feelResults.first.matchedConceptLabel, isNotNull);

      final List<SemanticSearchResult> gemiResults = index.search(
        query: 'İki katlı gemi',
        items: payload.dailyContents,
      );
      expect(
        gemiResults.any((SemanticSearchResult r) => r.item.contentId == 'kissa_01'),
        isTrue,
      );
    });

    test('28 hazır mesaj görseli ve 14 sesli kıssa MP3 dosyası diskte eksiksiz ve bağlı', () {
      final String rawFallback =
          File('assets/data/fallback_content.json').readAsStringSync();
      final StaticContentPayload payload = StaticContentPayload.parseJson(
        rawFallback,
        fetchedAt: DateTime(2026, 12, 3),
      );

      // 28 görsel kart (12 Cuma + 6 Kandil + 6 Bayram + 4 Ramazan)
      expect(payload.readyMessages.length, greaterThanOrEqualTo(28));
      final int cumaCount = payload.readyMessages
          .where((ReadyMessageItem m) => m.category == ReadyMessageCategory.cuma)
          .length;
      expect(cumaCount, greaterThanOrEqualTo(12));

      for (final ReadyMessageItem msg in payload.readyMessages) {
        expect(msg.imageAsset, isNotNull, reason: '${msg.id} image_asset eksik');
        expect(
          File(msg.imageAsset!).existsSync(),
          isTrue,
          reason: 'Görsel dosyası eksik: ${msg.imageAsset}',
        );
      }

      // 14 sesli kıssa MP3
      final List<DailyContentItem> kissas = payload.dailyContents
          .where((DailyContentItem i) => i.type == DailyContentType.kissa)
          .toList();
      expect(kissas.length, greaterThanOrEqualTo(14));
      for (final DailyContentItem kissa in kissas) {
        expect(kissa.audioAsset, isNotNull, reason: '${kissa.contentId} audio_asset eksik');
        expect(
          File(kissa.audioAsset!).existsSync(),
          isTrue,
          reason: 'Ses dosyası eksik: ${kissa.audioAsset}',
        );
      }
    });

    testWidgets(
      'Günlük İçerikler ekranında akıllı arama, Sesli Dinle ve dar 360px 1.30x taşmasız çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _FakeAudioService audioService = _FakeAudioService();
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        final String fallbackJson =
            File('assets/data/fallback_content.json').readAsStringSync();
        final String semanticJson =
            File('assets/data/semantic_index.json').readAsStringSync();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAudioServiceProvider.overrideWithValue(audioService),
              contentAssetBundleProvider.overrideWithValue(
                _MapAssetBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath: fallbackJson,
                  SemanticContentIndex.defaultAssetPath: semanticJson,
                }),
              ),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12, 0)),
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
              home: const Scaffold(body: DailyContentsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Kıssa filtresini seç ve Sesli Dinle'ye bas
        await tester.tap(find.byKey(const ValueKey<String>('daily_filter_kissa')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('daily_listen_kissa_01')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('daily_contents_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('daily_listen_kissa_01')));
        await tester.pumpAndSettle();
        expect(audioService.played.length, 1);
        expect(audioService.played.single.audioAsset, 'assets/audio/kissa/kissa_01.mp3');

        // Tekrar basınca durdurur
        await tester.tap(find.byKey(const ValueKey<String>('daily_listen_kissa_01')));
        await tester.pumpAndSettle();
        expect(audioService.stopCount, 1);

        // Yukarı kaydırıp Tümü filtresine dön ve "daraldım" ara
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('daily_filter_all')),
          -200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('daily_contents_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('daily_filter_all')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('daily_search_field')),
          'daraldım',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('daily_search_summary')),
          findsOneWidget,
        );
        expect(find.textContaining('akıllı eşleşme bulundu'), findsOneWidget);

        // Aramayı temizle ve öne çıkan ilk kavram çipine dokun
        await tester.tap(
          find.byKey(const ValueKey<String>('daily_search_clear_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('semantic_chip_sabir_zorluk')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('akıllı eşleşme bulundu'), findsOneWidget);
      },
    );

    testWidgets(
      'Hazır Mesajlar ekranında Cuma görsel kartı görünür ve Görsel Paylaş gerçek JPEG ile tetiklenir',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _FakeShareService shareService = _FakeShareService();
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        final String fallbackJson =
            File('assets/data/fallback_content.json').readAsStringSync();
        final Uint8List cumaImgBytes =
            File('assets/images/messages/msg_cuma_01.jpg').readAsBytesSync();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentShareServiceProvider.overrideWithValue(shareService),
              contentAssetBundleProvider.overrideWithValue(
                _MapAssetBundle(
                  <String, String>{
                    DailyContentRepository.fallbackAssetPath: fallbackJson,
                  },
                  binaryAssets: <String, Uint8List>{
                    'assets/images/messages/msg_cuma_01.jpg': cumaImgBytes,
                  },
                ),
              ),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12, 0)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: ReadyMessagesScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('message_image_preview_msg_cuma_01')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('message_share_image_msg_cuma_01')),
        );
        await tester.pumpAndSettle();

        expect(shareService.sharedImages.length, 1);
        expect(shareService.sharedImages.single.fileName, 'msg_cuma_01.jpg');
        expect(shareService.sharedImages.single.bytes, greaterThan(10000));
      },
    );
  });
}
