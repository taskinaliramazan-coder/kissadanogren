import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/pattern_painters.dart';
import 'onboarding_controller.dart';

/// Referans tasarıma uygun, tek çerçevesiz buzlu cam kurulum kartlı
/// ve tam 4 dilli / RTL uyumlu Giriş (Onboarding) ekranı.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _openCityPicker(
    TurkeyCity current,
    OnboardingController controller,
  ) async {
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: current,
        searchFieldKey: const ValueKey<String>('city_search_field'),
        itemKeyPrefix: 'city_item_',
      ),
    );
    if (picked != null && mounted) {
      HapticFeedback.selectionClick();
      controller.selectCity(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingState state = ref.watch(onboardingControllerProvider);
    final OnboardingController controller =
        ref.read(onboardingControllerProvider.notifier);
    final ThemeMode currentTheme = ref.watch(themeModeProvider);
    final AppLanguage currentLang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(currentLang);
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final bool effectiveDark = currentTheme == ThemeMode.dark ||
        (currentTheme == ThemeMode.system && isDark);

    return Scaffold(
      body: AmbientGeometricBackdrop(
        key: const ValueKey<String>('onboarding_ambient_backdrop'),
        patternOpacity: isDark ? 0.055 : 0.048,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 22),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 40).clamp(0.0, 2000.0),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── ÜST BÖLÜM: Güçlü Mimari Adaçayı-Gece Mavisi Amblem + Başlık ──
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 18),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 148,
                              height: 148,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Yumuşak atmosferik hâle
                                  Container(
                                    width: 148,
                                    height: 148,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: <Color>[
                                          AppColors.sagePrimary.withValues(
                                            alpha: isDark ? 0.42 : 0.30,
                                          ),
                                          AppColors.slateBluePrimary.withValues(
                                            alpha: isDark ? 0.18 : 0.12,
                                          ),
                                          Colors.transparent,
                                        ],
                                        stops: const <double>[0.0, 0.54, 1.0],
                                      ),
                                    ),
                                  ),
                                  // Yeni uygulama ikonu ile birebir uyumlu heykelsi squircle amblem
                                  Container(
                                    width: 102,
                                    height: 102,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: const Color(0xFF142A3B)
                                              .withValues(
                                            alpha: isDark ? 0.56 : 0.24,
                                          ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 14),
                                        ),
                                        BoxShadow(
                                          color: AppColors.sagePrimary
                                              .withValues(
                                            alpha: isDark ? 0.28 : 0.18,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(28),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.asset(
                                            'assets/icon/app_logo.png',
                                            key: const ValueKey<String>(
                                              'onboarding_brand_logo',
                                            ),
                                            fit: BoxFit.cover,
                                            filterQuality: FilterQuality.high,
                                            errorBuilder: (_, _, _) => Container(
                                              decoration: const BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: <Color>[
                                                    Color(0xFF2F766E),
                                                    Color(0xFF12283A),
                                                  ],
                                                ),
                                              ),
                                              alignment: Alignment.center,
                                              child: const BrandLogo(
                                                size: 62,
                                                forceOnDark: true,
                                              ),
                                            ),
                                          ),
                                          IgnorePointer(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(28),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: <Color>[
                                                    Colors.white.withValues(
                                                      alpha: 0.16,
                                                    ),
                                                    Colors.transparent,
                                                    Colors.black.withValues(
                                                      alpha: 0.10,
                                                    ),
                                                  ],
                                                  stops: const <double>[
                                                    0.0,
                                                    0.42,
                                                    1.0,
                                                  ],
                                                ),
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
                            const SizedBox(height: 16),
                            Text(
                              l10n.t('appName'),
                              key: const ValueKey<String>(
                                'onboarding_header_brand',
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontFamily: currentLang.isRtl
                                    ? AppTheme.arabicUiFontFamily
                                    : AppTheme.bodyFontFamily,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: currentLang.isRtl ? 0 : -0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.t('onboardingPeacefulStart'),
                              key: const ValueKey<String>(
                                'onboarding_subtitle_text',
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : AppColors.lightMutedText,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── MERKEZ: Tek Çerçevesiz Buzlu Cam Kurulum Kartı ──
                      AppFrostedSurface(
                        key: const ValueKey<String>('onboarding_setup_card'),
                        borderRadius: 26,
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                        shadows: AppShadows.heroCard(theme.brightness),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1) Dil: TR | EN | DE | AR
                            _OnboardingFieldLabel(
                              label: l10n.t('onboardingLangLabel'),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.nightGround
                                        .withValues(alpha: 0.65)
                                    : AppColors.lightSoftSurface,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  for (final AppLanguage lang
                                      in AppLanguage.values)
                                    Expanded(
                                      child: _GradientSegmentButton(
                                        key: ValueKey<String>(
                                          'onboarding_lang_${lang.code}',
                                        ),
                                        label: lang.shortCode,
                                        selected: currentLang == lang,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          ref
                                              .read(
                                                appLanguageProvider.notifier,
                                              )
                                              .setLanguage(lang);
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 2) Tema: Aydınlık | Karanlık
                            _OnboardingFieldLabel(
                              label: l10n.t('onboardingThemeLabel'),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.nightGround
                                        .withValues(alpha: 0.65)
                                    : AppColors.lightSoftSurface,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _GradientSegmentButton(
                                      key: const ValueKey<String>(
                                        'theme_option_light',
                                      ),
                                      label: l10n.t('themeLight'),
                                      icon: Icons.wb_sunny_outlined,
                                      selected: !effectiveDark,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        ref
                                            .read(themeModeProvider.notifier)
                                            .setThemeMode(ThemeMode.light);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: _GradientSegmentButton(
                                      key: const ValueKey<String>(
                                        'theme_option_dark',
                                      ),
                                      label: l10n.t('themeDark'),
                                      icon: Icons.nights_stay_outlined,
                                      selected: effectiveDark,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        ref
                                            .read(themeModeProvider.notifier)
                                            .setThemeMode(ThemeMode.dark);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 3) Şehir (+ tek dokunuş konum alma)
                            _OnboardingFieldLabel(
                              label: l10n.t('onboardingCityLabel'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: AppTactileScale(
                                    key: const ValueKey<String>(
                                      'onboarding_city_selector',
                                    ),
                                    borderRadius: 15,
                                    onTap: () => _openCityPicker(
                                      state.selectedCity,
                                      controller,
                                    ),
                                    child: Container(
                                      height: 48,
                                      padding:
                                          const EdgeInsetsDirectional.fromSTEB(
                                        14,
                                        0,
                                        12,
                                        0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSoftSurface
                                            : AppColors.lightSoftSurface,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_outlined,
                                            size: 18,
                                            color: isDark
                                                ? AppColors.sageHighlight
                                                : AppColors.sagePrimary,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              state.selectedCity.name,
                                              key: const ValueKey<String>(
                                                'onboarding_selected_city_text',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 20,
                                            color: isDark
                                                ? AppColors.darkMutedText
                                                : AppColors.lightMutedText,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Tooltip(
                                  message: l10n.t('onboardingUseLocation'),
                                  child: AppTactileScale(
                                    key: const ValueKey<String>(
                                      'onboarding_location_button',
                                    ),
                                    borderRadius: 15,
                                    onTap: state.isRequestingLocation
                                        ? null
                                        : controller
                                            .requestOptionalLocationPermission,
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSoftSurface
                                            : AppColors.lightSoftSurface,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      alignment: Alignment.center,
                                      child: state.isRequestingLocation
                                          ? SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: isDark
                                                    ? AppColors.sageHighlight
                                                    : AppColors.sagePrimary,
                                              ),
                                            )
                                          : Icon(
                                              Icons.my_location_rounded,
                                              size: 20,
                                              color: isDark
                                                  ? AppColors.sageHighlight
                                                  : AppColors.sagePrimary,
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // 4) İsim (isteğe bağlı, yerel)
                            _OnboardingFieldLabel(
                              label: l10n.t('onboardingNameLabel'),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const ValueKey<String>(
                                'onboarding_name_field',
                              ),
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              onChanged: controller.setDisplayName,
                              onSubmitted: (_) {
                                if (!state.isSubmitting) {
                                  controller.completeOnboarding();
                                }
                              },
                              decoration: InputDecoration(
                                hintText: l10n.t('onboardingNamePlaceholder'),
                                prefixIcon: Icon(
                                  Icons.person_outline_rounded,
                                  size: 20,
                                  color: isDark
                                      ? AppColors.sageHighlight
                                      : AppColors.sagePrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── ALT: Tam Genişlikte `Başla →` Hap Butonu ──
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: AppTactileScale(
                          key: const ValueKey<String>(
                            'onboarding_complete_button',
                          ),
                          borderRadius: 999,
                          pressedScale: 0.98,
                          onTap: state.isSubmitting
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  controller.completeOnboarding();
                                },
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: AlignmentDirectional.centerStart,
                                end: AlignmentDirectional.centerEnd,
                                colors: AppColors.primaryGradient,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.sagePrimary.withValues(
                                    alpha: isDark ? 0.34 : 0.28,
                                  ),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: state.isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.3,
                                      color: AppColors.cardSurface,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          l10n.t('onboardingStartShort'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            color: AppColors.cardSurface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 20,
                                        color: AppColors.cardSurface,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OnboardingFieldLabel extends StatelessWidget {
  const _OnboardingFieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelMedium?.copyWith(
        color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _GradientSegmentButton extends StatelessWidget {
  const _GradientSegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 12,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: AppColors.primaryGradient,
                )
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? AppColors.cardSurface
                      : (isDark
                          ? AppColors.darkMutedText
                          : AppColors.lightMutedText),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? AppColors.cardSurface
                      : (isDark ? AppColors.darkInkText : AppColors.inkText),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
