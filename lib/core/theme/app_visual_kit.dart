import 'package:material_ui/material_ui.dart';

import 'appearance_provider.dart';

/// Kıssadan Öğren — 45 Özgün Şeffaf `256×256 .webp` Premium İkon Kimlikleri
/// (`assets/icons/premium/`).
enum PremiumIconId {
  // 1) Ana Navigasyon & Üst Bar (9)
  navVakit('assets/icons/premium/nav_vakit.webp'),
  navKesfet('assets/icons/premium/nav_kesfet.webp'),
  navKible('assets/icons/premium/nav_kible.webp'),
  navOyunlar('assets/icons/premium/nav_oyunlar.webp'),
  navIbadet('assets/icons/premium/nav_ibadet.webp'),
  notlar('assets/icons/premium/ic_notlar.webp'),
  bildirim('assets/icons/premium/ic_bildirim.webp'),
  ayarlar('assets/icons/premium/ic_ayarlar.webp'),
  kaydedilenler('assets/icons/premium/ic_kaydedilenler.webp'),

  // 2) İbadet & Hızlı Erişim (9)
  kuran('assets/icons/premium/ic_kuran.webp'),
  tesbih('assets/icons/premium/ic_tesbih.webp'),
  camiler('assets/icons/premium/ic_camiler.webp'),
  imsakiye('assets/icons/premium/ic_imsakiye.webp'),
  namaz('assets/icons/premium/ic_namaz.webp'),
  kaza('assets/icons/premium/ic_kaza.webp'),
  zekat('assets/icons/premium/ic_zekat.webp'),
  iyilikBahcesi('assets/icons/premium/ic_iyilik_bahcesi.webp'),
  cumaKartlari('assets/icons/premium/ic_cuma_kartlari.webp'),

  // 3) Kütüphane & İlim Oyunları (9)
  kissalar('assets/icons/premium/ic_kissalar.webp'),
  siyer('assets/icons/premium/ic_siyer.webp'),
  klasikKitaplar('assets/icons/premium/ic_klasik_kitaplar.webp'),
  sahabeAlimler('assets/icons/premium/ic_sahabe_alimler.webp'),
  ilimMeclisi('assets/icons/premium/ic_ilim_meclisi.webp'),
  ilmihal('assets/icons/premium/ic_ilmihal.webp'),
  usturlapAtlas('assets/icons/premium/ic_usturlap_atlas.webp'),
  tabuKavram('assets/icons/premium/ic_tabu_kavram.webp'),
  yerliRehber('assets/icons/premium/ic_yerli_rehber.webp'),

  // 4) Akademi, Tefekkür, Ses & Araçlar (9)
  akademiTest('assets/icons/premium/ic_akademi_test.webp'),
  dinimiOgreniyorum('assets/icons/premium/ic_dinimi_ogreniyorum.webp'),
  tefekkurHal('assets/icons/premium/ic_tefekkur_hal.webp'),
  tarihteBugun('assets/icons/premium/ic_tarihte_bugun.webp'),
  sesliTilavet('assets/icons/premium/ic_sesli_tilavet.webp'),
  minikCinarlar('assets/icons/premium/ic_minik_cinarlar.webp'),
  basariRozet('assets/icons/premium/ic_basari_rozet.webp'),
  paylas('assets/icons/premium/ic_paylas.webp'),
  sozlukArama('assets/icons/premium/ic_sozluk_arama.webp'),

  // 5) Menzil & Hikmet Mekânları & Vakıf Mekanikleri (9)
  mekanSebil('assets/icons/premium/ic_mekan_sebil.webp'),
  mekanMedrese('assets/icons/premium/ic_mekan_medrese.webp'),
  mekanKervansaray('assets/icons/premium/ic_mekan_kervansaray.webp'),
  mekanSifahane('assets/icons/premium/ic_mekan_sifahane.webp'),
  mekanKutuphane('assets/icons/premium/ic_mekan_kutuphane.webp'),
  mekanCarsi('assets/icons/premium/ic_mekan_carsi.webp'),
  ilimKalkani('assets/icons/premium/ic_ilim_kalkani.webp'),
  vakifMuhru('assets/icons/premium/ic_vakif_muhru.webp'),
  hayirFidan('assets/icons/premium/ic_hayir_fidan.webp');

  const PremiumIconId(this.assetPath);

  final String assetPath;
}

