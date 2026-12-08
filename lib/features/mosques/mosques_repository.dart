import 'dart:convert';
import 'dart:math' as math;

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

/// OpenStreetMap çok katmanlı ücretsiz Cami Bulucu (Overpass + Nominatim + Photon)
/// ve Drift `nearby_mosques_cache` 24 saatlik önbellek deposu.
class MosquesRepository {
  MosquesRepository({
    required AppDatabase database,
    required this.httpClient,
    DateTime Function()? clock,
  })  : _db = database,
        _clock = clock ?? DateTime.now;

  static final Uri overpassEndpoint =
      Uri.parse('https://overpass-api.de/api/interpreter');

  static final Uri kumiOverpassEndpoint =
      Uri.parse('https://overpass.kumi.systems/api/interpreter');

  static final Uri secondaryOverpassEndpoint =
      Uri.parse('https://maps.mail.ru/osm/tools/overpass/api/interpreter');

  /// OpenStreetMap kullanım politikasına uyumlu özel User-Agent başlığı.
  static const String osmUserAgent =
      'KissadanOgrenApp/1.1 (https://taskinaliramazan-coder.github.io/kissadanogren/; kissadaogren@gmail.com)';

  /// 5 km (5000 m) varsayılan arama yarıçapı.
  static const int defaultRadiusMeters = 5000;

  /// Yerel SQLite önbellek geçerlilik süresi (24 saat).
  static const Duration cacheTtl = Duration(hours: 24);

  /// Önbellek merkez konum toleransı (500 m içinde yeniden sorgu atılmaz).
  static const double cacheCenterToleranceMeters = 500.0;

  final AppDatabase _db;
  final SecureHttpClient httpClient;
  final DateTime Function() _clock;

  /// Verilen koordinat etrafındaki 5 km yarıçaptaki camiler için Overpass QL sorgusu üretir.
  static String buildOverpassQuery({
    required double latitude,
    required double longitude,
    int radiusMeters = defaultRadiusMeters,
  }) {
    final String lat = latitude.toStringAsFixed(6);
    final String lng = longitude.toStringAsFixed(6);
    return '[out:json][timeout:10];\n'
        '(\n'
        '  node["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);\n'
        '  way["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);\n'
        ');\n'
        'out center 45;';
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
      final String? address = _extractAddress(tags);
      final String name = rawName.isNotEmpty
          ? rawName
          : (address != null ? '${address.split(',').first} Camii' : 'Cami');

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

  /// OpenStreetMap Nominatim (`jsonv2`) yanıtını [Mosque] listesine ayrıştırır.
  static List<Mosque> parseNominatimResponse(
    String rawJson, {
    required double originLat,
    required double originLng,
    double maxDistanceMeters = 7500,
  }) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! List<dynamic>) return const <Mosque>[];

