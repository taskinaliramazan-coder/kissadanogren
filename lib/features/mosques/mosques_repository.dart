import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/database/app_database.dart';
import '../../core/security/secure_prefs.dart';
import '../qibla/qibla_calculator.dart';
import 'mosque_models.dart';

/// Yakındaki camiler deposu hatası.
class MosquesRepositoryException implements Exception {
  const MosquesRepositoryException(this.message);

  final String message;

  @override
  String toString() => 'MosquesRepositoryException: $message';
}

/// OpenStreetMap Overpass API (5 km yarıçap, özel User-Agent) ve Drift
/// `nearby_mosques_cache` 24 saatlik önbellek deposu.
class MosquesRepository {
  MosquesRepository({
    required AppDatabase database,
    required this.httpClient,
    DateTime Function()? clock,
  })  : _db = database,
        _clock = clock ?? DateTime.now;

  static final Uri overpassEndpoint =
      Uri.parse('https://overpass-api.de/api/interpreter');

  /// Birincil Overpass sunucusu meşgul/timeout olduğunda kullanılan ücretsiz HTTPS yedek sunucular.
  static final List<Uri> overpassEndpoints = <Uri>[
    overpassEndpoint,
    Uri.parse('https://overpass.kumi.systems/api/interpreter'),
    Uri.parse('https://lz4.overpass-api.de/api/interpreter'),
  ];

  /// OpenStreetMap kullanım politikasına uyumlu özel User-Agent başlığı.
  static const String osmUserAgent =
      'KissadanOgrenApp/1.0 (OpenStreetMap Overpass; +https://kissadanogren.app)';

  /// 5 km (5000 m) varsayılan arama yarıçapı.
  static const int defaultRadiusMeters = 5000;

  /// Yerel SQLite önbellek geçerlilik süresi (24 saat).
  static const Duration cacheTtl = Duration(hours: 24);

  /// Önbellek merkez konum toleransı (500 m içinde yeniden sorgu atılmaz).
  static const double cacheCenterToleranceMeters = 500.0;

  final AppDatabase _db;
  final SecureHttpClient httpClient;
  final DateTime Function() _clock;

  /// Verilen koordinat etrafındaki 5 km yarıçaptaki camiler için hızlı Overpass QL sorgusu üretir.
  static String buildOverpassQuery({
    required double latitude,
    required double longitude,
    int radiusMeters = defaultRadiusMeters,
  }) {
    final String lat = latitude.toStringAsFixed(6);
    final String lng = longitude.toStringAsFixed(6);
    return '[out:json][timeout:14];\n'
        '(\n'
        '  nwr["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);\n'
        ');\n'
        'out center 50;';
  }

