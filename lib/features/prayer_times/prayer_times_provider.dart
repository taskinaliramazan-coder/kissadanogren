import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/location_provider.dart';
import '../../core/security/secure_prefs.dart';
import '../../core/services/prayer_service.dart';
import '../../core/time/clock_provider.dart';
import 'prayer_times_models.dart';
import 'prayer_times_repository.dart';

/// Bölgesel namaz vakti hesaplama yöntemi tercihi.
/// Türkiye (`tr`) için varsayılan daima **Diyanet İşleri Başkanlığı**dır;
/// `en/de/ar` için bölgesel otomatik seçim yapılır, kullanıcı Ayarlar'dan değiştirebilir.
class PrayerMethodController extends Notifier<PrayerCalculationMethod> {
  static const String prefKey = 'prayer_calc_method_v1';
  bool _hasUserOverride = false;

  @override
  PrayerCalculationMethod build() {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    Future<void>.microtask(_hydrate);
    return PrayerCalculationMethod.defaultForLanguage(lang.code);
  }

  Future<void> _hydrate() async {
    if (_hasUserOverride) return;
    try {
      final String? raw =
          await ref.read(appDatabaseProvider).getPreference(prefKey);
      if (!ref.mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        _hasUserOverride = true;
        state = PrayerCalculationMethod.fromCode(raw.trim());
      }
    } catch (_) {}
  }

  Future<void> setMethod(PrayerCalculationMethod method) async {
    _hasUserOverride = true;
    state = method;
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(prefKey, method.code);
    } catch (_) {}
  }
}

final prayerCalculationMethodProvider =
    NotifierProvider<PrayerMethodController, PrayerCalculationMethod>(
  PrayerMethodController.new,
);

final prayerTimesRepositoryProvider = Provider<PrayerTimesRepository>((ref) {
  return PrayerTimesRepository(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
    clock: ref.watch(clockProvider),
  );
});

/// Namaz vakitleri ekranı durumu.
@immutable
class PrayerTimesState {
  const PrayerTimesState({
    required this.city,
    this.bundle,
    this.isLoading = false,
    this.errorMessage,
  });

  final TurkeyCity city;
  final PrayerTimesBundle? bundle;
  final bool isLoading;
  final String? errorMessage;

  PrayerTimesState copyWith({
    TurkeyCity? city,
    PrayerTimesBundle? bundle,
    bool clearBundle = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PrayerTimesState(
      city: city ?? this.city,
      bundle: clearBundle ? null : (bundle ?? this.bundle),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Namaz vakitleri durum kontrolcüsü (AlAdhan method=13 + 30 günlük önbellek).
class PrayerTimesController extends Notifier<PrayerTimesState> {
  int _loadGeneration = 0;

  @override
  PrayerTimesState build() {
    final TurkeyCity city = ref.watch(selectedCityProvider);
    final int gen = ++_loadGeneration;
    Future<void>.microtask(() => _loadForCity(city, generation: gen));
    return PrayerTimesState(city: city, isLoading: true);
  }

  Future<void> _loadForCity(
    TurkeyCity city, {
    required int generation,
    bool forceRefresh = false,
  }) async {
    if (!ref.mounted || generation != _loadGeneration) return;
    state = state.copyWith(
      city: city,
      isLoading: true,
      clearError: true,
    );
    try {
      final PrayerTimesRepository repo = ref.read(prayerTimesRepositoryProvider);
      final PrayerTimesBundle bundle = await repo.loadPrayerTimes(
        cityName: city.name,
        forceRefresh: forceRefresh,
      );
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        city: city,
        bundle: bundle,
        isLoading: false,
        clearError: true,
      );
    } on PrayerTimesRepositoryException catch (e) {
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        city: city,
        isLoading: false,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(
        city: city,
        isLoading: false,
        errorMessage:
            'Namaz vakitleri yüklenirken çevrimdışı durum oluştu. Bağlantı sağlandığında yenileyebilirsiniz.',
      );
    }
  }

  Future<void> refresh() {
    final int gen = ++_loadGeneration;
    return _loadForCity(state.city, generation: gen, forceRefresh: true);
  }

  Future<void> selectCity(TurkeyCity city) async {
    await ref.read(selectedCityProvider.notifier).selectCity(city);
  }
}

final prayerTimesControllerProvider =
    NotifierProvider<PrayerTimesController, PrayerTimesState>(
  PrayerTimesController.new,
);
