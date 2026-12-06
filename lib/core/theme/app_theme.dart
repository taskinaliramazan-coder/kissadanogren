import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

export 'app_colors.dart';

/// WCAG 2.1 kontrast ve parlak/neon yeşil denetim yardımcıları.
abstract final class AppContrast {
  /// W3C WCAG 2.1 göreli parlaklık (0.0 – 1.0) hesabı.
  static double relativeLuminance(Color color) {
    double linearize(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    final double r = linearize(color.r);
    final double g = linearize(color.g);
    final double b = linearize(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// İki renk arasındaki WCAG kontrast oranını döndürür (1.0 – 21.0).
  static double contrastRatio(Color foreground, Color background) {
    final double l1 = relativeLuminance(foreground);
    final double l2 = relativeLuminance(background);
    final double lighter = math.max(l1, l2);
    final double darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Normal gövde metni için WCAG AA (>= 4.5:1) kuralını doğrular.
  static bool meetsWcagAA(Color foreground, Color background) {
    return contrastRatio(foreground, background) >= 4.5;
  }

  /// Parlak veya neon yeşil tespiti (yüksek doygunluklu yeşil yasaktır;
  /// nötr kırık beyaz/mermer yüzeyler `#F5F7F6` gibi düşük doygunluklu tonlar yeşil sayılmaz).
  static bool isBrightOrNeonGreen(Color color) {
    final HSLColor hsl = HSLColor.fromColor(color);
    final bool isGreenHue = hsl.hue >= 80 && hsl.hue <= 170;
    return isGreenHue &&
        (hsl.saturation > 0.50 ||
            (hsl.lightness > 0.75 && hsl.saturation > 0.25));
  }
}

/// İznik Lapis & Ege Petrolü — Yumuşak gölge standartları.
/// Light mod kart gölgesi: blurRadius 16, offset (0, 6), opaklık 0.05.
abstract final class AppShadows {
  static List<BoxShadow> softCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[];
    }
    return <BoxShadow>[
      BoxShadow(
        color: AppColors.lapisPrimary.withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static List<BoxShadow> heroCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x36050B14),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: AppColors.lapisPrimary.withValues(alpha: 0.14),
        blurRadius: 22,
        offset: const Offset(0, 8),
      ),
    ];
  }

  static List<BoxShadow> floatingNav(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x45040A12),
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: AppColors.lapisPrimary.withValues(alpha: 0.07),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];
  }
}

/// Kıssadan Öğren — İznik Lapis & Ege Petrolü Tipografi ve Tema Fabrikası.
/// - TR / EN / DE editoryal / kıssa / meal başlıkları: `Newsreader`
/// - Arayüz / sayaç / buton / oyunlar: `Plus Jakarta Sans` (sayaçlarda `tabularFigures`)
/// - AR arayüz metinleri: `IBM Plex Sans Arabic`
/// - Arapça ayet / dua / Elif-Ba: `Amiri` (satır yüksekliği >= 1.8)
abstract final class AppTheme {
  static const String displayFontFamily = 'Newsreader';
  static const String bodyFontFamily = 'Plus Jakarta Sans';
  static const String arabicUiFontFamily = 'IBM Plex Sans Arabic';
  static const String arabicFontFamily = 'Amiri';

  /// Sayfa ve bileşen boşluk standartları.
  static const double pageHorizontalPadding = 16.0;
  static const double sectionGap = 20.0;
  static const double sectionGapLarge = 24.0;
  static const double cardGap = 12.0;
  static const double cardRadius = 18.0;
  static const double heroRadius = 24.0;
  static const double chipRadius = 24.0;
  static const double buttonRadius = 14.0;
  static const double sheetRadius = 24.0;

  /// Titremeyen sabit genişlikli sayaç/saat rakamları için FontFeature listesi.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Arapça ayet / dua / Elif-Ba için hareke-dostu `Amiri` metin stili (height >= 1.8).
  static TextStyle arabicScriptStyle({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.9,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: arabicFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      color: color,
    );
  }

