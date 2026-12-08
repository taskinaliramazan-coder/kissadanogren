import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../security/secure_prefs.dart';
import 'app_color_tokens.dart';

/// Vakit geri sayım ve saat görünüm boyutu (Aa Paneli).
/// `giant` (Dev) seçildiğinde 6 vakit şeridi otomatik 3×2 ızgaraya döner.
enum VakitClockSize {
  small(
    storageKey: 'small',
    l10nKey: 'aaClockSizeSmall',
    countdownFontSize: 34.0,
    prayerTimeFontSize: 11.5,
    prayerNameFontSize: 10.0,
  ),
  medium(
    storageKey: 'medium',
    l10nKey: 'aaClockSizeMedium',
    countdownFontSize: 42.0,
    prayerTimeFontSize: 12.5,
    prayerNameFontSize: 10.5,
  ),
  large(
    storageKey: 'large',
    l10nKey: 'aaClockSizeLarge',
    countdownFontSize: 48.0,
    prayerTimeFontSize: 13.5,
    prayerNameFontSize: 11.0,
  ),
  giant(
    storageKey: 'giant',
    l10nKey: 'aaClockSizeGiant',
    countdownFontSize: 54.0,
    prayerTimeFontSize: 15.5,
    prayerNameFontSize: 12.0,
  );

  const VakitClockSize({
    required this.storageKey,
    required this.l10nKey,
    required this.countdownFontSize,
    required this.prayerTimeFontSize,
    required this.prayerNameFontSize,
  });

  final String storageKey;
  final String l10nKey;
  final double countdownFontSize;
  final double prayerTimeFontSize;
  final double prayerNameFontSize;

  bool get useThreeByTwoGrid => this == VakitClockSize.giant;

  static VakitClockSize fromStorageKey(String? raw) {
    return switch (raw) {
      'small' => VakitClockSize.small,
      'large' => VakitClockSize.large,
      'giant' => VakitClockSize.giant,
      _ => VakitClockSize.medium,
    };
  }
}

/// 5 özgün vakit saati stili (Aa Paneli).
enum VakitClockStyle {
  classicBold(
    storageKey: 'classic_bold',
    l10nKey: 'aaClockStyleClassic',
  ),
  slimElegant(
    storageKey: 'slim_elegant',
    l10nKey: 'aaClockStyleSlim',
  ),
  digitalBlock(
    storageKey: 'digital_block',
    l10nKey: 'aaClockStyleDigital',
  ),
  circularRing(
    storageKey: 'circular_ring',
    l10nKey: 'aaClockStyleRing',
  ),
  minimalLarge(
    storageKey: 'minimal_large',
    l10nKey: 'aaClockStyleMinimal',
  );

  const VakitClockStyle({
    required this.storageKey,
    required this.l10nKey,
  });

  final String storageKey;
  final String l10nKey;

  static VakitClockStyle fromStorageKey(String? raw) {
    return switch (raw) {
      'slim_elegant' => VakitClockStyle.slimElegant,
      'digital_block' => VakitClockStyle.digitalBlock,
      'circular_ring' => VakitClockStyle.circularRing,
      'minimal_large' => VakitClockStyle.minimalLarge,
      _ => VakitClockStyle.classicBold,
    };
  }
}

/// 5 şık Takvim Yaprağı & İmsakiye kart stili (`Aa` Canlı Alt Kontrol Çubuğu).
enum VakitCardSurface {
  classicWall(
    storageKey: 'patterned_paper',
    l10nKey: 'aaCalendarStyleClassic',
  ),
  softGradientGlass(
    storageKey: 'soft_gradient_glass',
    l10nKey: 'aaCalendarStyleGlass',
  ),
  seljukArch(
    storageKey: 'seljuk_arch',
    l10nKey: 'aaCalendarStyleSeljuk',
  ),
  nightSerenity(
    storageKey: 'night_serenity',
    l10nKey: 'aaCalendarStyleNight',
  ),
  cleanMatte(
    storageKey: 'clean_matte',
    l10nKey: 'aaCalendarStyleEditorial',
  );

  const VakitCardSurface({
    required this.storageKey,
    required this.l10nKey,
  });

  final String storageKey;
  final String l10nKey;

  static VakitCardSurface fromStorageKey(String? raw) {
    return switch (raw) {
      'patterned_paper' || 'classic_wall' => VakitCardSurface.classicWall,
      'seljuk_arch' => VakitCardSurface.seljukArch,
      'night_serenity' => VakitCardSurface.nightSerenity,
      'clean_matte' || 'minimal_editorial' => VakitCardSurface.cleanMatte,
      _ => VakitCardSurface.softGradientGlass,
    };
  }
}