/// 9'lu Yazısız 9:16 Paylaşım Kartı Arka Plan Stüdyosu (`assets/share_backgrounds/`).
enum ShareBackgroundId {
  cumaMihrab(
    id: 'cuma_mihrab',
    assetPath: 'assets/share_backgrounds/share_bg_cuma_mihrab.webp',
    isLightPaper: false,
    textColor: Color(0xFFFAFBFA),
    glowColor: Color(0xFF8CD1C4),
    fallbackGradient: <Color>[Color(0xFF4F948A), Color(0xFF3E698C)],
  ),
  kandilDark(
    id: 'kandil_dark',
    assetPath: 'assets/share_backgrounds/share_bg_kandil_dark.webp',
    isLightPaper: false,
    textColor: Color(0xFFF3F7F6),
    glowColor: Color(0xFF83D5C5),
    fallbackGradient: <Color>[Color(0xFF142829), Color(0xFF0D1317)],
  ),
  bayramLight(
    id: 'bayram_light',
    assetPath: 'assets/share_backgrounds/share_bg_bayram_light.webp',
    isLightPaper: true,
    textColor: Color(0xFF1E2A2E),
    glowColor: Color(0xFF4F948A),
    fallbackGradient: <Color>[Color(0xFFF6F8F6), Color(0xFFE6EFEA)],
  ),
  cumaHatMihrab(
    id: 'cuma_hat_mihrab',
    assetPath: 'assets/share_backgrounds/share_bg_cuma_hat_mihrab.webp',
    isLightPaper: false,
    textColor: Color(0xFFFAFBFA),
    glowColor: Color(0xFF91D4C6),
    fallbackGradient: <Color>[Color(0xFF3E7871), Color(0xFF345774)],
  ),
  ramazanHilal(
    id: 'ramazan_hilal',
    assetPath: 'assets/share_backgrounds/share_bg_ramazan_hilal.webp',
    isLightPaper: false,
    textColor: Color(0xFFF1F5F8),
    glowColor: Color(0xFF86B4D8),
    fallbackGradient: <Color>[Color(0xFF1E3747), Color(0xFF0F1B26)],
  ),
  tefekkurLight(
    id: 'tefekkur_light',
    assetPath: 'assets/share_backgrounds/share_bg_tefekkur_light.webp',
    isLightPaper: true,
    textColor: Color(0xFF1E2A2E),
    glowColor: Color(0xFF4F948A),
    fallbackGradient: <Color>[Color(0xFFFAFBFA), Color(0xFFEEF3F1)],
  ),
  mukarnasDark(
    id: 'mukarnas_dark',
    assetPath: 'assets/share_backgrounds/share_bg_mukarnas_dark.webp',
    isLightPaper: false,
    textColor: Color(0xFFF3F6F7),
    glowColor: Color(0xFF7CB7AD),
    fallbackGradient: <Color>[Color(0xFF1C333B), Color(0xFF111B24)],
  ),
  ayetHadisDark(
    id: 'ayet_hadis_dark',
    assetPath: 'assets/share_backgrounds/share_bg_ayet_hadis_dark.webp',
    isLightPaper: false,
    textColor: Color(0xFFF5F8F7),
    glowColor: Color(0xFF7DBBB0),
    fallbackGradient: <Color>[Color(0xFF1B3332), Color(0xFF101F2B)],
  ),
  sukurDuaLight(
    id: 'sukur_dua_light',
    assetPath: 'assets/share_backgrounds/share_bg_sukur_dua_light.webp',
    isLightPaper: true,
    textColor: Color(0xFF1E2A2E),
    glowColor: Color(0xFF4F948A),
    fallbackGradient: <Color>[Color(0xFFFAFBFA), Color(0xFFF0F4F2)],
  );

  const ShareBackgroundId({
    required this.id,
    required this.assetPath,
    required this.isLightPaper,
    required this.textColor,
    required this.glowColor,
    required this.fallbackGradient,
  });

  final String id;
  final String assetPath;
  final bool isLightPaper;
  final Color textColor;
  final Color glowColor;
  final List<Color> fallbackGradient;
}

/// Kıssadan Öğren — 74 Optimize `.webp` Görsel Sistem Merkez Kaydı.
/// Tüm ikonlar, dikişsiz desenler, takvim/bento yüzeyleri, oyun kartları ve
/// paylaşım arka planları tek noktadan yönetilir.
abstract final class AppVisualKit {
  // ── 4 Takvim & Bento Yüzeyi (`assets/surfaces/`) ──
  static const String surfaceLiquidGlass =
      'assets/surfaces/surface_liquid_glass.webp';
  static const String surfaceSelcukluDark =
      'assets/surfaces/surface_selcuklu_dark.webp';
  static const String surfaceClassicPaper =
      'assets/surfaces/surface_classic_paper.webp';
  static const String surfaceNightSerenity =
      'assets/surfaces/surface_night_serenity.webp';

  // ── 12 Oyun & Bilgi Kartı Yüzeyi + Zarsız Usturlap Çarkı (`assets/game_cards/`) ──
  static const String cardTabuFront = 'assets/game_cards/card_tabu_front.webp';
  static const String cardMeclisQuestion =
      'assets/game_cards/card_meclis_question.webp';
  static const String cardKissaHikmet =
      'assets/game_cards/card_kissa_hikmet.webp';
  static const String cardAtlasDark = 'assets/game_cards/card_atlas_dark.webp';
  static const String cardGameBack = 'assets/game_cards/card_game_back.webp';
  static const String cardMinikFront =
      'assets/game_cards/card_minik_front.webp';
  static const String wheelUsturlap6 =
      'assets/game_cards/wheel_usturlap_6.webp';
  static const String cardIlimKalkani =
      'assets/game_cards/card_ilim_kalkani.webp';
  static const String cardVakifWaqf = 'assets/game_cards/card_vakif_waqf.webp';
  static const String cardAhlakImtihan =
      'assets/game_cards/card_ahlak_imtihan.webp';
  static const String cardAtlasLight =
      'assets/game_cards/card_atlas_light.webp';
  static const String cardMinikStory =
      'assets/game_cards/card_minik_story.webp';

