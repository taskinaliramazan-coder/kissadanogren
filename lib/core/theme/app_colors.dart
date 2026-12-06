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

/// Kıssadan Öğren — İznik Lapis & Ege Petrolü Renk Sistemi (Light + Dark).
/// WCAG AA (>= 4.5:1) kontrast garantili; parlak/neon yeşil kullanılmaz.
abstract final class AppColors {
  // ── Light Mode Ana Tokenları (İznik Lapis & Ege Petrolü) ──
  /// Derin Lapis Mavisi — Ana marka rengi, hero başlangıcı, ana butonlar.
  static const Color lapisPrimary = Color(0xFF132A46);

  /// Ege Petrol Yeşili — İkincil marka rengi, hero bitişi, aktif chip/sekme.
  static const Color aegeanPetrol = Color(0xFF1B6B68);

  /// Mat Pirinç — İnce pervazlar, aktif vakit vurgusu, 33'lük durak taşı.
  static const Color matteBrass = Color(0xFFC69749);

  /// Kırık Mermer — Aydınlık mod sayfa zemini.
  static const Color marbleScaffold = Color(0xFFF5F7F6);

  /// Saf Kart Yüzeyi (Light).
  static const Color cardSurface = Color(0xFFFFFFFF);

  /// Yumuşak Yüzey / Pasif Chip (Light).
  static const Color lightSoftSurface = Color(0xFFEAF0EF);

  /// İnce Kenarlık / Ayırıcı (Light).
  static const Color lightLine = Color(0xFFDCE5E4);

  /// Ana Metin (Light).
  static const Color inkText = Color(0xFF102033);

  /// İkincil Metin (Light).
  static const Color lightMutedText = Color(0xFF556677);

  /// Semantik Başarı ve Hata (Light).
  static const Color success = Color(0xFF1E875F);
  static const Color error = Color(0xFFC94040);

  /// Uzun kıssa ve Kur'an okumaları için ek Sepya okuma zemini.
  static const Color sepiaPaper = Color(0xFFEFE5D1);

  // ── Dark Mode Ana Tokenları ──
  /// Gece Lapis Zemini (Dark Scaffold).
  static const Color nightGround = Color(0xFF0B1522);

  /// Gece Kart Yüzeyi (Dark Surface/Card).
  static const Color nightCard = Color(0xFF132236);

  /// Yumuşak Yüzey / Pasif Chip (Dark).
  static const Color darkSoftSurface = Color(0xFF1A2E47);

  /// Koyu Mod Birincil Petrol Vurgusu.
  static const Color aegeanPetrolDark = Color(0xFF2A8C87);

  /// Koyu Mod Mat Pirinç Vurgusu.
  static const Color matteBrassDark = Color(0xFFD4A95B);

  /// Koyu Mod Kenarlık / Ayırıcı.
  static const Color darkLine = Color(0xFF1F3550);

  /// Koyu Mod Ana Metin.
  static const Color darkInkText = Color(0xFFF1F5F8);

  /// Koyu Mod İkincil Metin.
  static const Color darkMutedText = Color(0xFF9AB0C4);

  /// Semantik Başarı ve Hata (Dark).
  static const Color successDark = Color(0xFF56C29A);
  static const Color darkError = Color(0xFFE57878);

  /// Koyu kart yüzeyinde >= 4.5:1 kontrastlı okunabilir petrol metin/ikon tonu.
  static const Color darkAccent = Color(0xFF5BC4BE);

  // ── Geriye Dönük Uyumlu Token Takma Adları (mevcut modülleri korur) ──
  static const Color seljukTeal = lapisPrimary;
  static const Color seljukTealDark = aegeanPetrolDark;
  static const Color dawnCopper = matteBrass;
  static const Color dawnCopperDark = matteBrassDark;
  static const Color aharPaper = marbleScaffold;
  static const Color ivoryCard = cardSurface;
  static const Color lightBorder = lightLine;
  static const Color lightError = error;

