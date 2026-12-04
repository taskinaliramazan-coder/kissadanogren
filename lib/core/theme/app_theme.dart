import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Kıssadan Öğren pastel renk paleti (Faz 1 Teknik Şartnamesi).
/// Parlak veya neon yeşil tonlar kesinlikle kullanılmaz.
abstract final class AppColors {
  // Aydınlık & ortak pastel tokenlar
  static const Color mintGreen = Color(0xFF84B8A0); // Nane Yeşili
  static const Color sage = Color(0xFF5B8A72); // Adaçayı
  static const Color deepSage = Color(0xFF275345); // Koyu Adaçayı
  static const Color sandCream = Color(0xFFF3EFE5); // Kum / Krem
  static const Color lightCream = Color(0xFFFCFBF7); // Açık Krem

  // Mat şampanya altını vurgu katmanı (tezhip & takvim çerçeveleri)
  static const Color champagneGold = Color(0xFFC9A86A);
  static const Color champagneGoldLight = Color(0xFFE2C891);
  static const Color champagneGoldDeep = Color(0xFF8C6B32);

  // Aydınlık yardımcı tokenlar (WCAG AA >= 4.5:1)
  static const Color lightMutedText = Color(0xFF3A5F52);
  static const Color lightBorder = Color(0xFFD6DDD7);
  static const Color lightSoftSurface = Color(0xFFE9E4D8);
  static const Color lightError = Color(0xFF9F3E2F);

  // Karanlık mod pastel tokenları
  static const Color darkSurface = Color(0xFF141D1A); // Koyu Zemin
  static const Color darkCard = Color(0xFF1D2A26); // Koyu Kart
  static const Color darkAccent = Color(0xFF84B8A0); // Koyu Vurgu
  static const Color darkText = Color(0xFFF3EFE5); // Koyu Metin
  static const Color darkBorder = Color(0xFF2E4039); // Koyu Sınır

  // Karanlık yardımcı tokenlar (WCAG AA >= 4.5:1)
  static const Color darkMutedText = Color(0xFFC2D1C8);
  static const Color darkSoftSurface = Color(0xFF24342F);
  static const Color darkError = Color(0xFFE7A192);

  /// Tasarım sisteminde izin verilen tüm ana palet tokenları.
  static const List<Color> corePalette = <Color>[
    mintGreen,
    sage,
    deepSage,
    sandCream,
    lightCream,
    darkSurface,
    darkCard,
    darkAccent,
    darkText,
    darkBorder,
  ];
}

/// WCAG 2.1 kontrast ve pastel doğrulama yardımcıları.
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

/// Katmanlı yumuşak derinlik gölgeleri (aydınlık & karanlık mod uyumlu).
abstract final class AppShadows {
  static List<BoxShadow> softCard(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const <BoxShadow>[
        BoxShadow(
          color: Color(0x38080F0D),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ];
    }
    return const <BoxShadow>[
      BoxShadow(
        color: Color(0x10275345),
        blurRadius: 18,
        offset: Offset(0, 7),
      ),
      BoxShadow(
        color: Color(0x0A8C6B32),
        blurRadius: 6,
        offset: Offset(0, 2),
      ),
    ];
  }
}

/// Kıssadan Öğren Aydınlık ve Karanlık pastel tema fabrikası.
abstract final class AppTheme {
  static const String displayFontFamily = 'Lora';
  static const String bodyFontFamily = 'Plus Jakarta Sans';
  static const String arabicFontFamily = 'Amiri';

