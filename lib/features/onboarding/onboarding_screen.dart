import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/brand_logo.dart';
import 'onboarding_controller.dart';

/// 15 saniyelik üyeliksiz 3 adımlı kişiselleştirilmiş karşılama (Onboarding):
/// (1) Dil Seçimi (TR · EN · DE · AR — Arapçada anlık RTL) & Tema
/// (2) "Sana nasıl hitap edelim?" (isteğe bağlı isim, atlanabilir, sunucuya gitmez)
/// (3) Konum (GPS / 81 İl) & Bildirim İzni
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _citySearchController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _citySearchController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _citySearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingState state = ref.watch(onboardingControllerProvider);
    final OnboardingController controller =
        ref.read(onboardingControllerProvider.notifier);
    final ThemeMode currentTheme = ref.watch(themeModeProvider);
    final AppLanguage currentLang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(currentLang);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StepProgressHeader(
                currentStep: state.currentStep,
                totalSteps: 3,
                brandTitle: l10n.t('appName'),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: switch (state.currentStep) {
                    0 => _Step1LanguageAndTheme(
                        key: const ValueKey<String>('onboarding_step_1'),
                        l10n: l10n,
                        currentLang: currentLang,
                        currentTheme: currentTheme,
                        onSelectLanguage: (AppLanguage lang) => ref
                            .read(appLanguageProvider.notifier)
                            .setLanguage(lang),
                        onSelectTheme: (ThemeMode mode) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(mode),
                      ),
                    1 => _Step2PersonalName(
                        key: const ValueKey<String>('onboarding_step_2'),
                        l10n: l10n,
                        nameController: _nameController,
                        onNameChanged: controller.setDisplayName,
                        onSkip: controller.skipDisplayName,
                      ),
                    _ => _Step3LocationAndNotifications(
                        key: const ValueKey<String>('onboarding_step_3'),
                        l10n: l10n,
                        searchController: _citySearchController,
                        state: state,
                        onQueryChanged: controller.setCityQuery,
                        onSelectCity: controller.selectCity,
                        onRequestLocation:
                            controller.requestOptionalLocationPermission,
                        onToggleAll: controller.setNotificationsEnabled,
                      ),
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (state.currentStep > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey<String>('onboarding_back_button'),
                        onPressed:
                            state.isSubmitting ? null : controller.previousStep,
                        child: Text(l10n.t('onboardingBack')),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: ValueKey<String>(
                        state.currentStep == 2
                            ? 'onboarding_complete_button'
                            : 'onboarding_next_button',
                      ),
                      onPressed: state.isSubmitting
                          ? null
                          : () {
                              if (state.currentStep < 2) {
                                controller.nextStep();
                              } else {
                                controller.completeOnboarding();
                              }
                            },
                      child: state.isSubmitting
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : Text(
                              state.currentStep == 2
                                  ? l10n.t('onboardingStart')
                                  : l10n.t('onboardingContinue'),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgressHeader extends StatelessWidget {
  const _StepProgressHeader({
    required this.currentStep,
    required this.totalSteps,
    required this.brandTitle,
  });

  final int currentStep;
  final int totalSteps;
  final String brandTitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color copper = theme.brightness == Brightness.dark
        ? AppColors.dawnCopperDark
        : AppColors.dawnCopper;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandLogo(size: 22),
                const SizedBox(width: 8),
                Text(
                  brandTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontFamily: AppTheme.displayFontFamily,
                  ),
                ),
              ],
            ),
            Text(
              '${currentStep + 1} / $totalSteps',
              style: theme.textTheme.labelMedium?.copyWith(
                color: copper,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: List<Widget>.generate(totalSteps, (int index) {
            final bool isActive = index <= currentStep;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                margin: EdgeInsets.only(right: index < totalSteps - 1 ? 6 : 0),
                decoration: BoxDecoration(
                  color: isActive
                      ? copper
                      : scheme.outline.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _Step1LanguageAndTheme extends StatelessWidget {
  const _Step1LanguageAndTheme({
    super.key,
    required this.l10n,
    required this.currentLang,
    required this.currentTheme,
    required this.onSelectLanguage,
    required this.onSelectTheme,
  });

  final AppL10n l10n;
  final AppLanguage currentLang;
  final ThemeMode currentTheme;
  final ValueChanged<AppLanguage> onSelectLanguage;
  final ValueChanged<ThemeMode> onSelectTheme;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Center(
            child: Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.matteBrass, width: 1.1),
              ),
              child: const BrandLogo(size: 38),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.t('onboardingWelcome'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.t('onboardingChooseLang'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          // 4 Dil Seçici (TR · EN · DE · AR) — sabit kompakt yükseklik
          for (int row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (int col = 0; col < 2; col++) ...[
                  Expanded(
                    child: Builder(
                      builder: (BuildContext context) {
                        final AppLanguage lang =
                            AppLanguage.values[row * 2 + col];
                        return InkWell(
                          key: ValueKey<String>('onboarding_lang_${lang.code}'),
                          onTap: () => onSelectLanguage(lang),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: currentLang == lang
                                  ? scheme.primary.withValues(alpha: 0.10)
                                  : scheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: currentLang == lang
                                    ? scheme.primary
                                    : scheme.outline,
                                width: currentLang == lang ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: currentLang == lang
                                        ? scheme.primary
                                        : scheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    lang.shortCode,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: currentLang == lang
                                          ? scheme.onPrimary
                                          : scheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    lang.nativeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (col == 0) const SizedBox(width: 10),
                ],
              ],
            ),
            if (row == 0) const SizedBox(height: 8),
          ],
          const SizedBox(height: 14),
          Text('Görünüm Teması', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ThemeOptionCard(
                  key: const ValueKey<String>('theme_option_light'),
                  title: 'Aydınlık',
                  subtitle: 'Aharlı kâğıt',
                  swatchBg: AppColors.aharPaper,
                  swatchDot: AppColors.seljukTeal,
                  selected: currentTheme != ThemeMode.dark,
                  onTap: () => onSelectTheme(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ThemeOptionCard(
                  key: const ValueKey<String>('theme_option_dark'),
                  title: 'Karanlık',
                  subtitle: 'Gece petrolü',
                  swatchBg: AppColors.nightGround,
                  swatchDot: AppColors.seljukTealDark,
                  selected: currentTheme == ThemeMode.dark,
                  onTap: () => onSelectTheme(ThemeMode.dark),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step2PersonalName extends StatelessWidget {
  const _Step2PersonalName({
    super.key,
    required this.l10n,
    required this.nameController,
    required this.onNameChanged,
    required this.onSkip,
  });

  final AppL10n l10n;
  final TextEditingController nameController;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 22),
          Icon(
            Icons.wb_twilight_rounded,
            size: 46,
            color: theme.brightness == Brightness.dark
                ? AppColors.dawnCopperDark
                : AppColors.dawnCopper,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.t('onboardingNameQuestion'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            l10n.t('onboardingNameNote'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          TextField(
            key: const ValueKey<String>('onboarding_name_field'),
            controller: nameController,
            onChanged: onNameChanged,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: l10n.t('onboardingNameHint'),
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey<String>('onboarding_skip_name_button'),
              onPressed: onSkip,
              child: Text(l10n.t('onboardingSkip')),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outline),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Üyelik ve şifre gerekmez. Tüm ilerlemeleriniz yalnızca bu cihazda yerel saklanır.',
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step3LocationAndNotifications extends StatelessWidget {
  const _Step3LocationAndNotifications({
    super.key,
    required this.l10n,
    required this.searchController,
    required this.state,
    required this.onQueryChanged,
    required this.onSelectCity,
    required this.onRequestLocation,
    required this.onToggleAll,
  });

  final AppL10n l10n;
  final TextEditingController searchController;
  final OnboardingState state;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<TurkeyCity> onSelectCity;
  final VoidCallback onRequestLocation;
  final ValueChanged<bool> onToggleAll;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<TurkeyCity> filteredCities = filterTurkeyCities(state.cityQuery);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.t('onboardingCityTitle'),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${state.selectedCity.formattedPlate} ${state.selectedCity.name}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Kompakt GPS + Bildirim çubuğu
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            children: [
              Icon(Icons.my_location_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  switch (state.locationOutcome) {
                    LocationRequestOutcome.granted =>
                      'GPS alındı • ${state.selectedCity.name}',
                    LocationRequestOutcome.denied => 'Manuel şehir seçimi aktif',
                    LocationRequestOutcome.serviceDisabled =>
                      'GPS kapalı • Listeden seçin',
                    LocationRequestOutcome.idle => 'GPS ile şehri bul',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey<String>('onboarding_location_button'),
                onPressed: state.isRequestingLocation ? null : onRequestLocation,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: state.isRequestingLocation
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Konum Bul'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Card(
          child: SwitchListTile(
            key: const ValueKey<String>('notif_master_switch'),
            dense: true,
            title: Text(
              'Vakit & Hatırlatma Bildirimleri',
              style: theme.textTheme.labelLarge,
            ),
            value: state.notificationsEnabled,
            onChanged: onToggleAll,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey<String>('city_search_field'),
          controller: searchController,
          onChanged: onQueryChanged,
          decoration: const InputDecoration(
            isDense: true,
            hintText: '81 il içinde ara (ör. İstanbul, Ankara, 06)...',
            prefixIcon: Icon(Icons.search_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Card(
            child: ListView.separated(
              key: const ValueKey<String>('turkey_cities_list'),
              itemCount: filteredCities.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (BuildContext context, int index) {
                final TurkeyCity city = filteredCities[index];
                final bool isSelected =
                    city.plateCode == state.selectedCity.plateCode;
                return ListTile(
                  key: ValueKey<String>('city_item_${city.plateCode}'),
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -2),
                  selected: isSelected,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: isSelected
                        ? scheme.primary
                        : scheme.surfaceContainerHigh,
                    foregroundColor:
                        isSelected ? scheme.onPrimary : scheme.onSurface,
                    child: Text(
                      city.formattedPlate,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isSelected ? scheme.onPrimary : scheme.onSurface,
                      ),
                    ),
                  ),
                  title: Text(city.name, style: theme.textTheme.bodyMedium),
                  trailing: isSelected
                      ? Icon(Icons.check_circle_rounded,
                          size: 19, color: scheme.primary)
                      : null,
                  onTap: () => onSelectCity(city),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.swatchBg,
    required this.swatchDot,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color swatchBg;
  final Color swatchDot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: swatchBg,
                shape: BoxShape.circle,
                border: Border.all(color: swatchDot.withValues(alpha: 0.5)),
              ),
              child: Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: swatchDot,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.labelLarge),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
