import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/app_visual_kit.dart';
import '../theme/appearance_provider.dart';

/// Kart köşelerinden düşük opaklıkla (`0.04`–`0.08`) süzülen ince Selçuklu girih köşe motifi.
class CornerGirihPainter extends CustomPainter {
  const CornerGirihPainter({
    required this.color,
    this.opacity = 0.06,
    this.showBottomLeft = false,
  });

  final Color color;
  final double opacity;
  final bool showBottomLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.035, 0.14);
    final Paint stroke = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final Paint accent = Paint()
      ..color = color.withValues(alpha: alpha * 1.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final Offset tr = Offset(size.width - 14, 14);
    _drawStarRosette(canvas, tr, 44, stroke, accent);
    _drawStarRosette(canvas, Offset(size.width - 62, 10), 18, stroke, stroke);
    _drawStarRosette(canvas, Offset(size.width - 10, 62), 18, stroke, stroke);

    if (showBottomLeft) {
      final Offset bl = Offset(14, size.height - 14);
      _drawStarRosette(canvas, bl, 34, stroke, accent);
    }
  }

  void _drawStarRosette(
    Canvas canvas,
    Offset c,
    double r,
    Paint stroke,
    Paint accent,
  ) {
    canvas.drawCircle(c, r, stroke);
    canvas.drawCircle(c, r * 0.62, stroke);
    _drawOctagramStar(canvas, c, r * 0.84, r * 0.50, accent);
    canvas.drawCircle(c, r * 0.18, stroke);
  }

  void _drawOctagramStar(
    Canvas canvas,
    Offset center,
    double outerR,
    double innerR,
    Paint paint,
  ) {
    final Path path = Path();
    for (int i = 0; i < 16; i++) {
      final double a = (i * math.pi / 8) - math.pi / 2;
      final double r = i.isEven ? outerR : innerR;
      final double x = center.dx + r * math.cos(a);
      final double y = center.dy + r * math.sin(a);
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
  bool shouldRepaint(covariant CornerGirihPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.showBottomLeft != showBottomLeft;
  }
}

/// 0px dış çerçeveli, yüzey tonu, ince üst ışık yansıması ve isteğe bağlı köşe motifli kart.
class TezhipFrameBox extends StatelessWidget {
  const TezhipFrameBox({
    super.key,
    required this.child,
    this.backgroundColor,
    this.accentColor,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.all(14),
    this.showCornerGirih = true,
  });

  final Widget child;
  final Color? backgroundColor;
  final Color? accentColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool showCornerGirih;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final Color bg = backgroundColor ?? tokens.cardSurfaceA;
    final Color motif =
        accentColor ?? (isDark ? tokens.textPrimary : tokens.accentStart);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: AppShadows.softCard(brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          children: [
            if (showCornerGirih)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CornerGirihPainter(
                      color: motif,
                      opacity: isDark ? 0.055 : 0.048,
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// 1) Selçuklu 8-Köşeli Girih Yıldızı (`assets/patterns/geometrik_yildiz.svg` · `0.04`–`0.06`).
/// Dikişsiz 8-köşeli Selçuklu yıldız + iç sekizgen + köşe uçurtma girih bağlantıları.
class AmbientIslamicPatternPainter extends CustomPainter {
  const AmbientIslamicPatternPainter({
    required this.lineColor,
    required this.accentColor,
    this.opacity = 0.05,
    this.cellSize = 96,
    this.showArcs = true,
  });

  final Color lineColor;
  final Color accentColor;
  final double opacity;
  final double cellSize;
  final bool showArcs;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.038, 0.062);
    final Paint primary = Paint()
      ..color = accentColor.withValues(alpha: (alpha * 1.12).clamp(0.04, 0.065))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round;
    final Paint secondary = Paint()
      ..color = lineColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeJoin = StrokeJoin.round;

    final double step = cellSize.clamp(40.0, 128.0);
    final double half = step * 0.5;
    final double outerR = step * 0.35;
    final double innerR = step * 0.21;
    final double coreR = step * 0.13;

    for (double y = 0; y < size.height + step; y += step) {
      for (double x = 0; x < size.width + step; x += step) {
        final Offset c = Offset(x + half, y + half);
        // 8-köşeli Selçuklu yıldızı
        _drawStar(canvas, c, outerR, innerR, primary);
        // İç sekizgen rozet
        _drawOctagon(canvas, c, coreR, secondary);
        canvas.drawCircle(c, step * 0.055, primary);

        // Yatay, dikey ve diyagonal girih bağlantı bağları (dikişsiz döşeme)
        canvas.drawLine(Offset(c.dx, y), Offset(c.dx, c.dy - outerR), secondary);
        canvas.drawLine(
            Offset(c.dx, c.dy + outerR), Offset(c.dx, y + step), secondary);
        canvas.drawLine(Offset(x, c.dy), Offset(c.dx - outerR, c.dy), secondary);
        canvas.drawLine(
            Offset(c.dx + outerR, c.dy), Offset(x + step, c.dy), secondary);

        // Köşe çapraz elmas düğümleri (komşu 4 karo birleşince yıldız oluşturur)
        final double k = step * 0.16;
        final Path cornerKite = Path()
          ..moveTo(x, y + k)
          ..lineTo(x + k * 0.8, y + k * 0.8)
          ..lineTo(x + k, y);
        canvas.drawPath(cornerKite, secondary);
        final Path trKite = Path()
          ..moveTo(x + step - k, y)
          ..lineTo(x + step - k * 0.8, y + k * 0.8)
          ..lineTo(x + step, y + k);
        canvas.drawPath(trKite, secondary);
      }
    }

    if (showArcs && size.width > 140 && size.height > 140) {
      final Offset leftFocus = Offset(-8, size.height * 0.26);
      _drawStar(canvas, leftFocus, 74, 46, primary);
      canvas.drawCircle(leftFocus, 92, secondary);

      final Offset rightFocus = Offset(size.width + 4, size.height * 0.82);
      _drawStar(canvas, rightFocus, 64, 38, primary);
      canvas.drawCircle(rightFocus, 80, secondary);
    }
  }

  void _drawStar(
    Canvas canvas,
    Offset c,
    double outerR,
    double innerR,
    Paint paint,
  ) {
    final Path p = Path();
    for (int i = 0; i < 16; i++) {
      final double a = (i * math.pi / 8) - math.pi / 2;
      final double r = i.isEven ? outerR : innerR;
      final double px = c.dx + r * math.cos(a);
      final double py = c.dy + r * math.sin(a);
      if (i == 0) {
        p.moveTo(px, py);
      } else {
        p.lineTo(px, py);
      }
    }
    p.close();
    canvas.drawPath(p, paint);
  }

  void _drawOctagon(Canvas canvas, Offset c, double r, Paint paint) {
    final Path p = Path();
    for (int i = 0; i < 8; i++) {
      final double a = (i * math.pi / 4) - math.pi / 8;
      final double px = c.dx + r * math.cos(a);
      final double py = c.dy + r * math.sin(a);
      if (i == 0) {
        p.moveTo(px, py);
      } else {
        p.lineTo(px, py);
      }
    }
    p.close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant AmbientIslamicPatternPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.opacity != opacity ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.showArcs != showArcs;
  }
}

/// 2) Endülüs Elhamra Geometrik Kafesi (`assets/patterns/endulus_elhamra.svg` · `0.04`–`0.06`).
/// Nasrî dönemi içiçe geçmiş haç-yıldız örgü geometrisi (dikişsiz).
class AmbientAlhambraLatticePainter extends CustomPainter {
  const AmbientAlhambraLatticePainter({
    required this.lineColor,
    required this.accentColor,
    this.opacity = 0.052,
    this.cellSize = 88,
  });

  final Color lineColor;
  final Color accentColor;
  final double opacity;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.038, 0.062);
    final Paint mainPaint = Paint()
      ..color = accentColor.withValues(alpha: (alpha * 1.1).clamp(0.04, 0.065))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round;
    final Paint subPaint = Paint()
      ..color = lineColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.80
      ..strokeJoin = StrokeJoin.round;

    final double s = cellSize.clamp(38.0, 120.0);
    for (double y = 0; y < size.height + s; y += s) {
      for (double x = 0; x < size.width + s; x += s) {
        // Elhamra 16-köşeli kilitli haç konturu (120x120 SVG ile birebir oran)
        final Path cross = Path()
          ..moveTo(x + s * 0.50, y + s * 0.07)
          ..lineTo(x + s * 0.62, y + s * 0.19)
          ..lineTo(x + s * 0.62, y + s * 0.38)
          ..lineTo(x + s * 0.81, y + s * 0.38)
          ..lineTo(x + s * 0.93, y + s * 0.50)
          ..lineTo(x + s * 0.81, y + s * 0.62)
          ..lineTo(x + s * 0.62, y + s * 0.62)
          ..lineTo(x + s * 0.62, y + s * 0.81)
          ..lineTo(x + s * 0.50, y + s * 0.93)
          ..lineTo(x + s * 0.38, y + s * 0.81)
          ..lineTo(x + s * 0.38, y + s * 0.62)
          ..lineTo(x + s * 0.19, y + s * 0.62)
          ..lineTo(x + s * 0.07, y + s * 0.50)
          ..lineTo(x + s * 0.19, y + s * 0.38)
          ..lineTo(x + s * 0.38, y + s * 0.38)
          ..lineTo(x + s * 0.38, y + s * 0.19)
          ..close();
        canvas.drawPath(cross, mainPaint);

        // İç kilitli sekizgen rozet
        final Offset c = Offset(x + s * 0.50, y + s * 0.50);
        final Path inner = Path();
        for (int i = 0; i < 8; i++) {
          final double a = i * math.pi / 4;
          final double r = s * 0.15;
          final double px = c.dx + r * math.cos(a);
          final double py = c.dy + r * math.sin(a);
          if (i == 0) {
            inner.moveTo(px, py);
          } else {
            inner.lineTo(px, py);
          }
        }
        inner.close();
        canvas.drawPath(inner, subPaint);
        canvas.drawCircle(c, s * 0.05, mainPaint);

        // Köşe kafes bağlantıları
        final double d = s * 0.12;
        canvas.drawLine(Offset(x + d, y + d), Offset(x + s * 0.30, y + s * 0.30), subPaint);
        canvas.drawLine(Offset(x + s - d, y + d), Offset(x + s * 0.70, y + s * 0.30), subPaint);
        canvas.drawLine(Offset(x + d, y + s - d), Offset(x + s * 0.30, y + s * 0.70), subPaint);
        canvas.drawLine(Offset(x + s - d, y + s - d), Offset(x + s * 0.70, y + s * 0.70), subPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant AmbientAlhambraLatticePainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.opacity != opacity ||
        oldDelegate.cellSize != cellSize;
  }
}

/// 3) İznik Rûmî & Lale Motifi (`assets/patterns/iznik_cini.svg` · `0.04`–`0.06`).
class AmbientIznikTilePainter extends CustomPainter {
  const AmbientIznikTilePainter({
    required this.lineColor,
    required this.accentColor,
    this.opacity = 0.052,
    this.cellSize = 90,
  });

  final Color lineColor;
  final Color accentColor;
  final double opacity;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.038, 0.062);
    final Paint lalePaint = Paint()
      ..color = accentColor.withValues(alpha: (alpha * 1.12).clamp(0.04, 0.065))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.98
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint rumiPaint = Paint()
      ..color = lineColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round;
    final Paint dotPaint = Paint()
      ..color = accentColor.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    final double s = cellSize.clamp(40.0, 120.0);
    for (double y = 0; y < size.height + s; y += s) {
      for (double x = 0; x < size.width + s; x += s) {
        final Offset c = Offset(x + s * 0.5, y + s * 0.5);
        // Simetrik üst ve alt İznik lalesi
        _drawTulip(canvas, c, s * 0.34, -1, lalePaint);
        _drawTulip(canvas, c, s * 0.34, 1, lalePaint);
        canvas.drawCircle(c, s * 0.05, lalePaint);

        // Sol ve sağ Rûmî yaprak kıvrımları (dikişsiz karo kenarına bağlanır)
        final Path leftRumi = Path()
          ..moveTo(x, c.dy)
          ..cubicTo(x + s * 0.15, c.dy, x + s * 0.22, c.dy - s * 0.18, x + s * 0.35, c.dy - s * 0.11)
          ..cubicTo(x + s * 0.42, c.dy - s * 0.07, x + s * 0.44, c.dy - s * 0.03, x + s * 0.45, c.dy)
          ..cubicTo(x + s * 0.44, c.dy + s * 0.03, x + s * 0.42, c.dy + s * 0.07, x + s * 0.35, c.dy + s * 0.11)
          ..cubicTo(x + s * 0.22, c.dy + s * 0.18, x + s * 0.15, c.dy, x, c.dy);
        canvas.drawPath(leftRumi, rumiPaint);

        final Path rightRumi = Path()
          ..moveTo(x + s, c.dy)
          ..cubicTo(x + s * 0.85, c.dy, x + s * 0.78, c.dy - s * 0.18, x + s * 0.65, c.dy - s * 0.11)
          ..cubicTo(x + s * 0.58, c.dy - s * 0.07, x + s * 0.56, c.dy - s * 0.03, x + s * 0.55, c.dy)
          ..cubicTo(x + s * 0.56, c.dy + s * 0.03, x + s * 0.58, c.dy + s * 0.07, x + s * 0.65, c.dy + s * 0.11)
          ..cubicTo(x + s * 0.78, c.dy + s * 0.18, x + s * 0.85, c.dy, x + s, c.dy);
        canvas.drawPath(rightRumi, rumiPaint);

        canvas.drawCircle(Offset(x + s * 0.20, c.dy), 1.8, dotPaint);
        canvas.drawCircle(Offset(x + s * 0.80, c.dy), 1.8, dotPaint);
      }
    }
  }

  void _drawTulip(
    Canvas canvas,
    Offset c,
    double h,
    double dir,
    Paint paint,
  ) {
    final double base = c.dy + dir * (h * 0.15);
    final double tip = c.dy + dir * h;
    final Path centerPetal = Path()
      ..moveTo(c.dx, tip)
      ..cubicTo(c.dx + h * 0.22, c.dy + dir * h * 0.65, c.dx + h * 0.24, c.dy + dir * h * 0.35, c.dx, base)
      ..cubicTo(c.dx - h * 0.24, c.dy + dir * h * 0.35, c.dx - h * 0.22, c.dy + dir * h * 0.65, c.dx, tip)
      ..close();
    canvas.drawPath(centerPetal, paint);

    final Path rightPetal = Path()
      ..moveTo(c.dx, base)
      ..cubicTo(c.dx + h * 0.34, c.dy + dir * h * 0.34, c.dx + h * 0.44, c.dy + dir * h * 0.68, c.dx + h * 0.32, c.dy + dir * h * 0.90);
    canvas.drawPath(rightPetal, paint);

    final Path leftPetal = Path()
      ..moveTo(c.dx, base)
      ..cubicTo(c.dx - h * 0.34, c.dy + dir * h * 0.34, c.dx - h * 0.44, c.dy + dir * h * 0.68, c.dx - h * 0.32, c.dy + dir * h * 0.90);
    canvas.drawPath(leftPetal, paint);
  }

  @override
  bool shouldRepaint(covariant AmbientIznikTilePainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.opacity != opacity ||
        oldDelegate.cellSize != cellSize;
  }
}

/// 4) Osmanlı Mihrap Mukarnas Kemeri (`assets/patterns/mihrab_kemeri.svg` · `0.04`–`0.06`).
class AmbientMihrabArchPainter extends CustomPainter {
  const AmbientMihrabArchPainter({
    required this.lineColor,
    required this.accentColor,
    this.opacity = 0.052,
  });

  final Color lineColor;
  final Color accentColor;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.038, 0.062);
    final Paint outerPaint = Paint()
      ..color = accentColor.withValues(alpha: (alpha * 1.12).clamp(0.04, 0.065))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint innerPaint = Paint()
      ..color = lineColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round;

    final double cellW = (size.width / 3).clamp(78.0, 140.0);
    final double cellH = cellW * 1.28;
    for (double y = -cellH * 0.12; y < size.height + cellH; y += cellH) {
      for (double x = -cellW * 0.10; x < size.width + cellW; x += cellW) {
        final Rect outer = Rect.fromLTWH(x + 8, y + 10, cellW - 16, cellH - 18);
        final Rect inner = Rect.fromLTWH(x + 17, y + 20, cellW - 34, cellH - 30);
        _drawOgeeArch(canvas, outer, outerPaint);
        _drawOgeeArch(canvas, inner, innerPaint);

        // Kademeli mukarnas niş kemerleri ve zarif kandil silueti
        final double cx = outer.center.dx;
        final double muqY = outer.top + outer.height * 0.46;
        final double span = inner.width * 0.62;
        final double leftM = cx - span / 2;
        final Path muqarnas = Path()
          ..moveTo(leftM, muqY)
          ..quadraticBezierTo(leftM + span * 0.16, muqY - 12, leftM + span * 0.25, muqY)
          ..quadraticBezierTo(cx, muqY - 22, leftM + span * 0.75, muqY)
          ..quadraticBezierTo(leftM + span * 0.84, muqY - 12, leftM + span, muqY);
        canvas.drawPath(muqarnas, innerPaint);

        // İnce kandil zinciri
        canvas.drawLine(
          Offset(cx, outer.top + outer.height * 0.22),
          Offset(cx, outer.top + outer.height * 0.56),
          innerPaint,
        );
        canvas.drawCircle(Offset(cx, outer.top + outer.height * 0.61), 4.5, innerPaint);
      }
    }
  }

  void _drawOgeeArch(Canvas canvas, Rect rect, Paint paint) {
    final double cx = rect.center.dx;
    final double shoulderY = rect.top + rect.height * 0.44;
    final Path p = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.left, shoulderY)
      ..cubicTo(
        rect.left,
        rect.top + rect.height * 0.18,
        cx - rect.width * 0.16,
        rect.top + rect.height * 0.10,
        cx,
        rect.top,
      )
      ..cubicTo(
        cx + rect.width * 0.16,
        rect.top + rect.height * 0.10,
        rect.right,
        rect.top + rect.height * 0.18,
        rect.right,
        shoulderY,
      )
      ..lineTo(rect.right, rect.bottom);
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant AmbientMihrabArchPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.opacity != opacity;
  }
}

