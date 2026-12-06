import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/features/mosques/directions_launcher.dart';
import 'package:kissadan_ogren/features/mosques/mosque_models.dart';
import 'package:kissadan_ogren/features/mosques/mosques_repository.dart';
import 'package:kissadan_ogren/features/mosques/nearby_mosques_view.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_models.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_repository.dart';
import 'package:kissadan_ogren/features/prayer_times/prayer_times_screen.dart';
import 'package:kissadan_ogren/features/qibla/qibla_calculator.dart';
import 'package:kissadan_ogren/features/qibla/qibla_mosques_tab.dart';
import 'package:kissadan_ogren/features/qibla/qibla_provider.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_feedback_service.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_models.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_screen.dart';

/// 1x1 şeffaf PNG (çevrimdışı `flutter_map` widget testleri için sıfır ağ trafiği).
final Uint8List _kTransparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _OfflineMemoryTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_kTransparentPng);
  }
}

class _FakeCompassHeadingSource implements CompassHeadingSource {
  final StreamController<CompassSample> controller =
      StreamController<CompassSample>.broadcast();

  @override
  Stream<CompassSample> watchHeading() => controller.stream;

  void emitHeading(double heading) {
    controller.add(CompassSample(headingDegrees: heading, accuracy: 5.0));
  }

  Future<void> dispose() => controller.close();
}

class _RecordingQiblaHaptic implements QiblaHapticFeedback {
  int alignCount = 0;

  @override
  Future<void> onAligned() async {
    alignCount++;
  }
}

class _RecordingDirectionsLauncher implements DirectionsLauncher {
  final List<Mosque> openedMosques = <Mosque>[];
  final List<Uri> launchedGeoUris = <Uri>[];

  @override
  Future<bool> openDirections(Mosque mosque) async {
    openedMosques.add(mosque);
    launchedGeoUris.add(mosque.buildGeoDirectionsUri());
    return true;
  }
}

class _RecordingTasbihFeedback implements TasbihFeedbackService {
  final List<TasbihFeedbackMode> stepModes = <TasbihFeedbackMode>[];
  final List<TasbihFeedbackMode> completedModes = <TasbihFeedbackMode>[];

  @override
  Future<void> onStep(TasbihFeedbackMode mode) async {
    stepModes.add(mode);
  }

  @override
  Future<void> onTargetCompleted(TasbihFeedbackMode mode) async {
    completedModes.add(mode);
  }
}

/// Verilen ay için gerçekçi AlAdhan `calendarByCity` JSON yanıtı üretir.
String _buildMockAlAdhanMonthJson({
  required int year,
  required int month,
}) {
  final int daysInMonth = DateTime(year, month + 1, 0).day;
  final List<Map<String, dynamic>> data = <Map<String, dynamic>>[];

  for (int day = 1; day <= daysInMonth; day++) {
    final String dd = day.toString().padLeft(2, '0');
    final String mm = month.toString().padLeft(2, '0');
    data.add(<String, dynamic>{
      'timings': <String, String>{
        'Fajr': '06:34 (+03)',
        'Sunrise': '08:05 (+03)',
        'Dhuhr': '12:58 (+03)',
        'Asr': '15:24 (+03)',
        'Maghrib': '17:41 (+03)',
        'Isha': '19:06 (+03)',
      },
      'date': <String, dynamic>{
        'gregorian': <String, dynamic>{
          'date': '$dd-$mm-$year',
        },
        'hijri': <String, dynamic>{
          'day': '${((day + 19) % 29) + 1}',
          'month': <String, dynamic>{'number': 6},
          'year': '1448',
        },
      },
    });
  }

  return jsonEncode(<String, dynamic>{
    'code': 200,
    'status': 'OK',
    'data': data,
  });
}

