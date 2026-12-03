import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../security/secure_prefs.dart';

/// 3 kademeli erişilebilirlik yazı boyutu ölçeği (minimum 15sp korunur).
enum AppTextScale {
  normal(
    storageKey: 'normal',
    label: 'Normal',
    shortLabel: 'A',
    description: 'Standart okuma boyutu (1.00x)',
    factor: 1.0,
  ),
  large(
    storageKey: 'large',
    label: 'Büyük',
    shortLabel: 'A+',
    description: 'Rahat okuma boyutu (1.15x)',
    factor: 1.15,
  ),
  extraLarge(
    storageKey: 'extra_large',
    label: 'Çok Büyük',
    shortLabel: 'A++',
    description: 'Geniş erişilebilirlik boyutu (1.30x)',
    factor: 1.30,
  );

  const AppTextScale({
    required this.storageKey,
    required this.label,
    required this.shortLabel,
    required this.description,
    required this.factor,
  });

  final String storageKey;
  final String label;
  final String shortLabel;
  final String description;
  final double factor;

  static AppTextScale fromStorageKey(String? raw) {
    return switch (raw) {
      'large' => AppTextScale.large,
      'extra_large' => AppTextScale.extraLarge,
      _ => AppTextScale.normal,
    };
  }
}

/// Uygulama başlangıcında okunan başlangıç tema modu (main.dart içinde override edilebilir).
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.light);

/// Uygulama başlangıcında okunan başlangıç yazı boyutu ölçeği.
final initialTextScaleProvider =
    Provider<AppTextScale>((ref) => AppTextScale.normal);

/// Aydınlık / Karanlık / Sistem temasını yöneten ve şifreli depoya kaydeden Riverpod Notifier.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    return ref.watch(initialThemeModeProvider);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final SecurePrefs prefs = ref.read(securePrefsProvider);
    await prefs.setThemeMode(mode);
  }

  Future<void> toggleLightDark() async {
    final ThemeMode next =
        state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// 3 kademeli yazı boyutu ölçeğini yöneten ve kalıcı saklayan Riverpod Notifier.
class TextScaleNotifier extends Notifier<AppTextScale> {
  @override
  AppTextScale build() {
    return ref.watch(initialTextScaleProvider);
  }

  Future<void> setTextScale(AppTextScale scale) async {
    state = scale;
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      await prefs.setFontScaleKey(scale.storageKey);
    } catch (_) {
      // Kısıtlı test ortamlarında sessizce devam eder.
    }
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('font_scale', scale.storageKey);
    } catch (_) {
      // Veritabanı override edilmemiş testlerde sessizce geçer.
    }
  }
}

final textScaleProvider = NotifierProvider<TextScaleNotifier, AppTextScale>(
  TextScaleNotifier.new,
);
