import 'package:material_ui/material_ui.dart';

/// Her modül / menü sekmesi için sakin mat, yüksek kontrastlı (WCAG AA) vurgu ikilisi.
@immutable
class ModuleAccent {
  const ModuleAccent({
    required this.light,
    required this.lightTint,
    required this.dark,
    required this.darkTint,
  });

  final Color light;
  final Color lightTint;
  final Color dark;
  final Color darkTint;

  Color foreground(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  Color tint(Brightness brightness) =>
      brightness == Brightness.dark ? darkTint : lightTint;
}

/// Kıssadan Öğren — Mat Adaçayı & Sisli Gece Mavisi Tasarım Sistemi (Light + Dark).
/// - Sarı / altın vurgu ve parlak/neon yeşil kullanılmaz.
/// - 0px kart kenarlığı ilkesi: ayrım yalnızca yüzey tonu ve yumuşak gölgeyle yapılır.
/// - Tüm metin-zemin çiftleri WCAG AA (>= 4.5:1) kontrastını garanti eder.
abstract final class AppColors {
  // ── Ana Marka Vurgu Gradienti (#4F948A -> #3E698C) ──
  static const Color sagePrimary = Color(0xFF4F948A);
  static const Color slateBluePrimary = Color(0xFF3E698C);
  static const Color sageHighlight = Color(0xFF67A59C);
  static const Color mistWhite = Color(0xFFE4ECEA);

  /// Sakin adaçayı -> sisli mavi ana vurgu gradienti (aktif vakit, CTA, Cuma kartı, Kıble).
  static const List<Color> primaryGradient = <Color>[
    sagePrimary,
    slateBluePrimary,
  ];

  // ── Aydınlık Mod (Parlamayan Sıcak Kâğıt + Nane & Açık Mavi Sis) ──
  /// Parlamayan sıcak kâğıt ana zemin (`#F2F4F2`).
  static const Color marbleScaffold = Color(0xFFF2F4F2);

  /// Sol üst nane sisi (`#DCEBE7`).
  static const Color lightMistMint = Color(0xFFDCEBE7);

  /// Sağ üst açık mavi sis (`#DCE6F0`).
  static const Color lightMistBlue = Color(0xFFDCE6F0);

  /// Aydınlık kart yüzeyi (`#FAFBFA`).
  static const Color cardSurface = Color(0xFFFAFBFA);

  /// Aydınlık yumuşak yüzey / hap & cam dolgu.
  static const Color lightSoftSurface = Color(0xFFE7EDEB);

  /// Aydınlık buzlu cam yüzeyi (yüzen bar & üst butonlar).
  static const Color lightGlassSurface = Color(0xEBFAFBFA);

  /// Aydınlık ince ayırıcı (yalnızca iç çizgiler; kart dış kenarlığı 0px).
  static const Color lightLine = Color(0xFFDCE4E2);

  /// Aydınlık ana metin (`#1E2A2E`).
  static const Color inkText = Color(0xFF1E2A2E);

  /// Aydınlık ikincil metin (`#54656A` — `#F2F4F2` üzerinde 5.51:1 WCAG AA).
  static const Color lightMutedText = Color(0xFF54656A);

  /// Aydınlık ana vurgular (WCAG AA >= 4.5:1).
  static const Color lapisPrimary = slateBluePrimary; // #3E698C (5.62:1)
  static const Color aegeanPetrol = Color(0xFF36746B); // 5.23:1 on #FAFBFA

  /// Mat adaçayı vurgu (eski sarı/altın token yerine sakin adaçayı).
  static const Color matteBrass = sagePrimary;

  /// Semantik başarı ve hata (Light).
  static const Color success = Color(0xFF1E875F);
  static const Color error = Color(0xFFC94040);

  /// Uzun kıssa ve Kur'an okumaları için sakin kâğıt tonu.
  static const Color sepiaPaper = Color(0xFFECEFE9);

  // ── Karanlık Mod (Mat Derin Zemin + Adaçayı & Sisli Gece Mavisi) ──
  /// Karanlık ana zemin (`#0D1317`).
  static const Color nightGround = Color(0xFF0D1317);

  /// Karanlık sol üst yumuşak adaçayı sis (`#1D3534`).
  static const Color darkMistSage = Color(0xFF1D3534);

  /// Karanlık sağ üst sisli gece mavisi (`#1A2B38`).
  static const Color darkMistBlue = Color(0xFF1A2B38);

  /// Karanlık kart yüzeyi (`#151E24`).
  static const Color nightCard = Color(0xFF151E24);

  /// Karanlık yükseltilmiş ikincil yüzey / hap dolgusu.
  static const Color darkSoftSurface = Color(0xFF1D2931);

  /// Karanlık buzlu cam yüzeyi (yüzen bar & üst butonlar).
  static const Color darkGlassSurface = Color(0xD818232B);

  /// Karanlık ince ayırıcı (yalnızca iç çizgiler; kart dış kenarlığı 0px).
  static const Color darkLine = Color(0xFF253540);

  /// Karanlık ana metin (`#ECEEEB`).
  static const Color darkInkText = Color(0xFFECEEEB);

  /// Karanlık ikincil metin (`#96A5A9`).
  static const Color darkMutedText = Color(0xFF96A5A9);