/// Gerçekçi OpenStreetMap Overpass API JSON yanıtı üretir.
String _buildMockOverpassJson() {
  return jsonEncode(<String, dynamic>{
    'version': 0.6,
    'elements': <Map<String, dynamic>>[
      <String, dynamic>{
        'type': 'way',
        'id': 2001,
        'center': <String, double>{'lat': 41.0054, 'lon': 28.9768},
        'tags': <String, String>{
          'amenity': 'place_of_worship',
          'religion': 'muslim',
          'name': 'Sultanahmet Camii',
          'addr:street': 'At Meydanı Cd.',
          'addr:district': 'Fatih',
          'addr:city': 'İstanbul',
        },
      },
      <String, dynamic>{
        'type': 'node',
        'id': 2002,
        'lat': 41.0086,
        'lon': 28.9802,
        'tags': <String, String>{
          'amenity': 'place_of_worship',
          'religion': 'muslim',
          'name:tr': 'Ayasofya-i Kebîr Cami-i Şerîfi',
          'addr:neighbourhood': 'Sultanahmet',
          'addr:district': 'Fatih',
        },
      },
      <String, dynamic>{
        'type': 'node',
        'id': 2003,
        'lat': 41.0161,
        'lon': 28.9640,
        'tags': <String, String>{
          'amenity': 'place_of_worship',
          'religion': 'muslim',
          'name': 'Süleymaniye Camii',
          'addr:district': 'Fatih',
        },
      },
    ],
  });
}