/// 5) Sülüs Hat Esintisi (`assets/patterns/hat_esintisi.svg` · `0.04`–`0.06`).
class AmbientCalligraphyPainter extends CustomPainter {
  const AmbientCalligraphyPainter({
    required this.strokeColor,
    required this.accentColor,
    this.opacity = 0.052,
  });

  final Color strokeColor;
  final Color accentColor;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.038, 0.062);
    final Paint wideReed = Paint()
      ..color = strokeColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.6
      ..strokeCap = StrokeCap.round;
    final Paint fineReed = Paint()
      ..color = accentColor.withValues(alpha: (alpha * 1.12).clamp(0.04, 0.065))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round;
    final Paint dotPaint = Paint()
      ..color = accentColor.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    final Path topFlow = Path()
      ..moveTo(size.width * 0.54, size.height * 0.07)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.01,
        size.width * 0.94,
        size.height * 0.10,
        size.width * 0.87,
        size.height * 0.21,
      )
      ..cubicTo(
        size.width * 0.81,
        size.height * 0.29,
        size.width * 0.98,
        size.height * 0.32,
        size.width * 1.03,
        size.height * 0.25,
      );
    canvas.drawPath(topFlow, wideReed);

    final Path topEcho = Path()
      ..moveTo(size.width * 0.60, size.height * 0.13)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.09,
        size.width * 0.95,
        size.height * 0.20,
      );
    canvas.drawPath(topEcho, fineReed);

    final Path midWave = Path()
      ..moveTo(-size.width * 0.04, size.height * 0.44)
      ..cubicTo(
        size.width * 0.11,
        size.height * 0.38,
        size.width * 0.19,
        size.height * 0.50,
        size.width * 0.07,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        -size.width * 0.01,
        size.height * 0.60,
        size.width * 0.10,
        size.height * 0.66,
      );
    canvas.drawPath(midWave, wideReed);

    final Path bottomFlow = Path()
      ..moveTo(size.width * 0.62, size.height * 0.84)
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.78,
        size.width * 0.95,
        size.height * 0.80,
        size.width * 0.93,
        size.height * 0.93,
      )
      ..quadraticBezierTo(
        size.width * 0.90,
        size.height * 1.01,
        size.width * 0.75,
        size.height * 0.98,
      );
    canvas.drawPath(bottomFlow, wideReed);

    final Path bottomFine = Path()
      ..moveTo(size.width * 0.68, size.height * 0.76)
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.74,
        size.width * 1.01,
        size.height * 0.85,
      );
    canvas.drawPath(bottomFine, fineReed);

    for (final Offset pt in <Offset>[
      Offset(size.width * 0.77, size.height * 0.15),
      Offset(size.width * 0.82, size.height * 0.17),
      Offset(size.width * 0.12, size.height * 0.49),
      Offset(size.width * 0.79, size.height * 0.88),
      Offset(size.width * 0.84, size.height * 0.86),
    ]) {
      _drawCalligraphyDiamond(canvas, pt, 4.0, dotPaint);
    }
  }

  void _drawCalligraphyDiamond(
    Canvas canvas,
    Offset center,
    double half,
    Paint paint,
  ) {
    final Path p = Path()
      ..moveTo(center.dx, center.dy - half)
      ..lineTo(center.dx + half, center.dy)
      ..lineTo(center.dx, center.dy + half)
      ..lineTo(center.dx - half, center.dy)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant AmbientCalligraphyPainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.opacity != opacity;
  }
}

