import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../prayer_times/prayer_times_provider.dart';

enum _PreviewWidgetKind {
  prayer('prayer', 'widgetKindPrayer', Icons.schedule_rounded),
  strip('strip', 'widgetKindStrip', Icons.view_stream_rounded),
  editorial('editorial', 'widgetKindEditorial', Icons.auto_stories_rounded),
  tasbih('tasbih', 'widgetKindTasbih', Icons.grain_rounded);

  const _PreviewWidgetKind(this.nativeKey, this.l10nKey, this.icon);
  final String nativeKey;
  final String l10nKey;
  final IconData icon;
}

/// Uygulama içi Ana Ekran Widget Stüdyosu:
/// 4 farklı native Android widget'ı canlı önizleme, 4 tema, saydamlık (`%30–%100`),
/// köşe stili, Hicri tarih anahtarı ve tek dokunuşla "Tüm Widget'lara Uygula" / "Ana Ekrana Ekle".
class WidgetStudioScreen extends ConsumerStatefulWidget {
  const WidgetStudioScreen({super.key});

  @override
  ConsumerState<WidgetStudioScreen> createState() => _WidgetStudioScreenState();
}

class _WidgetStudioScreenState extends ConsumerState<WidgetStudioScreen> {
  _PreviewWidgetKind _selectedKind = _PreviewWidgetKind.prayer;
  int _editorialPreviewIndex = 0;
  int _tasbihPreviewCount = 12;

  ({Color bg, Color primary, Color secondary, Color accent, Color pillBg})
      _resolvePalette(WidgetThemePreset preset) {
    return switch (preset) {
      WidgetThemePreset.paper => (
          bg: const Color(0xFFF5F0E6),
          primary: const Color(0xFF182B2D),
          secondary: const Color(0xFF476264),
          accent: const Color(0xFF1D5B54),
          pillBg: const Color(0x1A163C40),
        ),
      WidgetThemePreset.night => (
          bg: const Color(0xFF101A1C),
          primary: const Color(0xFFECF4F2),
          secondary: const Color(0xFF9DBBB6),
          accent: const Color(0xFF7EC7BC),
          pillBg: const Color(0x28FFFFFF),
        ),
      WidgetThemePreset.glass => (
          bg: const Color(0xFF1C3236),
          primary: Colors.white,
          secondary: const Color(0xFFD5EAE6),
          accent: const Color(0xFF92DDD0),
          pillBg: const Color(0x30FFFFFF),
        ),
      WidgetThemePreset.sage => (
          bg: const Color(0xFF163C40),
          primary: const Color(0xFFF6FBF9),
          secondary: const Color(0xFFB4D6D0),
          accent: const Color(0xFF8CD8CB),
          pillBg: const Color(0x28FFFFFF),
        ),
    };
  }

  String _themeLabel(WidgetThemePreset preset, AppL10n l10n) {
    return switch (preset) {
      WidgetThemePreset.sage => l10n.t('widgetThemeSage'),
      WidgetThemePreset.paper => l10n.t('widgetThemePaper'),
      WidgetThemePreset.night => l10n.t('widgetThemeNight'),
      WidgetThemePreset.glass => l10n.t('widgetThemeGlass'),
    };
  }

  String _radiusLabel(WidgetRadiusPreset radius, AppL10n l10n) {
    return switch (radius) {
      WidgetRadiusPreset.soft => l10n.t('widgetRadiusSoft'),
      WidgetRadiusPreset.balanced => l10n.t('widgetRadiusBalanced'),
      WidgetRadiusPreset.sharp => l10n.t('widgetRadiusSharp'),
    };
  }

