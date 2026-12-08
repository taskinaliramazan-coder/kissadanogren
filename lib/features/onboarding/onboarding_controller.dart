import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/location_provider.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/security/secure_prefs.dart';
import '../qibla/qibla_calculator.dart';

/// Verilen GPS koordinatına en yakın Türkiye ilini bulur.
TurkeyCity findNearestTurkeyCity({
  required double latitude,
  required double longitude,
}) {
  TurkeyCity nearest = kDefaultTurkeyCity;
  double bestDistance = double.infinity;
  for (final TurkeyCity city in kTurkeyCities) {
    final double d = QiblaCalculator.calculateHaversineMeters(
      lat1: latitude,
      lng1: longitude,
      lat2: city.latitude,
      lng2: city.longitude,
    );
    if (d < bestDistance) {
      bestDistance = d;
      nearest = city;
    }
  }
  return nearest;
}

/// İlk açılış tamamlanma durumunun başlangıç değeri (main.dart'ta override edilir).
final initialOnboardingCompletedProvider = Provider<bool>((ref) => false);

/// İlk açılış tamamlanma durumunu yöneten Riverpod Notifier.
class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialOnboardingCompletedProvider);

  Future<void> markCompleted() async {
    final SecurePrefs prefs = ref.read(securePrefsProvider);
    await prefs.setOnboardingCompleted(true);
    state = true;
  }

  Future<void> reset() async {
    final SecurePrefs prefs = ref.read(securePrefsProvider);
    await prefs.setOnboardingCompleted(false);
    state = false;
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);

/// İsteğe bağlı konum izni sonucu.
enum LocationRequestOutcome {
  idle,
  granted,
  denied,
  serviceDisabled,
}

/// Konum izni isteme arayüzü (cihazda Geolocator, testte mocklanabilir).
abstract interface class LocationPermissionHandler {
  Future<LocationRequestOutcome> requestOptionalPermission();
}

/// Ücretsiz açık kaynak Geolocator ile isteğe bağlı konum izni isteyen uygulama.
class GeolocatorPermissionHandler implements LocationPermissionHandler {
  @override
  Future<LocationRequestOutcome> requestOptionalPermission() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationRequestOutcome.serviceDisabled;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        return LocationRequestOutcome.granted;
      }
      return LocationRequestOutcome.denied;
    } catch (_) {
      return LocationRequestOutcome.denied;
    }
  }
}

final locationPermissionHandlerProvider = Provider<LocationPermissionHandler>(
  (ref) => GeolocatorPermissionHandler(),
);

/// 15 saniyelik üyeliksiz 3 adımlı kişiselleştirilmiş karşılama durumu:
/// Adım 0: Dil (TR · EN · DE · AR) & Tema
/// Adım 1: "Sana nasıl hitap edelim?" (isteğe bağlı isim, atlanabilir)
/// Adım 2: Konum (GPS/81 İl) & Bildirim Tercihi
@immutable
class OnboardingState {
  const OnboardingState({
    this.currentStep = 0,
    this.displayName = '',
    this.selectedCity = const TurkeyCity(
      plateCode: 34,
      name: 'İstanbul',
      latitude: 41.0082,
      longitude: 28.9784,
    ),
    this.cityQuery = '',
    this.locationOutcome = LocationRequestOutcome.idle,
    this.isRequestingLocation = false,
    this.notificationsEnabled = true,
    this.prayerAlertsEnabled = true,
    this.dailyContentAlertsEnabled = true,
    this.isSubmitting = false,
  });

  final int currentStep;
  final String displayName;
  final TurkeyCity selectedCity;
  final String cityQuery;
  final LocationRequestOutcome locationOutcome;
  final bool isRequestingLocation;
  final bool notificationsEnabled;
  final bool prayerAlertsEnabled;
  final bool dailyContentAlertsEnabled;
  final bool isSubmitting;