/// Seçili İslami sanat desenini `ImageRepeat.repeat` destekli dikişsiz `.webp`
/// dokusu olarak döndürür (`softLight` => Sade Işık; test/hata anında vektör yedekli).
Widget buildAmbientPatternOverlay({
  required AppBackgroundPattern pattern,
  required Color lineColor,
  required Color accentColor,
  required double opacity,
  bool showArcs = true,
  double cellSize = 96,
  bool? isDarkOverride,
}) {
  if (pattern == AppBackgroundPattern.softLight) {
    return const SizedBox(
      key: ValueKey<String>('ambient_soft_light_pattern'),
    );
  }

  final bool isDark = isDarkOverride ??
      (lineColor.computeLuminance() > 0.45);
  final String? webpPath = AppVisualKit.seamlessPatternAsset(
    pattern,
    isDark: isDark,
  );
  final Key patternKey = switch (pattern) {
    AppBackgroundPattern.geometric =>
      const ValueKey<String>('ambient_geometric_pattern'),
    AppBackgroundPattern.andalusian =>
      const ValueKey<String>('ambient_andalusian_pattern'),
    AppBackgroundPattern.iznikTile =>
      const ValueKey<String>('ambient_iznik_tile_pattern'),
    AppBackgroundPattern.mihrabArch =>
      const ValueKey<String>('ambient_mihrab_arch_pattern'),
    AppBackgroundPattern.calligraphy =>
      const ValueKey<String>('ambient_calligraphy_pattern'),
    AppBackgroundPattern.softLight =>
      const ValueKey<String>('ambient_soft_light_pattern'),
  };

  if (webpPath != null) {
    // 4 ince işçilikli dikişsiz İslami mimari doku — düşük, göz yormayan opaklık
    final double textureOpacity = isDark
        ? (opacity * 1.85).clamp(0.055, 0.125)
        : (opacity * 1.95).clamp(0.060, 0.135);
    return Opacity(
      key: patternKey,
      opacity: textureOpacity,
      child: Image.asset(
        webpPath,
        repeat: ImageRepeat.repeat,
        scale: cellSize < 40 ? 4.4 : 2.1,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildFallbackVectorPattern(
          pattern: pattern,
          lineColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
          showArcs: showArcs,
          cellSize: cellSize,
        ),
      ),
    );
  }

  return _buildFallbackVectorPattern(
    pattern: pattern,
    lineColor: lineColor,
    accentColor: accentColor,
    opacity: opacity,
    showArcs: showArcs,
    cellSize: cellSize,
  );
}

