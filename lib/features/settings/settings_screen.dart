import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/audio/narration_audio_service.dart';
import '../../core/config/app_constants.dart';
import '../../core/constants/turkey_cities.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/notifications/spark_fcm_service.dart';
import '../../core/security/secure_prefs.dart';
import '../../core/services/prayer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../admin/admin_audit_screen.dart';
import '../daily_content/daily_content_provider.dart';
import '../favorites/favorites_provider.dart';
import '../home_vakit/vakit_appearance_sheet.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../tasbih/tasbih_controller.dart';
import '../tools/backup_service.dart';
import '../widgets_studio/widget_studio_screen.dart';

/// Ayarlar ekranı harici bağlantı ve sistem ayarları başlatıcısı (testte mocklanabilir).
abstract interface class SettingsExternalLauncher {
  Future<bool> openPrivacyPolicy();
  Future<bool> openFeedbackEmail();
  Future<bool> openSystemSettings();
}

/// Üretimde `url_launcher` ve `DeviceLocationService` kullanan varsayılan başlatıcı.
class PlatformSettingsExternalLauncher implements SettingsExternalLauncher {
  PlatformSettingsExternalLauncher(this._locationService);

  static const String privacyPolicyUrl =
      'https://taskinaliramazan-coder.github.io/kissadanogren/privacy.html';
  static const String feedbackEmailDisplay = 'kissadaogren@gmail.com';
  static const String feedbackEmailAddress = 'kissadaogren@gmail.com';

  final DeviceLocationService _locationService;

  @override
  Future<bool> openPrivacyPolicy() async {
    try {
      final Uri uri = Uri.parse(privacyPolicyUrl);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openFeedbackEmail() async {
    try {
      final Uri uri = Uri(
        scheme: 'mailto',
        path: feedbackEmailAddress,
        queryParameters: const <String, String>{
          'subject': 'Kıssadan Öğren — Geri Bildirim',
        },
      );
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openSystemSettings() => _locationService.openAppSettings();
}

final settingsExternalLauncherProvider = Provider<SettingsExternalLauncher>(
  (ref) => PlatformSettingsExternalLauncher(
    ref.watch(deviceLocationServiceProvider),
  ),
);

/// Ayarlar ekranı (Faz 3):
/// - Aydınlık / Karanlık pastel tema geçişi (anlık + kalıcı)
/// - 3 kademeli erişilebilirlik yazı boyutu (Normal / Büyük / Çok Büyük) + canlı önizleme
/// - Türkiye 81 il şehir değiştirme (namaz vakitleri ve kıble ile senkron)
/// - Çevrimdışı önbellek ve arşiv özeti
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openCityPicker(
    BuildContext context,
    WidgetRef ref,
    TurkeyCity currentCity,
  ) async {
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: currentCity,
        searchFieldKey: const ValueKey<String>('settings_city_search_field'),
        itemKeyPrefix: 'settings_city_item_',
      ),
    );
    if (picked != null && context.mounted) {
      await ref.read(selectedCityProvider.notifier).selectCity(picked);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(duration: const Duration(seconds: 2), 
            content: Text('Şehir ${picked.name} olarak güncellendi'),
          ),
        );
    }
  }

