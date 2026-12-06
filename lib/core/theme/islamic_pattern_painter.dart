import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import 'app_theme.dart';

/// Günün mevcut namaz vaktine göre WCAG AA kontrastlı pastel atmosfer degradeleri.
@immutable
class PrayerAtmosphere {
  const PrayerAtmosphere({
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

  /// Mevcut namaz vaktine ve aydınlık/karanlık temaya göre güvenli atmosfer üretir.
  /// Tüm metin-zemin çiftleri WCAG AA (>= 4.5:1) kontrastını garanti eder.
  static PrayerAtmosphere forPrayer({
    required PrayerName prayer,
    required Brightness brightness,
  }) {
    final bool isDark = brightness == Brightness.dark;
    if (isDark) {
      return switch (prayer) {
        PrayerName.fajr => const PrayerAtmosphere(
            prayer: PrayerName.fajr,
            label: 'Seher Vakti',
            gradientColors: <Color>[Color(0xFF152522), Color(0xFF1D322E)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.champagneGoldLight,
            borderColor: AppColors.darkBorder,
          ),
        PrayerName.sunrise => const PrayerAtmosphere(
            prayer: PrayerName.sunrise,
            label: 'İşrak & Sabah',
            gradientColors: <Color>[Color(0xFF1B2B25), Color(0xFF243931)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.champagneGoldLight,
            borderColor: AppColors.darkBorder,
          ),
        PrayerName.dhuhr => const PrayerAtmosphere(
            prayer: PrayerName.dhuhr,
            label: 'Öğle Vakti',
            gradientColors: <Color>[Color(0xFF1A2D27), Color(0xFF233C34)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.mintGreen,
            borderColor: AppColors.darkBorder,
          ),
        PrayerName.asr => const PrayerAtmosphere(
            prayer: PrayerName.asr,
            label: 'İkindi Vakti',
            gradientColors: <Color>[Color(0xFF1F2B24), Color(0xFF2B382D)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.champagneGoldLight,
            borderColor: AppColors.darkBorder,
          ),
        PrayerName.maghrib => const PrayerAtmosphere(
            prayer: PrayerName.maghrib,
            label: 'Akşam Vakti',
            gradientColors: <Color>[Color(0xFF212622), Color(0xFF2D332B)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.champagneGoldLight,
            borderColor: AppColors.darkBorder,
          ),
        PrayerName.isha => const PrayerAtmosphere(
            prayer: PrayerName.isha,
            label: 'Yatsı & Gece',
            gradientColors: <Color>[Color(0xFF131D1A), Color(0xFF1B2925)],
            foregroundColor: AppColors.darkText,
            mutedForegroundColor: AppColors.darkMutedText,
            accentColor: AppColors.mintGreen,
            borderColor: AppColors.darkBorder,
          ),
      };
    }

    // Aydınlık mod — İznik Lapis (#132A46) -> Ege Petrolü (#1B6B68) derin degradeleri
    // (Üzerindeki beyaz #FFFFFF metin daima >= 6.0:1 WCAG AA/AAA sağlar)
    return switch (prayer) {
      PrayerName.fajr => const PrayerAtmosphere(
          prayer: PrayerName.fajr,
          label: 'Seher Vakti',
          gradientColors: <Color>[Color(0xFF132A46), Color(0xFF1B5B66)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD6E4E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF28556B),
        ),
      PrayerName.sunrise => const PrayerAtmosphere(
          prayer: PrayerName.sunrise,
          label: 'Sabah Vakti',
          gradientColors: <Color>[Color(0xFF132A46), Color(0xFF1B6B68)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD8E8E9),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2C6669),
        ),
      PrayerName.dhuhr => const PrayerAtmosphere(
          prayer: PrayerName.dhuhr,
          label: 'Öğle Vakti',
          gradientColors: <Color>[Color(0xFF132A46), Color(0xFF1B6B68)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD9EAE9),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2D6D6C),
        ),
      PrayerName.asr => const PrayerAtmosphere(
          prayer: PrayerName.asr,
          label: 'İkindi Vakti',
          gradientColors: <Color>[Color(0xFF132A46), Color(0xFF1E6362)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD9E7E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2C6568),
        ),
      PrayerName.maghrib => const PrayerAtmosphere(
          prayer: PrayerName.maghrib,
          label: 'Akşam Vakti',
          gradientColors: <Color>[Color(0xFF13243D), Color(0xFF1C5660)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD8E4EA),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF2A5C66),
        ),
      PrayerName.isha => const PrayerAtmosphere(
          prayer: PrayerName.isha,
          label: 'Yatsı & Gece',
          gradientColors: <Color>[Color(0xFF0E1F36), Color(0xFF154950)],
          foregroundColor: AppColors.cardSurface,
          mutedForegroundColor: Color(0xFFD3E2E8),
          accentColor: AppColors.matteBrassDark,
          borderColor: Color(0xFF244F62),
        ),
    };
  }
}

/// Düşük opaklıklı (%5–%7) zarif İslami geometrik 8 köşeli yıldız ve tezhip esintili
/// vektörel zemin deseni (CustomPainter — sıfır görsel dosyası maliyeti).
class IslamicGeometricPatternPainter extends CustomPainter {
  const IslamicGeometricPatternPainter({
    required this.lineColor,
    this.opacity = 0.06,
    this.cellSize = 72,
    this.includeCornerRosette = true,
  });

  final Color lineColor;
  final double opacity;
  final double cellSize;
  final bool includeCornerRosette;

  @override
  void paint(Canvas canvas, Size size) {
    final double clampedOpacity = opacity.clamp(0.03, 0.14);
    final Paint strokePaint = Paint()
      ..color = lineColor.withValues(alpha: clampedOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    final Paint accentPaint = Paint()
      ..color = lineColor.withValues(alpha: clampedOpacity * 1.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final double r = cellSize * 0.34;
    for (double y = cellSize * 0.5; y < size.height + cellSize; y += cellSize) {
      for (double x = cellSize * 0.5; x < size.width + cellSize; x += cellSize) {
        final Offset c = Offset(x, y);
        // 8 köşeli Selçuklu yıldızı (iki kesişen 45° kare)
        _drawRotatedSquare(canvas, c, r, 0, strokePaint);
        _drawRotatedSquare(canvas, c, r, math.pi / 4, strokePaint);
        canvas.drawCircle(c, r * 0.32, strokePaint);
      }
    }

    // Sağ üst köşede zarif tezhip rozeti
    if (includeCornerRosette && size.width > 120 && size.height > 90) {
      final Offset rosetteCenter = Offset(size.width - 24, 24);
      canvas.drawCircle(rosetteCenter, 56, accentPaint);
      canvas.drawCircle(rosetteCenter, 38, strokePaint);
      _drawRotatedSquare(canvas, rosetteCenter, 46, 0, strokePaint);
      _drawRotatedSquare(canvas, rosetteCenter, 46, math.pi / 4, strokePaint);
    }
  }

  void _drawRotatedSquare(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Paint paint,
  ) {
    final Path path = Path();
    for (int i = 0; i < 4; i++) {
      final double a = angle + (i * math.pi / 2);
      final double px = center.dx + radius * math.cos(a);
      final double py = center.dy + radius * math.sin(a);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicGeometricPatternPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.opacity != opacity ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.includeCornerRosette != includeCornerRosette;
  }
}

/// İnce tırtıklı klasik Türk duvar takvimi koparma (perforasyon) çizgisi.
class CalendarPerforationPainter extends CustomPainter {
  const CalendarPerforationPainter({
    required this.holeColor,
    required this.dashColor,
  });

  final Color holeColor;
  final Color dashColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint holePaint = Paint()..color = holeColor;
    final Paint dashPaint = Paint()
      ..color = dashColor
      ..strokeWidth = 1.1;

    final double y = size.height / 2;
    const double step = 12;
    for (double x = 8; x < size.width - 6; x += step) {
      canvas.drawCircle(Offset(x, y), 2.3, holePaint);
      if (x + step - 4 < size.width - 6) {
        canvas.drawLine(
          Offset(x + 4, y),
          Offset(x + step - 4, y),
          dashPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CalendarPerforationPainter oldDelegate) {
    return oldDelegate.holeColor != holeColor ||
        oldDelegate.dashColor != dashColor;
  }
}
