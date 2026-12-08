import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/prayer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';

/// Telifsiz gerçek insan ezan ve akustik uyarı sesi seçenekleri (sıfır yapay ses).
enum AdhanSoundOption {
  sabah(
    'sabah',
    'Sabah Ezanı',
    'Mişâri el-Afâsî • Kamu Malı (PDM 1.0)',
    'assets/audio/adhan/adhan_sabah.mp3',
  ),
  hicaz(
    'hicaz',
    'Hicaz Makamı',
    'Ahmed el-İmâdî • Kamu Malı (PDM 1.0)',
    'assets/audio/adhan/adhan_hicaz.mp3',
  ),
  mekke(
    'mekke',
    'Mekke Ezanı',
    'Mâcid el-Hamesânî • Kamu Malı (PDM 1.0)',
    'assets/audio/adhan/adhan_mekke.mp3',
  ),
  shortAdhan(
    'short',
    'Kısa Ezan',
    'Muhtar Hâc Süleyman • Kamu Malı (PDM 1.0)',
    'assets/audio/adhan/adhan_kisa.mp3',
  ),
  softTone(
    'soft',
    'Yumuşak Akustik Ton',
    'Huzurlu harmonik çınlama • Telifsiz',
    'assets/audio/adhan/adhan_soft_chime.mp3',
  ),
  silent('silent', 'Sessiz Bildirim', 'Yalnızca görsel bildirim / titreşim', null);

  const AdhanSoundOption(
    this.keyName,
    this.label,
    this.creditLabel,
    this.audioAsset,
  );
  final String keyName;
  final String label;
  final String creditLabel;
  final String? audioAsset;

  static AdhanSoundOption fromKey(String? raw) {
    return AdhanSoundOption.values.firstWhere(
      (AdhanSoundOption e) => e.keyName == raw,
      orElse: () => AdhanSoundOption.hicaz,
    );
  }
}

/// Akıllı günlük hatırlatma türleri (bildirime tıklandığında ilgili ekrana yönlendirir).
enum SmartReminderKind {
  dailyCharity(
    'charity',
    'Günlük Sadaka & İyilik Çiçeği',
    '19:30',
    'vakit',
    Icons.local_florist_rounded,
  ),
  eveningTesbihat(
    'tesbihat',
    'Namaz Sonrası / Akşam Tesbihat',
    '21:00',
    'tasbih',
    Icons.grain_rounded,
  ),
  dailyKissa(
    'kissa',
    'Günün Kıssası',
    '13:30',
    'kissa',
    Icons.auto_stories_rounded,
  ),
  elifbaLesson(
    'elifba',
    'Elif-Ba Günlük Ders',
    '17:00',
    'games',
    Icons.menu_book_rounded,
  ),
  fridayKehf(
    'friday_kehf',
    'Cuma Kehf & Salavat',
    'Cuma 10:00',
    'quran',
    Icons.mosque_rounded,
  ),
  sunnahFasting(
    'sunnah_fast',
    'Pazartesi / Perşembe Orucu',
    'Pzr/Çrş 20:30',
    'days',
    Icons.nights_stay_rounded,
  ),
  holyDaysMorning(
    'holy_days',
    'Kandil ve Dini Gün Sabahları',
    '08:30',
    'days',
    Icons.wb_twilight_rounded,
  );

  const SmartReminderKind(
    this.keyName,
    this.title,
    this.defaultTimeLabel,
    this.routePayload,
    this.icon,
  );

  final String keyName;
  final String title;
  final String defaultTimeLabel;
  final String routePayload;
  final IconData icon;
}

