import 'package:material_ui/material_ui.dart';

/// Her modül / menü sekmesi için uyumlu, iç açıcı ve yüksek kontrastlı vurgu ikilisi.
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

/// Kıssadan Öğren — Zenginleştirilmiş Selçuklu-Editoryal & Mücevher Pastel Renk Sistemi.
/// Ferah, iç açıcı, birbiriyle uyumlu tonlar; parlak/neon yeşil kesinlikle kullanılmaz.
abstract final class AppColors {
  // ── Kurumsal Ana Tokenlar (Açık Mod) ──
  /// Selçuklu Çini Petrolü — Vakit Hero kartı, ana butonlar, seccade gövdesi.
  static const Color seljukTeal = Color(0xFF163C40);

  /// Fecir Bakırı — Sıcak aksan, Hicri tarih, Elif-Ba ilerleme çubuğu.
  static const Color dawnCopper = Color(0xFFC4623F);

  /// Mat Pirinç — 0.8px iç pervazlar, tezhip köşebentler, 33'lük durak taşı.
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
  static const Color lightError = Color(0xFFA2452B);

  static const Color darkMutedText = Color(0xFFBBD0D2);
  static const Color darkSoftSurface = Color(0xFF213134);
  static const Color darkError = Color(0xFFE8987B);

  // ── İç Açıcı Modül & Menü Vurgu Paleti (Her İkon / Menü İçin Özgün Kimlik) ──
  static const ModuleAccent accentVakit = ModuleAccent(
    light: Color(0xFF164E54),
    lightTint: Color(0xFFE2F1F2),
    dark: Color(0xFF6BC4C8),
    darkTint: Color(0xFF183438),
  );

  static const ModuleAccent accentQuran = ModuleAccent(
    light: Color(0xFF21544A),
    lightTint: Color(0xFFE3F2ED),
    dark: Color(0xFF72B8A6),
    darkTint: Color(0xFF17332C),
  );

  static const ModuleAccent accentKissa = ModuleAccent(
    light: Color(0xFF8C4B16),
    lightTint: Color(0xFFFBF0E2),
    dark: Color(0xFFE8A464),
    darkTint: Color(0xFF362617),
  );

  static const ModuleAccent accentAlarm = ModuleAccent(
    light: Color(0xFF9B3F28),
    lightTint: Color(0xFFFCEBE6),
    dark: Color(0xFFE89077),
    darkTint: Color(0xFF39211C),
  );

  static const ModuleAccent accentDays = ModuleAccent(
    light: Color(0xFF2C5082),
    lightTint: Color(0xFFE6EEF9),
    dark: Color(0xFF83B0E8),
    darkTint: Color(0xFF1B2B42),
  );

  static const ModuleAccent accentGames = ModuleAccent(
    light: Color(0xFF684282),
    lightTint: Color(0xFFF1E8F7),
    dark: Color(0xFFC29AE0),
    darkTint: Color(0xFF2D2038),
  );

  static const ModuleAccent accentQibla = ModuleAccent(
    light: Color(0xFF376348),
    lightTint: Color(0xFFE7F2EB),
    dark: Color(0xFF84C49B),
    darkTint: Color(0xFF1B3023),
  );

  static const ModuleAccent accentTasbih = ModuleAccent(
    light: Color(0xFF755017),
    lightTint: Color(0xFFFAF1DF),
    dark: Color(0xFFE0B86C),
    darkTint: Color(0xFF352A17),
  );

  static const ModuleAccent accentBlossom = ModuleAccent(
    light: Color(0xFF96334C),
    lightTint: Color(0xFFFCEAF0),
    dark: Color(0xFFE68CA2),
    darkTint: Color(0xFF3A1E26),
  );

  static const ModuleAccent accentSky = ModuleAccent(
    light: Color(0xFF2D657A),
    lightTint: Color(0xFFE5F2F6),
    dark: Color(0xFF7EC1D9),
    darkTint: Color(0xFF19303A),
  );

  /// 6 Alt Sekmenin Sıralı Vurgu Renkleri: Vakit · Alarm · Günler · Oyun · Kıble · Tesbih.
  static const List<ModuleAccent> bottomTabAccents = <ModuleAccent>[
    accentVakit,
    accentAlarm,
    accentDays,
    accentGames,
    accentQibla,
    accentTasbih,
  ];

  // ── Geriye Dönük Uyumlu Takma Adlar ──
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