  /// Overpass JSON yanıtını mesafeye göre sıralı [Mosque] listesine ayrıştırır.
  static List<Mosque> parseOverpassResponse(
    String rawJson, {
    required double originLat,
    required double originLng,
  }) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const MosquesRepositoryException(
        'Overpass API yanıtı beklenen JSON biçiminde değil.',
      );
    }
    final Object? elements = decoded['elements'];
    if (elements is! List<dynamic>) {
      return const <Mosque>[];
    }

    final Map<String, Mosque> deduped = <String, Mosque>{};
    for (final Object? item in elements) {
      if (item is! Map<String, dynamic>) continue;
      final String type = (item['type'] ?? 'node').toString();
      final Object? id = item['id'];
      if (id == null) continue;
      final String osmId = '$type/$id';

      double? lat = _asDouble(item['lat']);
      double? lng = _asDouble(item['lon']);
      if (lat == null || lng == null) {
        final Map<String, dynamic>? center =
            item['center'] as Map<String, dynamic>?;
        lat = _asDouble(center?['lat']);
        lng = _asDouble(center?['lon']);
      }
      if (lat == null || lng == null) continue;

      final Map<String, dynamic> tags =
          (item['tags'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      final String rawName =
          (tags['name:tr'] ?? tags['name'] ?? '').toString().trim();
      final String name = rawName.isEmpty ? 'Cami' : rawName;
      final String? address = _extractAddress(tags);

      final double distanceMeters = QiblaCalculator.calculateHaversineMeters(
        lat1: originLat,
        lng1: originLng,
        lat2: lat,
        lng2: lng,
      );

      deduped[osmId] = Mosque(
        osmId: osmId,
        name: name,
        latitude: lat,
        longitude: lng,
        address: address,
        distanceMeters: distanceMeters,
      );
    }

    final List<Mosque> list = deduped.values.toList()
      ..sort(
        (Mosque a, Mosque b) => a.distanceMeters.compareTo(b.distanceMeters),
      );
    return list;
  }

  /// 24 saatlik yerel önbellek öncelikli yakındaki camileri yükler.
  Future<NearbyMosquesResult> loadNearbyMosques({
    required double latitude,
    required double longitude,
    bool forceRefresh = false,
  }) async {
    final DateTime now = _clock();
    final List<NearbyMosqueCacheEntry> cachedEntries =
        await _db.getCachedNearbyMosques();

    if (cachedEntries.isNotEmpty) {
      final NearbyMosqueCacheEntry sample = cachedEntries.first;
      final Duration age = now.difference(sample.cachedAt).abs();
      final double centerShiftMeters = QiblaCalculator.calculateHaversineMeters(
        lat1: latitude,
        lng1: longitude,
        lat2: sample.queryLat,
        lng2: sample.queryLng,
      );

      final bool isFresh = age < cacheTtl;
      final bool isSameArea = centerShiftMeters <= cacheCenterToleranceMeters;

      if (!forceRefresh && isFresh && isSameArea) {
        final List<Mosque> cachedMosques = cachedEntries.map((entry) {
          final double recalculated = QiblaCalculator.calculateHaversineMeters(
            lat1: latitude,
            lng1: longitude,
            lat2: entry.latitude,
            lng2: entry.longitude,
          );
          return Mosque(
            osmId: entry.osmId,
            name: entry.name,
            latitude: entry.latitude,
            longitude: entry.longitude,
            address: entry.address,
            distanceMeters: recalculated,
          );
        }).toList()
          ..sort((Mosque a, Mosque b) =>
              a.distanceMeters.compareTo(b.distanceMeters));

        return NearbyMosquesResult(
          mosques: cachedMosques,
          queryLat: sample.queryLat,
          queryLng: sample.queryLng,
          isFromCache: true,
          isOfflineFallback: false,
          cachedAt: sample.cachedAt,
          statusMessage: '24 saatlik yerel önbellekten yüklendi',
        );
      }
    }

    try {
      final String query = buildOverpassQuery(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: defaultRadiusMeters,
      );
      List<Mosque>? parsed;
      Object? lastError;

      for (final Uri endpoint in overpassEndpoints) {
        try {
          final http.Response response = await httpClient.post(
            endpoint,
            headers: const <String, String>{
              'User-Agent': osmUserAgent,
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'application/json',
            },
            body: 'data=${Uri.encodeQueryComponent(query)}',
          );
          if (response.statusCode != 200) {
            lastError = MosquesRepositoryException(
              'Overpass API hata kodu: ${response.statusCode}',
            );
            continue;
          }
          parsed = parseOverpassResponse(
            utf8.decode(response.bodyBytes),
            originLat: latitude,
            originLng: longitude,
          );
          break;
        } catch (e) {
          lastError = e;
        }
      }

      if (parsed == null) {
        throw lastError ??
            const MosquesRepositoryException('Overpass sunucularına ulaşılamadı.');
      }

      await _db.replaceNearbyMosquesCache(
        parsed
            .map(
              (Mosque m) => m.toCacheCompanion(
                queryLat: latitude,
                queryLng: longitude,
                cachedAt: now,
              ),
            )
            .toList(),
      );

      return NearbyMosquesResult(
        mosques: parsed,
        queryLat: latitude,
        queryLng: longitude,
        isFromCache: false,
        isOfflineFallback: false,
        cachedAt: now,
        statusMessage:
            'OpenStreetMap (5 km) • ${parsed.length} cami 24 saatliğine önbelleğe alındı',
      );
    } catch (_) {
      if (cachedEntries.isNotEmpty) {
        final List<Mosque> fallback =
            cachedEntries.map(Mosque.fromCacheEntry).toList();
        return NearbyMosquesResult(
          mosques: fallback,
          queryLat: cachedEntries.first.queryLat,
          queryLng: cachedEntries.first.queryLng,
          isFromCache: true,
          isOfflineFallback: true,
          cachedAt: cachedEntries.first.cachedAt,
          statusMessage:
              'Çevrimdışı mod — son kaydedilen yakındaki camiler gösteriliyor',
        );
      }
      throw const MosquesRepositoryException(
        'Yakındaki camiler alınamadı. Lütfen internet bağlantınızı kontrol edip tekrar deneyin.',
      );
    }
  }

  static double? _asDouble(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw);
    return null;
  }

  static String? _extractAddress(Map<String, dynamic> tags) {
    final List<String> parts = <String>[];
    final String? street = tags['addr:street']?.toString().trim();
    final String? houseNumber = tags['addr:housenumber']?.toString().trim();
    final String? neighbourhood =
        (tags['addr:neighbourhood'] ?? tags['addr:suburb'])?.toString().trim();
    final String? district = tags['addr:district']?.toString().trim();
    final String? city = tags['addr:city']?.toString().trim();

    if (street != null && street.isNotEmpty) {
      parts.add(
        houseNumber != null && houseNumber.isNotEmpty
            ? '$street No:$houseNumber'
            : street,
      );
    }
    if (neighbourhood != null && neighbourhood.isNotEmpty) {
      parts.add(neighbourhood);
    }
    if (district != null && district.isNotEmpty) {
      parts.add(district);
    }
    if (city != null && city.isNotEmpty && !parts.contains(city)) {
      parts.add(city);
    }
    if (parts.isEmpty) {
      final String? full = tags['addr:full']?.toString().trim();
      return (full != null && full.isNotEmpty) ? full : null;
    }
    return parts.join(', ');
  }
}
