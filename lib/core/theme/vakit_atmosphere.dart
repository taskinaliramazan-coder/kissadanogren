import 'package:material_ui/material_ui.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import 'app_colors.dart';

/// Mat Adaçayı (`#4F948A`) -> Sisli Gece Mavisi (`#3E698C`) merkezli sakin vakit atmosferi.
/// Tüm metin/zemin çiftleri WCAG AA (>= 4.5:1) kontrastını garanti eder.
@immutable
class VakitAtmosphere {
  const VakitAtmosphere({
    required this.prayer,
    required this.label,
    required this.gradientColors,
    required this.foregroundColor,
    required this.mutedForegroundColor,
    required this.accentColor,
    required this.borderColor,
  });

  final PrayerName prayer;
  final String label;
  final List<Color> gradientColors;
  final Color foregroundColor;
  final Color mutedForegroundColor;
  final Color accentColor;
  final Color borderColor;

  /// Standart sakin adaçayı -> sisli gece mavisi gradyanı.
  static const List<Color> signatureHeroGradient = <Color>[
    Color(0xFF285552),
    Color(0xFF2E546B),
    Color(0xFF2A4863),
  ];

  static VakitAtmosphere forPrayer({
    required PrayerName prayer,
    required Brightness brightness,
  }) {
    final bool isDark = brightness == Brightness.dark;
    if (isDark) {
      return switch (prayer) {
        PrayerName.fajr => const VakitAtmosphere(
            prayer: PrayerName.fajr,
            label: 'Seher · Fecir',
            gradientColors: <Color>[Color(0xFF132025), Color(0xFF172731)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
        PrayerName.sunrise => const VakitAtmosphere(
            prayer: PrayerName.sunrise,
            label: 'İşrak · Sabah',
            gradientColors: <Color>[Color(0xFF152527), Color(0xFF182A34)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
        PrayerName.dhuhr => const VakitAtmosphere(
            prayer: PrayerName.dhuhr,
            label: 'Öğle Vakti',
            gradientColors: <Color>[Color(0xFF162629), Color(0xFF192B36)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
        PrayerName.asr => const VakitAtmosphere(
            prayer: PrayerName.asr,
            label: 'İkindi Vakti',
            gradientColors: <Color>[Color(0xFF152328), Color(0xFF192835)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
        PrayerName.maghrib => const VakitAtmosphere(
            prayer: PrayerName.maghrib,
            label: 'Akşam Vakti',
            gradientColors: <Color>[Color(0xFF142126), Color(0xFF1A2A36)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
        PrayerName.isha => const VakitAtmosphere(
            prayer: PrayerName.isha,
            label: 'Yatsı · Gece',
            gradientColors: <Color>[Color(0xFF111C21), Color(0xFF162430)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.sageHighlight,
            borderColor: Colors.transparent,
          ),
      };
    }

    return switch (prayer) {
      PrayerName.fajr => const VakitAtmosphere(
          prayer: PrayerName.fajr,
          label: 'Seher · Fecir',
          gradientColors: <Color>[Color(0xFF285552), Color(0xFF2D5068)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
      PrayerName.sunrise => const VakitAtmosphere(
          prayer: PrayerName.sunrise,
          label: 'Sabah Ferahı',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
      PrayerName.dhuhr => const VakitAtmosphere(
          prayer: PrayerName.dhuhr,
          label: 'Öğle Vakti',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
      PrayerName.asr => const VakitAtmosphere(
          prayer: PrayerName.asr,
          label: 'İkindi Vakti',
          gradientColors: <Color>[Color(0xFF2A5854), Color(0xFF30536E)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
      PrayerName.maghrib => const VakitAtmosphere(
          prayer: PrayerName.maghrib,
          label: 'Akşam Vakti',
          gradientColors: <Color>[Color(0xFF295352), Color(0xFF2E4D6B)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
      PrayerName.isha => const VakitAtmosphere(
          prayer: PrayerName.isha,
          label: 'Yatsı · Gece',
          gradientColors: <Color>[Color(0xFF224648), Color(0xFF27425D)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: AppColors.mistWhite,
          accentColor: AppColors.mistWhite,
          borderColor: Colors.transparent,
        ),
    };
  }
}
