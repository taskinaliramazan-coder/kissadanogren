import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kissadan_ogren/core/config/remote_urls.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/notifications/local_prayer_notification_service.dart';
import 'package:kissadan_ogren/core/notifications/notification_deep_link.dart';
import 'package:kissadan_ogren/core/notifications/notification_models.dart';
import 'package:kissadan_ogren/core/notifications/notification_provider.dart';
import 'package:kissadan_ogren/core/notifications/spark_fcm_service.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/content_repository.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/home_vakit_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_game_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_models.dart';
import 'package:material_ui/material_ui.dart';

class _SpyLocalGateway implements LocalNotificationGateway {
  final List<({int id, String title, String channelId, String? payload})>
      shown =
      <({int id, String title, String channelId, String? payload})>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> schedulePrayerNotification(
    ScheduledPrayerNotification notification, {
    required bool soundEnabled,
    required bool vibrationEnabled,
  }) async {}

  @override
  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    String? payload,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
  }) async {
    shown.add((id: id, title: title, channelId: channelId, payload: payload));
  }

  @override
  Future<void> cancelNotification(int id) async {}

  @override
  Future<void> cancelAllPrayerNotifications() async {}

  @override
  Future<List<int>> listPendingNotificationIds() async => const <int>[];
}

class _SpyFcmGateway implements SparkFcmGateway {
  final Set<String> subscribed = <String>{};
  final List<String> unsubscribed = <String>[];

  @override
  Future<bool> ensureInitialized() async => true;

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {}

  @override
  Future<void> subscribeToTopic(String topic) async {
    subscribed.add(topic);
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    subscribed.remove(topic);
    unsubscribed.add(topic);
  }

  @override
  void attachForegroundListener(LocalNotificationGateway localGateway) {}
}

