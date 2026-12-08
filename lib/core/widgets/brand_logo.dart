import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kıssadan Öğren revize Rahle + Açık V-Kitap SVG sembolü (`assets/logo/app_logo.svg`):
/// - Sol bacak: `#4F948A` (Mat Adaçayı)
/// - Sağ bacak: `#3E698C` (Sisli Gece Mavisi)
/// - Üst açık V-kitap: `#E4ECEA` (Sis Beyazı — aydınlık zeminde ince gölgeli net okunurluk)
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 36,
    this.forceOnDark = false,
  });

  /// Resmi SVG kaynak yolu (`assets/logo/app_logo.svg`).
  static const String svgAssetPath = 'assets/logo/app_logo.svg';

  final double size;
  final bool forceOnDark;

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        forceOnDark || Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: 'Kıssadan Öğren logosu',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RevisedRahleLogoPainter(isDark: isDark),
        ),
      ),
    );
  }
}

class _RevisedRahleLogoPainter extends CustomPainter {
  const _RevisedRahleLogoPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 256.0;
    canvas.save();
    canvas.scale(scale, scale);

    // Sol bacak (#4F948A — Mat Adaçayı)
    final Path leftLeg = Path()
      ..moveTo(36, 75)
      ..quadraticBezierTo(42, 67, 52, 72)
      ..lineTo(138.6, 122)
      ..lineTo(186, 197)
      ..quadraticBezierTo(190, 205, 180, 205)
      ..lineTo(156, 205)
      ..quadraticBezierTo(149, 205, 145, 199)
      ..lineTo(105.28, 131)
      ..lineTo(36, 91)
      ..quadraticBezierTo(30, 85, 36, 75)
      ..close();

    final Paint leftPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF5BA398), AppColors.sagePrimary],
      ).createShader(const Rect.fromLTWH(28, 66, 165, 145));
    canvas.drawPath(leftLeg, leftPaint);

    // Sağ bacak (#3E698C — Sisli Gece Mavisi)
    final Path rightLeg = Path()
      ..moveTo(220, 75)
      ..quadraticBezierTo(214, 67, 204, 72)
      ..lineTo(117.4, 122)
      ..lineTo(70, 197)
      ..quadraticBezierTo(66, 205, 76, 205)
      ..lineTo(100, 205)
      ..quadraticBezierTo(107, 205, 111, 199)
      ..lineTo(150.72, 131)
      ..lineTo(220, 91)
      ..quadraticBezierTo(226, 85, 220, 75)
      ..close();

    // Kesişim derinliği için hafif gölge
    canvas.drawPath(
      rightLeg.shift(const Offset(-2, 4)),
      Paint()..color = const Color(0xFF1A2B38).withValues(alpha: 0.22),
    );
    final Paint rightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[Color(0xFF4A7A9F), AppColors.slateBluePrimary],
      ).createShader(const Rect.fromLTWH(64, 66, 165, 145));
    canvas.drawPath(rightLeg, rightPaint);

    // Üst açık V-kitap (#E4ECEA — Sis Beyazı)
    final Path openBook = Path()
      ..moveTo(62, 53)
      ..quadraticBezierTo(94, 69, 128, 99)
      ..quadraticBezierTo(162, 69, 194, 53)
      ..quadraticBezierTo(202, 49, 204, 57)
      ..quadraticBezierTo(206, 64, 198, 69)
      ..quadraticBezierTo(164, 87, 134, 115)
      ..quadraticBezierTo(128, 120, 122, 115)
      ..quadraticBezierTo(92, 87, 58, 69)
      ..quadraticBezierTo(50, 64, 52, 57)
      ..quadraticBezierTo(54, 49, 62, 53)
      ..close();

    if (!isDark) {
      // Aydınlık zeminde sis beyazı kitabın net okunması için hafif alt gölge
      canvas.drawPath(
        openBook.shift(const Offset(0, 3)),
        Paint()..color = AppColors.slateBluePrimary.withValues(alpha: 0.24),
      );
    }
    final Paint bookPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const <Color>[Color(0xFFF1F6F5), AppColors.mistWhite]
            : const <Color>[AppColors.mistWhite, Color(0xFFD0DFDC)],
      ).createShader(const Rect.fromLTWH(50, 48, 158, 74));
    canvas.drawPath(openBook, bookPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RevisedRahleLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
