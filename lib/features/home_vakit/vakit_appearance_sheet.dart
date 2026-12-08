import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';

/// `Aa` Canlı Alt Kontrol Çekmecesi:
/// - Ekranın yalnızca alt ~%38–42'sinde açılır, arka planı karartmaz (`alpha: 0.06`).
/// - Üstteki gerçek Takvim Yaprağı ve Saat %100 görünür kalır ve canlı güncellenir.
/// - Boyut (4), Kalınlık (2), Takvim Yaprağı Stili (5), Saat Stili (5),
///   Yüksek İşçilikli İslami Desen (6) ve Renk Teması (5) tek kompakt panelde.
Future<void> showVakitAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.06),
    builder: (_) => const _VakitAppearanceSheetContent(),
  );
}

/// Hem `Aa` Paneli hem `Ayarlar` ekranında paylaşılan 5'li Renk Teması seçicisi.
class ThemePalettePickerGrid extends ConsumerWidget {
  const ThemePalettePickerGrid({
    super.key,
    this.keyPrefix = 'aa_theme_palette_',
    this.horizontalScroll = false,
  });

  final String keyPrefix;
  final bool horizontalScroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppThemePalette selectedPalette = ref.watch(
      appAppearanceProvider.select((AppAppearanceState s) => s.themePalette),
    );
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final AppColorTokens activeTokens = AppColorTokens.of(context);

    if (horizontalScroll) {
      return SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: AppThemePalette.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 7),
          itemBuilder: (BuildContext context, int i) {
            final AppThemePalette palette = AppThemePalette.values[i];
            return _ThemePaletteChip(
              key: ValueKey<String>('$keyPrefix${palette.storageKey}'),
              palette: palette,
              label: l10n.t(palette.l10nKey),
              selected: selectedPalette == palette,
              maxWidth: 165,
              brightness: brightness,
              activeTokens: activeTokens,
              compact: true,
              onTap: () {
                HapticFeedback.selectionClick();
                ref
                    .read(appAppearanceProvider.notifier)
                    .setThemePalette(palette);
              },
            );
          },
        ),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final AppThemePalette palette in AppThemePalette.values)
              _ThemePaletteChip(
                key: ValueKey<String>('$keyPrefix${palette.storageKey}'),
                palette: palette,
                label: l10n.t(palette.l10nKey),
                selected: selectedPalette == palette,
                maxWidth: constraints.maxWidth,
                brightness: brightness,
                activeTokens: activeTokens,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(appAppearanceProvider.notifier)
                      .setThemePalette(palette);
                },
              ),
          ],
        );
      },
    );
  }
}

class _ThemePaletteChip extends StatelessWidget {
  const _ThemePaletteChip({
    super.key,
    required this.palette,
    required this.label,
    required this.selected,
    required this.maxWidth,
    required this.brightness,
    required this.activeTokens,
    required this.onTap,
    this.compact = false,
  });

