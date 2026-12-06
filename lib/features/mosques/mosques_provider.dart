import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/database/database_provider.dart';
import '../../core/location/location_provider.dart';
import '../../core/security/secure_prefs.dart';
import '../../core/time/clock_provider.dart';
import 'directions_launcher.dart';
import 'mosque_models.dart';
import 'mosques_repository.dart';

final mosquesRepositoryProvider = Provider<MosquesRepository>((ref) {
  return MosquesRepository(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
    clock: ref.watch(clockProvider),
  );
});

/// Yakındaki Camiler ekranı durumu.
@immutable
class MosquesState {
  const MosquesState({
    required this.centerLat,
    required this.centerLng,
    required this.locationLabel,
    this.mosques = const <Mosque>[],
    this.selectedMosque,
    this.isLoading = false,
    this.isGpsCoordinate = false,
    this.isFromCache = false,
    this.isOfflineFallback = false,
    this.statusMessage,
    this.errorMessage,
    this.locationAlertMessage,
    this.locationAlertStatus,
  });

  final double centerLat;
  final double centerLng;
  final String locationLabel;
  final List<Mosque> mosques;
  final Mosque? selectedMosque;
  final bool isLoading;
  final bool isGpsCoordinate;
  final bool isFromCache;
  final bool isOfflineFallback;
  final String? statusMessage;
  final String? errorMessage;
  final String? locationAlertMessage;
  final LocationLookupStatus? locationAlertStatus;

  MosquesState copyWith({
    double? centerLat,
    double? centerLng,
    String? locationLabel,
    List<Mosque>? mosques,
    Mosque? selectedMosque,
    bool clearSelectedMosque = false,
    bool? isLoading,
    bool? isGpsCoordinate,
    bool? isFromCache,
    bool? isOfflineFallback,
    String? statusMessage,
    bool clearStatusMessage = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? locationAlertMessage,
    LocationLookupStatus? locationAlertStatus,
    bool clearLocationAlert = false,
  }) {
    return MosquesState(
      centerLat: centerLat ?? this.centerLat,
      centerLng: centerLng ?? this.centerLng,
      locationLabel: locationLabel ?? this.locationLabel,
      mosques: mosques ?? this.mosques,
      selectedMosque:
          clearSelectedMosque ? null : (selectedMosque ?? this.selectedMosque),
      isLoading: isLoading ?? this.isLoading,
      isGpsCoordinate: isGpsCoordinate ?? this.isGpsCoordinate,
      isFromCache: isFromCache ?? this.isFromCache,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      locationAlertMessage: clearLocationAlert
          ? null
          : (locationAlertMessage ?? this.locationAlertMessage),
      locationAlertStatus: clearLocationAlert
          ? null
          : (locationAlertStatus ?? this.locationAlertStatus),
    );
  }
}

/// 5 km yarıçaplı OpenStreetMap Overpass API + 24 saatlik önbellek kontrolcüsü.
class MosquesController extends Notifier<MosquesState> {
  int _loadGeneration = 0;

  @override
  MosquesState build() {
    final TurkeyCity city = ref.watch(selectedCityProvider);
    final int gen = ++_loadGeneration;
    Future<void>.microtask(
      () => _load(
        lat: city.latitude,
        lng: city.longitude,
        label: '${city.name} Merkez',
        generation: gen,
      ),
    );
    return MosquesState(
      centerLat: city.latitude,
      centerLng: city.longitude,
      locationLabel: '${city.name} Merkez',
      isLoading: true,
    );
  }

  Future<void> _load({
    required double lat,
    required double lng,
    required String label,
    required int generation,
    bool forceRefresh = false,
  }) async {
    if (!ref.mounted || generation != _loadGeneration) return;
    state = state.copyWith(
      centerLat: lat,
      centerLng: lng,
      locationLabel: label,
      isLoading: true,
      clearErrorMessage: true,
    );

    try {
      final MosquesRepository repo = ref.read(mosquesRepositoryProvider);
      final NearbyMosquesResult result = await repo.loadNearbyMosques(
        latitude: lat,
        longitude: lng,
        forceRefresh: forceRefresh,
      );
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        centerLat: lat,
        centerLng: lng,
        locationLabel: label,
        mosques: result.mosques,
        selectedMosque: result.mosques.isEmpty ? null : result.mosques.first,
        clearSelectedMosque: result.mosques.isEmpty,
        isLoading: false,
        isFromCache: result.isFromCache,
        isOfflineFallback: result.isOfflineFallback,
        statusMessage: result.statusMessage,
        clearErrorMessage: true,
      );
    } on MosquesRepositoryException catch (e) {
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Yakındaki camiler şu anda yüklenemedi. İnternet bağlantınız olduğunda yenileyebilirsiniz.',
      );
    }
  }

  Future<void> refresh() {
    final int gen = ++_loadGeneration;
    return _load(
      lat: state.centerLat,
      lng: state.centerLng,
      label: state.locationLabel,
      generation: gen,
      forceRefresh: true,
    );
  }

  Future<void> locateViaGps() async {
    state = state.copyWith(clearLocationAlert: true);
    final LocationLookupResult result =
        await ref.read(deviceLocationServiceProvider).fetchCurrentLocation();
    if (!ref.mounted) return;
    if (!result.isSuccess || result.coordinate == null) {
      // Konum alınamazsa seçili namaz vakti şehrinin koordinatlarına güvenli fallback
      final TurkeyCity fallbackCity = ref.read(selectedCityProvider);
      state = state.copyWith(
        centerLat: fallbackCity.latitude,
        centerLng: fallbackCity.longitude,
        locationLabel: '${fallbackCity.name} Merkez',
        isGpsCoordinate: false,
        locationAlertStatus: result.status,
        locationAlertMessage: result.message ??
            'Konum alınamadı. ${fallbackCity.name} merkezi gösteriliyor; konum izni verebilir veya şehir seçebilirsiniz.',
      );
      return;
    }
    final GeoCoordinate gps = result.coordinate!;
    final int gen = ++_loadGeneration;
    state = state.copyWith(isGpsCoordinate: true);
    await _load(
      lat: gps.latitude,
      lng: gps.longitude,
      label: gps.label ?? 'Mevcut Konum (GPS)',
      generation: gen,
      forceRefresh: false,
    );
  }

  Future<bool> openDeviceSettings() {
    final DeviceLocationService svc = ref.read(deviceLocationServiceProvider);
    if (state.locationAlertStatus == LocationLookupStatus.serviceDisabled) {
      return svc.openLocationSettings();
    }
    return svc.openAppSettings();
  }

  void selectMosque(Mosque mosque) {
    state = state.copyWith(selectedMosque: mosque);
  }

  Future<bool> openDirections(Mosque mosque) {
    return ref.read(directionsLauncherProvider).openDirections(mosque);
  }
}

final mosquesControllerProvider =
    NotifierProvider<MosquesController, MosquesState>(
  MosquesController.new,
);
