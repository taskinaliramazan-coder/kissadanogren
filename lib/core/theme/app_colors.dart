import 'package:material_ui/material_ui.dart';

/// Kıssadan Öğren — Selçuklu-Editoryal Salname Kurumsal Renk Sistemi (v2.0 Şartname).
/// Parlak veya neon yeşil tonlar kesinlikle kullanılmaz.
abstract final class AppColors {
  // ── Kurumsal Ana Tokenlar (Açık Mod) ──
  /// Selçuklu Çini Petrolü — Vakit Hero kartı, ana butonlar, aktif sekmeler, seccade gövdesi.
  static const Color seljukTeal = Color(0xFF163C40);

  /// Fecir Bakırı — Aktif sekme çizgisi, ikon noktaları, Hicri tarih, Elif-Ba ilerleme çubuğu.
  static const Color dawnCopper = Color(0xFFC4623F);

  /// Mat Pirinç — 0.8px iç pervazlar, tezhip köşebentler, 33'lük durak taşı, Kur'an parıltısı.
  static const Color matteBrass = Color(0xFFC7A258);

  /// Aharlı Kâğıt (Zemin) ve Fildişi (Kart).
  static const Color aharPaper = Color(0xFFF5F0E6);
  static const Color ivoryCard = Color(0xFFFCFBF8);

  /// Uzun kıssa ve Kur'an okumaları için ek Sepya okuma zemini.
  static const Color sepiaPaper = Color(0xFFEFE5D1);

  /// İnce Kenarlık ve Metin (Açık Mod).
  static const Color lightLine = Color(0xFFE4DDD0);
  static const Color inkText = Color(0xFF1C2425);

  // ── Kurumsal Ana Tokenlar (Koyu Mod) ──
  static const Color seljukTealDark = Color(0xFF2A6369);
  static const Color dawnCopperDark = Color(0xFFD97855);
  static const Color matteBrassDark = Color(0xFFD4B470);
  static const Color nightGround = Color(0xFF11191A);
  static const Color nightCard = Color(0xFF1A2628);
  static const Color darkLine = Color(0xFF2A3B3E);
  static const Color darkInkText = Color(0xFFF5F0E6);

  // ── Yardımcı WCAG AA (>= 4.5:1) Tokenlar ──
  static const Color lightMutedText = Color(0xFF42585B);
  static const Color lightBorder = lightLine;
  static const Color lightSoftSurface = Color(0xFFECE5D8);
  static const Color lightError = Color(0xFFA2452B); // Yumuşak Fecir Bakırı uyarı tonu

  static const Color darkMutedText = Color(0xFFBBD0D2);
  static const Color darkSoftSurface = Color(0xFF213134);
  static const Color darkError = Color(0xFFE8987B);

  // ── Geriye Dönük Uyumlu Takma Adlar (Eski modüllerin sorunsuz çalışması için) ──
  static const Color deepSage = seljukTeal;
  static const Color sage = Color(0xFF2A6369);
  static const Color mintGreen = Color(0xFF5D9699);
  static const Color sandCream = aharPaper;
  static const Color lightCream = ivoryCard;
  static const Color champagneGold = matteBrass;
  static const Color champagneGoldLight = matteBrassDark;
  static const Color champagneGoldDeep = Color(0xFF8A6A2C);

  static const Color darkSurface = nightGround;
  static const Color darkCard = nightCard;
  static const Color darkAccent = Color(0xFF7CB7BA);
  static const Color darkText = darkInkText;
  static const Color darkBorder = darkLine;

  /// Kurumsal ana palet listesi (parlak/neon yeşil denetimi için).
  static const List<Color> corePalette = <Color>[
    seljukTeal,
    seljukTealDark,
    dawnCopper,
    dawnCopperDark,
    matteBrass,
    matteBrassDark,
    aharPaper,
    ivoryCard,
    sepiaPaper,
    nightGround,
    nightCard,
    lightLine,
    inkText,
    darkLine,
    darkInkText,
  ];
}
