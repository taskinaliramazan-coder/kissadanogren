import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../mosques/nearby_mosques_view.dart';
import 'qibla_compass_view.dart';
import 'qibla_provider.dart';

enum QiblaMosquesSection {
  qibla,
  mosques,
}

/// Kıble sekmesinin alt görünümünü (`Kıble Pusulası` / `Yakındaki Camiler`) yönetir.
class QiblaSectionNotifier extends Notifier<QiblaMosquesSection> {
  @override
  QiblaMosquesSection build() => QiblaMosquesSection.qibla;

  void select(QiblaMosquesSection section) {
    state = section;
  }
}

final qiblaSectionProvider =
    NotifierProvider<QiblaSectionNotifier, QiblaMosquesSection>(
  QiblaSectionNotifier.new,
);

/// Takma ad: şartnamedeki `QiblaScreen` doğrudan bu ekrana işaret eder.
typedef QiblaScreen = QiblaMosquesTab;

/// Referans Kıble & Yakındaki Camiler ekranı:
/// - Üstte başlık (`Kıble`) + sağda dokunulabilir şehir çipi
/// - Altında 2 sekmeli buzlu cam hap (`Kıble Pusulası` | `Yakındaki Camiler`)
/// - Her iki alt sekmede de alt menüde yalnızca merkezdeki `Kıble` aktif kalır.
class QiblaMosquesTab extends ConsumerWidget {
  const QiblaMosquesTab({
    super.key,
    this.showHeader = true,
  });

  /// Kıble ibadet ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

  final bool showHeader;

  Future<void> _openCityPicker(BuildContext context, WidgetRef ref) async {
    final TurkeyCity currentCity = ref.read(selectedCityProvider);
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: currentCity,
        searchFieldKey: const ValueKey<String>('qibla_city_search_field'),
        itemKeyPrefix: 'qibla_city_item_',
      ),
    );
    if (picked != null) {
      await ref.read(selectedCityProvider.notifier).selectCity(picked);
      ref.read(qiblaControllerProvider.notifier).clearLocationAlert();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final QiblaMosquesSection section = ref.watch(qiblaSectionProvider);
    final TurkeyCity city = ref.watch(selectedCityProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTheme.pageHorizontalPadding,
              10,
              AppTheme.pageHorizontalPadding,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('tabQibla'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                AppTactileScale(
                  key: const ValueKey<String>('qibla_header_city_chip'),
                  borderRadius: 99,
                  pressedScale: 0.94,
                  onTap: () => _openCityPicker(context, ref),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSoftSurface.withValues(alpha: 0.88)
                          : AppColors.cardSurface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          section == QiblaMosquesSection.qibla
                              ? Icons.location_on_rounded
                              : Icons.near_me_rounded,
                          size: 16,
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.sagePrimary,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 132),
                          child: Text(
                            city.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

        // 2 Sekmeli Buzlu Cam Hap (`Kıble Pusulası` | `Yakındaki Camiler`)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            2,
            AppTheme.pageHorizontalPadding,
            8,
          ),
          child: Container(
            key: const ValueKey<String>('qibla_mosques_segmented'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSoftSurface.withValues(alpha: 0.82)
                  : AppColors.lightSoftSurface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(26),
              boxShadow: AppShadows.softCard(brightness),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _QiblaPillTab(
                    key: const ValueKey<String>('qibla_tab_compass'),
                    label: l10n.t('qiblaCompassTab'),
                    selected: section == QiblaMosquesSection.qibla,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(qiblaSectionProvider.notifier)
                          .select(QiblaMosquesSection.qibla);
                    },
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _QiblaPillTab(
                    key: const ValueKey<String>('qibla_tab_mosques'),
                    label: l10n.t('nearbyMosquesTab'),
                    selected: section == QiblaMosquesSection.mosques,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(qiblaSectionProvider.notifier)
                          .select(QiblaMosquesSection.mosques);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: section == QiblaMosquesSection.qibla
              ? const QiblaCompassView()
              : const NearbyMosquesView(),
        ),
      ],
    );
  }
}

class _QiblaPillTab extends StatelessWidget {
  const _QiblaPillTab({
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
    final bool isDark = theme.brightness == Brightness.dark;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 22,
        pressedScale: 0.97,
        enableHaptic: false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: AppColors.primaryGradient,
                  )
                : null,
            borderRadius: BorderRadius.circular(22),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected
                    ? AppColors.cardSurface
                    : (isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
