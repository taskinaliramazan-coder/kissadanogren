import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Şemse & Çift Pirinç Başlık — Selçuklu-Editoryal bölüm başlığı.
class SemseBrassHeader extends StatelessWidget {
  const SemseBrassHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
    final Color copper = isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Zarif Şemse baklava noktası
        Transform.rotate(
          angle: 0.785398, // 45 deg
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: copper,
              border: Border.all(color: brass, width: 0.9),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: AppTheme.displayFontFamily,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium,
                ),
              ],
              const SizedBox(height: 5),
              // Çift pirinç ince çizgi
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 0.8,
                    color: brass.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    height: 0.6,
                    width: 64,
                    color: copper.withValues(alpha: 0.6),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Kemer Taçlı Başlık — Özel kart ve modül girişleri için zarif Selçuklu kemer taçlı başlık.
class ArchCrownedHeader extends StatelessWidget {
  const ArchCrownedHeader({
    super.key,
    required this.title,
    this.caption,
  });

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
    final Color copper = isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(92, 16),
          painter: _ArchCrownPainter(brass: brass, copper: copper),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontFamily: AppTheme.displayFontFamily,
          ),
        ),
        if (caption != null && caption!.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ],
    );
  }
}

class _ArchCrownPainter extends CustomPainter {
  const _ArchCrownPainter({required this.brass, required this.copper});

  final Color brass;
  final Color copper;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = brass
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final Path arch = Path()
      ..moveTo(4, size.height - 2)
      ..quadraticBezierTo(size.width * 0.25, size.height - 2, size.width * 0.5, 2)
      ..quadraticBezierTo(
          size.width * 0.75, size.height - 2, size.width - 4, size.height - 2);
    canvas.drawPath(arch, line);

    final Paint dot = Paint()..color = copper;
    canvas.drawCircle(Offset(size.width * 0.5, 2.5), 2.3, dot);
  }

  @override
  bool shouldRepaint(covariant _ArchCrownPainter oldDelegate) =>
      oldDelegate.brass != brass || oldDelegate.copper != copper;
}
