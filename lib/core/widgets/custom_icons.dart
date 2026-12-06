import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kıssadan Öğren özel ikon ailesi (tamamı 1.75px çizgili, aktif hâlde tek Fecir Bakırı noktalı).
enum KoIconType {
  vakit,
  alarm,
  days,
  games,
  qibla,
  tasbih,
  quran,
  kissa,
}

class KoCustomIcon extends StatelessWidget {
  const KoCustomIcon({
    super.key,
    required this.type,
    this.size = 22,
    this.active = false,
    this.color,
  });

  final KoIconType type;
  final double size;
  final bool active;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color strokeColor = color ??
        (active
            ? (isDark ? AppColors.darkAccent : AppColors.seljukTeal)
            : (isDark ? AppColors.darkMutedText : AppColors.lightMutedText));
    final Color dotColor =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KoIconPainter(
          type: type,
          strokeColor: strokeColor,
          dotColor: dotColor,
          active: active,
        ),
      ),
    );
  }
}

class _KoIconPainter extends CustomPainter {
  const _KoIconPainter({
    required this.type,
    required this.strokeColor,
    required this.dotColor,
    required this.active,
  });

  final KoIconType type;
  final Color strokeColor;
  final Color dotColor;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case KoIconType.vakit:
        // Hilal + vakit halkası
        canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.36, stroke);
        canvas.drawLine(
          Offset(w * 0.5, h * 0.52),
          Offset(w * 0.5, h * 0.30),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.5, h * 0.52),
          Offset(w * 0.67, h * 0.58),
          stroke,
        );
      case KoIconType.alarm:
        // Zarif çan / ezan kubbe formu
        final Path bell = Path()
          ..moveTo(w * 0.24, h * 0.72)
          ..lineTo(w * 0.76, h * 0.72)
          ..moveTo(w * 0.30, h * 0.72)
          ..lineTo(w * 0.30, h * 0.48)
          ..arcToPoint(
            Offset(w * 0.70, h * 0.48),
            radius: Radius.circular(w * 0.20),
          )
          ..lineTo(w * 0.70, h * 0.72);
        canvas.drawPath(bell, stroke);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.75),
            width: w * 0.18,
            height: h * 0.14,
          ),
          0,
          math.pi,
          false,
          stroke,
        );
      case KoIconType.days:
        // Koparılabilir takvim yaprağı
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.16, h * 0.22, w * 0.68, h * 0.62),
            const Radius.circular(3.5),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.16, h * 0.40),
          Offset(w * 0.84, h * 0.40),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.15),
          Offset(w * 0.34, h * 0.28),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.66, h * 0.15),
          Offset(w * 0.66, h * 0.28),
          stroke,
        );
      case KoIconType.games:
        // 8 köşeli Selçuklu yıldız akademisi
        final Offset c = Offset(w * 0.5, h * 0.5);
        _drawDiamond(canvas, c, w * 0.34, 0, stroke);
        _drawDiamond(canvas, c, w * 0.34, math.pi / 4, stroke);
      case KoIconType.qibla:
        // Usturlab pusula kadranı ve kıble yön oku
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.37, stroke);
        final Path needle = Path()
          ..moveTo(w * 0.5, h * 0.24)
          ..lineTo(w * 0.61, h * 0.56)
          ..lineTo(w * 0.5, h * 0.49)
          ..lineTo(w * 0.39, h * 0.56)
          ..close();
        canvas.drawPath(needle, stroke);
      case KoIconType.tasbih:
        // Kavisli tesbih taneleri
        const int count = 7;
        final Offset center = Offset(w * 0.5, h * 0.52);
        final double radius = w * 0.33;
        for (int i = 0; i < count; i++) {
          final double angle = -math.pi * 0.85 + (i * math.pi * 1.7 / (count - 1));
          final Offset p = Offset(
            center.dx + radius * math.cos(angle),
            center.dy + radius * math.sin(angle),
          );
          canvas.drawCircle(p, w * 0.075, stroke);
        }
      case KoIconType.quran:
        // Açık Mushaf
        final Path book = Path()
          ..moveTo(w * 0.5, h * 0.28)
          ..quadraticBezierTo(w * 0.32, h * 0.20, w * 0.14, h * 0.28)
          ..lineTo(w * 0.14, h * 0.76)
          ..quadraticBezierTo(w * 0.32, h * 0.68, w * 0.5, h * 0.76)
          ..quadraticBezierTo(w * 0.68, h * 0.68, w * 0.86, h * 0.76)
          ..lineTo(w * 0.86, h * 0.28)
          ..quadraticBezierTo(w * 0.68, h * 0.20, w * 0.5, h * 0.28)
          ..lineTo(w * 0.5, h * 0.76);
        canvas.drawPath(book, stroke);
      case KoIconType.kissa:
        // Hikmet sayfası & tüy çizgisi
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.20, h * 0.16, w * 0.60, h * 0.68),
            const Radius.circular(3.5),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.38),
          Offset(w * 0.66, h * 0.38),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.54),
          Offset(w * 0.62, h * 0.54),
          stroke,
        );
    }

    // Aktif hâlde tek Fecir Bakırı nokta
    if (active) {
      final Paint dot = Paint()..color = dotColor;
      canvas.drawCircle(Offset(w * 0.86, h * 0.16), 2.8, dot);
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Paint paint,
  ) {
    final Path path = Path();
    for (int i = 0; i < 4; i++) {
      final double a = angle + i * math.pi / 2;
      final double x = center.dx + radius * math.cos(a);
      final double y = center.dy + radius * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _KoIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.active != active;
  }
}