    final Map<String, Mosque> deduped = <String, Mosque>{};
    for (final Object? item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final double? lat = _asDouble(item['lat']);
      final double? lng = _asDouble(item['lon']);
      if (lat == null || lng == null) continue;

      final double dist = QiblaCalculator.calculateHaversineMeters(
        lat1: originLat,
        lng1: originLng,
        lat2: lat,
        lng2: lng,
      );
      if (dist > maxDistanceMeters) continue;

      final String osmType = (item['osm_type'] ?? 'node').toString();
      final String osmNum = (item['osm_id'] ?? item['place_id'] ?? '').toString();
      if (osmNum.isEmpty) continue;
      final String osmId = '$osmType/$osmNum';

      final Map<String, dynamic> addr =
          (item['address'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      final String rawName = (item['name'] ?? '').toString().trim();
      final String displayName = (item['display_name'] ?? '').toString().trim();
      final String fallbackTitle =
          displayName.isNotEmpty ? displayName.split(',').first.trim() : 'Cami';
      final String name = rawName.isNotEmpty ? rawName : fallbackTitle;

      final List<String> addrParts = <String>[];
      for (final String k in const <String>[
        'road',
        'neighbourhood',
        'suburb',
        'town',
        'city_district',
        'county',
        'city',
      ]) {
        final String? v = addr[k]?.toString().trim();
        if (v != null && v.isNotEmpty && !addrParts.contains(v) && v != name) {
          addrParts.add(v);
        }
        if (addrParts.length >= 3) break;
      }

      deduped[osmId] = Mosque(
        osmId: osmId,
        name: name,
        latitude: lat,
        longitude: lng,
        address: addrParts.isEmpty ? null : addrParts.join(', '),
        distanceMeters: dist,
      );
    }

    final List<Mosque> list = deduped.values.toList()
      ..sort((Mosque a, Mosque b) => a.distanceMeters.compareTo(b.distanceMeters));
    return list;
  }

  /// Komoot Photon GeoJSON yanıtını [Mosque] listesine ayrıştırır (ultra hızlı OSM yedeği).
  static List<Mosque> parsePhotonResponse(
    String rawJson, {
    required double originLat,
    required double originLng,
    double maxDistanceMeters = 8000,
  }) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return const <Mosque>[];
    final Object? features = decoded['features'];
    if (features is! List<dynamic>) return const <Mosque>[];

    final Map<String, Mosque> deduped = <String, Mosque>{};
    for (final Object? item in features) {
      if (item is! Map<String, dynamic>) continue;
      final Map<String, dynamic>? geom =
          item['geometry'] as Map<String, dynamic>?;
      final List<dynamic>? coords = geom?['coordinates'] as List<dynamic>?;
      if (coords == null || coords.length < 2) continue;
      final double? lng = _asDouble(coords[0]);
      final double? lat = _asDouble(coords[1]);
      if (lat == null || lng == null) continue;

      final double dist = QiblaCalculator.calculateHaversineMeters(
        lat1: originLat,
        lng1: originLng,
        lat2: lat,
        lng2: lng,
      );
      if (dist > maxDistanceMeters) continue;

      final Map<String, dynamic> props =
          (item['properties'] as Map<String, dynamic>?) ??
              const <String, dynamic>{};
      final String osmType = (props['osm_type'] ?? 'N').toString();
      final String osmNum = (props['osm_id'] ?? '${lat}_$lng').toString();
      final String osmId = 'photon/$osmType/$osmNum';

      final String rawName = (props['name'] ?? '').toString().trim();
      final String district = (props['district'] ?? '').toString().trim();
      final String locality = (props['locality'] ?? '').toString().trim();
      final String street = (props['street'] ?? '').toString().trim();
      final String city = (props['city'] ?? '').toString().trim();

      String name = rawName;
      if (name.isEmpty || name.toLowerCase() == 'cami') {
        final String placeHint =
            district.isNotEmpty ? district : (locality.isNotEmpty ? locality : street);
        name = placeHint.isNotEmpty ? '$placeHint Camii' : 'Cami';
      }

      final List<String> addrParts = <String>[
        if (street.isNotEmpty) street,
        if (district.isNotEmpty && district != street) district,
        if (city.isNotEmpty && city != district) city,
      ];

      deduped[osmId] = Mosque(
        osmId: osmId,
        name: name,
        latitude: lat,
        longitude: lng,
        address: addrParts.isEmpty ? null : addrParts.join(', '),
        distanceMeters: dist,
      );
    }

    final List<Mosque> list = deduped.values.toList()
      ..sort((Mosque a, Mosque b) => a.distanceMeters.compareTo(b.distanceMeters));
    return list;
  }

  /// 24 saatlik yerel önbellek öncelikli, çok katmanlı güvenilir cami yükleyici.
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
      List<Mosque>? parsed;
      String sourceLabel = 'OpenStreetMap';
      Object? lastError;

      // 1) Birincil Overpass (hızlı 6 sn sınır — yoğunsa anında sıradaki kaynağa geçer)
      try {
        final String query = buildOverpassQuery(
          latitude: latitude,
          longitude: longitude,
          radiusMeters: defaultRadiusMeters,
        );
        final http.Response response = await httpClient
            .post(
              overpassEndpoint,
              headers: const <String, String>{
                'User-Agent': osmUserAgent,
                'Content-Type': 'application/x-www-form-urlencoded',
                'Accept': 'application/json',
              },
              body: 'data=${Uri.encodeQueryComponent(query)}',
            )
            .timeout(const Duration(seconds: 7));
        if (response.statusCode == 200) {
          final List<Mosque> res = parseOverpassResponse(
            utf8.decode(response.bodyBytes),
            originLat: latitude,
            originLng: longitude,
          );
          if (res.isNotEmpty) {
            parsed = res;
            sourceLabel = 'OpenStreetMap (5 km)';
          }
        }
      } catch (e) {
        lastError = e;
      }