  OnboardingState copyWith({
    int? currentStep,
    String? displayName,
    TurkeyCity? selectedCity,
    String? cityQuery,
    LocationRequestOutcome? locationOutcome,
    bool? isRequestingLocation,
    bool? notificationsEnabled,
    bool? prayerAlertsEnabled,
    bool? dailyContentAlertsEnabled,
    bool? isSubmitting,
  }) {
    return OnboardingState(
      currentStep: currentStep ?? this.currentStep,
      displayName: displayName ?? this.displayName,
      selectedCity: selectedCity ?? this.selectedCity,
      cityQuery: cityQuery ?? this.cityQuery,
      locationOutcome: locationOutcome ?? this.locationOutcome,
      isRequestingLocation: isRequestingLocation ?? this.isRequestingLocation,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      prayerAlertsEnabled: prayerAlertsEnabled ?? this.prayerAlertsEnabled,
      dailyContentAlertsEnabled:
          dailyContentAlertsEnabled ?? this.dailyContentAlertsEnabled,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void goToStep(int step) {
    state = state.copyWith(currentStep: step.clamp(0, 2));
  }

  void nextStep() {
    if (state.currentStep < 2) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  void setDisplayName(String value) {
    state = state.copyWith(displayName: value);
  }

  void skipDisplayName() {
    state = state.copyWith(displayName: '', currentStep: 2);
  }

  void setCityQuery(String query) {
    state = state.copyWith(cityQuery: query);
  }

  void selectCity(TurkeyCity city) {
    state = state.copyWith(selectedCity: city);
  }

  Future<void> requestOptionalLocationPermission() async {
    state = state.copyWith(isRequestingLocation: true);
    final LocationPermissionHandler handler =
        ref.read(locationPermissionHandlerProvider);
    final LocationRequestOutcome outcome =
        await handler.requestOptionalPermission();
    final SecurePrefs prefs = ref.read(securePrefsProvider);
    await prefs.setLocationPermissionGranted(
      outcome == LocationRequestOutcome.granted,
    );

    TurkeyCity resolvedCity = state.selectedCity;
    if (outcome == LocationRequestOutcome.granted) {
      try {
        final GeoCoordinate? gps = await ref
            .read(deviceLocationServiceProvider)
            .getCurrentCoordinate()
            .timeout(
              const Duration(seconds: 6),
              onTimeout: () => null,
            );
        if (gps != null) {
          resolvedCity = findNearestTurkeyCity(
            latitude: gps.latitude,
            longitude: gps.longitude,
          );
          await prefs.setSelectedCity(
            cityName: resolvedCity.name,
            plateCode: resolvedCity.plateCode,
            latitude: gps.latitude,
            longitude: gps.longitude,
          );
        }
      } catch (_) {}
    }

    if (!ref.mounted) return;
    state = state.copyWith(
      isRequestingLocation: false,
      locationOutcome: outcome,
      selectedCity: resolvedCity,
    );
  }

  void setNotificationsEnabled(bool enabled) {
    state = state.copyWith(
      notificationsEnabled: enabled,
      prayerAlertsEnabled: enabled ? state.prayerAlertsEnabled : false,
      dailyContentAlertsEnabled:
          enabled ? state.dailyContentAlertsEnabled : false,
    );
  }

  void setPrayerAlertsEnabled(bool enabled) {
    state = state.copyWith(
      prayerAlertsEnabled: enabled,
      notificationsEnabled: enabled || state.dailyContentAlertsEnabled,
    );
  }

  void setDailyContentAlertsEnabled(bool enabled) {
    state = state.copyWith(
      dailyContentAlertsEnabled: enabled,
      notificationsEnabled: enabled || state.prayerAlertsEnabled,
    );
  }

  Future<void> completeOnboarding({bool syncDatabase = true}) async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true);
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      final TurkeyCity chosenCity = state.selectedCity;
      final String chosenName = state.displayName;
      final bool notifEnabled = state.notificationsEnabled;
      final bool prayerAlerts = state.prayerAlertsEnabled;
      final bool dailyAlerts = state.dailyContentAlertsEnabled;

      // 1) Anlık bellek durumu ve temel şifreli tercihleri paralel yaz (sıfır bekletme).
      await Future.wait<void>(<Future<void>>[
        ref.read(userDisplayNameProvider.notifier).setDisplayName(chosenName),
        prefs.setSelectedCity(
          cityName: chosenCity.name,
          plateCode: chosenCity.plateCode,
          latitude: chosenCity.latitude,
          longitude: chosenCity.longitude,
        ),
        prefs.setNotificationPreferences(
          enabled: notifEnabled,
          prayerAlerts: prayerAlerts,
          dailyContentAlerts: dailyAlerts,
        ),
        ref.read(selectedCityProvider.notifier).selectCity(chosenCity),
      ]);

      // Ağır veritabanı ve bildirim/FCM eşitlemesi için referansları geçişten önce al.
      AppDatabase? db;
      if (syncDatabase) {
        try {
          db = ref.read(appDatabaseProvider);
        } catch (_) {}
      }
      NotificationCenterController? notifController;
      try {
        notifController = ref.read(notificationCenterProvider.notifier);
      } catch (_) {}

      // 2) "Uygulamaya Başla" geçişini ağ/izin beklemeden hemen tamamla.
      await ref.read(onboardingCompletedProvider.notifier).markCompleted();

      // 3) Veritabanı ve bildirim planlamasını arka planda sessizce çalıştır.
      unawaited(
        _syncPostOnboardingAsync(
          db: db,
          notifController: notifController,
          cityName: chosenCity.name,
          notificationsEnabled: notifEnabled,
          prayerAlertsEnabled: prayerAlerts,
          dailyContentAlertsEnabled: dailyAlerts,
        ),
      );
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false);
      }
    }
  }

  Future<void> _syncPostOnboardingAsync({
    required AppDatabase? db,
    required NotificationCenterController? notifController,
    required String cityName,
    required bool notificationsEnabled,
    required bool prayerAlertsEnabled,
    required bool dailyContentAlertsEnabled,
  }) async {
    if (db != null) {
      try {
        await db.upsertPreference('selected_city', cityName);
        await db.upsertPreference(
          'notifications_enabled',
          notificationsEnabled.toString(),
        );
      } catch (_) {}
    }
    if (notifController != null) {
      try {
        await notifController.applyOnboardingPreferences(
          masterEnabled: notificationsEnabled,
          prayerAlertsEnabled: prayerAlertsEnabled,
          dailyContentAlertsEnabled: dailyContentAlertsEnabled,
        );
      } catch (_) {}
    }
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
  OnboardingController.new,
);
