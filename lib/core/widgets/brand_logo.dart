import 'package:material_ui/material_ui.dart';

/// Kıssadan Öğren resmi "Rahle" (Altın Oran) logo sembolü.
/// Aydınlık ve karanlık temaya otomatik uyum sağlar.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 36,
    this.forceOnDark = false,
  });

  final double size;
  final bool forceOnDark;

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        forceOnDark || Theme.of(context).brightness == Brightness.dark;
    final String assetPath = isDark
        ? 'assets/icon/logo_symbol_dark.png'
        : 'assets/icon/logo_symbol_light.png';

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Kıssadan Öğren logosu',
      errorBuilder: (_, _, _) => Icon(
        Icons.auto_stories_rounded,
        size: size * 0.78,
        color: isDark
            ? const Color(0xFFFCFBF7)
            : Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