Widget _buildFallbackVectorPattern({
  required AppBackgroundPattern pattern,
  required Color lineColor,
  required Color accentColor,
  required double opacity,
  bool showArcs = true,
  double cellSize = 96,
}) {
  return switch (pattern) {
    AppBackgroundPattern.geometric => CustomPaint(
        painter: AmbientIslamicPatternPainter(
          lineColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
          cellSize: cellSize,
          showArcs: showArcs,
        ),
      ),
    AppBackgroundPattern.andalusian => CustomPaint(
        painter: AmbientAlhambraLatticePainter(
          lineColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
          cellSize: cellSize * 0.92,
        ),
      ),
    AppBackgroundPattern.iznikTile => CustomPaint(
        painter: AmbientIznikTilePainter(
          lineColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
          cellSize: cellSize * 0.92,
        ),
      ),
    AppBackgroundPattern.mihrabArch => CustomPaint(
        painter: AmbientMihrabArchPainter(
          lineColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
        ),
      ),
    AppBackgroundPattern.calligraphy => CustomPaint(
        painter: AmbientCalligraphyPainter(
          strokeColor: lineColor,
          accentColor: accentColor,
          opacity: opacity,
        ),
      ),
    AppBackgroundPattern.softLight => const SizedBox.shrink(),
  };
}