  static const Color deepSage = lapisPrimary;
  static const Color sage = aegeanPetrol;
  static const Color mintGreen = Color(0xFF5FAEA9);
  static const Color sandCream = marbleScaffold;
  static const Color lightCream = cardSurface;
  static const Color champagneGold = matteBrass;
  static const Color champagneGoldLight = matteBrassDark;
  static const Color champagneGoldDeep = Color(0xFF7A561A);

  static const Color darkSurface = nightGround;
  static const Color darkCard = nightCard;
  static const Color darkText = darkInkText;
  static const Color darkBorder = darkLine;

  // ── İznik Lapis & Ege Petrolü ile Uyumlu Modül Vurgu Paleti (WCAG AA) ──
  static const ModuleAccent accentVakit = ModuleAccent(
    light: Color(0xFF132A46),
    lightTint: Color(0xFFE6EDF5),
    dark: Color(0xFF83B4E4),
    darkTint: Color(0xFF162942),
  );

  static const ModuleAccent accentQuran = ModuleAccent(
    light: Color(0xFF1B6B68),
    lightTint: Color(0xFFE5F1F0),
    dark: Color(0xFF5EC4BE),
    darkTint: Color(0xFF143134),
  );

  static const ModuleAccent accentKissa = ModuleAccent(
    light: Color(0xFF7A5519),
    lightTint: Color(0xFFF7F1E4),
    dark: Color(0xFFD4A95B),
    darkTint: Color(0xFF2D2518),
  );

  static const ModuleAccent accentAlarm = ModuleAccent(
    light: Color(0xFF9B3A2C),
    lightTint: Color(0xFFFAECE9),
    dark: Color(0xFFE89280),
    darkTint: Color(0xFF351F20),
  );

  static const ModuleAccent accentDays = ModuleAccent(
    light: Color(0xFF1F4D80),
    lightTint: Color(0xFFE6EEF8),
    dark: Color(0xFF82B3EA),
    darkTint: Color(0xFF172A42),
  );

  static const ModuleAccent accentGames = ModuleAccent(
    light: Color(0xFF4B3A80),
    lightTint: Color(0xFFEEEAF8),
    dark: Color(0xFFB7A4EE),
    darkTint: Color(0xFF231F3B),
  );

  static const ModuleAccent accentQibla = ModuleAccent(
    light: Color(0xFF175D5A),
    lightTint: Color(0xFFE4F0EF),
    dark: Color(0xFF67C7C1),
    darkTint: Color(0xFF143030),
  );

  static const ModuleAccent accentTasbih = ModuleAccent(
    light: Color(0xFF745016),
    lightTint: Color(0xFFF7F0E2),
    dark: Color(0xFFD4A95B),
    darkTint: Color(0xFF2E2517),
  );

  static const ModuleAccent accentBlossom = ModuleAccent(
    light: Color(0xFF8E324D),
    lightTint: Color(0xFFF9EBF0),
    dark: Color(0xFFE691A8),
    darkTint: Color(0xFF351E28),
  );

  static const ModuleAccent accentSky = ModuleAccent(
    light: Color(0xFF1C566E),
    lightTint: Color(0xFFE4F0F5),
    dark: Color(0xFF78C2DF),
    darkTint: Color(0xFF152E3B),
  );

  /// 4 Ana Alt Sekmenin Sıralı Vurgu Renkleri: Vakit · Keşfet · Öğren & Oyna · İbadet.
  static const List<ModuleAccent> bottomTabAccents = <ModuleAccent>[
    accentVakit,
    accentQuran,
    accentGames,
    accentQibla,
  ];

  /// Kurumsal ana palet listesi (parlak/neon yeşil denetimi için).
  static const List<Color> corePalette = <Color>[
    lapisPrimary,
    aegeanPetrol,
    aegeanPetrolDark,
    matteBrass,
    matteBrassDark,
    marbleScaffold,
    cardSurface,
    lightSoftSurface,
    lightLine,
    inkText,
    lightMutedText,
    sepiaPaper,
    nightGround,
    nightCard,
    darkSoftSurface,
    darkLine,
    darkInkText,
    darkMutedText,
    error,
  ];
}