  Future<void> _applyStyle(AppL10n l10n) async {
    HapticFeedback.mediumImpact();
    await ref.read(widgetStudioProvider.notifier).applyToAllWidgets();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(l10n.t('widgetAppliedSnack')),
        ),
      );
  }

  Future<void> _pinSelectedWidget(AppL10n l10n) async {
    HapticFeedback.selectionClick();
    await ref.read(widgetStudioProvider.notifier).applyToAllWidgets();
    final bool pinned =
        await HomeWidgetService.requestPinWidget(_selectedKind.nativeKey);
    if (!mounted) return;
    if (!pinned) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text(l10n.t('widgetPinHintSnack')),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final WidgetStudioStyle style = ref.watch(widgetStudioProvider);
    final WidgetStudioController ctrl = ref.read(widgetStudioProvider.notifier);
    final String cityName = ref.watch(prayerTimesControllerProvider).city.name;

    final double effectiveAlpha = style.theme == WidgetThemePreset.glass
        ? (style.opacityPercent / 100.0).clamp(0.30, 0.78)
        : (style.opacityPercent / 100.0).clamp(0.30, 1.0);
    final palette = _resolvePalette(style.theme);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('widgetStudioTitle'))),
      body: AmbientGeometricBackdrop(
        patternOpacity: isDark ? 0.048 : 0.042,
        child: ListView(
          key: const ValueKey<String>('widget_studio_scroll'),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
          children: [
            // 1) 4 Widget Türü Seçici
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < _PreviewWidgetKind.values.length; i++) ...[
                    AppPillChip(
                      key: ValueKey<String>(
                        'widget_kind_${_PreviewWidgetKind.values[i].nativeKey}',
                      ),
                      label: l10n.t(_PreviewWidgetKind.values[i].l10nKey),
                      leadingIcon: _PreviewWidgetKind.values[i].icon,
                      selected: _selectedKind == _PreviewWidgetKind.values[i],
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _selectedKind = _PreviewWidgetKind.values[i],
                        );
                      },
                    ),
                    if (i < _PreviewWidgetKind.values.length - 1)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2) Canlı Telefon Duvar Kâğıdı Üzerinde Önizleme Sahnesi
            Container(
              key: const ValueKey<String>('widget_studio_live_stage'),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const <Color>[
                          Color(0xFF1A2A2D),
                          Color(0xFF284247),
                          Color(0xFF142124),
                        ]
                      : const <Color>[
                          Color(0xFFD7E5E1),
                          Color(0xFFC2D7D3),
                          Color(0xFFE6ECE8),
                        ],
                ),
                boxShadow: AppShadows.elevatedCard(theme.brightness),
              ),
              child: LayoutBuilder(
                builder: (BuildContext _, BoxConstraints constraints) {
                  final double finiteMaxW = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : 320.0;
                  final double targetW =
                      _selectedKind == _PreviewWidgetKind.tasbih
                          ? (finiteMaxW < 210.0 ? finiteMaxW : 210.0)
                          : finiteMaxW;
                  return Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: targetW,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.bg.withValues(alpha: effectiveAlpha),
                        borderRadius:
                            BorderRadius.circular(style.radius.radiusDp),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: _buildPreviewContent(
                        context,
                        cityName: cityName,
                        palette: palette,
                        style: style,
                        l10n: l10n,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // 3) 4 Tema Seçimi
            AppStandardCard(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('widgetThemeHeading'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (int i = 0; i < WidgetThemePreset.values.length; i++) ...[
                        Expanded(
                          child: _ThemeSwatchButton(
                            key: ValueKey<String>(
                              'widget_theme_${WidgetThemePreset.values[i].storageKey}',
                            ),
                            label: _themeLabel(
                              WidgetThemePreset.values[i],
                              l10n,
                            ),
                            swatchColor:
                                _resolvePalette(WidgetThemePreset.values[i]).bg,
                            accentColor:
                                _resolvePalette(WidgetThemePreset.values[i])
                                    .accent,
                            selected: style.theme == WidgetThemePreset.values[i],
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ctrl.setTheme(WidgetThemePreset.values[i]);
                            },
                          ),
                        ),
                        if (i < WidgetThemePreset.values.length - 1)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 4) Saydamlık + Köşe Stili + Hicri Tarih Kontrolleri
            AppStandardCard(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.t('widgetOpacityLabel'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '%${style.opacityPercent}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.sagePrimary,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    key: const ValueKey<String>('widget_opacity_slider'),
                    value: style.opacityPercent.toDouble(),
                    min: 30,
                    max: 100,
                    divisions: 14,
                    activeColor: AppColors.sagePrimary,
                    onChanged: (double v) => ctrl.setOpacity(v.round()),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.t('widgetRadiusLabel'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (int i = 0; i < WidgetRadiusPreset.values.length; i++) ...[
                        Expanded(
                          child: AppPillChip(
                            key: ValueKey<String>(
                              'widget_radius_${WidgetRadiusPreset.values[i].storageKey}',
                            ),
                            label: _radiusLabel(
                              WidgetRadiusPreset.values[i],
                              l10n,
                            ),
                            selected:
                                style.radius == WidgetRadiusPreset.values[i],
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ctrl.setRadius(WidgetRadiusPreset.values[i]);
                            },
                          ),
                        ),
                        if (i < WidgetRadiusPreset.values.length - 1)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.t('widgetShowHijriLabel'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        key: const ValueKey<String>('widget_hijri_switch'),
                        value: style.showHijri,
                        onChanged: ctrl.setShowHijri,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5) Ana Aksiyonlar
            FilledButton.icon(
              key: const ValueKey<String>('widget_studio_apply_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.sagePrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _applyStyle(l10n),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(l10n.t('widgetApplyAllBtn')),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              key: const ValueKey<String>('widget_studio_pin_btn'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _pinSelectedWidget(l10n),
              icon: const Icon(Icons.add_to_home_screen_rounded),
              label: Text(l10n.t('widgetPinBtn')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewContent(
    BuildContext context, {
    required String cityName,
    required ({
      Color bg,
      Color primary,
      Color secondary,
      Color accent,
      Color pillBg,
    }) palette,
    required WidgetStudioStyle style,
    required AppL10n l10n,
  }) {
    final ThemeData theme = Theme.of(context);
    switch (_selectedKind) {
      case _PreviewWidgetKind.prayer:
        const List<(String, String, bool)> slots = <(String, String, bool)>[
          ('İms', '05:48', false),
          ('Gün', '07:14', false),
          ('Öğl', '12:58', true),
          ('İkn', '15:36', false),
          ('Akş', '18:02', false),
          ('Yat', '19:26', false),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    style.showHijri ? '$cityName • 18 Cemâziyelâhir' : cityName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  l10n.t('widgetCountdownShort'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('prayerAsr'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '15:36',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.secondary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '01:42:18',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: palette.primary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (String lbl, String val, bool active) in slots)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: active
                            ? palette.accent.withValues(alpha: 0.24)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            lbl,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color:
                                  active ? palette.accent : palette.secondary,
                            ),
                          ),
                          Text(
                            val,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color:
                                  active ? palette.primary : palette.secondary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );

      case _PreviewWidgetKind.strip:
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$cityName • ${l10n.t('prayerAsr')} 15:36',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '01:42:18',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: palette.pillBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.t('exploreQuran'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.t('tabTasbih'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );

      case _PreviewWidgetKind.editorial:
        final List<(String, String, String)> items = <(String, String, String)>[
          (
            l10n.t('widgetEditorialHisse'),
            'Sabır, rüzgâr dinene kadar değil; kalbin sükûna erene kadar yürümektir.',
            'Kıssadan Öğren • Günün Seçkisi',
          ),
          (
            l10n.t('spiritualTabAyet'),
            'Şüphesiz güçlükle beraber bir kolaylık vardır.',
            'İnşirah Suresi, 94/5',
          ),
          (
            l10n.t('spiritualTabHadis'),
            'Ameller niyetlere göredir.',
            'Sahîh-i Buhârî, Bed’ü’l-Vahy, 1',
          ),
        ];
        final (String badge, String body, String src) =
            items[_editorialPreviewIndex % 3];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    badge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                      () => _editorialPreviewIndex =
                          (_editorialPreviewIndex + 1) % 3,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.pillBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.t('widgetCycleBtn'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.primary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              src,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );

      case _PreviewWidgetKind.tasbih:
        return Column(
          children: [
            Text(
              'Sübhanallah',
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _tasbihPreviewCount =
                      _tasbihPreviewCount >= 33 ? 1 : _tasbihPreviewCount + 1;
                });
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      '$_tasbihPreviewCount / 33',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: palette.primary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.t('widgetTapPlusOne'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: palette.pillBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${l10n.t('goodnessGardenCardTitle')} · 3/7',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
    }
  }
}

class _ThemeSwatchButton extends StatelessWidget {
  const _ThemeSwatchButton({
    super.key,
    required this.label,
    required this.swatchColor,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color swatchColor;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.sagePrimary.withValues(alpha: 0.16)
              : (isDark
                  ? AppColors.darkSoftSurface
                  : AppColors.lightSoftSurface),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: swatchColor,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: (selected ? AppColors.sagePrimary : Colors.black)
                        .withValues(alpha: selected ? 0.35 : 0.14),
                    blurRadius: selected ? 8 : 4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: selected
                  ? Icon(Icons.check_rounded, size: 16, color: accentColor)
                  : Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.sagePrimary : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