  /// Gövde metinlerinde minimum 15sp kuralını koruyan dile duyarlı tipografi ölçeği.
  static TextTheme _buildTextTheme({
    required Color primaryText,
    required Color mutedText,
    required bool isArabicUi,
  }) {
    final String displayFamily =
        isArabicUi ? arabicUiFontFamily : displayFontFamily;
    final String uiFamily = isArabicUi ? arabicUiFontFamily : bodyFontFamily;

    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: displayFamily,
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: isArabicUi ? 1.32 : 1.20,
        letterSpacing: isArabicUi ? 0 : -0.35,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 23,
        fontWeight: FontWeight.w600,
        height: isArabicUi ? 1.34 : 1.24,
        letterSpacing: isArabicUi ? 0 : -0.25,
        color: primaryText,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: isArabicUi ? 1.36 : 1.28,
        letterSpacing: isArabicUi ? 0 : -0.15,
        color: primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 18.5,
        fontWeight: FontWeight.w600,
        height: isArabicUi ? 1.36 : 1.30,
        letterSpacing: isArabicUi ? 0 : -0.1,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.36,
        color: primaryText,
      ),
      titleSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.36,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: isArabicUi ? 1.65 : 1.56,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: isArabicUi ? 1.60 : 1.50,
        color: primaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: isArabicUi ? 1.52 : 1.44,
        color: mutedText,
      ),
      labelLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.30,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.30,
        color: mutedText,
      ),
      labelSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: mutedText,
      ),
    );
  }

  static ThemeData get lightTheme => buildLightTheme();
  static ThemeData get darkTheme => buildDarkTheme();

  /// Açık Mod — İznik Lapis (`#132A46`), Ege Petrolü (`#1B6B68`), Mat Pirinç (`#C69749`),
  /// Kırık Mermer (`#F5F7F6`) zemin ve `#FFFFFF` kartlar.
  static ThemeData buildLightTheme({bool isArabicUi = false}) {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lapisPrimary,
      onPrimary: AppColors.cardSurface,
      primaryContainer: Color(0xFFDDE6F0),
      onPrimaryContainer: AppColors.lapisPrimary,
      secondary: AppColors.aegeanPetrol,
      onSecondary: AppColors.cardSurface,
      secondaryContainer: Color(0xFFDCECEB),
      onSecondaryContainer: Color(0xFF0E4543),
      tertiary: AppColors.matteBrass,
      onTertiary: AppColors.inkText,
      error: AppColors.error,
      onError: AppColors.cardSurface,
      surface: AppColors.marbleScaffold,
      onSurface: AppColors.inkText,
      surfaceContainerLowest: AppColors.cardSurface,
      surfaceContainerLow: AppColors.cardSurface,
      surfaceContainer: AppColors.marbleScaffold,
      surfaceContainerHigh: AppColors.lightSoftSurface,
      surfaceContainerHighest: AppColors.lightLine,
      onSurfaceVariant: AppColors.lightMutedText,
      outline: AppColors.lightLine,
      outlineVariant: AppColors.lightSoftSurface,
      shadow: Color(0x0D132A46),
      scrim: Color(0x520B1522),
      inverseSurface: AppColors.nightGround,
      onInverseSurface: AppColors.darkInkText,
      inversePrimary: AppColors.matteBrassDark,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.inkText,
      mutedText: AppColors.lightMutedText,
      isArabicUi: isArabicUi,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.marbleScaffold,
      fontFamily: isArabicUi ? arabicUiFontFamily : bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.marbleScaffold,
        foregroundColor: AppColors.inkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.lapisPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: AppColors.lightLine, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSoftSurface,
        selectedColor: AppColors.aegeanPetrol,
        disabledColor: AppColors.lightSoftSurface,
        checkmarkColor: AppColors.cardSurface,
        side: const BorderSide(color: AppColors.lightLine, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: AppColors.inkText),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.cardSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.lightSoftSurface,
          selectedBackgroundColor: AppColors.aegeanPetrol,
          selectedForegroundColor: AppColors.cardSurface,
          foregroundColor: AppColors.inkText,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: AppColors.lightLine, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelMedium,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardSurface,
        selectedItemColor: AppColors.aegeanPetrol,
        unselectedItemColor: AppColors.lightMutedText,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.aegeanPetrol,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: AppColors.lightMutedText,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.lightLine,
        dragHandleSize: Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lapisPrimary,
          foregroundColor: AppColors.cardSurface,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.lapisPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: AppColors.lightLine, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardSurface,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.lightMutedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.lightLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.lightLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.aegeanPetrol, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightLine,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.lapisPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.cardSurface,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 4,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.cardSurface;
          }
          return AppColors.lightMutedText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.aegeanPetrol;
          }
          return AppColors.lightSoftSurface;
        }),
      ),
    );
  }

  /// Koyu Mod — `#0B1522` zemin, `#132236` kart, `#1A2E47` yumuşak yüzey,
  /// `#2A8C87` petrol vurgu, `#D4A95B` mat pirinç ve `#1F3550` ince kenarlık.
  static ThemeData buildDarkTheme({bool isArabicUi = false}) {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkAccent,
      onPrimary: AppColors.nightGround,
      primaryContainer: AppColors.aegeanPetrolDark,
      onPrimaryContainer: AppColors.darkInkText,
      secondary: AppColors.aegeanPetrolDark,
      onSecondary: AppColors.darkInkText,
      secondaryContainer: AppColors.darkSoftSurface,
      onSecondaryContainer: AppColors.darkInkText,
      tertiary: AppColors.matteBrassDark,
      onTertiary: AppColors.nightGround,
      error: AppColors.darkError,
      onError: AppColors.nightGround,
      surface: AppColors.nightGround,
      onSurface: AppColors.darkInkText,
      surfaceContainerLowest: AppColors.nightGround,
      surfaceContainerLow: AppColors.nightCard,
      surfaceContainer: AppColors.nightCard,
      surfaceContainerHigh: AppColors.darkSoftSurface,
      surfaceContainerHighest: Color(0xFF223A58),
      onSurfaceVariant: AppColors.darkMutedText,
      outline: AppColors.darkLine,
      outlineVariant: AppColors.darkSoftSurface,
      shadow: Color(0x38000000),
      scrim: Color(0x7A000000),
      inverseSurface: AppColors.marbleScaffold,
      onInverseSurface: AppColors.inkText,
      inversePrimary: AppColors.lapisPrimary,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.darkInkText,
      mutedText: AppColors.darkMutedText,
      isArabicUi: isArabicUi,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.nightGround,
      fontFamily: isArabicUi ? arabicUiFontFamily : bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.nightGround,
        foregroundColor: AppColors.darkInkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.darkInkText),
      ),
      cardTheme: CardThemeData(
        color: AppColors.nightCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: AppColors.darkLine, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSoftSurface,
        selectedColor: AppColors.aegeanPetrolDark,
        disabledColor: AppColors.darkSoftSurface,
        checkmarkColor: AppColors.darkInkText,
        side: const BorderSide(color: AppColors.darkLine, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle:
            textTheme.labelMedium?.copyWith(color: AppColors.darkInkText),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.darkInkText,
          fontWeight: FontWeight.w700,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.darkSoftSurface,
          selectedBackgroundColor: AppColors.aegeanPetrolDark,
          selectedForegroundColor: AppColors.darkInkText,
          foregroundColor: AppColors.darkMutedText,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: AppColors.darkLine, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelMedium,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.nightCard,
        selectedItemColor: AppColors.darkAccent,
        unselectedItemColor: AppColors.darkMutedText,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.darkAccent,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: AppColors.darkMutedText,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.nightCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.darkLine,
        dragHandleSize: Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.aegeanPetrolDark,
          foregroundColor: AppColors.nightGround,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkInkText,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: AppColors.darkLine, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.nightCard,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkMutedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.darkLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.darkLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.darkAccent, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkLine,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkSoftSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkInkText,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.darkLine),
        ),
        elevation: 4,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.nightGround;
          }
          return AppColors.darkInkText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.darkAccent;
          }
          return AppColors.darkSoftSurface;
        }),
      ),
    );
  }
}