  Future<void> _openPrivacyPolicy(BuildContext context, WidgetRef ref) async {
    final bool opened =
        await ref.read(settingsExternalLauncherProvider).openPrivacyPolicy();
    if (!opened && context.mounted) {
      await Clipboard.setData(
        const ClipboardData(
          text: PlatformSettingsExternalLauncher.privacyPolicyUrl,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(duration: Duration(seconds: 2), 
            content: Text(
              'Gizlilik Politikası bağlantısı panoya kopyalandı.',
            ),
          ),
        );
    }
  }

  Future<void> _openFeedbackEmail(BuildContext context, WidgetRef ref) async {
    final bool opened =
        await ref.read(settingsExternalLauncherProvider).openFeedbackEmail();
    if (!opened && context.mounted) {
      await Clipboard.setData(
        const ClipboardData(
          text: PlatformSettingsExternalLauncher.feedbackEmailAddress,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(duration: Duration(seconds: 2), 
            content: Text(
              'Geri bildirim adresi (kissadaogren@gmail.com) panoya kopyalandı.',
            ),
          ),
        );
    }
  }

  Future<void> _openBackupDialog(BuildContext context, WidgetRef ref) async {
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    final TextEditingController importCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.t('settingsBackupDialogTitle')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.t('settingsBackupDialogDesc')),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final String json = await ref
                        .read(localBackupServiceProvider)
                        .exportBackupJson();
                    await Clipboard.setData(ClipboardData(text: json));
                    if (!dialogContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(l10n.t('settingsBackupCopied')),
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: Text(l10n.t('settingsBackupExportBtn')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: importCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: l10n.t('settingsBackupPasteHint'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.t('close')),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final int count = await ref
                      .read(localBackupServiceProvider)
                      .importBackupJson(importCtrl.text);
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text('$count kayıt geri yüklendi'),
                      ),
                    );
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text(l10n.t('settingsBackupInvalid')),
                      ),
                    );
                }
              },
              child: Text(l10n.t('settingsBackupImportBtn')),
            ),
          ],
        );
      },
    );
    importCtrl.dispose();
  }

  Future<void> _confirmAndResetLocalData(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Yerel Verileri Sıfırla'),
          content: const Text(
            'Zikirmatik sayaçlarınız, favorileriniz, çevrimdışı önbellekler ve bildirim tercihleriniz cihazınızdan kalıcı olarak silinecektir. Devam etmek istiyor musunuz?',
          ),
          actions: [
            TextButton(
              key: const ValueKey<String>('settings_reset_cancel_button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              key: const ValueKey<String>('settings_reset_confirm_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Evet, Sıfırla'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(localNotificationGatewayProvider)
          .cancelAllPrayerNotifications();
    } catch (_) {
      // Kısıtlı ortamda sessizce devam eder.
    }
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.clearAllLocalData();
    } catch (_) {
      // Test ortamında DB override edilmemişse sessizce geçer.
    }
    try {
      await ref
          .read(narrationAudioControllerProvider.notifier)
          .clearDownloadedCache();
    } catch (_) {
      // Kısıtlı ortamda sessizce devam eder.
    }
    try {
      final SecurePrefs prefs = ref.read(securePrefsProvider);
      await prefs.clearAll();
      await prefs.setOnboardingCompleted(true);
    } catch (_) {
      // Kısıtlı ortamda sessizce geçer.
    }

    await ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
    await ref.read(textScaleProvider.notifier).setTextScale(AppTextScale.normal);
    await ref.read(selectedCityProvider.notifier).selectCity(kDefaultTurkeyCity);
    await ref
        .read(notificationCenterProvider.notifier)
        .setMasterEnabled(false);

    ref.invalidate(favoritesControllerProvider);
    ref.invalidate(tasbihControllerProvider);
    ref.invalidate(dailyContentControllerProvider);
    ref.invalidate(prayerTimesControllerProvider);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(duration: Duration(seconds: 2), 
          content: Text('Tüm yerel veriler cihazınızdan sıfırlandı'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);
    final AppTextScale textScale = ref.watch(textScaleProvider);
    final TurkeyCity selectedCity = ref.watch(selectedCityProvider);
    final DailyContentState dailyState =
        ref.watch(dailyContentControllerProvider);
    final FavoritesState favoritesState =
        ref.watch(favoritesControllerProvider);
    final NotificationCenterState notifState =
        ref.watch(notificationCenterProvider);
    final AppLanguage appLanguage = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(appLanguage);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('settingsTitle'))),
      body: ListView(
        key: const ValueKey<String>('settings_list'),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          // 1) Görünüm Teması (Aydınlık / Karanlık)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Görünüm Teması', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Göz yormayan aydınlık mermer ve karanlık gece temaları arasında anında geçiş yapın.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      key: const ValueKey<String>('settings_theme_segmented'),
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Aydınlık'),
                          ),
                          icon: Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Karanlık'),
                          ),
                          icon: Icon(Icons.dark_mode_outlined),
                        ),
                      ],
                      selected: <ThemeMode>{
                        mode == ThemeMode.dark
                            ? ThemeMode.dark
                            : ThemeMode.light,
                      },
                      onSelectionChanged: (Set<ThemeMode> selected) {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(selected.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2) 3 Kademeli Yazı Boyutu
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Yazı Boyutu', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Okuma konforunuza göre 3 kademeli metin ölçeğini seçebilirsiniz.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (int i = 0; i < AppTextScale.values.length; i++) ...[
                        Expanded(
                          child: _FontScaleOptionButton(
                            key: ValueKey<String>(
                              'settings_font_scale_${AppTextScale.values[i].storageKey}',
                            ),
                            scale: AppTextScale.values[i],
                            selected: textScale == AppTextScale.values[i],
                            onTap: () => ref
                                .read(textScaleProvider.notifier)
                                .setTextScale(AppTextScale.values[i]),
                          ),
                        ),
                        if (i < AppTextScale.values.length - 1)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    key: const ValueKey<String>('settings_font_preview_box'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Önizleme • ${textScale.label}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'İnşirah Suresi, 5 (Diyanet Meali)',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2b) 5 Göz Yormayan Renk Teması
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('themePaletteTitle'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.t('themePaletteSubtitle'),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  const ThemePalettePickerGrid(
                    keyPrefix: 'settings_palette_',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2.5) 4 Dil (TR·EN·DE·AR), Hitap İsmi & Hicri ±1 Gün (Anlık Değişim)
          _ProfileLanguageHijriCard(
            currentLang: ref.watch(appLanguageProvider),
            displayName: ref.watch(userDisplayNameProvider),
            hijriOffset: ref.watch(hijriOffsetDaysProvider),
            onSelectLanguage: (AppLanguage l) =>
                ref.read(appLanguageProvider.notifier).setLanguage(l),
            onChangeName: (String name) =>
                ref.read(userDisplayNameProvider.notifier).setDisplayName(name),
            onChangeHijriOffset: (int offset) =>
                ref.read(hijriOffsetDaysProvider.notifier).setOffset(offset),
          ),
          const SizedBox(height: 16),

          // 2b) Ana Ekran Widget Stüdyosu (4'lü Android Widget Paketi)
          Card(
            child: InkWell(
              key: const ValueKey<String>('settings_widget_studio_tile'),
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WidgetStudioScreen(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.sagePrimary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.widgets_outlined,
                        color: AppColors.sagePrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('widgetStudioTitle'),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.t('widgetStudioSubtitle'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3) Şehir Değiştirme (81 İl)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Şehir ve Vakit Konumu',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Seçtiğiniz il, Namaz Vakitleri ve Kıble Pusulası için anında güncellenir.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mintGreen.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            selectedCity.formattedPlate,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedCity.name,
                                key: const ValueKey<String>(
                                  'settings_selected_city_name',
                                ),
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                l10n.t('settingsCityCalcMethod'),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>(
                        'settings_change_city_button',
                      ),
                      onPressed: () =>
                          _openCityPicker(context, ref, selectedCity),
                      icon: const Icon(Icons.location_city_rounded),
                      label: const Text('Şehri Değiştir'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 4) Çevrimdışı Yerel Namaz Vakti Bildirimleri (Faz 4)
          _LocalPrayerNotificationsCard(
            cityName: selectedCity.name,
            state: notifState,
            onToggleMaster: (bool v) => ref
                .read(notificationCenterProvider.notifier)
                .setMasterEnabled(v),
            onTogglePrayerAlerts: (bool v) => ref
                .read(notificationCenterProvider.notifier)
                .setPrayerAlertsEnabled(v),
            onTogglePrayer: (PrayerName p) => ref
                .read(notificationCenterProvider.notifier)
                .togglePrayer(p),
            onSelectLeadMinutes: (int m) => ref
                .read(notificationCenterProvider.notifier)
                .setLeadMinutes(m),
            onToggleSound: (bool v) => ref
                .read(notificationCenterProvider.notifier)
                .setSoundEnabled(v),
            onToggleVibration: (bool v) => ref
                .read(notificationCenterProvider.notifier)
                .setVibrationEnabled(v),
            onOpenSystemSettings: () => ref
                .read(settingsExternalLauncherProvider)
                .openSystemSettings(),
            onRetryPermission: () => ref
                .read(notificationCenterProvider.notifier)
                .syncAll(requestPermissionIfNeeded: true),
            onSendTest: () async {
              await ref
                  .read(notificationCenterProvider.notifier)
                  .sendTestNotification();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(duration: const Duration(seconds: 2), 
                    content: Text(
                      '${selectedCity.name} için test bildirimi gönderildi',
                    ),
                  ),
                );
            },
          ),
          const SizedBox(height: 16),

          // 5) Duyuru ve Hatırlatma Tercihleri
          _SparkFcmTopicsCard(
            state: notifState,
            l10n: l10n,
            onToggleTopic: (SparkFcmTopic topic) => ref
                .read(notificationCenterProvider.notifier)
                .toggleFcmTopic(topic),
          ),
          const SizedBox(height: 16),

          // 5b) Android 14+ Bildirim & Ezan Sağlığı
          _NotificationHealthCard(
            key: const ValueKey<String>('settings_notification_health_card'),
            l10n: l10n,
            permissionGranted: notifState.permissionGranted,
            hasScheduledAlarms: notifState.scheduledCount > 0,
            masterEnabled: notifState.preferences.masterEnabled,
            onOpenSystemSettings: () => ref
                .read(settingsExternalLauncherProvider)
                .openSystemSettings(),
          ),
          const SizedBox(height: 16),

          // 5c) Namaz Vakti Hesaplama Yöntemi (Türkiye varsayılanı: Diyanet)
          _PrayerMethodCard(
            key: const ValueKey<String>('settings_prayer_method_card'),
            l10n: l10n,
            selected: ref.watch(prayerCalculationMethodProvider),
            onSelected: (PrayerCalculationMethod m) => ref
                .read(prayerCalculationMethodProvider.notifier)
                .setMethod(m),
          ),
          const SizedBox(height: 16),

          // 6) Çevrimdışı Önbellek ve Güvenlik Özeti
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Çevrimdışı Arşiv ve Güvenlik',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.auto_stories_outlined,
                    label: 'Önbellekteki Günlük İçerik',
                    value:
                        '${dailyState.bundle?.cachedDateKeys.length ?? 0} gün',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.bookmark_outline_rounded,
                    label: 'Kayıtlı Favorilerim',
                    value: '${favoritesState.items.length} kayıt',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.notifications_active_outlined,
                    label: 'Planlı Yerel Vakit Bildirimi',
                    value: '${notifState.scheduledCount} bildirim',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.https_outlined,
                    label: l10n.t('settingsNetworkSecurityLabel'),
                    value: l10n.t('settingsNetworkSecurityValue'),
                  ),
                  const SizedBox(height: 8),
                  const _InfoRow(
                    icon: Icons.verified_user_outlined,
                    label: 'Gizlilik',
                    value: 'Reklamsız ve yerel depolama',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 7) Hakkında, Gizlilik, KVKK ve Yerel Veri Yönetimi
          Card(
            key: const ValueKey<String>('settings_legal_and_data_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                  child: Text(
                    'Gizlilik, Yasal ve Veri Yönetimi',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                ListTile(
                  key: const ValueKey<String>('settings_privacy_policy_tile'),
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: scheme.primary,
                  ),
                  title: Text(
                    'Gizlilik Politikası ve KVKK',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    'Veri işleme ilkelerimizi ve KVKK haklarınızı inceleyin.',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openPrivacyPolicy(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey<String>('settings_feedback_email_tile'),
                  leading: Icon(
                    Icons.mail_outline_rounded,
                    color: scheme.primary,
                  ),
                  title: Text(
                    'Geri Bildirim Gönder',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    PlatformSettingsExternalLauncher.feedbackEmailDisplay,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openFeedbackEmail(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey<String>('settings_licenses_tile'),
                  leading: Icon(
                    Icons.description_outlined,
                    color: scheme.primary,
                  ),
                  title: Text(
                    'Açık Kaynak Lisansları',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    'Kullanılan açık kaynak kütüphane lisanslarını görüntüleyin.',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.brandName,
                    applicationVersion: AppConstants.appVersion,
                    applicationLegalese:
                        'Ücretsiz, gizlilik odaklı ve sahih kaynaklı İslami yaşam uygulaması.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey<String>('settings_backup_export_tile'),
                  leading: Icon(
                    Icons.backup_outlined,
                    color: scheme.primary,
                  ),
                  title: Text(
                    l10n.t('settingsBackupTitle'),
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    l10n.t('settingsBackupSubtitle'),
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openBackupDialog(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey<String>('settings_community_tile'),
                  leading: Icon(
                    Icons.play_circle_outline_rounded,
                    color: AppColors.dawnCopper,
                  ),
                  title: Text(
                    'YouTube & Instagram • Kıssadan Öğren',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    'Haftalık yeni kıssa videoları ve topluluk paylaşımları',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () async {
                    try {
                      await launchUrl(
                        Uri.parse(AppConstants.youtubeChannelUrl),
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (_) {}
                  },
                ),
                const Divider(height: 1),
                Consumer(
                  builder: (BuildContext ctx, WidgetRef tileRef, _) {
                    final NarrationPlaybackState narr =
                        tileRef.watch(narrationAudioControllerProvider);
                    final String mbLabel =
                        NarrationAudioService.formatMegabytes(narr.cachedBytes);
                    return ListTile(
                      key: const ValueKey<String>(
                        'settings_clear_narration_cache_tile',
                      ),
                      leading: Icon(
                        Icons.cleaning_services_outlined,
                        color: scheme.primary,
                      ),
                      title: Text(
                        '${l10n.t('narrationClearCacheTitle')} ($mbLabel MB)',
                        style: theme.textTheme.bodyLarge,
                      ),
                      subtitle: Text(
                        narr.cachedBytes > 0
                            ? '${l10n.t('narrationStorageSectionTitle')} · ${narr.cachedItemIds.length}'
                            : l10n.t('narrationClearCacheEmpty'),
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final int hadBytes = narr.cachedBytes;
                        await tileRef
                            .read(narrationAudioControllerProvider.notifier)
                            .clearDownloadedCache();
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              hadBytes > 0
                                  ? l10n.t('narrationClearCacheDone')
                                  : l10n.t('narrationClearCacheEmpty'),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey<String>('settings_reset_local_data_tile'),
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: scheme.error,
                  ),
                  title: Text(
                    'Yerel Verileri Sıfırla',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Zikirmatik, favoriler ve önbelleği cihazınızdan temizleyin.',
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: () => _confirmAndResetLocalData(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _SettingsVersionFooter(),
        ],
      ),
    );
  }
}

class _SettingsVersionFooter extends StatefulWidget {
  const _SettingsVersionFooter();

  @override
  State<_SettingsVersionFooter> createState() => _SettingsVersionFooterState();
}

class _SettingsVersionFooterState extends State<_SettingsVersionFooter> {
  static const int _requiredTaps = 7;
  int _tapCount = 0;
  DateTime? _lastTap;

  void _onTapVersion() {
    final DateTime now = DateTime.now();
    if (_lastTap == null || now.difference(_lastTap!).inSeconds > 4) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTap = now;
    if (_tapCount >= _requiredTaps) {
      _tapCount = 0;
      _lastTap = null;
      AdminAuditScreen.promptAndOpen(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Center(
      child: GestureDetector(
        key: const ValueKey<String>('settings_version_tap_target'),
        behavior: HitTestBehavior.opaque,
        onTap: _onTapVersion,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            '${AppConstants.brandName} · v${AppConstants.appVersion}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: isDark
                  ? AppColors.darkMutedText
                  : AppColors.lightMutedText,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }
}

class _LocalPrayerNotificationsCard extends StatelessWidget {
  const _LocalPrayerNotificationsCard({
    required this.cityName,
    required this.state,
    required this.onToggleMaster,
    required this.onTogglePrayerAlerts,
    required this.onTogglePrayer,
    required this.onSelectLeadMinutes,
    required this.onToggleSound,
    required this.onToggleVibration,
    required this.onOpenSystemSettings,
    required this.onRetryPermission,
    required this.onSendTest,
  });

  final String cityName;
  final NotificationCenterState state;
  final ValueChanged<bool> onToggleMaster;
  final ValueChanged<bool> onTogglePrayerAlerts;
  final ValueChanged<PrayerName> onTogglePrayer;
  final ValueChanged<int> onSelectLeadMinutes;
  final ValueChanged<bool> onToggleSound;
  final ValueChanged<bool> onToggleVibration;
  final VoidCallback onOpenSystemSettings;
  final VoidCallback onRetryPermission;
  final VoidCallback onSendTest;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PrayerNotificationPreferences prefs = state.preferences;

    return Card(
      key: const ValueKey<String>('settings_local_notifications_card'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Namaz Vakti Bildirimleri',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'İnternet olmadan yerel vakit önbelleğinden ($cityName) cihazda planlanır.',
              style: theme.textTheme.bodySmall,
            ),
            if (!state.permissionGranted) ...[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey<String>('settings_notif_permission_warning'),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.error),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bildirim izni kapalı. Namaz vakti hatırlatmalarını alabilmek için sistem ayarlarından bildirim iznini açabilirsiniz.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'settings_notif_open_settings_button',
                          ),
                          onPressed: onOpenSystemSettings,
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const Text('Ayarlara Git'),
                        ),
                        FilledButton.icon(
                          key: const ValueKey<String>(
                            'settings_notif_retry_permission_button',
                          ),
                          onPressed: onRetryPermission,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            SwitchListTile(
              key: const ValueKey<String>('settings_notif_master_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Tüm Bildirimler',
                style: theme.textTheme.bodyLarge,
              ),
              subtitle: Text(
                'Yerel vakit ve konu bildirimlerini tek tuşla yönetin.',
                style: theme.textTheme.bodySmall,
              ),
              value: prefs.masterEnabled,
              onChanged: onToggleMaster,
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const ValueKey<String>('settings_notif_prayer_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Çevrimdışı Vakit Hatırlatmaları',
                style: theme.textTheme.bodyLarge,
              ),
              subtitle: Text(
                prefs.shouldScheduleLocalPrayers
                    ? '${state.scheduledCount} yaklaşan vakit cihazda planlı'
                    : 'Vakit hatırlatmaları şu an kapalı',
                style: theme.textTheme.bodySmall,
              ),
              value: prefs.masterEnabled && prefs.prayerAlertsEnabled,
              onChanged: onTogglePrayerAlerts,
            ),
            if (prefs.masterEnabled && prefs.prayerAlertsEnabled) ...[
              const SizedBox(height: 10),
              Text(
                'Hatırlatılacak Vakitler',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PrayerName.values.map((PrayerName prayer) {
                  final bool selected = prefs.enabledPrayers.contains(prayer);
                  return FilterChip(
                    key: ValueKey<String>('settings_prayer_chip_${prayer.name}'),
                    label: Text(prayer.turkishLabel),
                    selected: selected,
                    onSelected: (_) => onTogglePrayer(prayer),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Hatırlatma Zamanı',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kSupportedPrayerLeadMinutes.map((int minutes) {
                  final String label =
                      minutes == 0 ? 'Vaktinde' : '$minutes dk önce';
                  return ChoiceChip(
                    key: ValueKey<String>('settings_lead_chip_$minutes'),
                    label: Text(label),
                    selected: prefs.leadMinutes == minutes,
                    onSelected: (_) => onSelectLeadMinutes(minutes),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const ValueKey<String>('settings_notif_sound_switch'),
                contentPadding: EdgeInsets.zero,
                title: Text('Bildirim Sesi', style: theme.textTheme.bodyMedium),
                value: prefs.soundEnabled,
                onChanged: onToggleSound,
              ),
              SwitchListTile(
                key: const ValueKey<String>('settings_notif_vibration_switch'),
                contentPadding: EdgeInsets.zero,
                title: Text('Titreşim', style: theme.textTheme.bodyMedium),
                value: prefs.vibrationEnabled,
                onChanged: onToggleVibration,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('settings_test_notif_button'),
                  onPressed: onSendTest,
                  icon: Icon(
                    Icons.notifications_none_rounded,
                    color: scheme.primary,
                  ),
                  label: const Text('Yerel Test Bildirimi Gönder'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SparkFcmTopicsCard extends StatelessWidget {
  const _SparkFcmTopicsCard({
    required this.state,
    required this.l10n,
    required this.onToggleTopic,
  });

  final NotificationCenterState state;
  final AppL10n l10n;
  final ValueChanged<SparkFcmTopic> onToggleTopic;

  String _statusBadgeText(SparkFcmStatus status) {
    return switch (status) {
      SparkFcmStatus.synced => l10n.t('settingsAnnouncementsSynced'),
      SparkFcmStatus.notConfigured => l10n.t('settingsAnnouncementsLocal'),
      SparkFcmStatus.offlineDeferred => l10n.t('settingsAnnouncementsDeferred'),
      SparkFcmStatus.disabled => l10n.t('settingsAnnouncementsOff'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PrayerNotificationPreferences prefs = state.preferences;

    return Card(
      key: const ValueKey<String>('settings_spark_fcm_card'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.t('settingsAnnouncementsTitle'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.t('settingsAnnouncementsDesc'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outline),
              ),
              child: Text(
                _statusBadgeText(state.fcmStatus),
                key: const ValueKey<String>('settings_fcm_status_label'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < SparkFcmTopic.values.length; i++) ...[
              SwitchListTile(
                key: ValueKey<String>(
                  'settings_fcm_topic_${SparkFcmTopic.values[i].topicKey}',
                ),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  SparkFcmTopic.values[i].title,
                  style: theme.textTheme.bodyLarge,
                ),
                subtitle: Text(
                  SparkFcmTopic.values[i].subtitle,
                  style: theme.textTheme.bodySmall,
                ),
                value: prefs.masterEnabled &&
                    prefs.subscribedTopics.contains(SparkFcmTopic.values[i]),
                onChanged: (_) => onToggleTopic(SparkFcmTopic.values[i]),
              ),
              if (i < SparkFcmTopic.values.length - 1)
                const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

class _FontScaleOptionButton extends StatelessWidget {
  const _FontScaleOptionButton({
    super.key,
    required this.scale,
    required this.selected,
    required this.onTap,
  });

  final AppTextScale scale;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '${scale.label} yazı boyutu',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary
                : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  scale.shortLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  scale.label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: scheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 2,
            spacing: 8,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileLanguageHijriCard extends StatelessWidget {
  const _ProfileLanguageHijriCard({
    required this.currentLang,
    required this.displayName,
    required this.hijriOffset,
    required this.onSelectLanguage,
    required this.onChangeName,
    required this.onChangeHijriOffset,
  });

  final AppLanguage currentLang;
  final String displayName;
  final int hijriOffset;
  final ValueChanged<AppLanguage> onSelectLanguage;
  final ValueChanged<String> onChangeName;
  final ValueChanged<int> onChangeHijriOffset;

  Future<void> _editDisplayName(BuildContext context) async {
    final TextEditingController ctrl = TextEditingController(text: displayName);
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hitap İsmi'),
          content: TextField(
            key: const ValueKey<String>('settings_display_name_field'),
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'İsteğe bağlı (yalnızca cihazınızda saklanır)',
              hintText: 'Örn. Ali, Fatma',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(''),
              child: const Text('Temizle'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(ctrl.text.trim()),
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
    ctrl.dispose();
    if (result != null) {
      onChangeName(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dil, Hitap İsmi ve Hicri Takvim',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final AppLanguage lang in AppLanguage.values)
                  ChoiceChip(
                    key: ValueKey<String>('settings_lang_${lang.code}'),
                    visualDensity: VisualDensity.compact,
                    label: Text('${lang.shortCode} · ${lang.nativeLabel}'),
                    selected: currentLang == lang,
                    onSelected: (_) => onSelectLanguage(lang),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              key: const ValueKey<String>('settings_display_name_tile'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _editDisplayName(context),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 19, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hitap İsmi',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            displayName.trim().isEmpty
                                ? 'Belirtilmedi (isteğe bağlı, yalnızca cihazda)'
                                : displayName.trim(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_outlined, size: 18, color: scheme.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Hicri Ayar:', style: theme.textTheme.labelLarge),
                for (final int off in const <int>[-1, 0, 1])
                  ChoiceChip(
                    key: ValueKey<String>('settings_hijri_$off'),
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      off == 0 ? '0 gün' : (off > 0 ? '+1 gün' : '-1 gün'),
                    ),
                    selected: hijriOffset == off,
                    onSelected: (_) => onChangeHijriOffset(off),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationHealthCard extends StatelessWidget {
  const _NotificationHealthCard({
    super.key,
    required this.l10n,
    required this.permissionGranted,
    required this.hasScheduledAlarms,
    required this.masterEnabled,
    required this.onOpenSystemSettings,
  });

  final AppL10n l10n;
  final bool permissionGranted;
  final bool hasScheduledAlarms;
  final bool masterEnabled;
  final VoidCallback onOpenSystemSettings;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool exactReady = permissionGranted && (!masterEnabled || hasScheduledAlarms);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.health_and_safety_outlined,
                  size: 20,
                  color: AppColors.sagePrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.t('settingsHealthTitle'),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.t('settingsHealthDesc'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            _HealthRow(
              label: l10n.t('settingsHealthNotif'),
              ok: permissionGranted,
              statusText: permissionGranted
                  ? l10n.t('settingsHealthReady')
                  : l10n.t('settingsHealthCheck'),
            ),
            const SizedBox(height: 8),
            _HealthRow(
              label: l10n.t('settingsHealthExactAlarm'),
              ok: exactReady,
              statusText: exactReady
                  ? l10n.t('settingsHealthReady')
                  : l10n.t('settingsHealthCheck'),
            ),
            const SizedBox(height: 8),
            _HealthRow(
              label: l10n.t('settingsHealthBattery'),
              ok: true,
              statusText: l10n.t('settingsHealthRecommend'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const ValueKey<String>('settings_health_open_sys_btn'),
                onPressed: onOpenSystemSettings,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: Text(l10n.t('settingsHealthOpenBtn')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthRow extends StatelessWidget {
  const _HealthRow({
    required this.label,
    required this.ok,
    required this.statusText,
  });

  final String label;
  final bool ok;
  final String statusText;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tint = ok ? AppColors.sagePrimary : AppColors.slateBluePrimary;
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          size: 17,
          color: tint,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 132),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              statusText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrayerMethodCard extends StatelessWidget {
  const _PrayerMethodCard({
    super.key,
    required this.l10n,
    required this.selected,
    required this.onSelected,
  });

  final AppL10n l10n;
  final PrayerCalculationMethod selected;
  final ValueChanged<PrayerCalculationMethod> onSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.t('settingsPrayerMethodTitle'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.t('settingsPrayerMethodSub'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final PrayerCalculationMethod m
                        in PrayerCalculationMethod.values)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth,
                        ),
                        child: ChoiceChip(
                          key: ValueKey<String>('settings_method_${m.code}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            m.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: selected == m,
                          onSelected: (_) => onSelected(m),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
