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

  /// Parlak veya neon yeşil tespiti (yüksek doygunluklu yeşil yasaktır).
  static bool isBrightOrNeonGreen(Color color) {
    final HSLColor hsl = HSLColor.fromColor(color);
    final bool isGreenHue = hsl.hue >= 80 && hsl.hue <= 170;
    return isGreenHue && (hsl.saturation > 0.50 || hsl.lightness > 0.75);
  }
}

/// İnce çizgisel ayrım odaklı çok hafif odak gölgeleri (sert siyah gölge kullanılmaz).
abstract final class AppShadows {
  static List<BoxShadow> softCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x1E081012),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ];
    }
    return const <BoxShadow>[
      BoxShadow(
        color: Color(0x0A163C40),
        blurRadius: 10,
        offset: Offset(0, 3),
      ),
    ];
  }
}

/// Kıssadan Öğren — Selçuklu-Editoryal Salname Açık ve Koyu Tema Fabrikası.
/// Üçlü Tipografi: Lora (başlıklar & uzun kıssa) + Montserrat (arayüz & tabularFigures) + Amiri (Arapça & Kur'an).
abstract final class AppTheme {
  static const String displayFontFamily = 'Lora';
  static const String bodyFontFamily = 'Montserrat';
  static const String arabicFontFamily = 'Amiri';

  /// Titremeyen sabit genişlikli sayaç/saat rakamları için FontFeature listesi.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Gövde metinlerinde minimum 15sp kuralını garanti eden zarif üçlü tipografi ölçeği.
  static TextTheme _buildTextTheme({
    required Color primaryText,
    required Color mutedText,
  }) {
    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.24,
        letterSpacing: -0.3,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 23,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.2,
        color: primaryText,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        height: 1.32,
        color: primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.34,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.38,
        color: primaryText,
      ),
      titleSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.38,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.56,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.50,
        color: primaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.44,
        color: mutedText,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: mutedText,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: mutedText,
      ),
    );
  }

  /// Açık Mod — Aharlı Kâğıt (#F5F0E6), Fildişi (#FCFBF8), Selçuklu Çini Petrolü (#163C40), Fecir Bakırı (#C4623F), Mat Pirinç (#C7A258).
  static ThemeData get lightTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.seljukTeal,
      onPrimary: AppColors.ivoryCard,
      primaryContainer: Color(0xFFDCE9EA),
      onPrimaryContainer: AppColors.seljukTeal,
      secondary: AppColors.dawnCopper,
      onSecondary: AppColors.ivoryCard,
      secondaryContainer: Color(0xFFF6E3DC),
      onSecondaryContainer: Color(0xFF6B2D17),
      tertiary: AppColors.matteBrass,
      onTertiary: AppColors.inkText,
      error: AppColors.lightError,
      onError: AppColors.ivoryCard,
      surface: AppColors.aharPaper,
      onSurface: AppColors.inkText,
      surfaceContainerLowest: AppColors.ivoryCard,
      surfaceContainerLow: AppColors.ivoryCard,
      surfaceContainer: AppColors.aharPaper,
      surfaceContainerHigh: AppColors.lightSoftSurface,
      surfaceContainerHighest: Color(0xFFE4DDD0),
      onSurfaceVariant: AppColors.lightMutedText,
      outline: AppColors.lightLine,
      outlineVariant: Color(0xFFECE6DA),
      shadow: Color(0x14163C40),
      scrim: Color(0x5211191A),
      inverseSurface: AppColors.nightGround,
      onInverseSurface: AppColors.darkInkText,
      inversePrimary: AppColors.matteBrassDark,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.inkText,
      mutedText: AppColors.lightMutedText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.aharPaper,
      fontFamily: bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.aharPaper,
        foregroundColor: AppColors.inkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.seljukTeal),
      ),
      cardTheme: CardThemeData(
        color: AppColors.ivoryCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.lightLine, width: 1),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.ivoryCard,
        selectedItemColor: AppColors.seljukTeal,
        unselectedItemColor: AppColors.lightMutedText,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.seljukTeal,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: AppColors.lightMutedText,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.seljukTeal,
          foregroundColor: AppColors.ivoryCard,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.seljukTeal,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          side: const BorderSide(color: AppColors.matteBrass, width: 1.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ivoryCard,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.lightMutedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.seljukTeal, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightLine,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.ivoryCard;
          }
          return AppColors.seljukTeal;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.seljukTeal;
          }
          return AppColors.lightSoftSurface;
        }),
      ),
    );
  }

  /// Koyu Mod — Gece Zemin (#11191A), Gece Kart (#1A2628), Çini Petrolü (#2A6369), Fecir Bakırı (#D97855), Mat Pirinç (#D4B470).
  static ThemeData get darkTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkAccent,
      onPrimary: AppColors.nightGround,
      primaryContainer: AppColors.seljukTealDark,
      onPrimaryContainer: AppColors.darkInkText,
      secondary: AppColors.dawnCopperDark,
      onSecondary: AppColors.nightGround,
      secondaryContainer: Color(0xFF3A2720),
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
      surfaceContainerHighest: Color(0xFF283A3E),
      onSurfaceVariant: AppColors.darkMutedText,
      outline: AppColors.darkLine,
      outlineVariant: Color(0xFF213134),
      shadow: Color(0x38000000),
      scrim: Color(0x7A000000),
      inverseSurface: AppColors.aharPaper,
      onInverseSurface: AppColors.inkText,
      inversePrimary: AppColors.seljukTeal,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.darkInkText,
      mutedText: AppColors.darkMutedText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.nightGround,
      fontFamily: bodyFontFamily,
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
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.darkLine, width: 1),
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.seljukTealDark,
          foregroundColor: AppColors.darkInkText,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkInkText,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          side: const BorderSide(color: AppColors.matteBrassDark, width: 1.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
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
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkAccent, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkLine,
        thickness: 1,
        space: 1,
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
