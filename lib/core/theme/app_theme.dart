import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import 'app_color_tokens.dart';
import 'app_colors.dart';

export 'app_color_tokens.dart';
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

  /// Parlak veya neon yeşil tespiti (yüksek doygunluklu yeşil yasaktır).
  static bool isBrightOrNeonGreen(Color color) {
    final HSLColor hsl = HSLColor.fromColor(color);
    final bool isGreenHue = hsl.hue >= 80 && hsl.hue <= 170;
    return isGreenHue &&
        (hsl.saturation > 0.50 ||
            (hsl.lightness > 0.75 && hsl.saturation > 0.38));
  }
}

/// 0px Çerçeve Kuralı için yüzey derinliği ve yumuşak gölge standartları.
abstract final class AppShadows {
  static List<BoxShadow> softCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x4204080B),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1E2A2E).withValues(alpha: 0.065),
        blurRadius: 20,
        offset: const Offset(0, 7),
      ),
      BoxShadow(
        color: AppColors.slateBluePrimary.withValues(alpha: 0.03),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> elevatedCard(Brightness brightness) =>
      heroCard(brightness);

  static List<BoxShadow> heroCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x5E030609),
          blurRadius: 28,
          offset: Offset(0, 12),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1E2A2E).withValues(alpha: 0.085),
        blurRadius: 26,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: AppColors.sagePrimary.withValues(alpha: 0.05),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ];
  }

  static List<BoxShadow> floatingNav(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x6B03070A),
          blurRadius: 26,
          offset: Offset(0, 10),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1E2A2E).withValues(alpha: 0.11),
        blurRadius: 26,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: AppColors.slateBluePrimary.withValues(alpha: 0.05),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }
}

/// Kıssadan Öğren — Merkezi Tasarım Kilidi (`AppTheme`):
/// - %100 geometrik tırnaksız (sans-serif) tipografi: `Plus Jakarta Sans`
/// - AR arayüz & Arapça metin: `IBM Plex Sans Arabic` (tırnaksız, hareke dostu, height >= 1.8)
/// - 0px kart kenarlığı ilkesi: ayrım yalnızca yüzey tonu ve yumuşak gölgeyle yapılır
/// - Geri sayım, vakit saatleri ve pusula derecelerinde `FontFeature.tabularFigures()`
abstract final class AppTheme {
  static const String displayFontFamily = 'Plus Jakarta Sans';
  static const String bodyFontFamily = 'Plus Jakarta Sans';
  static const String arabicUiFontFamily = 'IBM Plex Sans Arabic';
  static const String arabicFontFamily = 'IBM Plex Sans Arabic';

  /// Sayfa ve bileşen boşluk standartları.
  static const double pageHorizontalPadding = 16.0;
  static const double sectionGap = 18.0;
  static const double sectionGapLarge = 22.0;
  static const double cardGap = 12.0;
  static const double cardRadius = 18.0;
  static const double heroRadius = 24.0;
  static const double chipRadius = 24.0;
  static const double buttonRadius = 14.0;
  static const double sheetRadius = 24.0;