/// 6 yüksek işçilikli İslami sanat deseni destekli sakin mat atmosferik zemin.
class AmbientGeometricBackdrop extends ConsumerWidget {
  const AmbientGeometricBackdrop({
    super.key,
    required this.child,
    this.patternOpacity,
    this.showArcs = true,
    this.overridePattern,
  });

  final Widget child;
  final double? patternOpacity;
  final bool showArcs;
  final AppBackgroundPattern? overridePattern;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final AppBackgroundPattern pattern = overridePattern ??
        ref.watch(
          appAppearanceProvider.select((AppAppearanceState s) => s.backgroundPattern),
        );
    final double resolvedOpacity =
        (patternOpacity ?? (isDark ? 0.054 : 0.048)).clamp(0.04, 0.06);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: tokens.bg),
          ),
        ),
        PositionedDirectional(
          top: -110,
          start: -95,
          child: IgnorePointer(
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    tokens.mistStart.withValues(alpha: isDark ? 0.92 : 0.95),
                    tokens.mistStart.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -80,
          end: -100,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    tokens.mistEnd.withValues(alpha: isDark ? 0.88 : 0.92),
                    tokens.mistEnd.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: -140,
          start: 40,
          end: 40,
          child: IgnorePointer(
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    tokens.mistStart.withValues(alpha: isDark ? 0.28 : 0.38),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (Rect bounds) {
                  return RadialGradient(
                    center: const Alignment(0.0, -0.05),
                    radius: 0.92,
                    colors: <Color>[
                      Colors.white.withValues(alpha: 0.28),
                      Colors.white.withValues(alpha: 0.62),
                      Colors.white.withValues(alpha: 1.0),
                    ],
                    stops: const <double>[0.0, 0.56, 1.0],
                  ).createShader(bounds);
                },
                child: buildAmbientPatternOverlay(
                  pattern: pattern,
                  lineColor: isDark ? tokens.textPrimary : tokens.accentEnd,
                  accentColor: tokens.accentStart,
                  opacity: resolvedOpacity,
                  showArcs: showArcs,
                  isDarkOverride: isDark,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
