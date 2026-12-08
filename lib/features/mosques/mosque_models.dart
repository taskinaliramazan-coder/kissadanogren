import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';

/// OpenStreetMap Overpass API'den gelen yakındaki cami modeli.
@immutable
class Mosque {
  const Mosque({
    required this.osmId,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.distanceMeters,
  });

  final String osmId;
  final String name;
  final double latitude;
  final double longitude;
  final String? address;
  final double distanceMeters;

  factory Mosque.fromCacheEntry(NearbyMosqueCacheEntry entry) {
    return Mosque(
      osmId: entry.osmId,
      name: entry.name,
      latitude: entry.latitude,
      longitude: entry.longitude,
      address: entry.address,
      distanceMeters: entry.distanceMeters,
    );
  }

  NearbyMosquesCacheCompanion toCacheCompanion({
    required double queryLat,
    required double queryLng,
    required DateTime cachedAt,
  }) {
    return NearbyMosquesCacheCompanion.insert(
      osmId: osmId,
      name: name,
      latitude: latitude,
      longitude: longitude,
      address: Value(address),
      distanceMeters: Value(distanceMeters),
      queryLat: queryLat,
      queryLng: queryLng,
      cachedAt: Value(cachedAt),
    );
  }

  /// Mesafeyi okunabilir Türkçe metne çevirir (`350 m` veya `1.4 km`).
  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  /// Ortalama yürüyüş hızına (~80 m/dk) göre tahmini yürüme süresi (dakika).
  int get estimatedWalkingMinutes =>
      (distanceMeters / 80.0).ceil().clamp(1, 99);

  /// Ücretsiz sistem harita uygulamaları için standart `geo:` yol tarifi URI'si.
  Uri buildGeoDirectionsUri() {
    final String latStr = latitude.toStringAsFixed(6);
    final String lngStr = longitude.toStringAsFixed(6);
    final String encodedName = Uri.encodeComponent(name);
    return Uri.parse('geo:$latStr,$lngStr?q=$latStr,$lngStr($encodedName)');
  }

  /// Cihazda `geo:` işleyici yoksa açılacak ücretsiz OpenStreetMap web yol tarifi.
  Uri buildOsmWebDirectionsUri() {
    final String latStr = latitude.toStringAsFixed(6);
    final String lngStr = longitude.toStringAsFixed(6);
    return Uri.https(
      'www.openstreetmap.org',
      '/directions',
      <String, String>{
        'to': '$latStr,$lngStr',
      },
    );
  }
}

/// Yakındaki camiler sorgu sonucu.
@immutable
class NearbyMosquesResult {
  const NearbyMosquesResult({
    required this.mosques,
    required this.queryLat,
    required this.queryLng,
    required this.isFromCache,
    this.isOfflineFallback = false,
    this.cachedAt,
    this.statusMessage,
  });

  final List<Mosque> mosques;
  final double queryLat;
  final double queryLng;
  final bool isFromCache;
  final bool isOfflineFallback;
  final DateTime? cachedAt;
  final String? statusMessage;
}