/// İsimli akıllı bildirim metni oluşturucu — isim boşsa asla kırık noktalama üretmez.
abstract final class SmartNotificationCopyBuilder {
  static String buildMessage({
    required SmartReminderKind kind,
    required String displayName,
  }) {
    final String name = displayName.trim();
    final String lead = name.isEmpty ? '' : '$name, ';
    return switch (kind) {
      SmartReminderKind.dailyCharity => name.isEmpty
          ? 'Bugün küçük bir iyilik veya tebessümle gönüllere dokunmaya ne dersin?'
          : '${lead}bugün İyilik Çiçeğini yeşertmeye ne dersin?',
      SmartReminderKind.eveningTesbihat => name.isEmpty
          ? 'Günün yorgunluğunu 33’lü akşam tesbihatıyla dinginleştirme vakti.'
          : '${lead}akşam tesbihatı ile kalbine huzur ayırma vakti.',
      SmartReminderKind.dailyKissa => name.isEmpty
          ? 'Bugünün sahih kıssası ve 3 hissesi seni bekliyor.'
          : '${lead}bugünün kıssası ve tefekkür notu seni bekliyor.',
      SmartReminderKind.elifbaLesson => name.isEmpty
          ? 'Kur’an yolculuğunda bugün 3 dakikalık Elif-Ba adımı atabilirsin.'
          : '${lead}Elif-Ba yolculuğunda bugünkü adımın seni bekliyor.',
      SmartReminderKind.fridayKehf => name.isEmpty
          ? 'Hayırlı Cumalar! Kehf Suresi ve salavatlarla bereketli bir gün dileriz.'
          : 'Hayırlı Cumalar, $name! Kehf Suresi ve salavat vakti.',
      SmartReminderKind.sunnahFasting => name.isEmpty
          ? 'Yarın sünnet orucu için niyet etmek ister misin?'
          : '${lead}yarınki sünnet orucu için niyet hatırlatması.',
      SmartReminderKind.holyDaysMorning => name.isEmpty
          ? 'Mübarek gününüz hayırlara ve huzura vesile olsun.'
          : 'Mübarek günün hayırlara vesile olsun, $name.',
    };
  }
}

@immutable
class AlarmCenterState {
  const AlarmCenterState({
    this.soundOption = AdhanSoundOption.hicaz,
    this.persistentPrayerBar = false,
    this.enabledReminders = const <SmartReminderKind>{
      SmartReminderKind.dailyCharity,
      SmartReminderKind.dailyKissa,
      SmartReminderKind.fridayKehf,
      SmartReminderKind.holyDaysMorning,
    },
  });

  final AdhanSoundOption soundOption;
  final bool persistentPrayerBar;
  final Set<SmartReminderKind> enabledReminders;

  AlarmCenterState copyWith({
    AdhanSoundOption? soundOption,
    bool? persistentPrayerBar,
    Set<SmartReminderKind>? enabledReminders,
  }) {
    return AlarmCenterState(
      soundOption: soundOption ?? this.soundOption,
      persistentPrayerBar: persistentPrayerBar ?? this.persistentPrayerBar,
      enabledReminders: enabledReminders ?? this.enabledReminders,
    );
  }
}

class AlarmCenterController extends Notifier<AlarmCenterState> {
  static const String prefKey = 'alarm_center_prefs_v1';

  @override
  AlarmCenterState build() {
    Future<void>.microtask(_hydrate);
    return const AlarmCenterState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(prefKey);
      if (!ref.mounted || raw == null || raw.isEmpty) return;
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final Set<SmartReminderKind> reminders = <SmartReminderKind>{};
        final Object? list = decoded['reminders'];
        if (list is List) {
          for (final Object? item in list) {
            for (final SmartReminderKind k in SmartReminderKind.values) {
              if (k.keyName == item.toString()) reminders.add(k);
            }
          }
        }
        state = AlarmCenterState(
          soundOption: AdhanSoundOption.fromKey(decoded['sound']?.toString()),
          persistentPrayerBar: decoded['persistent_bar'] == true,
          enabledReminders: reminders,
        );
      }
    } catch (_) {}
  }

  Future<void> _persist(AlarmCenterState next) async {
    state = next;
    try {
      await ref.read(appDatabaseProvider).upsertPreference(
            prefKey,
            jsonEncode(<String, Object?>{
              'sound': next.soundOption.keyName,
              'persistent_bar': next.persistentPrayerBar,
              'reminders': next.enabledReminders
                  .map((SmartReminderKind e) => e.keyName)
                  .toList(),
            }),
          );
    } catch (_) {}
  }

  Future<void> setSound(AdhanSoundOption option) =>
      _persist(state.copyWith(soundOption: option));

  Future<void> setPersistentBar(bool enabled) =>
      _persist(state.copyWith(persistentPrayerBar: enabled));

  Future<void> toggleReminder(SmartReminderKind kind) {
    final Set<SmartReminderKind> next =
        Set<SmartReminderKind>.from(state.enabledReminders);
    if (!next.remove(kind)) next.add(kind);
    return _persist(state.copyWith(enabledReminders: next));
  }
}

final alarmCenterProvider =
    NotifierProvider<AlarmCenterController, AlarmCenterState>(
  AlarmCenterController.new,
);

