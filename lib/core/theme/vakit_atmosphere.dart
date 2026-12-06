import 'package:material_ui/material_ui.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import 'app_colors.dart';

/// İznik Lapis (`#132A46`) -> Ege Petrolü (`#1B6B68`) merkezli vakit atmosferi.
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

  /// Standart İznik Lapis -> Ege Petrolü Hero kart gradyanı.
  static const List<Color> signatureHeroGradient = <Color>[
    AppColors.lapisPrimary, // #132A46
    AppColors.aegeanPetrol, // #1B6B68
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
            gradientColors: <Color>[Color(0xFF0E1E33), Color(0xFF16434E)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFC2D4E2),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.sunrise => const VakitAtmosphere(
            prayer: PrayerName.sunrise,
            label: 'İşrak · Sabah',
            gradientColors: <Color>[Color(0xFF11253D), Color(0xFF195354)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFC6D8E4),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.dhuhr => const VakitAtmosphere(
            prayer: PrayerName.dhuhr,
            label: 'Öğle Vakti',
            gradientColors: <Color>[Color(0xFF132A46), Color(0xFF1B5E5C)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFC8DCE0),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.asr => const VakitAtmosphere(
            prayer: PrayerName.asr,
            label: 'İkindi Vakti',
            gradientColors: <Color>[Color(0xFF122740), Color(0xFF1A5253)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFC6D7E1),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.maghrib => const VakitAtmosphere(
            prayer: PrayerName.maghrib,
            label: 'Akşam Vakti',
            gradientColors: <Color>[Color(0xFF13243B), Color(0xFF1D4950)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFC8D6E2),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.isha => const VakitAtmosphere(
            prayer: PrayerName.isha,
            label: 'Yatsı · Gece',
            gradientColors: <Color>[Color(0xFF0D1B2E), Color(0xFF153D45)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: Color(0xFFBED2E0),
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
      };
    }

    return switch (prayer) {
      PrayerName.fajr => const VakitAtmosphere(
          prayer: PrayerName.fajr,
          label: 'Seher · Fecir',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD6E4E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF28556B),
        ),
      PrayerName.sunrise => const VakitAtmosphere(
          prayer: PrayerName.sunrise,
          label: 'Sabah Ferahı',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD8E8E9),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2C6669),
        ),
      PrayerName.dhuhr => const VakitAtmosphere(
          prayer: PrayerName.dhuhr,
          label: 'Öğle Vakti',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD9EAE9),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2D6D6C),
        ),
      PrayerName.asr => const VakitAtmosphere(
          prayer: PrayerName.asr,
          label: 'İkindi Vakti',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD9E7E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2C6568),
        ),
      PrayerName.maghrib => const VakitAtmosphere(
          prayer: PrayerName.maghrib,
          label: 'Akşam Vakti',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD8E4EA),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2A5C66),
        ),
      PrayerName.isha => const VakitAtmosphere(
          prayer: PrayerName.isha,
          label: 'Yatsı · Gece',
          gradientColors: signatureHeroGradient,
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD3E2E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF244F62),
        ),
    };
  }
}
