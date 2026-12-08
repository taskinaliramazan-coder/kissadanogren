import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../notifications/notification_models.dart';
import 'tls_security_config.dart';

/// Şifreli anahtar-değer deposu soyutlaması (Keychain / Keystore + test bellek deposu).
abstract interface class KeyValueSecureStore {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String? value});
  Future<void> delete({required String key});
  Future<void> deleteAll();
}

/// Gerçek cihazda Keychain (iOS) ve EncryptedSharedPreferences/Keystore (Android) kullanan depo.
class FlutterKeyValueSecureStore implements KeyValueSecureStore {
  FlutterKeyValueSecureStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String? value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

/// Birim ve widget testleri için deterministik bellek içi güvenli depo.
class InMemorySecureStore implements KeyValueSecureStore {
  InMemorySecureStore([Map<String, String>? initialValues])
      : _data = Map<String, String>.from(initialValues ?? const {});

  final Map<String, String> _data;

  Map<String, String> get snapshot => Map<String, String>.unmodifiable(_data);

  @override
  Future<String?> read({required String key}) async => _data[key];

  @override
  Future<void> write({required String key, required String? value}) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<void> delete({required String key}) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _data.clear();
  }
}

/// Şifreli uygulama tercih anahtarları.
abstract final class SecurePrefKeys {
  static const String onboardingCompleted = 'ko_onboarding_completed';
  static const String themeMode = 'ko_theme_mode';
  static const String selectedCity = 'ko_selected_city';
  static const String selectedCityPlate = 'ko_selected_city_plate';
  static const String lastLatitude = 'ko_last_latitude';
  static const String lastLongitude = 'ko_last_longitude';
  static const String locationPermissionGranted =
      'ko_location_permission_granted';
  static const String notificationsEnabled = 'ko_notifications_enabled';
  static const String prayerAlertsEnabled = 'ko_prayer_alerts_enabled';
  static const String dailyContentAlertsEnabled =
      'ko_daily_content_alerts_enabled';
  static const String prayerLeadMinutes = 'ko_prayer_lead_minutes';
  static const String enabledPrayerNames = 'ko_enabled_prayer_names';
  static const String notificationSoundEnabled =
      'ko_notification_sound_enabled';
  static const String notificationVibrationEnabled =
      'ko_notification_vibration_enabled';
  static const String fcmSubscribedTopics = 'ko_fcm_subscribed_topics';
  static const String fontScale = 'ko_font_scale';
  static const String languageCode = 'ko_language_code';
  static const String userDisplayName = 'ko_user_display_name';
  static const String hijriOffsetDays = 'ko_hijri_offset_days';
  static const String clockSize = 'ko_clock_size';
  static const String clockBold = 'ko_clock_bold';
  static const String backgroundPattern = 'ko_bg_pattern';
  static const String themePalette = 'ko_theme_palette';
  static const String clockStyle = 'ko_clock_style';
  static const String cardSurface = 'ko_card_surface';
}

/// Uygulama başlangıç durumu (şifreli depodan tek seferde yüklenir).
@immutable
class BootstrapPrefs {
  const BootstrapPrefs({
    required this.onboardingCompleted,
    required this.themeMode,
    this.selectedCity,
    this.selectedCityPlate,
    this.notificationsEnabled = true,
    this.fontScaleKey = 'normal',
    this.languageCode = 'tr',
    this.userDisplayName = '',
    this.hijriOffsetDays = 0,
    this.clockSizeKey = 'medium',
    this.clockBold = true,
    this.backgroundPatternKey = 'geometric',
    this.themePaletteKey = 'sage_slate',
    this.clockStyleKey = 'classic_bold',
    this.cardSurfaceKey = 'soft_gradient_glass',
  });

  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final String? selectedCity;
  final int? selectedCityPlate;
  final bool notificationsEnabled;
  final String fontScaleKey;
  final String languageCode;
  final String userDisplayName;
  final int hijriOffsetDays;
  final String clockSizeKey;
  final bool clockBold;
  final String backgroundPatternKey;
  final String themePaletteKey;
  final String clockStyleKey;
  final String cardSurfaceKey;
}

/// Hassas kullanıcı tercihlerini Keychain/Keystore üzerinde saklayan servis.
class SecurePrefs {
  const SecurePrefs(this._store);

  final KeyValueSecureStore _store;

  Future<bool> isOnboardingCompleted() async {
    final String? raw =
        await _store.read(key: SecurePrefKeys.onboardingCompleted);
    return raw == 'true';
  }

  Future<void> setOnboardingCompleted(bool value) async {
    await _store.write(
      key: SecurePrefKeys.onboardingCompleted,
      value: value ? 'true' : 'false',
    );
  }

