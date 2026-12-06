import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Yalnızca kart köşelerinden %5–%8 opaklıkla süzülen hafif Selçuklu girih ve tezhip
/// köşebent vektör çizici (tüm ekranı kaplayan yoğun duvar kâğıdı kullanılmaz).
class CornerGirihPainter extends CustomPainter {
  const CornerGirihPainter({
    required this.color,
    this.opacity = 0.07,
    this.showBottomLeft = false,
  });

  final Color color;
  final double opacity;
  final bool showBottomLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final double alpha = opacity.clamp(0.05, 0.12);
    final Paint stroke = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    final Paint accent = Paint()
      ..color = color.withValues(alpha: alpha * 1.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Sağ üst köşe Selçuklu 8 köşeli yıldız & tezhip kavsi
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
    canvas.drawCircle(c, r * 0.64, stroke);
    _drawSquare(canvas, c, r * 0.82, 0, accent);
    _drawSquare(canvas, c, r * 0.82, math.pi / 4, accent);
  }

  void _drawSquare(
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
  bool shouldRepaint(covariant CornerGirihPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.showBottomLeft != showBottomLeft;
  }
}

/// 1px dış çerçeve + yumuşak atmosferik gölge + 0.8px iç tezhip pervazı ve zarif köşebentli kart.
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
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color bg = backgroundColor ??
        (isDark ? AppColors.nightCard : AppColors.ivoryCard);
    final Color outerBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final Color brass =
        accentColor ?? (isDark ? AppColors.matteBrassDark : AppColors.matteBrass);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: accentColor != null
              ? accentColor!.withValues(alpha: isDark ? 0.36 : 0.30)
              : outerBorder,
          width: 1,
        ),
        boxShadow: isDark
            ? const <BoxShadow>[
                BoxShadow(
                  color: Color(0x22060D0F),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0D163C40),
                  blurRadius: 16,
                  spreadRadius: -2,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Stack(
          children: [
            if (showCornerGirih)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CornerGirihPainter(
                      color: brass,
                      opacity: isDark ? 0.08 : 0.07,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(4.5),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(borderRadius - 4),
                      border: Border.all(
                        color: brass.withValues(alpha: isDark ? 0.22 : 0.26),
                        width: 0.8,
                      ),
                    ),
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
