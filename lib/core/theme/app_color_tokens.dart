import 'package:material_ui/material_ui.dart';

/// 5 göz yormayan, WCAG AA doğrulamalı renk paleti (her biri Aydınlık + Karanlık).
enum AppThemePalette {
  sageSlate(
    storageKey: 'sage_slate',
    l10nKey: 'themePaletteSageSlate',
  ),
  madinahGreen(
    storageKey: 'madinah_green',
    l10nKey: 'themePaletteMadinah',
  ),
  qudsSand(
    storageKey: 'quds_sand',
    l10nKey: 'themePaletteQuds',
  ),
  nightSapphire(
    storageKey: 'night_sapphire',
    l10nKey: 'themePaletteSapphire',
  ),
  minimalPaper(
    storageKey: 'minimal_paper',
    l10nKey: 'themePaletteMinimalPaper',
  );

  const AppThemePalette({
    required this.storageKey,
    required this.l10nKey,
  });

  final String storageKey;
  final String l10nKey;

  static AppThemePalette fromStorageKey(String? raw) {
    return switch (raw) {
      'madinah_green' => AppThemePalette.madinahGreen,
      'quds_sand' => AppThemePalette.qudsSand,
      'night_sapphire' => AppThemePalette.nightSapphire,
      'minimal_paper' => AppThemePalette.minimalPaper,
      _ => AppThemePalette.sageSlate,
    };
  }

  AppColorTokens tokensFor(Brightness brightness) {
    return brightness == Brightness.dark ? darkTokens : lightTokens;
  }

  AppColorTokens get lightTokens => switch (this) {
        AppThemePalette.sageSlate => const AppColorTokens(
            palette: AppThemePalette.sageSlate,
            bg: Color(0xFFF2F4F2),
            surface: Color(0xFFFAFBFA),
            surfaceElevated: Color(0xFFE9EFED),
            accentStart: Color(0xFF4F948A),
            accentEnd: Color(0xFF3E698C),
            textPrimary: Color(0xFF1E2A2E),
            textSecondary: Color(0xFF4E5E63),
            onAccent: Color(0xFFFAFBFA),
            mistStart: Color(0xFFDCEBE7),
            mistEnd: Color(0xFFDCE6F0),
          ),
        AppThemePalette.madinahGreen => const AppColorTokens(
            palette: AppThemePalette.madinahGreen,
            bg: Color(0xFFF3F4F0),
            surface: Color(0xFFFAFAF7),
            surfaceElevated: Color(0xFFEAECE6),
            accentStart: Color(0xFF3E6B5C),
            accentEnd: Color(0xFF2F544C),
            textPrimary: Color(0xFF1D2622),
            textSecondary: Color(0xFF4F5C56),
            onAccent: Color(0xFFFAFAF7),
            mistStart: Color(0xFFDDE7E1),
            mistEnd: Color(0xFFE4E7DF),
          ),
        AppThemePalette.qudsSand => const AppColorTokens(
            palette: AppThemePalette.qudsSand,
            bg: Color(0xFFF5F2EC),
            surface: Color(0xFFFCFBF8),
            surfaceElevated: Color(0xFFECE7DD),
            accentStart: Color(0xFF7B6349),
            accentEnd: Color(0xFF485D6E),
            textPrimary: Color(0xFF25221E),
            textSecondary: Color(0xFF5C564D),
            onAccent: Color(0xFFFCFBF8),
            mistStart: Color(0xFFEAE1D3),
            mistEnd: Color(0xFFDFE6EC),
          ),
        AppThemePalette.nightSapphire => const AppColorTokens(
            palette: AppThemePalette.nightSapphire,
            bg: Color(0xFFF0F3F7),
            surface: Color(0xFFFAFBFD),
            surfaceElevated: Color(0xFFE5EBF3),
            accentStart: Color(0xFF3B5B82),
            accentEnd: Color(0xFF4F6A8C),
            textPrimary: Color(0xFF1A2330),
            textSecondary: Color(0xFF4E5B6B),
            onAccent: Color(0xFFFAFBFD),
            mistStart: Color(0xFFDCE5F2),
            mistEnd: Color(0xFFE4E9F0),
          ),
        AppThemePalette.minimalPaper => const AppColorTokens(
            palette: AppThemePalette.minimalPaper,
            bg: Color(0xFFF4F4F2),
            surface: Color(0xFFFFFFFF),
            surfaceElevated: Color(0xFFEAEAE6),
            accentStart: Color(0xFF39444A),
            accentEnd: Color(0xFF556268),
            textPrimary: Color(0xFF1B2023),
            textSecondary: Color(0xFF535C61),
            onAccent: Color(0xFFFFFFFF),
            mistStart: Color(0xFFE6E7E4),
            mistEnd: Color(0xFFE3E6E8),
          ),
      };