  Future<ThemeMode> getThemeMode() async {
    final String? raw = await _store.read(key: SecurePrefKeys.themeMode);
    return switch (raw) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final String raw = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await _store.write(key: SecurePrefKeys.themeMode, value: raw);
  }

  Future<String?> getSelectedCity() =>
      _store.read(key: SecurePrefKeys.selectedCity);

  Future<int?> getSelectedCityPlate() async {
    final String? raw =
        await _store.read(key: SecurePrefKeys.selectedCityPlate);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> setSelectedCity({
    required String cityName,
    int? plateCode,
    double? latitude,
    double? longitude,
  }) async {
    await _store.write(key: SecurePrefKeys.selectedCity, value: cityName);
    if (plateCode != null) {
      await _store.write(
        key: SecurePrefKeys.selectedCityPlate,
        value: plateCode.toString(),
      );
    }
    if (latitude != null && longitude != null) {
      await setLastCoordinates(latitude: latitude, longitude: longitude);
    }
  }

  Future<void> setLastCoordinates({
    required double latitude,
    required double longitude,
  }) async {
    await _store.write(
      key: SecurePrefKeys.lastLatitude,
      value: latitude.toString(),
    );
    await _store.write(
      key: SecurePrefKeys.lastLongitude,
      value: longitude.toString(),
    );
  }

  Future<(double, double)?> getLastCoordinates() async {
    final String? latRaw = await _store.read(key: SecurePrefKeys.lastLatitude);
    final String? lngRaw = await _store.read(key: SecurePrefKeys.lastLongitude);
    final double? lat = latRaw == null ? null : double.tryParse(latRaw);
    final double? lng = lngRaw == null ? null : double.tryParse(lngRaw);
    if (lat == null || lng == null) return null;
    return (lat, lng);
  }

  Future<void> setLocationPermissionGranted(bool granted) async {
    await _store.write(
      key: SecurePrefKeys.locationPermissionGranted,
      value: granted ? 'true' : 'false',
    );
  }

  Future<bool> isLocationPermissionGranted() async {
    final String? raw =
        await _store.read(key: SecurePrefKeys.locationPermissionGranted);
    return raw == 'true';
  }

  Future<void> setNotificationPreferences({
    required bool enabled,
    required bool prayerAlerts,
    required bool dailyContentAlerts,
  }) async {
    await _store.write(
      key: SecurePrefKeys.notificationsEnabled,
      value: enabled ? 'true' : 'false',
    );
    await _store.write(
      key: SecurePrefKeys.prayerAlertsEnabled,
      value: prayerAlerts ? 'true' : 'false',
    );
    await _store.write(
      key: SecurePrefKeys.dailyContentAlertsEnabled,
      value: dailyContentAlerts ? 'true' : 'false',
    );
  }

  Future<bool> areNotificationsEnabled() async {
    final String? raw =
        await _store.read(key: SecurePrefKeys.notificationsEnabled);
    return raw == null ? true : raw == 'true';
  }

  /// Faz 4: Ayrıntılı yerel namaz vakti ve Spark FCM bildirim tercihlerini okur.
  Future<PrayerNotificationPreferences>
      getPrayerNotificationPreferences() async {
    final String? masterRaw =
        await _store.read(key: SecurePrefKeys.notificationsEnabled);
    final String? prayerRaw =
        await _store.read(key: SecurePrefKeys.prayerAlertsEnabled);
    final String? dailyRaw =
        await _store.read(key: SecurePrefKeys.dailyContentAlertsEnabled);
    final String? leadRaw =
        await _store.read(key: SecurePrefKeys.prayerLeadMinutes);
    final String? prayersRaw =
        await _store.read(key: SecurePrefKeys.enabledPrayerNames);
    final String? soundRaw =
        await _store.read(key: SecurePrefKeys.notificationSoundEnabled);
    final String? vibrationRaw =
        await _store.read(key: SecurePrefKeys.notificationVibrationEnabled);
    final String? topicsRaw =
        await _store.read(key: SecurePrefKeys.fcmSubscribedTopics);

    final int parsedLead = int.tryParse(leadRaw ?? '') ?? 0;
    final int safeLead = kSupportedPrayerLeadMinutes.contains(parsedLead)
        ? parsedLead
        : 0;

    return PrayerNotificationPreferences(
      masterEnabled: masterRaw == null ? true : masterRaw == 'true',
      prayerAlertsEnabled: prayerRaw == null ? true : prayerRaw == 'true',
      dailyContentAlertsEnabled: dailyRaw == null ? true : dailyRaw == 'true',
      enabledPrayers: PrayerNotificationPreferences.decodePrayerSet(prayersRaw),
      leadMinutes: safeLead,
      soundEnabled: soundRaw == null ? true : soundRaw == 'true',
      vibrationEnabled: vibrationRaw == null ? true : vibrationRaw == 'true',
      subscribedTopics: PrayerNotificationPreferences.decodeTopicSet(topicsRaw),
    );
  }

  /// Faz 4: Yerel namaz vakti ve Spark FCM bildirim tercihlerini şifreli depoya kaydeder.
  Future<void> savePrayerNotificationPreferences(
    PrayerNotificationPreferences prefs,
  ) async {
    await setNotificationPreferences(
      enabled: prefs.masterEnabled,
      prayerAlerts: prefs.prayerAlertsEnabled,
      dailyContentAlerts: prefs.dailyContentAlertsEnabled,
    );
    await _store.write(
      key: SecurePrefKeys.prayerLeadMinutes,
      value: prefs.leadMinutes.toString(),
    );
    await _store.write(
      key: SecurePrefKeys.enabledPrayerNames,
      value: PrayerNotificationPreferences.encodePrayerSet(
        prefs.enabledPrayers,
      ),
    );
    await _store.write(
      key: SecurePrefKeys.notificationSoundEnabled,
      value: prefs.soundEnabled ? 'true' : 'false',
    );
    await _store.write(
      key: SecurePrefKeys.notificationVibrationEnabled,
      value: prefs.vibrationEnabled ? 'true' : 'false',
    );
    await _store.write(
      key: SecurePrefKeys.fcmSubscribedTopics,
      value: PrayerNotificationPreferences.encodeTopicSet(
        prefs.subscribedTopics,
      ),
    );
  }

  Future<String> getFontScaleKey() async {
    final String? raw = await _store.read(key: SecurePrefKeys.fontScale);
    return switch (raw) {
      'large' => 'large',
      'extra_large' => 'extra_large',
      _ => 'normal',
    };
  }

  Future<void> setFontScaleKey(String scaleKey) async {
    await _store.write(key: SecurePrefKeys.fontScale, value: scaleKey);
  }

  Future<String> getLanguageCode() async {
    final String? raw = await _store.read(key: SecurePrefKeys.languageCode);
    return switch (raw) {
      'en' => 'en',
      'de' => 'de',
      'ar' => 'ar',
      _ => 'tr',
    };
  }

  Future<void> setLanguageCode(String code) async {
    await _store.write(key: SecurePrefKeys.languageCode, value: code);
  }

  Future<String> getUserDisplayName() async {
    return (await _store.read(key: SecurePrefKeys.userDisplayName))?.trim() ??
        '';
  }

  Future<void> setUserDisplayName(String name) async {
    await _store.write(
      key: SecurePrefKeys.userDisplayName,
      value: name.trim(),
    );
  }

  Future<int> getHijriOffsetDays() async {
    final String? raw = await _store.read(key: SecurePrefKeys.hijriOffsetDays);
    return (int.tryParse(raw ?? '') ?? 0).clamp(-1, 1);
  }

  Future<void> setHijriOffsetDays(int days) async {
    await _store.write(
      key: SecurePrefKeys.hijriOffsetDays,
      value: days.clamp(-1, 1).toString(),
    );
  }

  Future<String> getClockSizeKey() async {
    final String? raw = await _store.read(key: SecurePrefKeys.clockSize);
    return switch (raw) {
      'small' => 'small',
      'large' => 'large',
      'giant' => 'giant',
      _ => 'medium',
    };
  }

  Future<void> setClockSizeKey(String key) async {
    await _store.write(key: SecurePrefKeys.clockSize, value: key);
  }

  Future<bool> isClockBold() async {
    final String? raw = await _store.read(key: SecurePrefKeys.clockBold);
    return raw == null ? true : raw == 'true';
  }

  Future<void> setClockBold(bool bold) async {
    await _store.write(
      key: SecurePrefKeys.clockBold,
      value: bold ? 'true' : 'false',
    );
  }

  Future<String> getBackgroundPatternKey() async {
    final String? raw =
        await _store.read(key: SecurePrefKeys.backgroundPattern);
    return switch (raw) {
      'calligraphy' => 'calligraphy',
      'mihrab_arch' => 'mihrab_arch',
      'iznik_tile' => 'iznik_tile',
      'night_stars' => 'night_stars',
      'soft_light' => 'soft_light',
      _ => 'geometric',
    };
  }

  Future<void> setBackgroundPatternKey(String key) async {
    await _store.write(key: SecurePrefKeys.backgroundPattern, value: key);
  }

  Future<String> getThemePaletteKey() async {
    final String? raw = await _store.read(key: SecurePrefKeys.themePalette);
    return switch (raw) {
      'madinah_green' => 'madinah_green',
      'quds_sand' => 'quds_sand',
      'night_sapphire' => 'night_sapphire',
      'minimal_paper' => 'minimal_paper',
      _ => 'sage_slate',
    };
  }

  Future<void> setThemePaletteKey(String key) async {
    await _store.write(key: SecurePrefKeys.themePalette, value: key);
  }

  Future<String> getClockStyleKey() async {
    final String? raw = await _store.read(key: SecurePrefKeys.clockStyle);
    return switch (raw) {
      'slim_elegant' => 'slim_elegant',
      'digital_block' => 'digital_block',
      'circular_ring' => 'circular_ring',
      'minimal_large' => 'minimal_large',
      _ => 'classic_bold',
    };
  }

  Future<void> setClockStyleKey(String key) async {
    await _store.write(key: SecurePrefKeys.clockStyle, value: key);
  }

  Future<String> getCardSurfaceKey() async {
    final String? raw = await _store.read(key: SecurePrefKeys.cardSurface);
    return switch (raw) {
      'patterned_paper' => 'patterned_paper',
      'clean_matte' => 'clean_matte',
      _ => 'soft_gradient_glass',
    };
  }

  Future<void> setCardSurfaceKey(String key) async {
    await _store.write(key: SecurePrefKeys.cardSurface, value: key);
  }

  Future<BootstrapPrefs> loadBootstrap() async {
    final bool completed = await isOnboardingCompleted();
    final ThemeMode mode = await getThemeMode();
    final String? city = await getSelectedCity();
    final int? plate = await getSelectedCityPlate();
    final bool notifications = await areNotificationsEnabled();
    final String fontScale = await getFontScaleKey();
    final String lang = await getLanguageCode();
    final String displayName = await getUserDisplayName();
    final int hijriOffset = await getHijriOffsetDays();
    final String clockSize = await getClockSizeKey();
    final bool clockBold = await isClockBold();
    final String bgPattern = await getBackgroundPatternKey();
    final String themePalette = await getThemePaletteKey();
    final String clockStyle = await getClockStyleKey();
    final String cardSurface = await getCardSurfaceKey();
    return BootstrapPrefs(
      onboardingCompleted: completed,
      themeMode: mode,
      selectedCity: city,
      selectedCityPlate: plate,
      notificationsEnabled: notifications,
      fontScaleKey: fontScale,
      languageCode: lang,
      userDisplayName: displayName,
      hijriOffsetDays: hijriOffset,
      clockSizeKey: clockSize,
      clockBold: clockBold,
      backgroundPatternKey: bgPattern,
      themePaletteKey: themePalette,
      clockStyleKey: clockStyle,
      cardSurfaceKey: cardSurface,
    );
  }

  Future<void> clearAll() => _store.deleteAll();
}

/// Şifresiz HTTP isteklerini engelleyen özel hata sınıfı.
class InsecureHttpException implements Exception {
  const InsecureHttpException(this.uri);

