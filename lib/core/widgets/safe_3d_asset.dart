import 'package:material_ui/material_ui.dart';

/// Blender 5.3 stüdyo ışıklı şeffaf `.webp` 3D varlıklarını güvenli biçimde yükleyen bileşen.
///
/// Varlık dosyası henüz erişilemezse veya decode edilemezse uygulama çökmez;
/// sıfır takılma ile [fallbackBuilder] üzerinden temiz vektör yedeği çizer.
class Safe3DAsset extends StatelessWidget {
  const Safe3DAsset({
    super.key,
    required this.assetPath,
    required this.fallbackBuilder,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });

  // ── 4 Blender 3D Tesbih Taşı (Adaçayı Yeşimi, Gece Mavisi, Oltu Siyahı, Sedir) ──
  static const String tasbihBead1 = 'assets/images/3d/tasbih_bead_1.webp';
  static const String tasbihBead2 = 'assets/images/3d/tasbih_bead_2.webp';
  static const String tasbihBead3 = 'assets/images/3d/tasbih_bead_3.webp';
  static const String tasbihBead4 = 'assets/images/3d/tasbih_bead_4.webp';

  // ── 4 Aşamalı Elif-Ba / Kur'an İlerleme Mushafı ──
  static const String quranLevel1 = 'assets/images/3d/quran_level_1.webp';
  static const String quranLevel2 = 'assets/images/3d/quran_level_2.webp';
  static const String quranLevel3 = 'assets/images/3d/quran_level_3.webp';
  static const String quranLevel4 = 'assets/images/3d/quran_level_4.webp';

  // ── Kıble Pusulası 3D İğnesiz Kadran Halkası ──
  static const String qiblaDial = 'assets/images/3d/qibla_dial.webp';

  static const List<String> allAssets = <String>[
    tasbihBead1,
    tasbihBead2,
    tasbihBead3,
    tasbihBead4,
    quranLevel1,
    quranLevel2,
    quranLevel3,
    quranLevel4,
    qiblaDial,
  ];

  static String tasbihBeadForIndex(int index) {
    return switch (index.clamp(0, 3)) {
      0 => tasbihBead1,
      1 => tasbihBead2,
      2 => tasbihBead3,
      _ => tasbihBead4,
    };
  }

  static String quranLevelForProgress(double progress) {
    if (progress >= 0.99) return quranLevel4;
    if (progress >= 0.60) return quranLevel3;
    if (progress >= 0.25) return quranLevel2;
    return quranLevel1;
  }

  final String assetPath;
  final WidgetBuilder fallbackBuilder;
  final double? width;
  final double? height;
  final BoxFit fit;
  final FilterQuality filterQuality;
  final String? semanticLabel;
  final bool excludeFromSemantics;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        filterQuality: filterQuality,
        gaplessPlayback: true,
        semanticLabel: semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        errorBuilder: (BuildContext ctx, Object _, StackTrace? _) {
          return SizedBox(
            width: width,
            height: height,
            child: fallbackBuilder(ctx),
          );
        },
      ),
    );
  }
}