  final AppThemePalette palette;
  final String label;
  final bool selected;
  final double maxWidth;
  final Brightness brightness;
  final AppColorTokens activeTokens;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens preview = palette.tokensFor(brightness);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 15,
        pressedScale: 0.96,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 11,
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            gradient: selected ? preview.primaryLinearGradient : null,
            color: selected ? null : activeTokens.surfaceElevated,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: compact ? 16 : 20,
                height: compact ? 16 : 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: preview.primaryLinearGradient,
                  border: Border.all(
                    color: selected
                        ? preview.onAccent.withValues(alpha: 0.85)
                        : activeTokens.surface,
                    width: 1.8,
                  ),
                ),
                alignment: Alignment.center,
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: compact ? 9 : 11,
                        color: preview.onAccent,
                      )
                    : null,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected
                        ? preview.onAccent
                        : activeTokens.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VakitAppearanceSheetContent extends ConsumerWidget {
  const _VakitAppearanceSheetContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppAppearanceState appearance = ref.watch(appAppearanceProvider);
    final AppAppearanceNotifier notifier =
        ref.read(appAppearanceProvider.notifier);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final double screenH = MediaQuery.sizeOf(context).height;
    // Alt ~%38–42 canlı kontrol çekmecesi — üstteki saat ve takvim %100 görünür kalır.
    final double maxHeight = (screenH * 0.42).clamp(285.0, 385.0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        key: const ValueKey<String>('vakit_aa_sheet'),
        decoration: BoxDecoration(
          color: tokens.surface.withValues(alpha: isDark ? 0.96 : 0.98),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.sheetRadius),
          ),
          boxShadow: AppShadows.heroCard(theme.brightness),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // İnce tutamaç + Kompakt Başlık + Normal/Kalın + Kapat
                Center(
                  child: Container(
                    width: 34,
                    height: 3.5,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: tokens.textSecondary.withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.t('aaSheetTitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.t('aaLivePreviewHint'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Kompakt Normal / Kalın anahtarı
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MiniWeightToggle(
                            key: const ValueKey<String>('aa_weight_normal'),
                            label: l10n.t('aaWeightNormal'),
                            selected: !appearance.clockBold,
                            bold: false,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.setClockBold(false);
                            },
                          ),
                          _MiniWeightToggle(
                            key: const ValueKey<String>('aa_weight_bold'),
                            label: l10n.t('aaWeightBold'),
                            selected: appearance.clockBold,
                            bold: true,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.setClockBold(true);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: l10n.t('close'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Kompakt kaydırılabilir canlı kontrol şeritleri
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1) Saat Boyutu (Küçük · Orta · Büyük · Dev) — tek satırda tam görünür
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: tokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Row(
                            children: [
                              for (final VakitClockSize size
                                  in VakitClockSize.values)
                                Expanded(
                                  child: _SheetPillChoice(
                                    key: ValueKey<String>(
                                      'aa_size_${size.storageKey}',
                                    ),
                                    label: l10n.t(size.l10nKey),
                                    selected: appearance.clockSize == size,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      notifier.setClockSize(size);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 2) 6 İslami Arka Plan Deseni (2×3 ultra kompakt canlı önizleme — 6'sı da anında görünür!)
                        _SectionMicroLabel(
                          title: l10n.t('aaBgPatternTitle'),
                          tokens: tokens,
                        ),
                        const SizedBox(height: 4),
                        for (int row = 0; row < 2; row++) ...[
                          Row(
                            children: [
                              for (int col = 0; col < 3; col++) ...[
                                Expanded(
                                  child: _CompactPatternChip(
                                    key: ValueKey<String>(
                                      'aa_bg_${AppBackgroundPattern.values[row * 3 + col].storageKey}',
                                    ),
                                    pattern: AppBackgroundPattern
                                        .values[row * 3 + col],
                                    title: l10n.t(
                                      AppBackgroundPattern
                                          .values[row * 3 + col].l10nKey,
                                    ),
                                    selected: appearance.backgroundPattern ==
                                        AppBackgroundPattern
                                            .values[row * 3 + col],
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      notifier.setBackgroundPattern(
                                        AppBackgroundPattern
                                            .values[row * 3 + col],
                                      );
                                    },
                                  ),
                                ),
                                if (col < 2) const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          if (row == 0) const SizedBox(height: 5),
                        ],
                        const SizedBox(height: 8),

                        // 3) 5 Şık Takvim Yaprağı Stili (yatay kaydırılabilir)
                        _SectionMicroLabel(
                          title: l10n.t('aaCalendarStyleTitle'),
                          tokens: tokens,
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 32,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: VakitCardSurface.values.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (BuildContext context, int i) {
                              final VakitCardSurface surface =
                                  VakitCardSurface.values[i];
                              return _CompactChoicePill(
                                key: ValueKey<String>(
                                  'aa_card_surface_${surface.storageKey}',
                                ),
                                label: l10n.t(surface.l10nKey),
                                selected: appearance.cardSurface == surface,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  notifier.setCardSurface(surface);
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 4) 5 Özgün Saat Stili (yatay kaydırılabilir)
                        _SectionMicroLabel(
                          title: l10n.t('aaClockStyleTitle'),
                          tokens: tokens,
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 32,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: VakitClockStyle.values.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (BuildContext context, int i) {
                              final VakitClockStyle style =
                                  VakitClockStyle.values[i];
                              return _CompactChoicePill(
                                key: ValueKey<String>(
                                  'aa_clock_style_${style.storageKey}',
                                ),
                                label: l10n.t(style.l10nKey),
                                selected: appearance.clockStyle == style,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  notifier.setClockStyle(style);
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 5) 5 Göz Yormayan Renk Teması (yatay kaydırılabilir)
                        _SectionMicroLabel(
                          title: l10n.t('themePaletteTitle'),
                          tokens: tokens,
                        ),
                        const SizedBox(height: 4),
                        const ThemePalettePickerGrid(
                          keyPrefix: 'aa_theme_palette_',
                          horizontalScroll: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionMicroLabel extends StatelessWidget {
  const _SectionMicroLabel({
    required this.title,
    required this.tokens,
  });

  final String title;
  final AppColorTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: tokens.textSecondary,
          ),
    );
  }
}

class _MiniWeightToggle extends StatelessWidget {
  const _MiniWeightToggle({
    super.key,
    required this.label,
    required this.selected,
    required this.bold,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool bold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens tokens = AppColorTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          gradient: selected ? tokens.primaryLinearGradient : null,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: selected ? tokens.onAccent : tokens.textPrimary,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}

class _CompactChoicePill extends StatelessWidget {
  const _CompactChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    return AppTactileScale(
      onTap: onTap,
      borderRadius: 12,
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? tokens.primaryLinearGradient : null,
          color: selected ? null : tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected ? tokens.onAccent : tokens.textPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SheetPillChoice extends StatelessWidget {
  const _SheetPillChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    return AppTactileScale(
      onTap: onTap,
      borderRadius: 10,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: selected ? tokens.primaryLinearGradient : null,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected ? tokens.onAccent : tokens.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactPatternChip extends StatelessWidget {
  const _CompactPatternChip({
    super.key,
    required this.pattern,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final AppBackgroundPattern pattern;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 12,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          gradient: selected ? tokens.primaryLinearGradient : null,
          color: selected ? null : tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: SizedBox(
                width: 24,
                height: 24,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: tokens.bg),
                    buildAmbientPatternOverlay(
                      pattern: pattern,
                      lineColor: isDark ? tokens.textPrimary : tokens.accentEnd,
                      accentColor: tokens.accentStart,
                      opacity: 0.06,
                      showArcs: false,
                      cellSize: 24,
                      isDarkOverride: isDark,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: selected ? tokens.onAccent : tokens.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