  // ── 4 Dikişsiz 1024×1024 İslami Arka Plan Deseni (`assets/patterns/`) ──
  static const String patternSelcukluDark =
      'assets/patterns/pattern_selcuklu_dark.webp';
  static const String patternIznikLight =
      'assets/patterns/pattern_iznik_light.webp';
  static const String patternEndulusDark =
      'assets/patterns/pattern_endulus_dark.webp';
  static const String patternMihrabLight =
      'assets/patterns/pattern_mihrab_light.webp';

  /// Takvim Yaprağı yüzey stiline eşleşen optimize `.webp` kart dokusu.
  static String? calendarSurfaceAsset(VakitCardSurface surface) {
    return switch (surface) {
      VakitCardSurface.softGradientGlass => surfaceLiquidGlass,
      VakitCardSurface.seljukArch => surfaceSelcukluDark,
      VakitCardSurface.classicWall => surfaceClassicPaper,
      VakitCardSurface.nightSerenity => surfaceNightSerenity,
      VakitCardSurface.cleanMatte => null,
    };
  }

  /// Seçili arka plan desenini Aydınlık/Karanlık temayla uyumlu dikişsiz `.webp`
  /// dokusuna eşler (`AppBackgroundPattern.softLight` için `null` -> Sade Işık).
  static String? seamlessPatternAsset(
    AppBackgroundPattern pattern, {
    required bool isDark,
  }) {
    return switch (pattern) {
      AppBackgroundPattern.geometric =>
        isDark ? patternSelcukluDark : patternIznikLight,
      AppBackgroundPattern.andalusian =>
        isDark ? patternEndulusDark : patternIznikLight,
      AppBackgroundPattern.iznikTile =>
        isDark ? patternSelcukluDark : patternIznikLight,
      AppBackgroundPattern.mihrabArch =>
        isDark ? patternEndulusDark : patternMihrabLight,
      AppBackgroundPattern.calligraphy =>
        isDark ? patternSelcukluDark : patternMihrabLight,
      AppBackgroundPattern.softLight => null,
    };
  }

  /// Tüm 74 optimize `.webp` varlığının eksiksiz listesi (otomatik denetim & testler için).
  static List<String> get all74AssetPaths => <String>[
        for (final PremiumIconId icon in PremiumIconId.values) icon.assetPath,
        surfaceLiquidGlass,
        surfaceSelcukluDark,
        surfaceClassicPaper,
        surfaceNightSerenity,
        cardTabuFront,
        cardMeclisQuestion,
        cardKissaHikmet,
        cardAtlasDark,
        cardGameBack,
        cardMinikFront,
        wheelUsturlap6,
        cardIlimKalkani,
        cardVakifWaqf,
        cardAhlakImtihan,
        cardAtlasLight,
        cardMinikStory,
        patternSelcukluDark,
        patternIznikLight,
        patternEndulusDark,
        patternMihrabLight,
        for (final ShareBackgroundId bg in ShareBackgroundId.values)
          bg.assetPath,
      ];
}

/// 45'li Özgün Şeffaf `.webp` İkonları için merkezi, performanslı ve güvenli widget.
/// - Sıfır sert kenarlık, yumuşak scale/opacity durumu ve test/fallback koruması sağlar.
class PremiumIcon extends StatelessWidget {
  const PremiumIcon(
    this.icon, {
    super.key,
    this.size = 32,
    this.muted = false,
    this.semanticLabel,
  });

  final PremiumIconId icon;
  final double size;
  final bool muted;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget image = Image.asset(
      icon.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      gaplessPlayback: true,
      errorBuilder: (BuildContext ctx, Object err, StackTrace? st) {
        return SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF4F948A).withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(size * 0.24),
            ),
          ),
        );
      },
    );

    if (!muted) return image;
    return Opacity(opacity: 0.72, child: image);
  }
}

/// Oyun & bilgi kartları için optimize `.webp` zemin + okunabilirlik degrade katmanı.
class VisualKitCardSurface extends StatelessWidget {
  const VisualKitCardSurface({
    super.key,
    required this.assetPath,
    required this.child,
    this.borderRadius = 22,
    this.overlayColor,
    this.overlayOpacity = 0.0,
    this.fit = BoxFit.cover,
    this.padding = EdgeInsets.zero,
    this.boxShadow,
  });

  final String assetPath;
  final Widget child;
  final double borderRadius;
  final Color? overlayColor;
  final double overlayOpacity;
  final BoxFit fit;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Image.asset(
                  assetPath,
                  fit: fit,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            if (overlayColor != null && overlayOpacity > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: overlayColor!.withValues(alpha: overlayOpacity),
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
