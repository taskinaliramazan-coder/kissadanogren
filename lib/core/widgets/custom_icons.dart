import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kıssadan Öğren birleşik çizgisel vektör ikon ailesi (1.75px yuvarlatılmış kontur).
/// - `learnPlay` / `games`: Yapboz / oyun parçası (ASLA dişli çark değil)
/// - `settings`: Dişli çark (ASLA filtre/slider değil)
/// - `tileStar`: 8 köşeli İznik çini yıldızı (ASLA 3 yıldızlı AI/sparkle değil)
enum KoIconType {
  vakit,
  explore,
  learnPlay,
  worship,
  settings,
  favorites,
  tileStar,
  alarm,
  days,
  games,
  qibla,
  tasbih,
  quran,
  kissa,
  qada,
  zakat,
  imsakiye,
  reflection,
}

class KoCustomIcon extends StatelessWidget {
  const KoCustomIcon({
    super.key,
    required this.type,
    this.size = 22,
    this.active = false,
    this.color,
    this.strokeWidth = 1.75,
  });

  final KoIconType type;
  final double size;
  final bool active;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color strokeColor = color ??
        (active
            ? (isDark ? AppColors.darkAccent : AppColors.aegeanPetrol)
            : (isDark ? AppColors.darkMutedText : AppColors.lightMutedText));
    final Color dotColor =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KoIconPainter(
          type: type,
          strokeColor: strokeColor,
          dotColor: dotColor,
          active: active,
          strokeWidth: strokeWidth,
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
    required this.strokeWidth,
  });

  final KoIconType type;
  final Color strokeColor;
  final Color dotColor;
  final bool active;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? strokeWidth + 0.15 : strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint softFill = Paint()
      ..color = strokeColor.withValues(alpha: active ? 0.14 : 0.0)
      ..style = PaintingStyle.fill;

    switch (type) {
      case KoIconType.vakit:
        // Zarif saat halkası + akrep/yelkovan
        final Offset c = Offset(w * 0.5, h * 0.52);
        if (active) canvas.drawCircle(c, w * 0.36, softFill);
        canvas.drawCircle(c, w * 0.36, stroke);
        canvas.drawLine(c, Offset(w * 0.5, h * 0.30), stroke);
        canvas.drawLine(c, Offset(w * 0.66, h * 0.58), stroke);
      case KoIconType.explore:
        // Pusula / açık ufuk keşif ikonu
        final Offset c = Offset(w * 0.5, h * 0.5);
        if (active) canvas.drawCircle(c, w * 0.37, softFill);
        canvas.drawCircle(c, w * 0.37, stroke);
        final Path diamond = Path()
          ..moveTo(w * 0.64, h * 0.36)
          ..lineTo(w * 0.55, h * 0.55)
          ..lineTo(w * 0.36, h * 0.64)
          ..lineTo(w * 0.45, h * 0.45)
          ..close();
        canvas.drawPath(diamond, stroke);
      case KoIconType.learnPlay:
      case KoIconType.games:
        // Yapboz parçası (Öğren & Oyna — ASLA dişli çark değil!)
        final Path puzzle = Path()
          ..moveTo(w * 0.22, h * 0.34)
          ..lineTo(w * 0.39, h * 0.34)
          ..cubicTo(w * 0.39, h * 0.18, w * 0.61, h * 0.18, w * 0.61, h * 0.34)
          ..lineTo(w * 0.72, h * 0.34)
          ..quadraticBezierTo(w * 0.78, h * 0.34, w * 0.78, h * 0.40)
          ..lineTo(w * 0.78, h * 0.49)
          ..cubicTo(w * 0.92, h * 0.49, w * 0.92, h * 0.69, w * 0.78, h * 0.69)
          ..lineTo(w * 0.78, h * 0.78)
          ..quadraticBezierTo(w * 0.78, h * 0.84, w * 0.72, h * 0.84)
          ..lineTo(w * 0.28, h * 0.84)
          ..quadraticBezierTo(w * 0.22, h * 0.84, w * 0.22, h * 0.78)
          ..lineTo(w * 0.22, h * 0.40)
          ..quadraticBezierTo(w * 0.22, h * 0.34, w * 0.28, h * 0.34)
          ..close();
        if (active) canvas.drawPath(puzzle, softFill);
        canvas.drawPath(puzzle, stroke);
      case KoIconType.worship:
        // Zarif kubbe & hilal (İbadet)
        final Path dome = Path()
          ..moveTo(w * 0.18, h * 0.80)
          ..lineTo(w * 0.82, h * 0.80)
          ..moveTo(w * 0.24, h * 0.80)
          ..lineTo(w * 0.24, h * 0.56)
          ..cubicTo(w * 0.24, h * 0.36, w * 0.5, h * 0.30, w * 0.5, h * 0.24)
          ..cubicTo(w * 0.5, h * 0.30, w * 0.76, h * 0.36, w * 0.76, h * 0.56)
          ..lineTo(w * 0.76, h * 0.80);
        if (active) canvas.drawPath(dome, softFill);
        canvas.drawPath(dome, stroke);
        // Kapı kemeri
        final Path door = Path()
          ..moveTo(w * 0.41, h * 0.80)
          ..lineTo(w * 0.41, h * 0.64)
          ..arcToPoint(
            Offset(w * 0.59, h * 0.64),
            radius: Radius.circular(w * 0.09),
          )
          ..lineTo(w * 0.59, h * 0.80);
        canvas.drawPath(door, stroke);
        canvas.drawLine(
          Offset(w * 0.5, h * 0.24),
          Offset(w * 0.5, h * 0.15),
          stroke,
        );
      case KoIconType.settings:
        // Net 6 dişli çark (Ayarlar — ASLA filtre/slider değil!)
        final Offset c = Offset(w * 0.5, h * 0.5);
        canvas.drawCircle(c, w * 0.14, stroke);
        const int teeth = 6;
        final Path gear = Path();
        for (int i = 0; i < teeth * 2; i++) {
          final double a = (i * math.pi) / teeth - math.pi / 2;
          final double r = i.isEven ? w * 0.38 : w * 0.28;
          final Offset p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
          if (i == 0) {
            gear.moveTo(p.dx, p.dy);
          } else {
            gear.lineTo(p.dx, p.dy);
          }
        }
        gear.close();
        canvas.drawPath(gear, stroke);
      case KoIconType.favorites:
        // Yer imi şeridi
        final Path bm = Path()
          ..moveTo(w * 0.27, h * 0.18)
          ..lineTo(w * 0.73, h * 0.18)
          ..quadraticBezierTo(w * 0.77, h * 0.18, w * 0.77, h * 0.23)
          ..lineTo(w * 0.77, h * 0.82)
          ..lineTo(w * 0.50, h * 0.67)
          ..lineTo(w * 0.23, h * 0.82)
          ..lineTo(w * 0.23, h * 0.23)
          ..quadraticBezierTo(w * 0.23, h * 0.18, w * 0.27, h * 0.18)
          ..close();
        if (active) canvas.drawPath(bm, softFill);
        canvas.drawPath(bm, stroke);
      case KoIconType.tileStar:
        // 8 köşeli geleneksel İznik çini yıldızı (Rub el Hizb) + merkez nokta
        final Offset c = Offset(w * 0.5, h * 0.5);
        _drawDiamond(canvas, c, w * 0.37, 0, stroke);
        _drawDiamond(canvas, c, w * 0.37, math.pi / 4, stroke);
        canvas.drawCircle(c, w * 0.08, Paint()..color = strokeColor);
      case KoIconType.alarm:
        final Path bell = Path()
          ..moveTo(w * 0.22, h * 0.72)
          ..lineTo(w * 0.78, h * 0.72)
          ..moveTo(w * 0.29, h * 0.72)
          ..lineTo(w * 0.29, h * 0.48)
          ..arcToPoint(
            Offset(w * 0.71, h * 0.48),
            radius: Radius.circular(w * 0.21),
          )
          ..lineTo(w * 0.71, h * 0.72);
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
      case KoIconType.imsakiye:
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
        if (type == KoIconType.imsakiye) {
          canvas.drawLine(
            Offset(w * 0.30, h * 0.56),
            Offset(w * 0.70, h * 0.56),
            stroke,
          );
          canvas.drawLine(
            Offset(w * 0.30, h * 0.70),
            Offset(w * 0.58, h * 0.70),
            stroke,
          );
        }
      case KoIconType.qibla:
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.37, stroke);
        final Path needle = Path()
          ..moveTo(w * 0.5, h * 0.23)
          ..lineTo(w * 0.61, h * 0.56)
          ..lineTo(w * 0.5, h * 0.49)
          ..lineTo(w * 0.39, h * 0.56)
          ..close();
        canvas.drawPath(needle, stroke);
      case KoIconType.tasbih:
        const int count = 7;
        final Offset center = Offset(w * 0.5, h * 0.52);
        final double radius = w * 0.33;
        for (int i = 0; i < count; i++) {
          final double angle =
              -math.pi * 0.85 + (i * math.pi * 1.7 / (count - 1));
          final Offset p = Offset(
            center.dx + radius * math.cos(angle),
            center.dy + radius * math.sin(angle),
          );
          canvas.drawCircle(p, w * 0.075, stroke);
        }
      case KoIconType.quran:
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
      case KoIconType.qada:
        // Kaza takip listesi + onay
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.18, h * 0.18, w * 0.64, h * 0.64),
            const Radius.circular(4),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.40),
          Offset(w * 0.66, h * 0.40),
          stroke,
        );
        final Path check = Path()
          ..moveTo(w * 0.34, h * 0.60)
          ..lineTo(w * 0.44, h * 0.70)
          ..lineTo(w * 0.66, h * 0.52);
        canvas.drawPath(check, stroke);
      case KoIconType.zakat:
        // Denge terazisi
        canvas.drawLine(
          Offset(w * 0.5, h * 0.20),
          Offset(w * 0.5, h * 0.78),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.32, h * 0.78),
          Offset(w * 0.68, h * 0.78),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.22, h * 0.34),
          Offset(w * 0.78, h * 0.34),
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.24, h * 0.52),
            width: w * 0.24,
            height: h * 0.18,
          ),
          0,
          math.pi,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.76, h * 0.52),
            width: w * 0.24,
            height: h * 0.18,
          ),
          0,
          math.pi,
          false,
          stroke,
        );
      case KoIconType.reflection:
        // Hilal
        final Path crescent = Path()
          ..moveTo(w * 0.62, h * 0.22)
          ..arcToPoint(
            Offset(w * 0.76, h * 0.66),
            radius: Radius.circular(w * 0.32),
            largeArc: true,
            clockwise: false,
          )
          ..arcToPoint(
            Offset(w * 0.62, h * 0.22),
            radius: Radius.circular(w * 0.25),
            clockwise: true,
          )
          ..close();
        if (active) canvas.drawPath(crescent, softFill);
        canvas.drawPath(crescent, stroke);
    }

    if (active &&
        (type == KoIconType.vakit ||
            type == KoIconType.explore ||
            type == KoIconType.learnPlay ||
            type == KoIconType.worship)) {
      canvas.drawCircle(
        Offset(w * 0.85, h * 0.16),
        2.6,
        Paint()..color = dotColor,
      );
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
        oldDelegate.active != active ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