  AppColorTokens get darkTokens => switch (this) {
        AppThemePalette.sageSlate => const AppColorTokens(
            palette: AppThemePalette.sageSlate,
            bg: Color(0xFF0D1317),
            surface: Color(0xFF151E24),
            surfaceElevated: Color(0xFF1D2931),
            accentStart: Color(0xFF4F948A),
            accentEnd: Color(0xFF3E698C),
            textPrimary: Color(0xFFECEEEB),
            textSecondary: Color(0xFF96A5A9),
            onAccent: Color(0xFFFAFBFA),
            mistStart: Color(0xFF1D3534),
            mistEnd: Color(0xFF1A2B38),
          ),
        AppThemePalette.madinahGreen => const AppColorTokens(
            palette: AppThemePalette.madinahGreen,
            bg: Color(0xFF0E1412),
            surface: Color(0xFF161F1C),
            surfaceElevated: Color(0xFF1E2A26),
            accentStart: Color(0xFF4A7D6C),
            accentEnd: Color(0xFF355E54),
            textPrimary: Color(0xFFECEEEB),
            textSecondary: Color(0xFF99A7A1),
            onAccent: Color(0xFFFAFAF7),
            mistStart: Color(0xFF1C302A),
            mistEnd: Color(0xFF1A2522),
          ),
        AppThemePalette.qudsSand => const AppColorTokens(
            palette: AppThemePalette.qudsSand,
            bg: Color(0xFF12110F),
            surface: Color(0xFF1B1A17),
            surfaceElevated: Color(0xFF25231F),
            accentStart: Color(0xFF8C7256),
            accentEnd: Color(0xFF4F687B),
            textPrimary: Color(0xFFF0ECE6),
            textSecondary: Color(0xFFA7A096),
            onAccent: Color(0xFFFCFBF8),
            mistStart: Color(0xFF2D261E),
            mistEnd: Color(0xFF1D2630),
          ),
        AppThemePalette.nightSapphire => const AppColorTokens(
            palette: AppThemePalette.nightSapphire,
            bg: Color(0xFF0C1118),
            surface: Color(0xFF141C27),
            surfaceElevated: Color(0xFF1C2736),
            accentStart: Color(0xFF4D74A3),
            accentEnd: Color(0xFF3A567C),
            textPrimary: Color(0xFFECEFF4),
            textSecondary: Color(0xFF97A4B5),
            onAccent: Color(0xFFFAFBFD),
            mistStart: Color(0xFF1A293D),
            mistEnd: Color(0xFF1D2533),
          ),
        AppThemePalette.minimalPaper => const AppColorTokens(
            palette: AppThemePalette.minimalPaper,
            bg: Color(0xFF101214),
            surface: Color(0xFF181B1E),
            surfaceElevated: Color(0xFF22262A),
            accentStart: Color(0xFF5D6B73),
            accentEnd: Color(0xFF435057),
            textPrimary: Color(0xFFEFEFEF),
            textSecondary: Color(0xFF9EA6AB),
            onAccent: Color(0xFFFFFFFF),
            mistStart: Color(0xFF202529),
            mistEnd: Color(0xFF1D2126),
          ),
      };
}

/// Merkezi renk token uzantısı (`ThemeExtension<AppColorTokens>`).
/// 5 temanın tüm bileşenlerde tutarlı ve WCAG AA uyumlu uygulanmasını sağlar.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.palette,
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.accentStart,
    required this.accentEnd,
    required this.textPrimary,
    required this.textSecondary,
    required this.onAccent,
    required this.mistStart,
    required this.mistEnd,
  });

  final AppThemePalette palette;
  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color accentStart;
  final Color accentEnd;
  final Color textPrimary;
  final Color textSecondary;
  final Color onAccent;
  final Color mistStart;
  final Color mistEnd;

  List<Color> get accentGradient => <Color>[accentStart, accentEnd];

  /// Komşu Bento ve alt alta dizili kartlar arasında %3–5 ton farkı sağlayan yüzey çifti.
  Color get cardSurfaceA => surface;

  Color get cardSurfaceB =>
      Color.lerp(surface, surfaceElevated, 0.52) ?? surfaceElevated;

  /// Kart üst kenarında sert çerçeve olmadan yumuşak cam/ışık yansıması.
  Color get cardTopHighlight => Color.lerp(surface, onAccent, 0.24) ?? surface;

  Color cardSurfaceForIndex(int index) =>
      index.isEven ? cardSurfaceA : cardSurfaceB;

  LinearGradient get primaryLinearGradient => LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: accentGradient,
      );

  static AppColorTokens of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens? ext = theme.extension<AppColorTokens>();
    if (ext != null) return ext;
    return AppThemePalette.sageSlate.tokensFor(theme.brightness);
  }

  @override
  AppColorTokens copyWith({
    AppThemePalette? palette,
    Color? bg,
    Color? surface,
    Color? surfaceElevated,
    Color? accentStart,
    Color? accentEnd,
    Color? textPrimary,
    Color? textSecondary,
    Color? onAccent,
    Color? mistStart,
    Color? mistEnd,
  }) {
    return AppColorTokens(
      palette: palette ?? this.palette,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      accentStart: accentStart ?? this.accentStart,
      accentEnd: accentEnd ?? this.accentEnd,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      onAccent: onAccent ?? this.onAccent,
      mistStart: mistStart ?? this.mistStart,
      mistEnd: mistEnd ?? this.mistEnd,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      palette: t < 0.5 ? palette : other.palette,
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated:
          Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
              surfaceElevated,
      accentStart: Color.lerp(accentStart, other.accentStart, t) ?? accentStart,
      accentEnd: Color.lerp(accentEnd, other.accentEnd, t) ?? accentEnd,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      mistStart: Color.lerp(mistStart, other.mistStart, t) ?? mistStart,
      mistEnd: Color.lerp(mistEnd, other.mistEnd, t) ?? mistEnd,
    );
  }
}
