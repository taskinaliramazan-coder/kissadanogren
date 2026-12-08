import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/location/location_provider.dart';
import 'qibla_calculator.dart';

/// Pusula sensöründen gelen tek bir yön örneği.
@immutable
class CompassSample {
  const CompassSample({
    required this.headingDegrees,
    this.accuracy,
  });

  final double? headingDegrees;
  final double? accuracy;
}

/// Cihaz manyetometre pusula kaynağı soyutlaması (testte deterministik akış enjekte edilebilir).
abstract interface class CompassHeadingSource {
  Stream<CompassSample> watchHeading();
}

/// `flutter_compass` üzerinden gerçek zamanlı cihaz yönünü okuyan kaynak.
class FlutterCompassHeadingSource implements CompassHeadingSource {
  const FlutterCompassHeadingSource();

  @override
  Stream<CompassSample> watchHeading() {
    try {
      final Stream<CompassEvent>? events = FlutterCompass.events;
      if (events == null) {
        return const Stream<CompassSample>.empty();
      }
      return events
          .map(
            (CompassEvent event) => CompassSample(
              headingDegrees: event.heading,
              accuracy: event.accuracy,
            ),
          )
          .handleError((Object _) {
        // Sensör bulunmayan veya desteklenmeyen ortamlarda sessizce statik moda geçilir.
      });
    } catch (_) {
      return const Stream<CompassSample>.empty();
    }
  }
}

final compassHeadingSourceProvider = Provider<CompassHeadingSource>(
  (ref) => const FlutterCompassHeadingSource(),
);

/// Kıbleye hizalanma titreşim geri bildirimi soyutlaması.
abstract interface class QiblaHapticFeedback {
  Future<void> onAligned();
}

class PlatformQiblaHapticFeedback implements QiblaHapticFeedback {
  const PlatformQiblaHapticFeedback();

  @override
  Future<void> onAligned() => HapticFeedback.mediumImpact();
}

final qiblaHapticFeedbackProvider = Provider<QiblaHapticFeedback>(
  (ref) => const PlatformQiblaHapticFeedback(),
);

/// Kıble pusulası ekranı durumu.
@immutable
class QiblaState {
  const QiblaState({
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
    required this.qiblaBearingDegrees,
    required this.distanceToKaabaKm,
    this.deviceHeadingDegrees,
    this.sensorAvailable = false,
    this.isGpsCoordinate = false,
    this.isAligned = false,
    this.angleDeltaDegrees,
    this.isRefreshingLocation = false,
    this.locationAlertMessage,
    this.locationAlertStatus,
  });

  final double latitude;
  final double longitude;
  final String locationLabel;
  final double qiblaBearingDegrees;
  final double distanceToKaabaKm;
  final double? deviceHeadingDegrees;
  final bool sensorAvailable;
  final bool isGpsCoordinate;
  final bool isAligned;
  final double? angleDeltaDegrees;
  final bool isRefreshingLocation;
  final String? locationAlertMessage;
  final LocationLookupStatus? locationAlertStatus;

  QiblaState copyWith({
    double? latitude,
    double? longitude,
    String? locationLabel,
    double? qiblaBearingDegrees,
    double? distanceToKaabaKm,
    double? deviceHeadingDegrees,
    bool? sensorAvailable,
    bool? isGpsCoordinate,
    bool? isAligned,
    double? angleDeltaDegrees,
    bool? isRefreshingLocation,
    String? locationAlertMessage,
    LocationLookupStatus? locationAlertStatus,
    bool clearLocationAlert = false,
  }) {
    return QiblaState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      qiblaBearingDegrees: qiblaBearingDegrees ?? this.qiblaBearingDegrees,
      distanceToKaabaKm: distanceToKaabaKm ?? this.distanceToKaabaKm,
      deviceHeadingDegrees: deviceHeadingDegrees ?? this.deviceHeadingDegrees,
      sensorAvailable: sensorAvailable ?? this.sensorAvailable,
      isGpsCoordinate: isGpsCoordinate ?? this.isGpsCoordinate,
      isAligned: isAligned ?? this.isAligned,
      angleDeltaDegrees: angleDeltaDegrees ?? this.angleDeltaDegrees,
      isRefreshingLocation: isRefreshingLocation ?? this.isRefreshingLocation,
      locationAlertMessage: clearLocationAlert
          ? null
          : (locationAlertMessage ?? this.locationAlertMessage),
      locationAlertStatus: clearLocationAlert
          ? null
          : (locationAlertStatus ?? this.locationAlertStatus),
    );
  }
}

/// Kıble açısını, pusula sensör akışını ve `±5°` hizalanma titreşimini yöneten kontrolcü.
class QiblaController extends Notifier<QiblaState> {
  static const double alignmentToleranceDegrees = 5.0;
  static const double alignmentResetHysteresisDegrees = 8.5;