      // 2) OpenStreetMap Nominatim (gerçek cihazlarda hızlı & isimli camiler — TR + uluslararası fallback)
      if (parsed == null || parsed.isEmpty) {
        final double latDelta = 0.055; // ~6 km
        final double lngDelta =
            0.055 / math.max(0.35, math.cos(latitude * math.pi / 180.0));
        final String viewbox =
            '${(longitude - lngDelta).toStringAsFixed(5)},'
            '${(latitude + latDelta).toStringAsFixed(5)},'
            '${(longitude + lngDelta).toStringAsFixed(5)},'
            '${(latitude - latDelta).toStringAsFixed(5)}';
        for (final String term in const <String>['cami', 'mosque']) {
          if (parsed != null && parsed.isNotEmpty) break;
          try {
            final Uri nominatimUri = Uri.https(
              'nominatim.openstreetmap.org',
              '/search',
              <String, String>{
                'format': 'jsonv2',
                'q': term,
                'viewbox': viewbox,
                'bounded': '1',
                'limit': '35',
                'addressdetails': '1',
                'accept-language': 'tr',
              },
            );
            final http.Response response = await httpClient
                .get(
                  nominatimUri,
                  headers: const <String, String>{
                    'User-Agent': osmUserAgent,
                    'Accept': 'application/json',
                  },
                )
                .timeout(const Duration(seconds: 7));
            if (response.statusCode == 200) {
              final List<Mosque> res = parseNominatimResponse(
                utf8.decode(response.bodyBytes),
                originLat: latitude,
                originLng: longitude,
              );
              if (res.isNotEmpty) {
                parsed = res;
                sourceLabel = 'OpenStreetMap Nominatim';
              }
            }
          } catch (e) {
            lastError = e;
          }
        }
      }

      // 3) Komoot Photon OSM Arama Motoru (~400ms ultra hızlı yedek)
      if (parsed == null || parsed.isEmpty) {
        try {
          final Uri photonUri = Uri.https(
            'photon.komoot.io',
            '/api/',
            <String, String>{
              'q': 'cami',
              'lat': latitude.toStringAsFixed(5),
              'lon': longitude.toStringAsFixed(5),
              'limit': '30',
              'osm_tag': 'amenity:place_of_worship',
            },
          );
          final http.Response response = await httpClient
              .get(
                photonUri,
                headers: const <String, String>{
                  'User-Agent': osmUserAgent,
                  'Accept': 'application/json',
                },
              )
              .timeout(const Duration(seconds: 7));
          if (response.statusCode == 200) {
            final List<Mosque> res = parsePhotonResponse(
              utf8.decode(response.bodyBytes),
              originLat: latitude,
              originLng: longitude,
            );
            if (res.isNotEmpty) {
              parsed = res;
              sourceLabel = 'OpenStreetMap Photon';
            }
          }
        } catch (e) {
          lastError = e;
        }
      }

      // 4) İkincil Overpass Aynaları (kumi.systems + maps.mail.ru son canlı yedekler)
      for (final Uri mirror in <Uri>[
        kumiOverpassEndpoint,
        secondaryOverpassEndpoint,
      ]) {
        if (parsed != null && parsed.isNotEmpty) break;
        try {
          final String query = buildOverpassQuery(
            latitude: latitude,
            longitude: longitude,
            radiusMeters: defaultRadiusMeters,
          );
          final http.Response response = await httpClient
              .post(
                mirror,
                headers: const <String, String>{
                  'User-Agent': osmUserAgent,
                  'Content-Type': 'application/x-www-form-urlencoded',
                  'Accept': 'application/json',
                },
                body: 'data=${Uri.encodeQueryComponent(query)}',
              )
              .timeout(const Duration(seconds: 8));
          if (response.statusCode == 200) {
            final List<Mosque> res = parseOverpassResponse(
              utf8.decode(response.bodyBytes),
              originLat: latitude,
              originLng: longitude,
            );
            if (res.isNotEmpty || parsed == null) {
              parsed = res;
              sourceLabel = 'OpenStreetMap Yedek';
            }
          }
        } catch (e) {
          lastError = e;
        }
      }

      if (parsed == null) {
        throw lastError ??
            const MosquesRepositoryException(
              'Harita sunucularına şu an ulaşılamadı.',
            );
      }

      if (parsed.isNotEmpty) {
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
      }

      return NearbyMosquesResult(
        mosques: parsed,
        queryLat: latitude,
        queryLng: longitude,
        isFromCache: false,
        isOfflineFallback: false,
        cachedAt: now,
        statusMessage:
            '$sourceLabel • ${parsed.length} cami listelendi',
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
        'Yakındaki camiler alınamadı. İnternet bağlantınızı kontrol edip Yenile’ye dokunabilirsiniz.',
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