void main() {
  group('Kıssadan Öğren — Özel Denetim & Bildirim Test Paketi', () {
    test(
      'NotificationDeepLink yalnızca güvenilir HTTPS YouTube/Instagram URL\'lerini kabul eder ve payload gidiş-dönüşünü korur',
      () {
        expect(
          NotificationDeepLink.parseAllowedSocialUri(
            'https://www.youtube.com/watch?v=abc123',
          ),
          isNotNull,
        );
        expect(
          NotificationDeepLink.parseAllowedSocialUri(
            'https://youtu.be/xyz789',
          ),
          isNotNull,
        );
        expect(
          NotificationDeepLink.parseAllowedSocialUri(
            'https://www.instagram.com/reel/C9test/',
          ),
          isNotNull,
        );
        // HTTP veya yabancı domain reddedilir
        expect(
          NotificationDeepLink.parseAllowedSocialUri(
            'http://www.youtube.com/watch?v=abc123',
          ),
          isNull,
        );
        expect(
          NotificationDeepLink.parseAllowedSocialUri(
            'https://evil.example.com/phish',
          ),
          isNull,
        );

        final NotificationDeepLink fromFcm = NotificationDeepLink.fromFcmData(
          const <String, dynamic>{
            'id': 'yt_demo1',
            'platform': 'youtube',
            'title': 'Sevr Mağarası Kıssası',
            'url': 'https://www.youtube.com/shorts/demo1',
            'route': 'library_new_releases',
          },
        );
        expect(fromFcm.kind, NotificationDeepLinkKind.externalSocial);
        expect(fromFcm.hasSafeExternalUrl, isTrue);

        final NotificationDeepLink roundTrip =
            NotificationDeepLink.fromPayload(fromFcm.encodePayload());
        expect(roundTrip.kind, NotificationDeepLinkKind.externalSocial);
        expect(roundTrip.url, 'https://www.youtube.com/shorts/demo1');
        expect(roundTrip.itemId, 'yt_demo1');

        // Zararlı URL gelse bile güvenli biçimde İlim Kütüphanesi -> Yeni Yayınlar'a düşer
        final NotificationDeepLink fallback = NotificationDeepLink.fromFcmData(
          const <String, dynamic>{
            'platform': 'instagram',
            'url': 'https://untrusted.test/x',
            'route': 'library_new_releases',
          },
        );
        expect(fallback.kind, NotificationDeepLinkKind.libraryNewReleases);
      },
    );

    test(
      'SparkFcmTopic.newReleases (yeni_icerikler) varsayılan abonedir ve senkron/abonelik kaldırma çalışır',
      () async {
        expect(SparkFcmTopic.newReleases.topicKey, 'yeni_icerikler');
        expect(SparkFcmTopic.defaults, contains(SparkFcmTopic.newReleases));

        final _SpyFcmGateway fcm = _SpyFcmGateway();
        final _SpyLocalGateway local = _SpyLocalGateway();
        final SparkFcmTopicManager manager = SparkFcmTopicManager(
          gateway: fcm,
          localGateway: local,
        );

        await manager.syncTopics(const PrayerNotificationPreferences());
        expect(fcm.subscribed, contains('yeni_icerikler'));

        await manager.syncTopics(
          const PrayerNotificationPreferences(
            subscribedTopics: <SparkFcmTopic>{SparkFcmTopic.dailyContent},
          ),
        );
        expect(fcm.subscribed, isNot(contains('yeni_icerikler')));
        expect(fcm.unsubscribed, contains('yeni_icerikler'));
      },
    );

    test(
      'ContentRepository JSON kaynak doğrulaması, social_feed.json senkronu ve forceRefreshAll çalışır',
      () async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final MockClient mock = MockClient((http.Request req) async {
          final String url = req.url.toString();
          if (url == RemoteUrls.manifest) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'files': <String, Object?>{
                    'library_ilmihal_fikih': <String, Object?>{
                      'version': 2,
                      'updated_at': '2026-12-07T02:00:00Z',
                    },
                  },
                }),
              ),
              200,
            );
          }
          if (url == RemoteUrls.libraryIlmihalFikih) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'items': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'f_sync_1',
                      'title': 'Abdestin Farzları',
                      'body': 'Kur\'an-ı Kerim\'de dört farz bildirilir.',
                      'source': "Kur'an-ı Kerim, Mâide Suresi, 5:6",
                    },
                  ],
                }),
              ),
              200,
            );
          }
          if (url == RemoteUrls.socialFeed) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'schema_version': 1,
                  'topic': 'yeni_icerikler',
                  'items': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'yt_v1',
                      'platform': 'youtube',
                      'kind': 'shorts',
                      'title': 'Sabır ve Tevekkül Kıssası',
                      'url': 'https://www.youtube.com/shorts/v1demo',
                      'published_at': '2026-12-07T01:00:00Z',
                      'source': 'Kıssadan Öğren Resmî YouTube Kanalı',
                    },
                    <String, Object?>{
                      'id': 'bad_host',
                      'platform': 'youtube',
                      'title': 'Engellenmeli',
                      'url': 'https://malicious.invalid/v',
                      'published_at': '2026-12-07T01:00:00Z',
                      'source': 'Geçersiz',
                    },
                  ],
                }),
              ),
              200,
            );
          }
          return http.Response('not found', 404);
        });

        final ContentRepository repo = ContentRepository(
          database: db,
          httpClient: SecureHttpClient(inner: mock),
        );

        final int total = await repo.forceRefreshAll();
        expect(total, 2); // 1 modül + social_feed.json
        expect(await repo.getLastSyncIso(), isNotNull);

        final List<SocialFeedItem> feed = await repo.loadSocialFeed();
        expect(feed.length, 1);
        expect(feed.first.id, 'yt_v1');

        // Boş kaynak reddi
        expect(
          ContentRepository.hasStrictSourceIntegrity(
            const <String, dynamic>{
              'items': <Map<String, dynamic>>[
                <String, dynamic>{'id': 'x', 'source': '   '},
              ],
            },
            'items',
          ),
          isFalse,
        );
      },
    );

    test(
      'GitHub Actions workflow ve sync_social_feed.py dosyaları mevcuttur',
      () {
        expect(
          File('.github/workflows/social_feed_sync.yml').existsSync(),
          isTrue,
        );
        expect(File('scripts/sync_social_feed.py').existsSync(), isTrue);
        expect(File('docs/data/social_feed.json').existsSync(), isTrue);
        expect(File('tool/kissadan_denetim.dart').existsSync(), isTrue);
      },
    );

    testWidgets(
      'Menzil & Hikmet zarsız Usturlap çarkı, 2-4 oyuncu seçimi ve durak diyalogları hatasız çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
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
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LudoGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('ludo_mode_local')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('ludo_count_3')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('menzil_astrolabe_wheel')),
          findsOneWidget,
        );
        final Finder spinBtn =
            find.byKey(const ValueKey<String>('menzil_spin_button'));
        await tester.scrollUntilVisible(
          spinBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(spinBtn);
        await tester.pumpAndSettle();
        await tester.tap(spinBtn);
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 900));

        final Finder opt0 =
            find.byKey(const ValueKey<String>('ludo_hikmet_opt_0'));
        if (opt0.evaluate().isNotEmpty) {
          await tester.tap(opt0);
          await tester.pumpAndSettle();
          final Finder contBtn =
              find.byKey(const ValueKey<String>('ludo_hikmet_continue_btn'));
          if (contBtn.evaluate().isNotEmpty) {
            await tester.ensureVisible(contBtn);
            await tester.pumpAndSettle();
            await tester.tap(contBtn);
            await tester.pumpAndSettle();
          }
        }
        final Finder dhikrBtn =
            find.byKey(const ValueKey<String>('menzil_dhikr_collect_btn'));
        if (dhikrBtn.evaluate().isNotEmpty) {
          await tester.tap(dhikrBtn);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Kelâm & Kavram 130 kaynaklı kart destesini yükler, kart değişiminde çakışma olmadan kaynak gösterir',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final Map<String, dynamic> raw = jsonDecode(
          File(TabooDeckLoader.sourcedAssetPath).readAsStringSync(),
        ) as Map<String, dynamic>;
        final List<dynamic> cards = raw['cards'] as List<dynamic>;
        expect(cards.length, greaterThanOrEqualTo(130));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const TabooGameScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder start =
            find.byKey(const ValueKey<String>('taboo_start_button'));
        await tester.scrollUntilVisible(
          start,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(start);
        await tester.pumpAndSettle();

        final String w1 = tester
                .widget<Text>(find.byKey(const ValueKey<String>('taboo_main_word')))
                .data ??
            '';
        expect(w1, isNotEmpty);

        await tester.tap(find.byKey(const ValueKey<String>('taboo_btn_pass')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('taboo_main_word')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tarih-i İslâm Atlası kronoloji doğrulaması ve dikey zaman çizelgesi bölümü çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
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
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HistoryJourneyScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder reorder =
            find.byKey(const ValueKey<String>('history_chrono_reorderable'));
        await tester.scrollUntilVisible(
          reorder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(reorder, findsOneWidget);
        expect(find.byType(ReorderableListView), findsOneWidget);

        final Finder checkBtn =
            find.byKey(const ValueKey<String>('history_chrono_check_btn'));
        await tester.ensureVisible(checkBtn);
        await tester.pumpAndSettle();
        await tester.tap(checkBtn);
        await tester.pumpAndSettle();

        final Finder atlasTimeline = find.byKey(
          const ValueKey<String>('history_atlas_timeline_section'),
        );
        await tester.scrollUntilVisible(
          atlasTimeline,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(atlasTimeline, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Takvim yaprağı ileri/geri gün kaydırma tarih metnini günceller',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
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
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: HomeVakitScreen(
                  onOpenKissa: () {},
                  onOpenQuran: () {},
                  onOpenTasbih: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder dateFinder =
            find.byKey(const ValueKey<String>('vakit_leaf_date_text'));
        expect(dateFinder, findsOneWidget);
        final String todayLabel = tester.widget<Text>(dateFinder).data ?? '';

        await tester
            .tap(find.byKey(const ValueKey<String>('vakit_next_day_btn')));
        await tester.pumpAndSettle();
        final String nextLabel = tester.widget<Text>(dateFinder).data ?? '';
        expect(nextLabel, isNot(equals(todayLabel)));

        await tester
            .tap(find.byKey(const ValueKey<String>('vakit_prev_day_btn')));
        await tester.pumpAndSettle();
        final String backLabel = tester.widget<Text>(dateFinder).data ?? '';
        expect(backLabel, equals(todayLabel));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'İlim Kütüphanesi Yeni Yayınlar anahtarı yeni_icerikler FCM konusuyla senkron çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _SpyFcmGateway fcm = _SpyFcmGateway();
        final _SpyLocalGateway local = _SpyLocalGateway();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              sparkFcmGatewayProvider.overrideWithValue(fcm),
              localNotificationGatewayProvider.overrideWithValue(local),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const IlimKutuphanesiScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(fcm.subscribed, contains('yeni_icerikler'));

        await tester.tap(
          find.byKey(const ValueKey<String>('library_releases_notif_pill')),
        );
        await tester.pumpAndSettle();
        expect(fcm.subscribed, isNot(contains('yeni_icerikler')));
        expect(
          await db.getPreference(ContentRepository.prefNewReleasesNotif),
          'false',
        );
      },
    );

    testWidgets(
      'Ayarlar sürüm numarasına 7 dokunuş + PIN ile gizli AdminAuditScreen açılır, test bildirimleri ve dil/tema kısayolları çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 892);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _SpyLocalGateway local = _SpyLocalGateway();
        final _SpyFcmGateway fcm = _SpyFcmGateway();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              localNotificationGatewayProvider.overrideWithValue(local),
              sparkFcmGatewayProvider.overrideWithValue(fcm),
            ],
            child: Consumer(
              builder: (BuildContext context, WidgetRef ref, _) {
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: ref.watch(themeModeProvider),
                  home: const SettingsScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Normal kullanıcıya yönetici paneli görünmez
        expect(find.text('Yönetici & Denetim Paneli'), findsNothing);

        final Finder versionTarget =
            find.byKey(const ValueKey<String>('settings_version_tap_target'));
        await tester.scrollUntilVisible(
          versionTarget,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // 6 dokunuşta diyalog açılmaz
        for (int i = 0; i < 6; i++) {
          await tester.tap(versionTarget);
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          find.byKey(const ValueKey<String>('admin_pin_dialog')),
          findsNothing,
        );

        // 7. dokunuşta PIN diyaloğu açılır
        await tester.tap(versionTarget);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('admin_pin_dialog')),
          findsOneWidget,
        );

        // Yanlış PIN reddedilir
        await tester.enterText(
          find.byKey(const ValueKey<String>('admin_pin_input')),
          '0000',
        );
        await tester
            .tap(find.byKey(const ValueKey<String>('admin_pin_submit_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Geçersiz PIN.'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('admin_audit_screen')),
          findsNothing,
        );

        // Doğru PIN ile gizli panel açılır
        await tester.enterText(
          find.byKey(const ValueKey<String>('admin_pin_input')),
          '1453',
        );
        await tester
            .tap(find.byKey(const ValueKey<String>('admin_pin_submit_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('admin_audit_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('admin_health_status_banner')),
          findsOneWidget,
        );

        // 3 tür yerel test bildirimi gönder
        final Finder releaseBtn =
            find.byKey(const ValueKey<String>('admin_test_notif_release'));
        await tester.scrollUntilVisible(
          releaseBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('admin_test_notif_prayer')));
        await tester.pump();
        await tester
            .tap(find.byKey(const ValueKey<String>('admin_test_notif_friday')));
        await tester.pump();
        await tester.tap(releaseBtn);
        await tester.pumpAndSettle();
        expect(local.shown.length, 3);
        expect(
          local.shown.last.channelId,
          NotificationChannelIds.newReleases,
        );

        // Hızlı tema ve dil kısayolu çalışır
        final Finder darkChip =
            find.byKey(const ValueKey<String>('admin_theme_dark'));
        await tester.scrollUntilVisible(
          darkChip,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(darkChip);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