void main() {
  group('Faz 2 — Mimari, Ücretsiz Harita Kuralı ve Faz 1 Uyumluluğu', () {
    test('pubspec.yaml ücretsiz harita paketlerini içerir ve ücretli SDK içermez',
        () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('flutter_map:'));
      expect(pubspec, contains('latlong2:'));
      expect(pubspec, contains('url_launcher:'));
      expect(pubspec, contains('flutter_compass:'));

      // Ücretli harita SDK'ları kesinlikle yasaktır
      expect(pubspec, isNot(contains('google_maps_flutter')));
      expect(pubspec, isNot(contains('mapbox_maps_flutter')));
      expect(pubspec, isNot(contains('mapbox_gl')));
      expect(pubspec, isNot(contains('here_sdk')));
      expect(pubspec, isNot(contains('apple_maps_flutter')));
    });

    test('Faz 1 Drift şema sürümü 1 ve pastel tema tokenları korunur', () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      expect(db.schemaVersion, 1);
      final List<String> tables = await db.listUserTableNames();
      expect(tables.length, 6);
      expect(AppColors.marbleScaffold, const Color(0xFFF5F7F6));
      expect(AppColors.lapisPrimary, const Color(0xFF132A46));
      expect(AppColors.nightGround, const Color(0xFF0B1522));
    });
  });

  group('Faz 2 — Namaz Vakitleri (AlAdhan method=13 + 30 Günlük Önbellek)', () {
    test(
        'AlAdhan API method=13 ile 30 günlük vakit önbelleğe alınır, ikinci okuma sıfır ağ isteğiyle önbellekten döner ve çevrimdışı düşüş çalışır',
        () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final List<Uri> requestedUris = <Uri>[];
      bool failNetwork = false;

      final MockClient mockInner = MockClient((http.Request request) async {
        requestedUris.add(request.url);
        if (failNetwork) {
          throw const SocketException('Çevrimdışı test');
        }
        final List<String> segments = request.url.pathSegments;
        final int year = int.parse(segments[segments.length - 2]);
        final int month = int.parse(segments.last);
        return http.Response(
          _buildMockAlAdhanMonthJson(year: year, month: month),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final SecureHttpClient httpClient = SecureHttpClient(inner: mockInner);
      addTearDown(httpClient.close);

      final DateTime fixedNow = DateTime(2026, 12, 3, 13, 30, 0);
      final PrayerTimesRepository repo = PrayerTimesRepository(
        database: db,
        httpClient: httpClient,
        clock: () => fixedNow,
      );

      // 1) İlk yükleme: Aralık + Ocak çekilip 30 gün önbelleğe yazılır
      final PrayerTimesBundle firstLoad =
          await repo.loadPrayerTimes(cityName: 'İstanbul');
      expect(firstLoad.isFromCache, isFalse);
      expect(firstLoad.upcomingDays.length, 30);
      expect(firstLoad.today.dateKey, '2026-12-03');
      expect(firstLoad.today.fajr, '06:34');
      expect(firstLoad.today.methodId, 13);
      expect(firstLoad.today.hijriDate, contains('Cemâziyelâhir 1448'));

      // Tüm istekler HTTPS ve method=13 olmalı
      expect(requestedUris, isNotEmpty);
      for (final Uri uri in requestedUris) {
        expect(uri.scheme, 'https');
        expect(uri.host, 'api.aladhan.com');
        expect(uri.queryParameters['method'], '13');
        expect(uri.queryParameters['city'], 'İstanbul');
        expect(uri.queryParameters['country'], 'Turkey');
      }

      // Drift tablosunda tam 30 gün kayıtlı
      final List<PrayerTimeCacheEntry> dbRows =
          await db.select(db.prayerTimesCache).get();
      expect(dbRows.length, 30);

      // 2) İkinci yükleme: ağ isteği atmadan doğrudan 30 günlük önbellekten döner
      final int callsAfterFirst = requestedUris.length;
      final PrayerTimesBundle cachedLoad =
          await repo.loadPrayerTimes(cityName: 'İstanbul');
      expect(cachedLoad.isFromCache, isTrue);
      expect(cachedLoad.isOfflineFallback, isFalse);
      expect(cachedLoad.upcomingDays.length, 30);
      expect(requestedUris.length, callsAfterFirst);

      // 3) Zorla yenileme sırasında internet koparsa yerel önbelleğe güvenli düşüş
      failNetwork = true;
      final PrayerTimesBundle offlineFallback = await repo.loadPrayerTimes(
        cityName: 'İstanbul',
        forceRefresh: true,
      );
      expect(offlineFallback.isFromCache, isTrue);
      expect(offlineFallback.isOfflineFallback, isTrue);
      expect(offlineFallback.today.dhuhr, '12:58');
    });

    test('Sıradaki vakit ve gece yarısı sonrası yarının İmsak geri sayımı doğru hesaplanır',
        () {
      final DailyPrayerTimes today = DailyPrayerTimes(
        cityName: 'İstanbul',
        dateKey: '2026-12-03',
        hijriDate: '23 Cemâziyelâhir 1448',
        fajr: '06:34',
        sunrise: '08:05',
        dhuhr: '12:58',
        asr: '15:24',
        maghrib: '17:41',
        isha: '19:06',
        cachedAt: DateTime(2026, 12, 3),
      );
      final DailyPrayerTimes tomorrow = DailyPrayerTimes(
        cityName: 'İstanbul',
        dateKey: '2026-12-04',
        hijriDate: '24 Cemâziyelâhir 1448',
        fajr: '06:35',
        sunrise: '08:06',
        dhuhr: '12:58',
        asr: '15:24',
        maghrib: '17:41',
        isha: '19:06',
        cachedAt: DateTime(2026, 12, 3),
      );

      final NextPrayerInfo midday = calculateNextPrayerInfo(
        today: today,
        now: DateTime(2026, 12, 3, 13, 30, 0),
        tomorrow: tomorrow,
      );
      expect(midday.currentPrayer, PrayerName.dhuhr);
      expect(midday.nextPrayer, PrayerName.asr);
      expect(midday.formattedRemaining, '01:54:00');
      expect(midday.isTomorrow, isFalse);

      final NextPrayerInfo lateNight = calculateNextPrayerInfo(
        today: today,
        now: DateTime(2026, 12, 3, 22, 35, 0),
        tomorrow: tomorrow,
      );
      expect(lateNight.currentPrayer, PrayerName.isha);
      expect(lateNight.nextPrayer, PrayerName.fajr);
      expect(lateNight.isTomorrow, isTrue);
      expect(lateNight.formattedRemaining, '08:00:00');
    });

    testWidgets(
      'PrayerTimesScreen çevrimdışı mock veriyle 6 vakti, geri sayımı ve şehir seçiciyi gösterir',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final InMemorySecureStore secureStore = InMemorySecureStore();

        final MockClient mockInner = MockClient((http.Request request) async {
          final List<String> segments = request.url.pathSegments;
          final int year = int.parse(segments[segments.length - 2]);
          final int month = int.parse(segments.last);
          return http.Response(
            _buildMockAlAdhanMonthJson(year: year, month: month),
            200,
          );
        });
        final SecureHttpClient httpClient = SecureHttpClient(inner: mockInner);
        addTearDown(httpClient.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(secureStore),
              secureHttpClientProvider.overrideWithValue(httpClient),
              clockProvider.overrideWithValue(
                () => DateTime(2026, 12, 3, 13, 30, 0),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: PrayerTimesScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('İstanbul, Türkiye'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('prayer_countdown_text')),
            findsOneWidget);
        expect(find.text('01:54:00'), findsOneWidget);
        expect(find.text('İmsak'), findsOneWidget);
        expect(find.text('Öğle'), findsOneWidget);
        expect(find.text('İkindi'), findsOneWidget);
        expect(find.text('Akşam'), findsOneWidget);
        expect(find.text('Yatsı'), findsOneWidget);

        // Şehir seçiciden Konya'yı seç
        await tester.tap(
          find.byKey(const ValueKey<String>('prayer_city_selector_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('prayer_city_search_field')),
          'Konya',
        );
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('prayer_city_item_42')));
        await tester.pumpAndSettle();

        expect(find.text('Konya, Türkiye'), findsOneWidget);
      },
    );
  });

  group('Faz 2 — Kıble Pusulası (Küresel Trigonometri + Hizalanma Titreşimi)', () {
    test('İstanbul, Ankara ve İzmir için Kâbe yön açısı ve sapma doğru hesaplanır',
        () {
      final double istanbul = QiblaCalculator.calculateQiblaBearing(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      final double ankara = QiblaCalculator.calculateQiblaBearing(
        latitude: 39.9334,
        longitude: 32.8597,
      );
      final double izmir = QiblaCalculator.calculateQiblaBearing(
        latitude: 38.4237,
        longitude: 27.1428,
      );

      expect(istanbul, closeTo(151.6, 0.5));
      expect(ankara, closeTo(159.8, 0.5));
      expect(izmir, closeTo(143.7, 0.5));

      expect(
        QiblaCalculator.shortestAngleDelta(
          headingDegrees: 355,
          qiblaBearingDegrees: 5,
        ),
        closeTo(10.0, 0.01),
      );
      expect(
        QiblaCalculator.shortestAngleDelta(
          headingDegrees: 5,
          qiblaBearingDegrees: 355,
        ),
        closeTo(-10.0, 0.01),
      );
      expect(
        QiblaCalculator.isAlignedWithQibla(
          headingDegrees: 150.0,
          qiblaBearingDegrees: 151.6,
        ),
        isTrue,
      );
    });

    testWidgets(
      'Kıble pusulası sensör akışına göre yönlendirir ve ±3° hizalandığında titreşim tetikler',
      (WidgetTester tester) async {
        final _FakeCompassHeadingSource fakeCompass =
            _FakeCompassHeadingSource();
        addTearDown(fakeCompass.dispose);
        final _RecordingQiblaHaptic fakeHaptic = _RecordingQiblaHaptic();
        final InMemorySecureStore secureStore = InMemorySecureStore();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(secureStore),
              compassHeadingSourceProvider.overrideWithValue(fakeCompass),
              qiblaHapticFeedbackProvider.overrideWithValue(fakeHaptic),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: QiblaMosquesTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sensör verisi gelmeden önce statik Kıble açısı görünür
        expect(find.byKey(const ValueKey<String>('qibla_compass_dial')),
            findsOneWidget);

        // 120° yönü -> henüz hizalı değil, sağa dön komutu
        fakeCompass.emitHeading(120.0);
        await tester.pumpAndSettle();
        expect(find.textContaining('Sağa'), findsOneWidget);
        expect(fakeHaptic.alignCount, 0);

        // 151.5° -> İstanbul Kıblesiyle (±3°) hizalı -> titreşim 1 kez tetiklenir
        fakeCompass.emitHeading(151.5);
        await tester.pumpAndSettle();
        expect(find.text('Kıble Yönündesiniz'), findsOneWidget);
        expect(fakeHaptic.alignCount, 1);

        // Küçük dalgalanmada (152.0°) tekrar titreşim atmaz (histerezis)
        fakeCompass.emitHeading(152.0);
        await tester.pump();
        expect(fakeHaptic.alignCount, 1);
      },
    );
  });

  group(
      'Faz 2 — Yakındaki Camiler (flutter_map + Overpass 5 km + Özel User-Agent + 24 Saat Önbellek + geo:)',
      () {
    test(
        'Overpass API 5 km sorgusu, özel User-Agent, 24 saatlik önbellek ve ücretsiz geo: yol tarifi doğru çalışır',
        () async {
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      int httpCallCount = 0;
      String? capturedUserAgent;
      String? capturedBody;
      Uri? capturedUri;
      bool failNetwork = false;

      final MockClient mockInner = MockClient((http.Request request) async {
        httpCallCount++;
        capturedUri = request.url;
        capturedUserAgent = request.headers['User-Agent'];
        capturedBody = request.body;
        if (failNetwork) {
          throw const SocketException('Overpass çevrimdışı');
        }
        return http.Response.bytes(
          utf8.encode(_buildMockOverpassJson()),
          200,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });
      final SecureHttpClient httpClient = SecureHttpClient(inner: mockInner);
      addTearDown(httpClient.close);

      DateTime currentClock = DateTime(2026, 12, 3, 10, 0, 0);
      final MosquesRepository repo = MosquesRepository(
        database: db,
        httpClient: httpClient,
        clock: () => currentClock,
      );

      // 1) İlk sorgu Overpass API'ye gider
      final NearbyMosquesResult first = await repo.loadNearbyMosques(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      expect(httpCallCount, 1);
      expect(first.isFromCache, isFalse);
      expect(first.mosques.length, 3);
      expect(capturedUri, MosquesRepository.overpassEndpoint);
      expect(capturedUserAgent, MosquesRepository.osmUserAgent);
      expect(Uri.decodeQueryComponent(capturedBody!), contains('around:5000'));
      expect(
        Uri.decodeQueryComponent(capturedBody!),
        contains('"religion"="muslim"'),
      );

      // Mesafeye göre artan sırada gelmeli (Ayasofya en yakın)
      expect(first.mosques.first.name, 'Ayasofya-i Kebîr Cami-i Şerîfi');
      expect(
        first.mosques[0].distanceMeters,
        lessThan(first.mosques[1].distanceMeters),
      );

      // Ücretsiz geo: URI doğrulaması
      final Uri geoUri = first.mosques.first.buildGeoDirectionsUri();
      expect(geoUri.scheme, 'geo');
      expect(geoUri.toString(), startsWith('geo:41.008600,28.980200?q='));

      // 2) 12 saat sonra aynı bölgede -> 24 saatlik önbellekten sıfır ağ isteğiyle döner
      currentClock = currentClock.add(const Duration(hours: 12));
      final NearbyMosquesResult cached = await repo.loadNearbyMosques(
        latitude: 41.0083,
        longitude: 28.9785,
      );
      expect(cached.isFromCache, isTrue);
      expect(httpCallCount, 1);
      expect(cached.mosques.length, 3);

      // 3) 25 saat sonra -> önbellek süresi dolar, yeni Overpass isteği atılır
      currentClock = currentClock.add(const Duration(hours: 13));
      final NearbyMosquesResult refreshed = await repo.loadNearbyMosques(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      expect(refreshed.isFromCache, isFalse);
      expect(httpCallCount, 2);

      // 4) İnternet kopukken süresi geçmiş olsa bile yerel önbelleğe güvenli düşüş
      currentClock = currentClock.add(const Duration(hours: 30));
      failNetwork = true;
      final NearbyMosquesResult offlineFallback = await repo.loadNearbyMosques(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      expect(offlineFallback.isFromCache, isTrue);
      expect(offlineFallback.isOfflineFallback, isTrue);
      expect(offlineFallback.mosques.length, 3);
    });

    testWidgets(
      'NearbyMosquesView flutter_map haritasını, cami listesini ve ücretsiz geo: yol tarifini çalıştırır',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final InMemorySecureStore secureStore = InMemorySecureStore();
        final _RecordingDirectionsLauncher directionsLauncher =
            _RecordingDirectionsLauncher();

        final MockClient mockInner = MockClient((http.Request request) async {
          return http.Response.bytes(
            utf8.encode(_buildMockOverpassJson()),
            200,
            headers: <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        });
        final SecureHttpClient httpClient = SecureHttpClient(inner: mockInner);
        addTearDown(httpClient.close);

        tester.view.physicalSize = const Size(1080, 2200);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              secureStoreProvider.overrideWithValue(secureStore),
              secureHttpClientProvider.overrideWithValue(httpClient),
              osmTileProviderProvider
                  .overrideWithValue(_OfflineMemoryTileProvider()),
              directionsLauncherProvider.overrideWithValue(directionsLauncher),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: QiblaMosquesTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Yakındaki Camiler alt sekmesine geç
        await tester.tap(find.text('Yakındaki Camiler'));
        await tester.pumpAndSettle();

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
        expect(find.text('Ayasofya-i Kebîr Cami-i Şerîfi'), findsOneWidget);
        expect(find.text('Sultanahmet Camii'), findsOneWidget);

        // Sultanahmet Camii'nin ücretsiz geo: yol tarifini aç
        final Finder dirButton =
            find.byKey(const ValueKey<String>('mosque_directions_way/2001'));
        await tester.ensureVisible(dirButton);
        await tester.tap(dirButton);
        await tester.pumpAndSettle();

        expect(directionsLauncher.openedMosques.length, 1);
        expect(directionsLauncher.openedMosques.single.name, 'Sultanahmet Camii');
        expect(directionsLauncher.launchedGeoUris.single.scheme, 'geo');
      },
    );
  });

  group('Faz 2 — Dijital Zikirmatik (Sesli / Titreşimli / Sessiz + Drift Kalıcılığı)',
      () {
    testWidgets(
      'Mod geçişleri, hedef tamamlama, özel zikir ekleme ve yeniden açılışta kalıcılık eksiksiz çalışır',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final _RecordingTasbihFeedback feedback = _RecordingTasbihFeedback();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              tasbihFeedbackServiceProvider.overrideWithValue(feedback),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const TasbihScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dijital Zikirmatik'), findsOneWidget);
        expect(find.text('Sübhanallah'), findsWidgets);

        // 1) Varsayılan Titreşimli modda +1 dokunuş
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_increment_button')));
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
        expect(feedback.stepModes, <TasbihFeedbackMode>[
          TasbihFeedbackMode.haptic,
        ]);

        // 2) Sesli moda geç ve +1 dokunuş
        await tester.tap(find.text('Sesli'));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_increment_button')));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        expect(feedback.stepModes.last, TasbihFeedbackMode.sound);

        // 3) Sessiz moda geç ve +1 dokunuş
        await tester.tap(find.text('Sessiz'));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_increment_button')));
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);
        expect(feedback.stepModes.last, TasbihFeedbackMode.silent);

        // Drift veritabanında anlık kalıcılık doğrulaması
        final TasbihSession? persisted = await db.getActiveTasbihSession();
        expect(persisted, isNotNull);
        expect(persisted!.currentCount, 3);
        expect(persisted.totalCount, 3);
        expect(persisted.feedbackMode, 'silent');

        // 4) Özel zikir ekle (hedef = 2) ve hedef tamamlama geri bildirimini doğrula
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_add_custom_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('tasbih_custom_title_field')),
          'Salavat-ı Şerife',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('tasbih_custom_target_field')),
          '2',
        );
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_custom_save_button')));
        await tester.pumpAndSettle();

        // Sesli moda alıp 2 kez dokun -> 2. dokunuşta hedef tamamlanır
        await tester.tap(find.text('Sesli'));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_increment_button')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('tasbih_increment_button')));
        await tester.pumpAndSettle();

        expect(feedback.completedModes, <TasbihFeedbackMode>[
          TasbihFeedbackMode.sound,
        ]);
        expect(
          find.text('Hedef tamamlandı! Devam etmek için dokunun.'),
          findsOneWidget,
        );

        // 5) Yeniden açılış simülasyonu: aynı Drift veritabanı ile taze ProviderScope
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('reopened_tasbih_scope'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              tasbihFeedbackServiceProvider.overrideWithValue(feedback),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const TasbihScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Salavat-ı Şerife'), findsWidgets);
        expect(find.text('2'), findsOneWidget);
      },
    );
  });
}