/// 6 yüksek işçilikli, dikişsiz, düşük opaklıklı (`0.04`–`0.06`) İslami arka plan deseni (`assets/patterns/`).
enum AppBackgroundPattern {
  geometric(
    storageKey: 'geometric',
    l10nKey: 'aaBgGeometric',
    subtitleKey: 'aaBgGeometricSub',
    assetPath: 'assets/patterns/geometrik_yildiz.svg',
  ),
  andalusian(
    storageKey: 'andalusian',
    l10nKey: 'aaBgAndalusian',
    subtitleKey: 'aaBgAndalusianSub',
    assetPath: 'assets/patterns/endulus_elhamra.svg',
  ),
  iznikTile(
    storageKey: 'iznik_tile',
    l10nKey: 'aaBgIznik',
    subtitleKey: 'aaBgIznikSub',
    assetPath: 'assets/patterns/iznik_cini.svg',
  ),
  mihrabArch(
    storageKey: 'mihrab_arch',
    l10nKey: 'aaBgMihrab',
    subtitleKey: 'aaBgMihrabSub',
    assetPath: 'assets/patterns/mihrab_kemeri.svg',
  ),
  calligraphy(
    storageKey: 'calligraphy',
    l10nKey: 'aaBgCalligraphy',
    subtitleKey: 'aaBgCalligraphySub',
    assetPath: 'assets/patterns/hat_esintisi.svg',
  ),
  softLight(
    storageKey: 'soft_light',
    l10nKey: 'aaBgSoftLight',
    subtitleKey: 'aaBgSoftLightSub',
    assetPath: 'assets/patterns/sade_isik.svg',
  );

  const AppBackgroundPattern({
    required this.storageKey,
    required this.l10nKey,
    required this.subtitleKey,
    required this.assetPath,
  });

  final String storageKey;
  final String l10nKey;
  final String subtitleKey;
  final String assetPath;

  static AppBackgroundPattern fromStorageKey(String? raw) {
    return switch (raw) {
      'andalusian' || 'night_stars' => AppBackgroundPattern.andalusian,
      'iznik_tile' => AppBackgroundPattern.iznikTile,
      'mihrab_arch' => AppBackgroundPattern.mihrabArch,
      'calligraphy' => AppBackgroundPattern.calligraphy,
      'soft_light' => AppBackgroundPattern.softLight,
      _ => AppBackgroundPattern.geometric,
    };
  }
}

/// `Aa` görünüm, tema paleti, saat stili, kart yüzeyi ve desen durumu.
@immutable
class AppAppearanceState {
  const AppAppearanceState({
    this.clockSize = VakitClockSize.medium,
    this.clockBold = true,
    this.clockStyle = VakitClockStyle.classicBold,
    this.cardSurface = VakitCardSurface.softGradientGlass,
    this.backgroundPattern = AppBackgroundPattern.geometric,
    this.themePalette = AppThemePalette.sageSlate,
  });

  final VakitClockSize clockSize;
  final bool clockBold;
  final VakitClockStyle clockStyle;
  final VakitCardSurface cardSurface;
  final AppBackgroundPattern backgroundPattern;
  final AppThemePalette themePalette;

  AppAppearanceState copyWith({
    VakitClockSize? clockSize,
    bool? clockBold,
    VakitClockStyle? clockStyle,
    VakitCardSurface? cardSurface,
    AppBackgroundPattern? backgroundPattern,
    AppThemePalette? themePalette,
  }) {
    return AppAppearanceState(
      clockSize: clockSize ?? this.clockSize,
      clockBold: clockBold ?? this.clockBold,
      clockStyle: clockStyle ?? this.clockStyle,
      cardSurface: cardSurface ?? this.cardSurface,
      backgroundPattern: backgroundPattern ?? this.backgroundPattern,
      themePalette: themePalette ?? this.themePalette,
    );
  }
}

/// `main.dart` başlangıcında override edilen ilk görünüm tercihleri.
final initialAppearanceProvider = Provider<AppAppearanceState>(
  (ref) => const AppAppearanceState(),
);

/// `Aa` görünüm, tema ve saat ayarlarını canlı ve kalıcı yöneten Riverpod Notifier.
class AppAppearanceNotifier extends Notifier<AppAppearanceState> {
  @override
  AppAppearanceState build() => ref.watch(initialAppearanceProvider);

  Future<void> setClockSize(VakitClockSize size) async {
    state = state.copyWith(clockSize: size);
    try {
      await ref.read(securePrefsProvider).setClockSizeKey(size.storageKey);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('clock_size', size.storageKey);
    } catch (_) {}
  }

  Future<void> setClockBold(bool bold) async {
    state = state.copyWith(clockBold: bold);
    try {
      await ref.read(securePrefsProvider).setClockBold(bold);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('clock_bold', bold ? 'true' : 'false');
    } catch (_) {}
  }

  Future<void> setClockStyle(VakitClockStyle style) async {
    state = state.copyWith(clockStyle: style);
    try {
      await ref.read(securePrefsProvider).setClockStyleKey(style.storageKey);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('clock_style', style.storageKey);
    } catch (_) {}
  }

  Future<void> setCardSurface(VakitCardSurface surface) async {
    state = state.copyWith(cardSurface: surface);
    try {
      await ref
          .read(securePrefsProvider)
          .setCardSurfaceKey(surface.storageKey);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('card_surface', surface.storageKey);
    } catch (_) {}
  }

  Future<void> setBackgroundPattern(AppBackgroundPattern pattern) async {
    state = state.copyWith(backgroundPattern: pattern);
    try {
      await ref
          .read(securePrefsProvider)
          .setBackgroundPatternKey(pattern.storageKey);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('bg_pattern', pattern.storageKey);
    } catch (_) {}
  }

  Future<void> setThemePalette(AppThemePalette palette) async {
    state = state.copyWith(themePalette: palette);
    try {
      await ref
          .read(securePrefsProvider)
          .setThemePaletteKey(palette.storageKey);
    } catch (_) {}
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference('theme_palette', palette.storageKey);
    } catch (_) {}
  }
}

final appAppearanceProvider =
    NotifierProvider<AppAppearanceNotifier, AppAppearanceState>(
  AppAppearanceNotifier.new,
);
