import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/location/location_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/sharing/share_service.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/daily_content/content_models.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_provider.dart';
import 'package:kissadan_ogren/features/daily_content/daily_content_repository.dart';
import 'package:kissadan_ogren/features/daily_content/daily_contents_screen.dart';
import 'package:kissadan_ogren/features/favorites/favorites_screen.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/features/ready_messages/ready_messages_screen.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/main.dart';

class _RecordingShareService extends ContentShareService {
  final List<String> copiedTexts = <String>[];
  final List<({String text, String? subject})> sharedCalls =
      <({String text, String? subject})>[];
  final List<({String fileName, int byteLength, String? subject})>
      sharedImages = <({String fileName, int byteLength, String? subject})>[];

  @override
  Future<void> copyText(String text) async {
    copiedTexts.add(text);
  }

  @override
  Future<ShareOutcome> shareText({
    required String text,
    String? subject,
  }) async {
    sharedCalls.add((text: text, subject: subject));
    return ShareOutcome.shared;
  }

  @override
  Future<ShareOutcome> shareImage({
    required Uint8List bytes,
    required String fileName,
    String? text,
    String? subject,
  }) async {
    sharedImages.add((
      fileName: fileName,
      byteLength: bytes.length,
      subject: subject,
    ));
    return ShareOutcome.shared;
  }
}

class _StringAssetBundle extends CachingAssetBundle {
  _StringAssetBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final String? content = _assets[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    final List<int> bytes = utf8.encode(content);
    return ByteData.sublistView(Uint8List.fromList(bytes));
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

String _readRealFallbackAssetJson() {
  return File('assets/data/fallback_content.json').readAsStringSync();
}

String _buildRemote14DayJson(DateTime startDate) {
  final List<Map<String, dynamic>> daily = <Map<String, dynamic>>[];
  final List<String> dateKeys = buildDateWindowKeys(startDate, 14);
  for (int i = 0; i < dateKeys.length; i++) {
    final String date = dateKeys[i];
    final int dayNo = i + 1;
    daily.addAll(<Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'remote_ayet_$dayNo',
        'type': 'ayet',
        'date': date,
        'title': 'Uzak Ayet $dayNo',
        'body': 'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
        'source_ref': 'İnşirah Suresi, 5 (Diyanet Meali)',
      },
      <String, dynamic>{
        'id': 'remote_hadis_$dayNo',
        'type': 'hadis',
        'date': date,
        'title': 'Uzak Hadis $dayNo',
        'body': 'Ameller ancak niyetlere göredir.',
        'source_ref': 'Sahîh-i Buhârî, Bed\'ü\'l-Vahy, 1',
      },
      <String, dynamic>{
        'id': 'remote_soz_$dayNo',
        'type': 'soz',
        'date': date,
        'title': 'Uzak Söz $dayNo',
        'body': 'Samimiyet az işi bereketlendirir.',
        'source_ref': 'Kıssadan Öğren — Tefekkür Notu',
      },
      <String, dynamic>{
        'id': 'remote_kissa_$dayNo',
        'type': 'kissa',
        'date': date,
        'title': 'Uzak Kıssa $dayNo',
        'body': 'İki katlı gemi misali toplumsal sorumluluğu hatırlatır.',
        'source_ref': 'Sahîh-i Buhârî, Şirket, 6',
      },
    ]);
  }

  return jsonEncode(<String, dynamic>{
    'schema_version': 1,
    'updated_at': startDate.toIso8601String(),
    'daily_contents': daily,
    'ready_messages': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'remote_msg_cuma',
        'category': 'cuma',
        'title': 'Huzurlu Cuma',
        'body': 'Dualarınızın kabul olduğu hayırlı bir Cuma dilerim.',
      },
      <String, dynamic>{
        'id': 'remote_msg_kandil',
        'category': 'kandil',
        'title': 'Mübarek Kandil',
        'body': 'Gönlünüze huzur getiren hayırlı kandiller dilerim.',
      },
      <String, dynamic>{
        'id': 'remote_msg_bayram',
        'category': 'bayram',
        'title': 'Bayram Tebriği',
        'body': 'Sevdiklerinizle sağlık ve huzur dolu hayırlı bayramlar dilerim.',
      },
    ],
  });
}

