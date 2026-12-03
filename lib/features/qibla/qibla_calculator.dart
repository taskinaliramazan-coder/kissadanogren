import 'dart:math' as math;

/// Kâbe-i Muazzama koordinatları (Mekke, Suudi Arabistan).
abstract final class KaabaCoordinates {
  static const double latitude = 21.422487;
  static const double longitude = 39.826206;
}

/// Kıble yönü, açısal sapma ve mesafe hesaplamaları (tamamen çevrimdışı küresel trigonometri).
abstract final class QiblaCalculator {
  static const double _earthRadiusKm = 6371.0088;

  /// Verilen `(latitude, longitude)` noktasından Kâbe'ye olan ilk büyük-daire
  /// yön açısını (`0.0 <= derece < 360.0`, gerçek kuzeyden saat yönünde) hesaplar.
  static double calculateQiblaBearing({
    required double latitude,
    required double longitude,
  }) {
    final double lat1 = _degToRad(latitude);
    final double lon1 = _degToRad(longitude);
    final double lat2 = _degToRad(KaabaCoordinates.latitude);
    final double lon2 = _degToRad(KaabaCoordinates.longitude);

    final double deltaLon = lon2 - lon1;
    final double y = math.sin(deltaLon) * math.cos(lat2);
    final double x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(deltaLon);

    final double bearingRad = math.atan2(y, x);
    return (_radToDeg(bearingRad) + 360.0) % 360.0;
  }

  /// Verilen koordinattan Kâbe'ye olan kuş uçuşu mesafeyi (km) Haversine ile hesaplar.
  static double calculateDistanceToKaabaKm({
    required double latitude,
    required double longitude,
  }) {
    return calculateHaversineMeters(
          lat1: latitude,
          lng1: longitude,
          lat2: KaabaCoordinates.latitude,
          lng2: KaabaCoordinates.longitude,
        ) /
        1000.0;
  }

  /// İki coğrafi koordinat arasındaki mesafeyi (metre) Haversine formülüyle hesaplar.
  static double calculateHaversineMeters({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    final double dLat = _degToRad(lat2 - lat1);
    final double dLon = _degToRad(lng2 - lng1);
    final double rLat1 = _degToRad(lat1);
    final double rLat2 = _degToRad(lat2);

    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * 1000.0 * c;
  }

  /// Cihazın mevcut pusula yönü (`heading`) ile hedef Kıble açısı arasındaki
  /// en kısa dönme farkını `(-180, +180]` aralığında verir.
  /// Pozitif değer: saat yönünde (sağa) dönülmeli; negatif değer: sola dönülmeli.
  static double shortestAngleDelta({
    required double headingDegrees,
    required double qiblaBearingDegrees,
  }) {
    final double normalizedHeading = ((headingDegrees % 360.0) + 360.0) % 360.0;
    final double normalizedTarget =
        ((qiblaBearingDegrees % 360.0) + 360.0) % 360.0;
    double delta = normalizedTarget - normalizedHeading;
    if (delta > 180.0) delta -= 360.0;
    if (delta <= -180.0) delta += 360.0;
    return delta;
  }

  /// Cihaz yönünün Kıble açısıyla belirli tolerans (varsayılan `±3°`) içinde hizalı olup olmadığını döndürür.
  static bool isAlignedWithQibla({
    required double headingDegrees,
    required double qiblaBearingDegrees,
    double toleranceDegrees = 3.0,
  }) {
    final double delta = shortestAngleDelta(
      headingDegrees: headingDegrees,
      qiblaBearingDegrees: qiblaBearingDegrees,
    );
    return delta.abs() <= toleranceDegrees;
  }

  /// Dereceyi Türkçe ana/ara yön kısaltmasına çevirir (K, KD, D, GD, G, GB, B, KB).
  static String cardinalDirectionTr(double degrees) {
    final double normalized = ((degrees % 360.0) + 360.0) % 360.0;
    const List<String> dirs = <String>[
      'Kuzey (K)',
      'Kuzeydoğu (KD)',
      'Doğu (D)',
      'Güneydoğu (GD)',
      'Güney (G)',
      'Güneybatı (GB)',
      'Batı (B)',
      'Kuzeybatı (KB)',
    ];
    final int idx = ((normalized + 22.5) % 360.0) ~/ 45.0;
    return dirs[idx];
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
  static double _radToDeg(double rad) => rad * (180.0 / math.pi);
}