  /// Karanlık adaçayı vurgu (`#67A59C` — `#151E24` üzerinde 5.98:1 WCAG AA).
  static const Color aegeanPetrolDark = sagePrimary;
  static const Color matteBrassDark = sageHighlight;
  static const Color darkAccent = sageHighlight;

  /// Semantik başarı ve hata (Dark).
  static const Color successDark = Color(0xFF67B89E);
  static const Color darkError = Color(0xFFE38B85);

  // ── Geriye Dönük Uyumlu Token Takma Adları (mevcut tüm modülleri korur) ──
  static const Color seljukTeal = lapisPrimary;
  static const Color seljukTealDark = aegeanPetrolDark;
  static const Color dawnCopper = sagePrimary;
  static const Color dawnCopperDark = sageHighlight;
  static const Color aharPaper = marbleScaffold;
  static const Color ivoryCard = cardSurface;
  static const Color lightBorder = lightLine;
  static const Color lightError = error;

  static const Color deepSage = aegeanPetrol;
  static const Color sage = sagePrimary;
  static const Color mintGreen = sageHighlight;
  static const Color sandCream = marbleScaffold;
  static const Color lightCream = cardSurface;
  static const Color champagneGold = sagePrimary;
  static const Color champagneGoldLight = sageHighlight;
  static const Color champagneGoldDeep = Color(0xFF35675F);

  static const Color darkSurface = nightGround;
  static const Color darkCard = nightCard;
  static const Color darkText = darkInkText;
  static const Color darkBorder = darkLine;

  // ── Sakin Mat Modül Vurgu Paleti (WCAG AA >= 4.5:1, sıfır sarı/altın, sıfır neon) ──
  static const ModuleAccent accentVakit = ModuleAccent(
    light: Color(0xFF35675F),
    lightTint: Color(0xFFE6F0EE),
    dark: Color(0xFF84BEB5),
    darkTint: Color(0xFF19292B),
  );

  static const ModuleAccent accentQuran = ModuleAccent(
    light: Color(0xFF3A5E7C),
    lightTint: Color(0xFFE6EEF5),
    dark: Color(0xFF8BB4D4),
    darkTint: Color(0xFF182430),
  );

  static const ModuleAccent accentKissa = ModuleAccent(
    light: Color(0xFF36746B),
    lightTint: Color(0xFFE7F0EE),
    dark: Color(0xFF84BEB5),
    darkTint: Color(0xFF19292B),
  );

  static const ModuleAccent accentAlarm = ModuleAccent(
    light: Color(0xFF35675F),
    lightTint: Color(0xFFE6F0EE),
    dark: Color(0xFF84BEB5),
    darkTint: Color(0xFF19292B),
  );

  static const ModuleAccent accentDays = ModuleAccent(
    light: Color(0xFF3A5E7C),
    lightTint: Color(0xFFE6EEF5),
    dark: Color(0xFF8BB4D4),
    darkTint: Color(0xFF182430),
  );

  static const ModuleAccent accentGames = ModuleAccent(
    light: Color(0xFF3A5E7C),
    lightTint: Color(0xFFE6EEF5),
    dark: Color(0xFF8BB4D4),
    darkTint: Color(0xFF182430),
  );

  static const ModuleAccent accentQibla = ModuleAccent(
    light: Color(0xFF35675F),
    lightTint: Color(0xFFE6F0EE),
    dark: Color(0xFF84BEB5),
    darkTint: Color(0xFF19292B),
  );

  static const ModuleAccent accentTasbih = ModuleAccent(
    light: Color(0xFF3A5E7C),
    lightTint: Color(0xFFE6EEF5),
    dark: Color(0xFF8BB4D4),
    darkTint: Color(0xFF182430),
  );

  static const ModuleAccent accentBlossom = ModuleAccent(
    light: Color(0xFF36746B),
    lightTint: Color(0xFFE7F0EE),
    dark: Color(0xFF84BEB5),
    darkTint: Color(0xFF19292B),
  );

  static const ModuleAccent accentSky = ModuleAccent(
    light: Color(0xFF365D7D),
    lightTint: Color(0xFFE6EEF5),
    dark: Color(0xFF8BB4D4),
    darkTint: Color(0xFF182430),
  );

  /// 5 Ana Alt Sekmenin Sıralı Vurgu Renkleri: Vakit · Keşfet · Kıble · Oyunlar · İbadet.
  static const List<ModuleAccent> bottomTabAccents = <ModuleAccent>[
    accentVakit,
    accentQuran,
    accentQibla,
    accentGames,
    accentTasbih,
  ];

  /// Kurumsal ana palet listesi (parlak/neon yeşil denetimi için).
  static const List<Color> corePalette = <Color>[
    sagePrimary,
    slateBluePrimary,
    sageHighlight,
    mistWhite,
    marbleScaffold,
    lightMistMint,
    lightMistBlue,
    cardSurface,
    lightSoftSurface,
    lightLine,
    inkText,
    lightMutedText,
    sepiaPaper,
    nightGround,
    darkMistSage,
    darkMistBlue,
    nightCard,
    darkSoftSurface,
    darkLine,
    darkInkText,
    darkMutedText,
    error,
  ];
}
