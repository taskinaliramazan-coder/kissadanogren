import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Widget Stüdyosu'ndaki 4 ana ekran widget tema stili.
enum WidgetThemePreset {
  sage('sage'),
  paper('paper'),
  night('night'),
  glass('glass');

  const WidgetThemePreset(this.storageKey);
  final String storageKey;

  static WidgetThemePreset fromKey(String? raw) {
    return switch (raw) {
      'paper' => WidgetThemePreset.paper,
      'night' => WidgetThemePreset.night,
      'glass' => WidgetThemePreset.glass,
      _ => WidgetThemePreset.sage,
    };
  }
}

/// Widget kart köşe yuvarlaklığı seçimi.
enum WidgetRadiusPreset {
  soft('soft', 24.0),
  balanced('balanced', 16.0),
  sharp('sharp', 10.0);

  const WidgetRadiusPreset(this.storageKey, this.radiusDp);
  final String storageKey;
  final double radiusDp;

  static WidgetRadiusPreset fromKey(String? raw) {
    return switch (raw) {
      'soft' => WidgetRadiusPreset.soft,
      'sharp' => WidgetRadiusPreset.sharp,
      _ => WidgetRadiusPreset.balanced,
    };
  }
}

/// Widget Stüdyosu'ndan seçilip tüm 4 native widget'a uygulanan görünüm yapılandırması.
@immutable
class WidgetStudioStyle {
  const WidgetStudioStyle({
    this.theme = WidgetThemePreset.sage,
    this.opacityPercent = 96,
    this.radius = WidgetRadiusPreset.balanced,
    this.showHijri = true,
  });

  final WidgetThemePreset theme;
  final int opacityPercent;
  final WidgetRadiusPreset radius;
  final bool showHijri;

  WidgetStudioStyle copyWith({
    WidgetThemePreset? theme,
    int? opacityPercent,
    WidgetRadiusPreset? radius,
    bool? showHijri,
  }) {
    return WidgetStudioStyle(
      theme: theme ?? this.theme,
      opacityPercent: (opacityPercent ?? this.opacityPercent).clamp(30, 100),
      radius: radius ?? this.radius,
      showHijri: showHijri ?? this.showHijri,
    );
  }
}

class WidgetStudioController extends Notifier<WidgetStudioStyle> {
  @override
  WidgetStudioStyle build() {
    Future<void>.microtask(_loadSaved);
    return const WidgetStudioStyle();
  }

  Future<void> _loadSaved() async {
    final WidgetStudioStyle? saved = await HomeWidgetService.readWidgetStyle();
    if (saved != null && ref.mounted) {
      state = saved;
    }
  }

  void setTheme(WidgetThemePreset preset) {
    final int suggestedOpacity =
        preset == WidgetThemePreset.glass ? 68 : state.opacityPercent;
    state = state.copyWith(theme: preset, opacityPercent: suggestedOpacity);
  }

  void setOpacity(int percent) {
    state = state.copyWith(opacityPercent: percent.clamp(30, 100));
  }

  void setRadius(WidgetRadiusPreset radius) {
    state = state.copyWith(radius: radius);
  }

  void setShowHijri(bool value) {
    state = state.copyWith(showHijri: value);
  }

  /// Seçili stili native Android SharedPreferences deposuna yazar ve tüm 4 widget'a uygular.
  Future<bool> applyToAllWidgets() async {
    return HomeWidgetService.applyWidgetStyle(state);
  }
}

final widgetStudioProvider =
    NotifierProvider<WidgetStudioController, WidgetStudioStyle>(
  WidgetStudioController.new,
);

/// Telefon Ana Ekran Widget Paketi (4'lü Android AppWidgetProvider) köprüsü.
abstract final class HomeWidgetService {
  static const MethodChannel _channel =
      MethodChannel('com.kissadanogren/home_widget');