void main() {
  group('Faz 3 — Statik JSON Şeması ve fallback_content.json Doğrulaması', () {
    test('assets/data/fallback_content.json şema v1 ve 14 günlük 4 kategoriyi karşılar',
        () {
      final String raw = _readRealFallbackAssetJson();
      final StaticContentPayload payload = StaticContentPayload.parseJson(
        raw,
        fetchedAt: DateTime(2026, 12, 3),
      );

      expect(payload.schemaVersion, StaticContentPayload.supportedSchemaVersion);
      expect(payload.dailyContents.length, greaterThanOrEqualTo(56));

      final Set<String> dates =
          payload.dailyContents.map((DailyContentItem e) => e.contentDate).toSet();
      expect(dates.length, greaterThanOrEqualTo(14));

      for (final DailyContentType type in DailyContentType.values) {
        final List<DailyContentItem> ofType = payload.dailyContents
            .where((DailyContentItem e) => e.type == type)
            .toList();
        expect(
          ofType.length,
          greaterThanOrEqualTo(14),
          reason: '${type.storageKey} için en az 14 günlük yedek içerik olmalı',
        );
      }

      for (final DailyContentItem item in payload.dailyContents) {
        expect(item.sourceRef.trim(), isNotEmpty);
        expect(item.title.trim(), isNotEmpty);
        expect(item.body.trim(), isNotEmpty);
      }

      final Set<ReadyMessageCategory> categories =
          payload.readyMessages.map((ReadyMessageItem m) => m.category).toSet();
      expect(
        categories,
        containsAll(<ReadyMessageCategory>[
          ReadyMessageCategory.cuma,
          ReadyMessageCategory.kandil,
          ReadyMessageCategory.bayram,
        ]),
      );
    });

    test('Hatalı schema_version veya eksik source_ref şema istisnası fırlatır', () {
      expect(
        () => StaticContentPayload.parseJson(
          '{"schema_version": 99, "daily_contents": [], "ready_messages": []}',
          fetchedAt: DateTime(2026, 12, 3),
        ),
        throwsA(isA<StaticContentSchemaException>()),
      );

      expect(
        () => StaticContentPayload.parseJson(
          jsonEncode(<String, dynamic>{
            'schema_version': 1,
            'updated_at': '2026-12-03T00:00:00Z',
            'daily_contents': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'bad_1',
                'type': 'ayet',
                'date': '2026-12-03',
                'title': 'Eksik Kaynak',
                'body': 'Metin',
                'source_ref': '',
              },
            ],
            'ready_messages': <dynamic>[],
          }),
          fetchedAt: DateTime(2026, 12, 3),
        ),
        throwsA(isA<StaticContentSchemaException>()),
      );
    });
  });

  group('Faz 3 — 14 Günlük Drift Önbelleği ve Çevrimdışı Yedek Mimarisi', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('HTTPS statik JSON 14 gün önbelleğe yazılır, ikinci çağrıda sıfır ağ isteği yapılır',
        () async {
      final DateTime now = DateTime(2026, 12, 3, 9, 0);
      int requestCount = 0;

      // 14 günden eski bir kayıt ekle; senkronizasyonda temizlenmeli.
      await db.upsertDailyContent(
        DailyContentsCompanion.insert(
          contentId: 'stale_old_item',
          type: 'ayet',
          title: 'Eski Kayıt',
          body: 'Temizlenmeli',
          sourceRef: 'Arşiv',
          contentDate: '2026-11-01',
        ),
      );

      final SecureHttpClient client = SecureHttpClient(
        inner: MockClient((http.Request req) async {
          requestCount++;
          expect(req.url.scheme, 'https');
          return http.Response(
            _buildRemote14DayJson(now),
            200,
            headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      addTearDown(client.close);

      final DailyContentRepository repo = DailyContentRepository(
        database: db,
        httpClient: client,
        assetBundle: _StringAssetBundle(<String, String>{
          DailyContentRepository.fallbackAssetPath: _readRealFallbackAssetJson(),
        }),
        clock: () => now,
      );

      // 1) İlk çağrı: uzak HTTPS'ten çeker ve 14 günü (56 kayıt) Drift'e yazar.
      final DailyContentBundle first = await repo.loadContent();
      expect(requestCount, 1);
      expect(first.isFromCache, isFalse);
      expect(first.cachedDateKeys.length, 14);
      expect(first.todayItems.length, 4);

      final List<DailyContentEntry> dbRows = await db.getAllDailyContents();
      expect(dbRows.length, 56);
      expect(
        dbRows.any((DailyContentEntry r) => r.contentId == 'stale_old_item'),
        isFalse,
      );

      // 2) İkinci çağrı: 14 günlük taze önbellekten sıfır ağ isteğiyle döner.
      final DailyContentBundle second = await repo.loadContent();
      expect(requestCount, 1);
      expect(second.isFromCache, isTrue);
      expect(second.cachedDateKeys.length, 14);
      expect(second.todayItems.map((DailyContentItem e) => e.type).toSet().length, 4);
    });

    test('İnternet yokken assets/data/fallback_content.json 14 gün olarak yüklenir ve önbelleklenir',
        () async {
      // Gelecek bir tarih seçerek yedek havuzun her tarihte 14 güne projekte edildiğini doğrula.
      final DateTime futureDate = DateTime(2027, 6, 15, 10, 30);
      final SecureHttpClient offlineClient = SecureHttpClient(
        inner: MockClient((_) async {
          throw const SocketException('Çevrimdışı');
        }),
      );
      addTearDown(offlineClient.close);

      final DailyContentRepository repo = DailyContentRepository(
        database: db,
        httpClient: offlineClient,
        assetBundle: _StringAssetBundle(<String, String>{
          DailyContentRepository.fallbackAssetPath: _readRealFallbackAssetJson(),
        }),
        clock: () => futureDate,
      );

      final DailyContentBundle bundle = await repo.loadContent();
      expect(bundle.isOfflineFallback, isTrue);
      expect(bundle.isBundledFallback, isTrue);
      expect(bundle.todayDateKey, '2027-06-15');
      expect(bundle.cachedDateKeys.length, 14);
      expect(bundle.todayItems.length, 4);
      expect(
        bundle.todayItems.map((DailyContentItem e) => e.type).toSet(),
        containsAll(DailyContentType.values),
      );
      expect(bundle.readyMessages.length, greaterThanOrEqualTo(12));

      // Yedekten 14 günün Drift `daily_contents` tablosuna da kalıcı yazıldığını doğrula.
      final List<DailyContentEntry> savedRows = await db.getAllDailyContents();
      expect(savedRows.length, 56);
    });
  });

  group('Faz 3 — Günlük İçerikler, Hazır Mesajlar ve Favorilerim Arşivi UI', () {
    testWidgets(
      'Günlük İçerikler 4 kartı gösterir, filtreler, gün değiştirir ve favori ekler',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _RecordingShareService shareService = _RecordingShareService();
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAssetBundleProvider.overrideWithValue(
                _StringAssetBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath:
                      _readRealFallbackAssetJson(),
                }),
              ),
              contentShareServiceProvider.overrideWithValue(shareService),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12, 0)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: DailyContentsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3 Aralık 2026'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('daily_card_ayet')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('daily_card_hadis')), findsOneWidget);

        // Kıssa filtresini seç ve Kıssadan Öğren hikâyesini favorile
        await tester.tap(find.byKey(const ValueKey<String>('daily_filter_kissa')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('daily_card_kissa')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('daily_card_ayet')), findsNothing);
        expect(find.text('Aynı Gemideyiz'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('daily_favorite_kissa_01')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('daily_contents_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('daily_favorite_kissa_01')),
        );
        await tester.pumpAndSettle();

        final List<FavoriteEntry> savedFavs = await db.getAllFavorites();
        expect(savedFavs.length, 1);
        expect(savedFavs.single.itemId, 'kissa_01');
        expect(savedFavs.single.itemType, 'kissa');

        // 14 günlük önbellek içinde sonraki güne geçiş
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('daily_next_day_button')),
          -200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('daily_contents_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('daily_next_day_button')));
        await tester.pumpAndSettle();
        expect(find.text('4 Aralık 2026'), findsOneWidget);
        expect(find.text('Sağındaki Çocuğun Hakkı'), findsOneWidget);
      },
    );

    testWidgets(
      'Hazır Mesajlar (Cuma/Kandil/Bayram) filtreleme, kopyalama, paylaşma ve favorileme çalışır',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _RecordingShareService shareService = _RecordingShareService();
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAssetBundleProvider.overrideWithValue(
                _StringAssetBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath:
                      _readRealFallbackAssetJson(),
                }),
              ),
              contentShareServiceProvider.overrideWithValue(shareService),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12, 0)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: ReadyMessagesScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Cuma kategorisini filtrele, kopyala ve paylaş
        await tester.tap(find.byKey(const ValueKey<String>('message_filter_cuma')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ready_message_card_msg_cuma_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('ready_message_card_msg_kandil_01')),
          findsNothing,
        );

        await tester.tap(find.byKey(const ValueKey<String>('message_copy_msg_cuma_01')));
        await tester.pumpAndSettle();
        expect(shareService.copiedTexts.length, 1);
        expect(shareService.copiedTexts.single, contains('Cuma'));

        await tester.tap(find.byKey(const ValueKey<String>('message_share_msg_cuma_01')));
        await tester.pumpAndSettle();
        expect(shareService.sharedCalls.length, 1);
        expect(shareService.sharedCalls.single.subject, contains('Cuma'));

        // Kandil ve Bayram filtreleri de doğru çalışır
        await tester.tap(find.byKey(const ValueKey<String>('message_filter_kandil')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ready_message_card_msg_kandil_01')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('message_filter_bayram')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('ready_message_card_msg_bayram_01')),
          findsOneWidget,
        );

        // Bayram mesajını favorile
        await tester.tap(
          find.byKey(const ValueKey<String>('message_favorite_msg_bayram_01')),
        );
        await tester.pumpAndSettle();

        final List<FavoriteEntry> favs = await db.getAllFavorites();
        expect(favs.length, 1);
        expect(favs.single.itemId, 'msg_bayram_01');
        expect(favs.single.itemType, 'mesaj');
      },
    );

    testWidgets(
      'Favorilerim arşivi Drift kayıtlarını kategoriyle filtreler, paylaşır ve siler',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _RecordingShareService shareService = _RecordingShareService();

        await db.upsertFavorite(
          FavoritesCompanion.insert(
            itemId: 'ayet_01',
            itemType: 'ayet',
            title: 'Güçlükle Beraber Kolaylık',
            body: 'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
            sourceRef: const Value('İnşirah Suresi, 5-6 (Diyanet Meali)'),
          ),
        );
        await db.upsertFavorite(
          FavoritesCompanion.insert(
            itemId: 'msg_cuma_01',
            itemType: 'mesaj',
            title: 'Huzur ve Bereket Cuması',
            body: 'Hayırlı ve mübarek bir Cuma dilerim.',
            sourceRef: const Value('Cuma'),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              contentShareServiceProvider.overrideWithValue(shareService),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const FavoritesScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kaydedilenler'), findsOneWidget);
        expect(find.text('Güçlükle Beraber Kolaylık'), findsOneWidget);
        expect(find.text('Huzur ve Bereket Cuması'), findsOneWidget);

        // Mesaj filtresi
        final Finder mesajFilter =
            find.byKey(const ValueKey<String>('favorites_filter_mesaj'));
        await tester.ensureVisible(mesajFilter);
        await tester.pumpAndSettle();
        await tester.tap(mesajFilter);
        await tester.pumpAndSettle();
        expect(find.text('Huzur ve Bereket Cuması'), findsOneWidget);
        expect(find.text('Güçlükle Beraber Kolaylık'), findsNothing);

        // Paylaş ve kaldır
        await tester.tap(
          find.byKey(const ValueKey<String>('favorite_share_mesaj::msg_cuma_01')),
        );
        await tester.pumpAndSettle();
        expect(shareService.sharedCalls.length, 1);

        await tester.tap(
          find.byKey(const ValueKey<String>('favorite_remove_mesaj::msg_cuma_01')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Huzur ve Bereket Cuması'), findsNothing);
        final List<FavoriteEntry> remaining = await db.getAllFavorites();
        expect(remaining.length, 1);
        expect(remaining.single.itemId, 'ayet_01');
      },
    );
  });

  group('Faz 3 — Ayarlar Ekranı (Tema, 3 Kademeli Yazı Boyutu, Şehir) ve Taşma Testi',
      () {
    testWidgets(
      'Karanlık mod, 3 kademeli yazı boyutu ve 81 il şehir değiştirme anlık uygulanır ve kalıcı kaydedilir',
      (WidgetTester tester) async {
        final InMemorySecureStore secureStore = InMemorySecureStore();
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAssetBundleProvider.overrideWithValue(
                _StringAssetBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath:
                      _readRealFallbackAssetJson(),
                }),
              ),
              initialThemeModeProvider.overrideWithValue(ThemeMode.light),
              initialTextScaleProvider.overrideWithValue(AppTextScale.normal),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialSelectedCityProvider.overrideWithValue(kDefaultTurkeyCity),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Ayarlar ekranını aç
        await tester.tap(find.byKey(const ValueKey<String>('quick_action_settings')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);

        // 1) Karanlık mod geçişi
        await tester.tap(find.text('Karanlık'));
        await tester.pumpAndSettle();
        final MaterialApp appAfterDark =
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(appAfterDark.themeMode, ThemeMode.dark);
        expect(await SecurePrefs(secureStore).getThemeMode(), ThemeMode.dark);

        // 2) 3 kademeli yazı boyutu: Büyük -> Çok Büyük
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_font_scale_large')),
        );
        await tester.pumpAndSettle();
        expect(await SecurePrefs(secureStore).getFontScaleKey(), 'large');

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_font_scale_extra_large')),
        );
        await tester.pumpAndSettle();
        expect(await SecurePrefs(secureStore).getFontScaleKey(), 'extra_large');
        expect(await db.getPreference('font_scale'), 'extra_large');

        final BuildContext settingsContext =
            tester.element(find.byType(SettingsScreen));
        expect(
          MediaQuery.textScalerOf(settingsContext).scale(16.0),
          closeTo(16.0 * AppTextScale.extraLarge.factor, 0.01),
        );

        // 3) Şehir değiştirme (İstanbul -> Konya 42)
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('settings_change_city_button')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('settings_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_change_city_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('settings_city_search_field')),
          'Konya',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('settings_city_item_42')));
        await tester.pumpAndSettle();

        expect(find.text('Konya'), findsOneWidget);
        expect(await SecurePrefs(secureStore).getSelectedCity(), 'Konya');
        expect(await db.getPreference('selected_city'), 'Konya');
      },
    );

    testWidgets(
      'En büyük yazı boyutunda (Çok Büyük 1.30x) dar 360px ekranda tüm Faz 3 ekranlarında sıfır taşma oluşur',
      (WidgetTester tester) async {
        // Dar mobil cihaz boyutu simülasyonu (360x740 mantıksal piksel)
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemorySecureStore secureStore = InMemorySecureStore();
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final SecureHttpClient offlineClient = SecureHttpClient(
          inner: MockClient((_) async => throw const SocketException('Offline')),
        );
        addTearDown(offlineClient.close);

        // Namaz vakti kartının da büyük yazı boyutunda taşmadığını doğrulamak için 1 günlük vakit ekle
        await db.upsertPrayerTime(
          PrayerTimesCacheCompanion.insert(
            cityName: 'İstanbul',
            dateKey: formatDateKey(DateTime(2026, 12, 3)),
            hijriDate: const Value('23 Cemâziyelâhir 1448'),
            fajr: '06:34',
            sunrise: '08:05',
            dhuhr: '12:58',
            asr: '15:24',
            maghrib: '17:41',
            isha: '19:06',
          ),
        );
        await db.upsertFavorite(
          FavoritesCompanion.insert(
            itemId: 'kissa_01',
            itemType: 'kissa',
            title: 'Aynı Gemideyiz',
            body: 'Peygamber Efendimiz (s.a.v.) toplumsal sorumluluğu bir gemi misaliyle anlattı.',
            sourceRef: const Value('Sahîh-i Buhârî, Şirket, 6'),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              appDatabaseProvider.overrideWithValue(db),
              secureHttpClientProvider.overrideWithValue(offlineClient),
              contentAssetBundleProvider.overrideWithValue(
                _StringAssetBundle(<String, String>{
                  DailyContentRepository.fallbackAssetPath:
                      _readRealFallbackAssetJson(),
                }),
              ),
              initialThemeModeProvider.overrideWithValue(ThemeMode.light),
              initialTextScaleProvider.overrideWithValue(AppTextScale.extraLarge),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialSelectedCityProvider.overrideWithValue(kDefaultTurkeyCity),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 14, 0)),
            ],
            child: const KissadanOgrenApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Eski sabit üst Kur'an | Kıssa barı kaldırılmıştır
        expect(find.byKey(const ValueKey<String>('top_pill_quran')), findsNothing);
        expect(find.byKey(const ValueKey<String>('top_pill_kissa')), findsNothing);

        // 5 Alt Sekme: Keşfet (filtre + Tefekkür & Hâl), Kıble, Oyunlar, İbadet (360px 1.30x taşma testi)
        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_1')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey<String>('explore_filter_peace')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final Finder reflectionTile =
            find.byKey(const ValueKey<String>('explore_bento_reflection'));
        await tester.ensureVisible(reflectionTile);
        await tester.pumpAndSettle();
        await tester.tap(reflectionTile);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_2')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey<String>('bottom_nav_item_3')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Favorilerim Arşivi
        await tester.tap(find.byKey(const ValueKey<String>('quick_action_favorites')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Ayarlar + Şehir Seçici Alt Sayfası
        await tester.tap(find.byKey(const ValueKey<String>('quick_action_settings')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('settings_change_city_button')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('settings_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_change_city_button')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