  StreamSubscription<CompassSample>? _compassSub;
  bool _hasVibratedForCurrentAlignment = false;

  @override
  QiblaState build() {
    final TurkeyCity city = ref.watch(selectedCityProvider);
    final double bearing = QiblaCalculator.calculateQiblaBearing(
      latitude: city.latitude,
      longitude: city.longitude,
    );
    final double distanceKm = QiblaCalculator.calculateDistanceToKaabaKm(
      latitude: city.latitude,
      longitude: city.longitude,
    );

    _compassSub?.cancel();
    final CompassHeadingSource source = ref.watch(compassHeadingSourceProvider);
    _compassSub = source.watchHeading().listen(_onCompassSample);
    ref.onDispose(() {
      _compassSub?.cancel();
      _compassSub = null;
    });

    return QiblaState(
      latitude: city.latitude,
      longitude: city.longitude,
      locationLabel: '${city.name} Merkez',
      qiblaBearingDegrees: bearing,
      distanceToKaabaKm: distanceKm,
    );
  }

  void _onCompassSample(CompassSample sample) {
    final double? heading = sample.headingDegrees;
    if (heading == null || heading.isNaN || !ref.mounted) return;

    final double normalizedHeading = ((heading % 360.0) + 360.0) % 360.0;
    final double delta = QiblaCalculator.shortestAngleDelta(
      headingDegrees: normalizedHeading,
      qiblaBearingDegrees: state.qiblaBearingDegrees,
    );
    final bool aligned = delta.abs() <= alignmentToleranceDegrees;

    if (aligned && !_hasVibratedForCurrentAlignment) {
      _hasVibratedForCurrentAlignment = true;
      ref.read(qiblaHapticFeedbackProvider).onAligned();
    } else if (delta.abs() > alignmentResetHysteresisDegrees) {
      _hasVibratedForCurrentAlignment = false;
    }

    state = state.copyWith(
      deviceHeadingDegrees: normalizedHeading,
      sensorAvailable: true,
      isAligned: aligned,
      angleDeltaDegrees: delta,
    );
  }

  /// İsteğe bağlı olarak GPS koordinatını alıp Kıble açısını günceller.
  Future<void> refreshFromGps() async {
    state = state.copyWith(
      isRefreshingLocation: true,
      clearLocationAlert: true,
    );
    final LocationLookupResult result =
        await ref.read(deviceLocationServiceProvider).fetchCurrentLocation();
    if (!ref.mounted) return;

    if (!result.isSuccess || result.coordinate == null) {
      state = state.copyWith(
        isRefreshingLocation: false,
        locationAlertStatus: result.status,
        locationAlertMessage: result.message ??
            'Konum alınamadı. Manuel şehir seçebilir veya tekrar deneyebilirsiniz.',
      );
      return;
    }

    final GeoCoordinate gps = result.coordinate!;
    final double bearing = QiblaCalculator.calculateQiblaBearing(
      latitude: gps.latitude,
      longitude: gps.longitude,
    );
    final double distanceKm = QiblaCalculator.calculateDistanceToKaabaKm(
      latitude: gps.latitude,
      longitude: gps.longitude,
    );

    double? delta;
    bool aligned = false;
    if (state.deviceHeadingDegrees != null) {
      delta = QiblaCalculator.shortestAngleDelta(
        headingDegrees: state.deviceHeadingDegrees!,
        qiblaBearingDegrees: bearing,
      );
      aligned = delta.abs() <= alignmentToleranceDegrees;
    }

    if (aligned && !_hasVibratedForCurrentAlignment) {
      _hasVibratedForCurrentAlignment = true;
      ref.read(qiblaHapticFeedbackProvider).onAligned();
    } else if (delta != null && delta.abs() > alignmentResetHysteresisDegrees) {
      _hasVibratedForCurrentAlignment = false;
    }

    state = state.copyWith(
      latitude: gps.latitude,
      longitude: gps.longitude,
      locationLabel: gps.label ?? 'Mevcut Konum (GPS)',
      qiblaBearingDegrees: bearing,
      distanceToKaabaKm: distanceKm,
      isGpsCoordinate: true,
      angleDeltaDegrees: delta,
      isAligned: aligned,
      isRefreshingLocation: false,
      clearLocationAlert: true,
    );
  }

  Future<bool> openDeviceSettings() {
    final DeviceLocationService svc = ref.read(deviceLocationServiceProvider);
    if (state.locationAlertStatus == LocationLookupStatus.serviceDisabled) {
      return svc.openLocationSettings();
    }
    return svc.openAppSettings();
  }

  void clearLocationAlert() {
    state = state.copyWith(clearLocationAlert: true);
  }
}

final qiblaControllerProvider = NotifierProvider<QiblaController, QiblaState>(
  QiblaController.new,
);
