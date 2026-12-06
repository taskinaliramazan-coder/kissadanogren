import 'package:material_ui/material_ui.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import 'app_colors.dart';

/// Vakte duyarlı dinamik atmosfer paleti:
/// Fecir bakırı → Gündüz ferahı → Akşam kızıltısı → Gece Çini Petrolü.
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
            gradientColors: <Color>[Color(0xFF1F1D22), Color(0xFF332622)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.dawnCopperDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.sunrise => const VakitAtmosphere(
            prayer: PrayerName.sunrise,
            label: 'İşrak · Sabah',
            gradientColors: <Color>[Color(0xFF182A2D), Color(0xFF243B3F)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.dhuhr => const VakitAtmosphere(
            prayer: PrayerName.dhuhr,
            label: 'Öğle Vakti',
            gradientColors: <Color>[Color(0xFF163236), Color(0xFF21484D)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.asr => const VakitAtmosphere(
            prayer: PrayerName.asr,
            label: 'İkindi Vakti',
            gradientColors: <Color>[Color(0xFF1E2D2E), Color(0xFF2F3D39)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.maghrib => const VakitAtmosphere(
            prayer: PrayerName.maghrib,
            label: 'Akşam Vakti',
            gradientColors: <Color>[Color(0xFF2B1F1D), Color(0xFF3D2822)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.dawnCopperDark,
            borderColor: AppColors.darkLine,
          ),
        PrayerName.isha => const VakitAtmosphere(
            prayer: PrayerName.isha,
            label: 'Yatsı · Teheccüd',
            gradientColors: <Color>[Color(0xFF102023), Color(0xFF163338)],
            foregroundColor: AppColors.darkInkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.matteBrassDark,
            borderColor: AppColors.darkLine,
          ),
      };
    }

    // Açık mod — Selçuklu Çini Petrolü merkezli, vakte duyarlı derin atmosfer geçişleri
    return switch (prayer) {
      PrayerName.fajr => const VakitAtmosphere(
          prayer: PrayerName.fajr,
          label: 'Seher · Fecir',
          gradientColors: <Color>[Color(0xFF1B3338), Color(0xFF4A312A)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFE7DFD3),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF6B4B40),
        ),
      PrayerName.sunrise => const VakitAtmosphere(
          prayer: PrayerName.sunrise,
          label: 'Sabah Ferahı',
          gradientColors: <Color>[Color(0xFF163C40), Color(0xFF26565B)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFDCE9EA),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF3C6E73),
        ),
      PrayerName.dhuhr => const VakitAtmosphere(
          prayer: PrayerName.dhuhr,
          label: 'Gündüz Ferahı',
          gradientColors: <Color>[Color(0xFF163C40), Color(0xFF2A6369)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFDCE9EA),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF3C747A),
        ),
      PrayerName.asr => const VakitAtmosphere(
          prayer: PrayerName.asr,
          label: 'İkindi Dinginliği',
          gradientColors: <Color>[Color(0xFF1A4043), Color(0xFF3A534E)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFE4E9E3),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF536D67),
        ),
      PrayerName.maghrib => const VakitAtmosphere(
          prayer: PrayerName.maghrib,
          label: 'Akşam Kızıltısı',
          gradientColors: <Color>[Color(0xFF233236), Color(0xFF5A3327)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFEFE3D8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF7B4A3B),
        ),
      PrayerName.isha => const VakitAtmosphere(
          prayer: PrayerName.isha,
          label: 'Gece Çini Petrolü',
          gradientColors: <Color>[Color(0xFF102A2E), Color(0xFF163C40)],
          foregroundColor: AppColors.ivoryCard,
          mutedForegroundColor: Color(0xFFD6E5E7),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2B565B),
        ),
    };
  }
}
