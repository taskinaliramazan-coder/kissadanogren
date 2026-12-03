import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../constants/turkey_cities.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../security/secure_prefs.dart';

/// Varsayılan şehir (İstanbul — 34).
const TurkeyCity kDefaultTurkeyCity = TurkeyCity(
  plateCode: 34,
  name: 'İstanbul',
  latitude: 41.0082,
  longitude: 28.9784,
);

/// İl adına veya plaka koduna göre 81 il içinden eşleşeni bulur.
TurkeyCity resolveTurkeyCity({String? cityName, int? plateCode}) {
  if (plateCode != null) {
    for (final TurkeyCity city in kTurkeyCities) {
      if (city.plateCode == plateCode) return city;
    }
  }
  if (cityName != null && cityName.trim().isNotEmpty) {
    final String normalized = normalizeTurkishQuery(cityName);
    for (final TurkeyCity city in kTurkeyCities) {
      if (normalizeTurkishQuery(city.name) == normalized) {
        return city;
      }
    }
  }
  return kDefaultTurkeyCity;
}

/// Konum koordinat modeli (GPS veya seçili şehir merkezi).
@immutable
class GeoCoordinate {
  const GeoCoordinate({
    required this.latitude,
    required this.longitude,
    this.isGps = false,
    this.label,
  });

  final double latitude;
  final double longitude;
  final bool isGps;
  final String? label;

  @override
  bool operator ==(Object other) {
    return other is GeoCoordinate &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.isGps == isGps &&
        other.label == label;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude, isGps, label);
}

/// Konum sorgusu sonuç durumu (gerçek cihaz kenar durumları için).
enum LocationLookupStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

/// Konum alma girişiminin ayrıntılı sonucu.
@immutable
class LocationLookupResult {
  const LocationLookupResult({
    required this.status,
    this.coordinate,
    this.message,
  });

  final LocationLookupStatus status;
  final GeoCoordinate? coordinate;
  final String? message;

  bool get isSuccess =>
      status == LocationLookupStatus.success && coordinate != null;
}

/// Cihaz GPS konumunu isteğe bağlı okuyan servis soyutlaması (testte mocklanabilir).
abstract class DeviceLocationService {
  Future<GeoCoordinate?> getCurrentCoordinate();

  Future<LocationLookupResult> fetchCurrentLocation({
    bool requestPermissionIfDenied = true,
  }) async {
    final GeoCoordinate? coord = await getCurrentCoordinate();
    if (coord != null) {
      return LocationLookupResult(
        status: LocationLookupStatus.success,
        coordinate: coord,
      );
    }
    return const LocationLookupResult(
      status: LocationLookupStatus.unavailable,
      message:
          'Konum bilgisi alınamadı. Konum ayarlarını kontrol edebilir, manuel şehir seçebilir veya tekrar deneyebilirsiniz.',
    );
  }

  Future<bool> openAppSettings() async => false;

  Future<bool> openLocationSettings() async => false;
}

/// Geolocator kullanarak yalnızca izin verilmişse mevcut GPS konumunu döndürür.
class GeolocatorDeviceLocationService extends DeviceLocationService {
  @override
  Future<GeoCoordinate?> getCurrentCoordinate() async {
    final LocationLookupResult result = await fetchCurrentLocation(
      requestPermissionIfDenied: false,
    );
    return result.coordinate;
  }

  @override
  Future<LocationLookupResult> fetchCurrentLocation({
    bool requestPermissionIfDenied = true,
  }) async {
    try {
      final bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationLookupResult(
          status: LocationLookupStatus.serviceDisabled,
          message:
              'GPS / konum servisi kapalı. Ayarlardan konumu açabilir veya manuel şehir seçebilirsiniz.',
        );
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied &&
          requestPermissionIfDenied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
          message:
              'Konum izni reddedildi. Manuel şehir seçerek devam edebilir veya izin vermek için tekrar deneyebilirsiniz.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationLookupResult(
          status: LocationLookupStatus.permissionDeniedForever,
          message:
              'Konum izni kalıcı olarak kapatılmış. Uygulama ayarlarından izin verebilir veya manuel şehir seçebilirsiniz.',
        );
      }
      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LocationLookupResult(
        status: LocationLookupStatus.success,
        coordinate: GeoCoordinate(
          latitude: pos.latitude,
          longitude: pos.longitude,
          isGps: true,
          label: 'Mevcut Konum (GPS)',
        ),
      );
    } catch (_) {
      return const LocationLookupResult(
        status: LocationLookupStatus.unavailable,
        message:
            'Konum alınamadı. Tekrar deneyebilir veya manuel şehir seçebilirsiniz.',
      );
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}

final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (ref) => GeolocatorDeviceLocationService(),
);

/// Başlangıçta şifreli depodan okunan şehir (main.dart'ta override edilebilir).
final initialSelectedCityProvider = Provider<TurkeyCity>(
  (ref) => kDefaultTurkeyCity,
);

/// Uygulama genelinde aktif şehri yöneten Riverpod Notifier.
class SelectedCityNotifier extends Notifier<TurkeyCity> {
  bool _hasExplicitSelection = false;

  @override
  TurkeyCity build() {
    _hasExplicitSelection = false;
    final TurkeyCity initial = ref.watch(initialSelectedCityProvider);
    Future<void>.microtask(_hydrateFromPrefs);
    return initial;
  }

  Future<void> _hydrateFromPrefs() async {
    if (_hasExplicitSelection) return;
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      final String? savedName = await prefs.getSelectedCity();
      final int? savedPlate = await prefs.getSelectedCityPlate();
      if (_hasExplicitSelection || (savedName == null && savedPlate == null)) {
        return;
      }
      final TurkeyCity resolved = resolveTurkeyCity(
        cityName: savedName,
        plateCode: savedPlate,
      );
      if (ref.mounted &&
          !_hasExplicitSelection &&
          resolved.plateCode != state.plateCode) {
        state = resolved;
      }
    } catch (_) {
      // Şifreli depo erişilemezse mevcut varsayılan şehir korunur.
    }
  }

  /// Yeni şehir seçer, şifreli depoya ve yerel veritabanına yazar.
  Future<void> selectCity(TurkeyCity city) async {
    _hasExplicitSelection = true;
    state = city;
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      await prefs.setSelectedCity(
        cityName: city.name,
        plateCode: city.plateCode,
        latitude: city.latitude,
        longitude: city.longitude,
      );
    } catch (_) {
      // Kısıtlı test ortamlarında sessizce devam eder.
    }
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('selected_city', city.name);
    } catch (_) {
      // Veritabanı test ortamında override edilmemişse sessizce geçer.
    }
  }
}

final selectedCityProvider = NotifierProvider<SelectedCityNotifier, TurkeyCity>(
  SelectedCityNotifier.new,
);