  /// Gövde metinlerinde minimum 15sp kuralını garanti eden zarif tipografi ölçeği.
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
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.2,
        color: primaryText,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 20,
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
        height: 1.58,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.52,
        color: primaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.46,
        color: mutedText,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: mutedText,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: mutedText,
      ),
    );
  }

  /// Aydınlık mod (Kum/Krem zemin, Açık Krem kart, Koyu Adaçayı vurgu ve metin).
  static ThemeData get lightTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.deepSage,
      onPrimary: AppColors.lightCream,
      primaryContainer: AppColors.mintGreen,
      onPrimaryContainer: AppColors.darkSurface,
      secondary: AppColors.sage,
      onSecondary: AppColors.lightCream,
      secondaryContainer: AppColors.lightSoftSurface,
      onSecondaryContainer: AppColors.deepSage,
      tertiary: AppColors.mintGreen,
      onTertiary: AppColors.darkSurface,
      error: AppColors.lightError,
      onError: AppColors.lightCream,
      surface: AppColors.sandCream,
      onSurface: AppColors.deepSage,
      surfaceContainerLowest: AppColors.lightCream,
      surfaceContainerLow: AppColors.lightCream,
      surfaceContainer: AppColors.sandCream,
      surfaceContainerHigh: AppColors.lightSoftSurface,
      surfaceContainerHighest: Color(0xFFE1DBCE),
      onSurfaceVariant: AppColors.lightMutedText,
      outline: AppColors.lightBorder,
      outlineVariant: Color(0xFFE3E7E1),
      shadow: Color(0x14275345),
      scrim: Color(0x52141D1A),
      inverseSurface: AppColors.darkSurface,
      onInverseSurface: AppColors.darkText,
      inversePrimary: AppColors.mintGreen,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.deepSage,
      mutedText: AppColors.lightMutedText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.sandCream,
      fontFamily: bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.sandCream,
        foregroundColor: AppColors.deepSage,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.deepSage),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightCream,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightCream,
        selectedItemColor: AppColors.deepSage,
        unselectedItemColor: AppColors.lightMutedText,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.deepSage,
        ),
        unselectedLabelStyle: textTheme.labelSmall?.copyWith(
          color: AppColors.lightMutedText,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.deepSage,
          foregroundColor: AppColors.lightCream,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.deepSage,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.sage, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightCream,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.lightMutedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.deepSage, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.lightCream;
          }
          return AppColors.deepSage;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.deepSage;
          }
          return AppColors.lightSoftSurface;
        }),
      ),
    );
  }

  /// Karanlık mod (Koyu Zemin, Koyu Kart, Nane Yeşili vurgu, Kum/Krem metin).
  static ThemeData get darkTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkAccent,
      onPrimary: AppColors.darkSurface,
      primaryContainer: AppColors.deepSage,
      onPrimaryContainer: AppColors.darkText,
      secondary: AppColors.sage,
      onSecondary: AppColors.lightCream,
      secondaryContainer: AppColors.darkSoftSurface,
      onSecondaryContainer: AppColors.darkText,
      tertiary: AppColors.mintGreen,
      onTertiary: AppColors.darkSurface,
      error: AppColors.darkError,
      onError: AppColors.darkSurface,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      surfaceContainerLowest: AppColors.darkSurface,
      surfaceContainerLow: AppColors.darkCard,
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHigh: AppColors.darkSoftSurface,
      surfaceContainerHighest: Color(0xFF2B3D37),
      onSurfaceVariant: AppColors.darkMutedText,
      outline: AppColors.darkBorder,
      outlineVariant: Color(0xFF24342E),
      shadow: Color(0x40000000),
      scrim: Color(0x80000000),
      inverseSurface: AppColors.sandCream,
      onInverseSurface: AppColors.deepSage,
      inversePrimary: AppColors.deepSage,
    );

    final TextTheme textTheme = _buildTextTheme(
      primaryText: AppColors.darkText,
      mutedText: AppColors.darkMutedText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkSurface,
      fontFamily: bodyFontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.darkText),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkCard,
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
          backgroundColor: AppColors.darkAccent,
          foregroundColor: AppColors.darkSurface,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkText,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.darkBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCard,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkMutedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkAccent, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.darkSurface;
          }
          return AppColors.darkText;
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