  final Uri uri;

  @override
  String toString() =>
      'InsecureHttpException: Şifresiz HTTP bağlantısına izin verilmez ($uri). Yalnızca HTTPS kullanın.';
}

/// Yalnızca HTTPS / TLS 1.3 politikasına uyan, hatalı sertifikaları reddeden
/// ve standart User-Agent ekleyen güvenli HTTP istemcisi.
class SecureHttpClient extends http.BaseClient {
  SecureHttpClient({
    http.Client? inner,
    this.userAgent = 'KissadanOgrenApp/1.0',
    this.timeout = const Duration(seconds: 15),
  }) : _inner = inner ??
            TlsSecurityPolicy.createHardenedHttpClient(
              connectionTimeout: timeout,
            );

  final http.Client _inner;
  final String userAgent;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (!TlsSecurityPolicy.isSecureUri(request.url)) {
      throw InsecureHttpException(request.url);
    }
    request.headers.putIfAbsent('User-Agent', () => userAgent);
    request.headers.putIfAbsent('Accept', () => 'application/json');
    return _inner.send(request).timeout(timeout);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

final secureStoreProvider = Provider<KeyValueSecureStore>(
  (ref) => FlutterKeyValueSecureStore(),
);

final securePrefsProvider = Provider<SecurePrefs>(
  (ref) => SecurePrefs(ref.watch(secureStoreProvider)),
);

final secureHttpClientProvider = Provider<SecureHttpClient>((ref) {
  final SecureHttpClient client = SecureHttpClient();
  ref.onDispose(client.close);
  return client;
});