/// Tamamen ana sakin mat adaçayı (`#4F948A`) + sisli gece mavisi (`#3E698C`)
/// paletine çekilmiş, 0px çerçeveli Ezan Alarmları & Akıllı Hatırlatmalar ekranı.
class AlarmHubScreen extends ConsumerStatefulWidget {
  const AlarmHubScreen({super.key});

  @override
  ConsumerState<AlarmHubScreen> createState() => _AlarmHubScreenState();
}

class _AlarmHubScreenState extends ConsumerState<AlarmHubScreen> {
  int _section = 0; // 0: Ezan Alarmları, 1: Akıllı Hatırlatmalar

  IconData _prayerIcon(PrayerName p) => switch (p) {
        PrayerName.fajr => Icons.nights_stay_rounded,
        PrayerName.sunrise => Icons.wb_twilight_rounded,
        PrayerName.dhuhr => Icons.wb_sunny_rounded,
        PrayerName.asr => Icons.sunny_snowing,
        PrayerName.maghrib => Icons.wb_twilight_outlined,
        PrayerName.isha => Icons.bedtime_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final NotificationCenterState notifState =
        ref.watch(notificationCenterProvider);
    final AlarmCenterState alarmState = ref.watch(alarmCenterProvider);
    final AudioPlayerState audioState = ref.watch(audioPlayerControllerProvider);
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final String displayName = ref.watch(userDisplayNameProvider);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final DateTime now = ref.watch(clockProvider)();
    final DailyPrayerTimes today = prayerState.bundle?.today ??
        OfflinePrayerService.calculateRange(
          cityName: prayerState.city.name,
          latitude: prayerState.city.latitude,
          longitude: prayerState.city.longitude,
          startDate: now,
          days: 1,
        ).first;

    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return Column(
      key: const ValueKey<String>('alarm_hub_screen'),
      children: [
        // 2 Sekmeli Mat Cam Hap (`Ezan Alarmları` | `Akıllı Hatırlatmalar`)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            8,
            AppTheme.pageHorizontalPadding,
            8,
          ),
          child: Container(
            key: const ValueKey<String>('alarm_hub_segmented'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSoftSurface
                  : AppColors.lightSoftSurface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _AlarmSegmentButton(
                    label: l10n.t('worshipAlarmsTitle'),
                    selected: _section == 0,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _section = 0);
                    },
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _AlarmSegmentButton(
                    label: l10n.t('alarmSmartRemindersTab'),
                    selected: _section == 1,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _section = 1);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _section == 0
              ? _buildAdhanAlarmsTab(
                  theme: theme,
                  l10n: l10n,
                  notifState: notifState,
                  alarmState: alarmState,
                  audioState: audioState,
                  today: today,
                )
              : _buildSmartRemindersTab(
                  theme: theme,
                  alarmState: alarmState,
                  displayName: displayName,
                ),
        ),
      ],
    );
  }

  void _openSoundPickerSheet(AppL10n l10n) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext context, WidgetRef ref, _) {
            final AlarmCenterState current = ref.watch(alarmCenterProvider);
            final AudioPlayerState audio =
                ref.watch(audioPlayerControllerProvider);
            final ThemeData theme = Theme.of(context);
            final Brightness brightness = theme.brightness;
            final bool isDark = brightness == Brightness.dark;
            final Color sageFg =
                isDark ? AppColors.sageHighlight : AppColors.sagePrimary;

            return AppBottomSheetShell(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.t('alarmSoundSheetTitle'),
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.t('alarmSoundSheetSub'),
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            ref
                                .read(audioPlayerControllerProvider.notifier)
                                .stop();
                            Navigator.of(ctx).pop();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final AdhanSoundOption opt in AdhanSoundOption.values)
                      Builder(
                        builder: (_) {
                          final bool selected = current.soundOption == opt;
                          final String cid = 'adhan_preview_${opt.keyName}';
                          final bool playing = audio.isPlaying(cid);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: AppShadows.softCard(brightness),
                              ),
                              child: Material(
                                color: selected
                                    ? AppColors.accentVakit.tint(brightness)
                                    : (isDark
                                        ? AppColors.darkSoftSurface
                                        : AppColors.lightSoftSurface),
                                borderRadius: BorderRadius.circular(16),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  key: ValueKey<String>(
                                    'alarm_sound_sheet_${opt.keyName}',
                                  ),
                                  dense: true,
                                  leading: Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: selected
                                        ? sageFg
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                  title: Text(
                                    opt.label,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: selected
                                          ? sageFg
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  subtitle: Text(
                                    opt.creditLabel,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  trailing: opt.audioAsset == null
                                      ? null
                                      : IconButton(
                                          key: ValueKey<String>(
                                            'alarm_sheet_preview_${opt.keyName}',
                                          ),
                                          tooltip: playing ? 'Durdur' : 'Dinle',
                                          icon: Icon(
                                            playing
                                                ? Icons.stop_circle_rounded
                                                : Icons.play_circle_fill_rounded,
                                            size: 28,
                                            color: sageFg,
                                          ),
                                          onPressed: () => ref
                                              .read(
                                                audioPlayerControllerProvider
                                                    .notifier,
                                              )
                                              .togglePlay(
                                                contentId: cid,
                                                audioAsset: opt.audioAsset,
                                                fallbackText: '',
                                                title: opt.label,
                                                subtitle: opt.creditLabel,
                                                sourceTag: 'alarm',
                                              ),
                                        ),
                                  onTap: () => ref
                                      .read(alarmCenterProvider.notifier)
                                      .setSound(opt),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAdhanAlarmsTab({
    required ThemeData theme,
    required AppL10n l10n,
    required NotificationCenterState notifState,
    required AlarmCenterState alarmState,
    required AudioPlayerState audioState,
    required DailyPrayerTimes today,
  }) {
    final PrayerNotificationPreferences prefs = notifState.preferences;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color sageFg =
        isDark ? AppColors.sageHighlight : AppColors.sagePrimary;
    final Color sageTint = AppColors.accentVakit.tint(brightness);
    final bool masterOn = prefs.masterEnabled && prefs.prayerAlertsEnabled;
    final int activeCount = masterOn ? prefs.enabledPrayers.length : 0;
    final String activeSoundCid =
        'adhan_preview_${alarmState.soundOption.keyName}';
    final bool isPreviewPlaying = audioState.isPlaying(activeSoundCid);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        6,
        AppTheme.pageHorizontalPadding,
        28,
      ),
      children: [
        // 1) Ana Mat Gradientli Özet + Ezan Sesi Seç & Dinle Kartı (0px kenarlık)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: AppColors.primaryGradient,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.elevatedCard(brightness),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: const AppSvgIcon(
                      AppSvgIconName.alarmBell,
                      size: 22,
                      onGradient: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$activeCount / 6 ${l10n.t('alarmActiveCountSuffix')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.cardSurface,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${alarmState.soundOption.label} · ${prefs.leadMinutes == 0 ? l10n.t('alarmOnTime') : '${prefs.leadMinutes} ${l10n.t('alarmMinBefore')}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (alarmState.soundOption.audioAsset != null)
                    IconButton(
                      key: ValueKey<String>(
                        'alarm_preview_${alarmState.soundOption.keyName}',
                      ),
                      tooltip: isPreviewPlaying ? 'Durdur' : 'Dinle',
                      onPressed: () => ref
                          .read(audioPlayerControllerProvider.notifier)
                          .togglePlay(
                            contentId: activeSoundCid,
                            audioAsset: alarmState.soundOption.audioAsset,
                            fallbackText: '',
                            title: alarmState.soundOption.label,
                            subtitle: alarmState.soundOption.creditLabel,
                            sourceTag: 'alarm',
                          ),
                      icon: Icon(
                        isPreviewPlaying
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_fill_rounded,
                        color: AppColors.cardSurface,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              AppTactileScale(
                key: const ValueKey<String>('alarm_open_sound_sheet'),
                borderRadius: 14,
                onTap: () => _openSoundPickerSheet(l10n),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.music_note_rounded,
                        size: 17,
                        color: AppColors.cardSurface,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${l10n.t('alarmSoundPrefix')}: ${alarmState.soundOption.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.cardSurface,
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
        const SizedBox(height: 16),

        // 2) Vakit Öncesi Uyarı — 4'lü tek satır seçici (0px kenarlık, adaçayı gradient)
        Text(l10n.t('alarmLeadHeading'), style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final int mins in const <int>[0, 15, 30, 45]) ...[
              Expanded(
                child: AppTactileScale(
                  key: ValueKey<String>('alarm_lead_$mins'),
                  borderRadius: 14,
                  onTap: () => ref
                      .read(notificationCenterProvider.notifier)
                      .setLeadMinutes(mins),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: prefs.leadMinutes == mins
                          ? const LinearGradient(
                              colors: AppColors.primaryGradient,
                            )
                          : null,
                      color: prefs.leadMinutes == mins
                          ? null
                          : (isDark
                              ? AppColors.nightCard
                              : AppColors.cardSurface),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        mins == 0
                            ? l10n.t('alarmOnTime')
                            : '$mins ${l10n.t('alarmMinBefore')}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: prefs.leadMinutes == mins
                              ? AppColors.cardSurface
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (mins != 45) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // 3) 6 Vakit Tek Mat Paletli Alarm Kartları (sıfır somon/lila karmaşası, 0px çerçeve)
        Text(
          '${l10n.t('worshipAlarmsTitle')} (${today.cityName})',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        for (final PrayerName p in PrayerName.values) ...[
          Builder(
            builder: (_) {
              final bool on = masterOn && prefs.enabledPrayers.contains(p);
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: Material(
                    color: isDark ? AppColors.nightCard : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      key: ValueKey<String>('alarm_prayer_${p.name}'),
                      secondary: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: on
                              ? sageTint
                              : (isDark
                                  ? AppColors.darkSoftSurface
                                  : AppColors.lightSoftSurface),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _prayerIcon(p),
                          color: on
                              ? sageFg
                              : theme.colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        l10n.prayerName(p),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${today.timeFor(p)} · ${on ? alarmState.soundOption.label : l10n.t('alarmOffLabel')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: on
                              ? sageFg
                              : theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      value: on,
                      activeThumbColor: AppColors.cardSurface,
                      activeTrackColor: AppColors.sagePrimary,
                      onChanged: (_) => ref
                          .read(notificationCenterProvider.notifier)
                          .togglePrayer(p),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 6),

        // 4) Android Kalıcı Vakit Bildirim Çubuğu (0px çerçeve)
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.softCard(brightness),
          ),
          child: Material(
            color: isDark ? AppColors.nightCard : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              key: const ValueKey<String>('alarm_persistent_bar_switch'),
              secondary: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: sageTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.view_day_outlined,
                  color: sageFg,
                  size: 20,
                ),
              ),
              title: Text(
                l10n.t('alarmPersistentTitle'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.t('alarmPersistentSub'),
                style: theme.textTheme.labelSmall,
              ),
              value: alarmState.persistentPrayerBar,
              activeThumbColor: AppColors.cardSurface,
              activeTrackColor: AppColors.sagePrimary,
              onChanged: (bool v) =>
                  ref.read(alarmCenterProvider.notifier).setPersistentBar(v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSmartRemindersTab({
    required ThemeData theme,
    required AlarmCenterState alarmState,
    required String displayName,
  }) {
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color sageFg =
        isDark ? AppColors.sageHighlight : AppColors.sagePrimary;
    final Color sageTint = AppColors.accentVakit.tint(brightness);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        6,
        AppTheme.pageHorizontalPadding,
        28,
      ),
      children: [
        for (final SmartReminderKind kind in SmartReminderKind.values) ...[
          Builder(
            builder: (_) {
              final bool enabled = alarmState.enabledReminders.contains(kind);
              final String preview = SmartNotificationCopyBuilder.buildMessage(
                kind: kind,
                displayName: displayName,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: Material(
                    color: isDark ? AppColors.nightCard : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      key: ValueKey<String>('smart_reminder_${kind.keyName}'),
                      secondary: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: enabled
                              ? sageTint
                              : (isDark
                                  ? AppColors.darkSoftSurface
                                  : AppColors.lightSoftSurface),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          kind.icon,
                          color: enabled
                              ? sageFg
                              : theme.colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        kind.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            kind.defaultTimeLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: sageFg,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(preview, style: theme.textTheme.bodySmall),
                        ],
                      ),
                      value: enabled,
                      activeThumbColor: AppColors.cardSurface,
                      activeTrackColor: AppColors.sagePrimary,
                      onChanged: (_) => ref
                          .read(alarmCenterProvider.notifier)
                          .toggleReminder(kind),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _AlarmSegmentButton extends StatelessWidget {
  const _AlarmSegmentButton({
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

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 20,
      pressedScale: 0.97,
      enableHaptic: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: AppColors.primaryGradient)
              : null,
          borderRadius: BorderRadius.circular(20),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: theme.textTheme.labelMedium?.copyWith(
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
    );
  }
}