  static Future<bool> updatePrayerWidget({
    required String cityName,
    required String nextPrayerName,
    required String nextPrayerTime,
    required String hijriDate,
  }) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'updateWidget',
        <String, String>{
          'cityName': cityName,
          'nextPrayerName': nextPrayerName,
          'nextPrayerTime': nextPrayerTime,
          'hijriDate': hijriDate,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 4×2 Vakit & Atmosfer + 4×1 Kompakt Vakit Şeridi widget'larını tam veriyle günceller.
  static Future<bool> syncPrayerWidgets({
    required String cityName,
    required String nextPrayerName,
    required String nextPrayerTime,
    required String hijriDate,
    required int nextPrayerEpochMs,
    required String currentPrayerKey,
    required String fajr,
    required String sunrise,
    required String dhuhr,
    required String asr,
    required String maghrib,
    required String isha,
    String countdownLabel = 'Kalan',
    String quranLabel = 'Kur’an',
    String tasbihLabel = 'Tesbih',
  }) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'syncPrayerWidget',
        <String, Object>{
          'cityName': cityName,
          'nextPrayerName': nextPrayerName,
          'nextPrayerTime': nextPrayerTime,
          'hijriDate': hijriDate,
          'nextPrayerEpochMs': nextPrayerEpochMs,
          'currentPrayerKey': currentPrayerKey,
          'fajr': fajr,
          'sunrise': sunrise,
          'dhuhr': dhuhr,
          'asr': asr,
          'maghrib': maghrib,
          'isha': isha,
          'countdownLabel': countdownLabel,
          'quranLabel': quranLabel,
          'tasbihLabel': tasbihLabel,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 4×2 Günün Hikmeti & Hisse widget'ına sahih Hisse / Ayet / Hadis üçlüsünü aktarır.
  static Future<bool> syncEditorialWidget({
    required String hisseTitle,
    required String hisseBody,
    required String hisseSource,
    required String ayetTitle,
    required String ayetBody,
    required String ayetSource,
    required String hadisTitle,
    required String hadisBody,
    required String hadisSource,
    String cycleLabel = 'Değiştir ↻',
  }) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'syncEditorialWidget',
        <String, String>{
          'hisseTitle': hisseTitle,
          'hisseBody': hisseBody,
          'hisseSource': hisseSource,
          'ayetTitle': ayetTitle,
          'ayetBody': ayetBody,
          'ayetSource': ayetSource,
          'hadisTitle': hadisTitle,
          'hadisBody': hadisBody,
          'hadisSource': hadisSource,
          'cycleLabel': cycleLabel,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 2×2 Hızlı Tesbih + İyilik Bahçesi widget'ını günceller.
  static Future<bool> syncTasbihAndGardenWidget({
    required String tasbihTitle,
    required int tasbihCount,
    required int tasbihTarget,
    required String gardenSummary,
    String tapHint = '+1 Dokun',
  }) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'syncTasbihWidget',
        <String, Object>{
          'tasbihTitle': tasbihTitle,
          'tasbihCount': tasbihCount,
          'tasbihTarget': tasbihTarget,
          'gardenSummary': gardenSummary,
          'tapHint': tapHint,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Widget Stüdyosu stilini tüm aktif widget'lara uygular.
  static Future<bool> applyWidgetStyle(WidgetStudioStyle style) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'applyWidgetStyle',
        <String, Object>{
          'themeId': style.theme.storageKey,
          'opacityPercent': style.opacityPercent,
          'radiusMode': style.radius.storageKey,
          'showHijri': style.showHijri,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Native depoda kayıtlı Widget Stüdyosu görünüm ayarını okur.
  static Future<WidgetStudioStyle?> readWidgetStyle() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMapMethod<Object?, Object?>('readWidgetStyle');
      if (raw == null) return null;
      return WidgetStudioStyle(
        theme: WidgetThemePreset.fromKey(raw['themeId'] as String?),
        opacityPercent: (raw['opacityPercent'] as num?)?.toInt() ?? 96,
        radius: WidgetRadiusPreset.fromKey(raw['radiusMode'] as String?),
        showHijri: (raw['showHijri'] as bool?) ?? true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Ana ekran Hızlı Tesbih widget'ında yapılan +1 dokunuş sayısını tüketir.
  static Future<int> consumePendingTasbihDelta() async {
    try {
      final int? delta =
          await _channel.invokeMethod<int>('consumePendingTasbihDelta');
      return delta ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Android 8+ cihazlarda seçili widget'ı tek dokunuşla ana ekrana sabitleme isteği açar.
  /// [widgetKind]: `'prayer'`, `'strip'`, `'editorial'`, `'tasbih'`.
  static Future<bool> requestPinWidget(String widgetKind) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'requestPinWidget',
        <String, String>{'widgetKind': widgetKind},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> refreshAllWidgets() async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>('refreshAllWidgets');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