  /// Titremeyen sabit genişlikli sayaç/saat/derece rakamları için FontFeature listesi.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Arapça ayet / dua / Elif-Ba metin stili (tırnaksız, hareke dostu, height >= 1.8).
  static TextStyle arabicScriptStyle({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w500,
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

  /// Gövde metinlerinde minimum 15sp kuralını koruyan %100 tırnaksız tipografi ölçeği.
  static TextTheme _buildTextTheme({
    required Color primaryText,
    required Color mutedText,
    required bool isArabicUi,
  }) {
    final String uiFamily = isArabicUi ? arabicUiFontFamily : bodyFontFamily;

    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: isArabicUi ? 1.32 : 1.18,
        letterSpacing: isArabicUi ? 0 : -0.45,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 23,
        fontWeight: FontWeight.w700,
        height: isArabicUi ? 1.34 : 1.22,
        letterSpacing: isArabicUi ? 0 : -0.35,
        color: primaryText,
      ),
      headlineSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: isArabicUi ? 1.36 : 1.26,
        letterSpacing: isArabicUi ? 0 : -0.2,
        color: primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: isArabicUi ? 1.36 : 1.28,
        letterSpacing: isArabicUi ? 0 : -0.15,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.34,
        color: primaryText,
      ),
      titleSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.34,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: isArabicUi ? 1.65 : 1.54,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: isArabicUi ? 1.60 : 1.48,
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
        height: 1.28,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: mutedText,
      ),
      labelSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.24,
        color: mutedText,
      ),
    );
  }

  static ThemeData get lightTheme => buildLightTheme();
  static ThemeData get darkTheme => buildDarkTheme();

  /// Aydınlık Mod — 5 seçilebilir paletten üretilen çerçevesiz yüzeyler (`ThemeExtension<AppColorTokens>`).
  static ThemeData buildLightTheme({
    bool isArabicUi = false,
    AppThemePalette palette = AppThemePalette.sageSlate,
  }) {
    final AppColorTokens tokens = palette.lightTokens;
    final ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: tokens.accentEnd,
      onPrimary: tokens.onAccent,
      primaryContainer: tokens.mistEnd,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.accentStart,
      onSecondary: tokens.onAccent,
      secondaryContainer: tokens.mistStart,
      onSecondaryContainer: tokens.textPrimary,
      tertiary: tokens.accentStart,
      onTertiary: tokens.onAccent,
      error: AppColors.error,
      onError: tokens.onAccent,
      surface: tokens.bg,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.surface,
      surfaceContainerLow: tokens.surface,
      surfaceContainer: tokens.bg,
      surfaceContainerHigh: tokens.surfaceElevated,
      surfaceContainerHighest: AppColors.lightLine,
      onSurfaceVariant: tokens.textSecondary,
      outline: AppColors.lightLine,
      outlineVariant: tokens.surfaceElevated,
      shadow: const Color(0x121E2A2E),
      scrim: const Color(0x520D1317),
      inverseSurface: AppColors.nightGround,
      onInverseSurface: AppColors.darkInkText,
      inversePrimary: tokens.accentStart,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: tokens.textPrimary,
      mutedText: tokens.textSecondary,
      isArabicUi: isArabicUi,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      scaffoldBackgroundColor: tokens.bg,
      fontFamily: isArabicUi ? arabicUiFontFamily : bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide.none,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceElevated,
        selectedColor: tokens.accentEnd,
        disabledColor: tokens.surfaceElevated,
        checkmarkColor: tokens.onAccent,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: tokens.textPrimary),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: tokens.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: tokens.surfaceElevated,
          selectedBackgroundColor: tokens.accentEnd,
          selectedForegroundColor: tokens.onAccent,
          foregroundColor: tokens.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: const Size(0, 44),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelMedium,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: tokens.surface,
        selectedItemColor: tokens.accentEnd,
        unselectedItemColor: tokens.textSecondary,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: tokens.accentEnd,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: tokens.textSecondary,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.lightLine,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accentEnd,
          foregroundColor: tokens.onAccent,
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
          foregroundColor: tokens.textPrimary,
          backgroundColor: tokens.surfaceElevated,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: tokens.accentStart, width: 1.2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightLine,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.surface,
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
            return tokens.onAccent;
          }
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accentStart;
          }
          return tokens.surfaceElevated;
        }),
      ),
    );
  }

  /// Karanlık Mod — 5 seçilebilir paletten üretilen sakin mat yüzeyler (`ThemeExtension<AppColorTokens>`).
  static ThemeData buildDarkTheme({
    bool isArabicUi = false,
    AppThemePalette palette = AppThemePalette.sageSlate,
  }) {
    final AppColorTokens tokens = palette.darkTokens;
    final ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: tokens.accentStart,
      onPrimary: tokens.onAccent,
      primaryContainer: tokens.mistStart,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.accentEnd,
      onSecondary: tokens.onAccent,
      secondaryContainer: tokens.surfaceElevated,
      onSecondaryContainer: tokens.textPrimary,
      tertiary: tokens.accentEnd,
      onTertiary: tokens.onAccent,
      error: AppColors.darkError,
      onError: tokens.bg,
      surface: tokens.bg,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.bg,
      surfaceContainerLow: tokens.surface,
      surfaceContainer: tokens.surface,
      surfaceContainerHigh: tokens.surfaceElevated,
      surfaceContainerHighest: const Color(0xFF23323C),
      onSurfaceVariant: tokens.textSecondary,
      outline: AppColors.darkLine,
      outlineVariant: tokens.surfaceElevated,
      shadow: const Color(0x52000000),
      scrim: const Color(0x80000000),
      inverseSurface: AppColors.marbleScaffold,
      onInverseSurface: AppColors.inkText,
      inversePrimary: tokens.accentEnd,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: tokens.textPrimary,
      mutedText: tokens.textSecondary,
      isArabicUi: isArabicUi,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      scaffoldBackgroundColor: tokens.bg,
      fontFamily: isArabicUi ? arabicUiFontFamily : bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide.none,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceElevated,
        selectedColor: tokens.accentStart,
        disabledColor: tokens.surfaceElevated,
        checkmarkColor: tokens.onAccent,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: tokens.textPrimary),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: tokens.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: tokens.surfaceElevated,
          selectedBackgroundColor: tokens.accentStart,
          selectedForegroundColor: tokens.onAccent,
          foregroundColor: tokens.textSecondary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: const Size(0, 44),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelMedium,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: tokens.surface,
        selectedItemColor: tokens.accentStart,
        unselectedItemColor: tokens.textSecondary,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: tokens.accentStart,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: tokens.textSecondary,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.darkLine,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accentStart,
          foregroundColor: tokens.onAccent,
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
          foregroundColor: tokens.textPrimary,
          backgroundColor: tokens.surfaceElevated,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: tokens.accentStart, width: 1.2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkLine,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.surfaceElevated,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 6,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.onAccent;
          }
          return tokens.textPrimary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accentStart;
          }
          return tokens.surfaceElevated;
        }),
      ),
    );
  }
}
