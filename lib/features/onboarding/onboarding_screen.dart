import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/brand_logo.dart';
import 'onboarding_controller.dart';

/// Kıssadan Öğren 3 adımlı sade ilk açılış (onboarding) ekranı:
/// Adım 1: Resmi "Açık Yaprak" logo ve sakin Aydınlık/Karanlık tema seçimi.
/// Adım 2: Kompakt konum izni + genişletilmiş 81 il şehir seçici.
/// Adım 3: Minimal bildirim tercihleri ve ana ekrana doğrudan geçiş.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final TextEditingController _citySearchController;

  @override
  void initState() {
    super.initState();
    _citySearchController = TextEditingController();
  }

  @override
  void dispose() {
    _citySearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingState state = ref.watch(onboardingControllerProvider);
    final OnboardingController controller =
        ref.read(onboardingControllerProvider.notifier);
    final ThemeMode currentTheme = ref.watch(themeModeProvider);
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
              ),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: switch (state.currentStep) {
                    0 => _Step1BrandAndTheme(
                        key: const ValueKey<String>('onboarding_step_1'),
                        currentTheme: currentTheme,
                        onSelectTheme: (ThemeMode mode) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(mode),
                      ),
                    1 => _Step2CityAndLocation(
                        key: const ValueKey<String>('onboarding_step_2'),
                        searchController: _citySearchController,
                        state: state,
                        onQueryChanged: controller.setCityQuery,
                        onSelectCity: controller.selectCity,
                        onRequestLocation:
                            controller.requestOptionalLocationPermission,
                      ),
                    _ => _Step3Notifications(
                        key: const ValueKey<String>('onboarding_step_3'),
                        state: state,
                        onToggleAll: controller.setNotificationsEnabled,
                        onTogglePrayer: controller.setPrayerAlertsEnabled,
                        onToggleDaily: controller.setDailyContentAlertsEnabled,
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
                        child: const Text('Geri'),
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
                                  ? 'Uygulamaya Başla'
                                  : 'Devam Et',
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
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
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
                  'Kıssadan Öğren',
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
                color: scheme.onSurfaceVariant,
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
                      ? scheme.primary
                      : scheme.outline.withValues(alpha: 0.45),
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

class _Step1BrandAndTheme extends StatelessWidget {
  const _Step1BrandAndTheme({
    super.key,
    required this.currentTheme,
    required this.onSelectTheme,
  });

  final ThemeMode currentTheme;
  final ValueChanged<ThemeMode> onSelectTheme;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 88,
              height: 88,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: scheme.outline),
              ),
              child: const BrandLogo(size: 52),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Hoş Geldiniz',
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Namaz vakitleri, kıble, zikirmatik ve günlük sahih okumalar için sade ve reklamsız bir alan.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            'Görünüm Teması',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ThemeOptionCard(
                  key: const ValueKey<String>('theme_option_light'),
                  title: 'Aydınlık',
                  subtitle: 'Krem ve adaçayı',
                  swatchBg: AppColors.sandCream,
                  swatchDot: AppColors.deepSage,
                  selected: currentTheme != ThemeMode.dark,
                  onTap: () => onSelectTheme(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeOptionCard(
                  key: const ValueKey<String>('theme_option_dark'),
                  title: 'Karanlık',
                  subtitle: 'Gece adaçayı',
                  swatchBg: AppColors.darkSurface,
                  swatchDot: AppColors.darkAccent,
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
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: swatchBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: swatchDot.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: swatchDot,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: scheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _Step2CityAndLocation extends StatelessWidget {
  const _Step2CityAndLocation({
    super.key,
    required this.searchController,
    required this.state,
    required this.onQueryChanged,
    required this.onSelectCity,
    required this.onRequestLocation,
  });

  final TextEditingController searchController;
  final OnboardingState state;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<TurkeyCity> onSelectCity;
  final VoidCallback onRequestLocation;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<TurkeyCity> filteredCities = filterTurkeyCities(state.cityQuery);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Şehrinizi Seçin',
                style: theme.textTheme.headlineMedium,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.mintGreen.withValues(alpha: 0.22),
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
        const SizedBox(height: 10),
        // Kompakt, tek satır isteğe bağlı konum çubuğu
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      'Konum alındı • ${state.selectedCity.name}',
                    LocationRequestOutcome.denied =>
                      'Konum kapalı • Listeden seçebilirsiniz',
                    LocationRequestOutcome.serviceDisabled =>
                      'GPS kapalı • Listeden seçebilirsiniz',
                    LocationRequestOutcome.idle =>
                      'GPS ile şehri otomatik bul (isteğe bağlı)',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const ValueKey<String>('onboarding_location_button'),
                onPressed:
                    state.isRequestingLocation ? null : onRequestLocation,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                child: state.isRequestingLocation
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        state.locationOutcome == LocationRequestOutcome.granted
                            ? 'Yenile'
                            : 'Konum Bul',
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 10),
        // Geniş ve ferah 81 il listesi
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
                  visualDensity: const VisualDensity(vertical: -1),
                  selected: isSelected,
                  selectedTileColor:
                      AppColors.mintGreen.withValues(alpha: 0.16),
                  leading: CircleAvatar(
                    radius: 15,
                    backgroundColor: isSelected
                        ? scheme.primary
                        : scheme.surfaceContainerHigh,
                    foregroundColor:
                        isSelected ? scheme.onPrimary : scheme.onSurface,
                    child: Text(
                      city.formattedPlate,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color:
                            isSelected ? scheme.onPrimary : scheme.onSurface,
                      ),
                    ),
                  ),
                  title: Text(
                    city.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: scheme.primary,
                        )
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

class _Step3Notifications extends StatelessWidget {
  const _Step3Notifications({
    super.key,
    required this.state,
    required this.onToggleAll,
    required this.onTogglePrayer,
    required this.onToggleDaily,
  });

  final OnboardingState state;
  final ValueChanged<bool> onToggleAll;
  final ValueChanged<bool> onTogglePrayer;
  final ValueChanged<bool> onToggleDaily;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            'Hatırlatmalar',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            '${state.selectedCity.name} için vakit ve günlük okuma bildirimlerini dilediğiniz gibi ayarlayın.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  key: const ValueKey<String>('notif_master_switch'),
                  title: Text(
                    'Bildirimleri Aç',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Çevrimdışı ve cihaz içi yerel planlama',
                    style: theme.textTheme.labelMedium,
                  ),
                  value: state.notificationsEnabled,
                  onChanged: onToggleAll,
                ),
                const Divider(),
                SwitchListTile(
                  key: const ValueKey<String>('notif_prayer_switch'),
                  title: Text(
                    'Namaz Vakti Hatırlatmaları',
                    style: theme.textTheme.bodyMedium,
                  ),
                  value: state.prayerAlertsEnabled,
                  onChanged: onTogglePrayer,
                ),
                const Divider(),
                SwitchListTile(
                  key: const ValueKey<String>('notif_daily_switch'),
                  title: Text(
                    'Günlük Ayet, Hadis ve Kıssa',
                    style: theme.textTheme.bodyMedium,
                  ),
                  value: state.dailyContentAlertsEnabled,
                  onChanged: onToggleDaily,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tercihleriniz yalnızca cihazınızda şifreli saklanır; reklam ve izleme yoktur.',
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
