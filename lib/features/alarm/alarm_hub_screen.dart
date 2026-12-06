import 'dart:convert';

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
    Icons.auto_awesome_rounded,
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

/// Sadeleştirilmiş, kolay kullanılabilir, gerçek telifsiz ezan önizlemeli Alarm Merkezi.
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

  ModuleAccent _prayerAccent(PrayerName p) => switch (p) {
        PrayerName.fajr => AppColors.accentDays,
        PrayerName.sunrise => AppColors.accentKissa,
        PrayerName.dhuhr => AppColors.accentTasbih,
        PrayerName.asr => AppColors.accentQibla,
        PrayerName.maghrib => AppColors.accentAlarm,
        PrayerName.isha => AppColors.accentGames,
      };

  ModuleAccent _reminderAccent(SmartReminderKind k) => switch (k) {
        SmartReminderKind.dailyCharity => AppColors.accentBlossom,
        SmartReminderKind.eveningTesbihat => AppColors.accentTasbih,
        SmartReminderKind.dailyKissa => AppColors.accentKissa,
        SmartReminderKind.elifbaLesson => AppColors.accentGames,
        SmartReminderKind.fridayKehf => AppColors.accentQuran,
        SmartReminderKind.sunnahFasting => AppColors.accentDays,
        SmartReminderKind.holyDaysMorning => AppColors.accentAlarm,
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
    final Color alarmFg = AppColors.accentAlarm.foreground(brightness);

    return Column(
      key: const ValueKey<String>('alarm_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('alarm_hub_segmented'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: alarmFg,
                selectedForegroundColor: brightness == Brightness.dark
                    ? AppColors.nightGround
                    : AppColors.ivoryCard,
              ),
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Ezan Alarmları', maxLines: 1),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Akıllı Hatırlatmalar', maxLines: 1),
                  ),
                ),
              ],
              selected: <int>{_section},
              onSelectionChanged: (Set<int> s) =>
                  setState(() => _section = s.first),
            ),
          ),
        ),
        Expanded(
          child: _section == 0
              ? _buildAdhanAlarmsTab(
                  theme: theme,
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

  void _openSoundPickerSheet(AlarmCenterState alarmState) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext context, WidgetRef ref, _) {
            final AlarmCenterState current = ref.watch(alarmCenterProvider);
            final AudioPlayerState audio =
                ref.watch(audioPlayerControllerProvider);
            final ThemeData theme = Theme.of(context);
            final Brightness brightness = theme.brightness;
            final Color alarmFg = AppColors.accentAlarm.foreground(brightness);
            final Color alarmTint = AppColors.accentAlarm.tint(brightness);

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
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
                              'Ezan & Uyarı Sesi Seç',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text(
                              'Telifsiz gerçek müezzin kayıtları ve akustik ton',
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
                  const SizedBox(height: 10),
                  for (final AdhanSoundOption opt in AdhanSoundOption.values)
                    Builder(
                      builder: (_) {
                        final bool selected = current.soundOption == opt;
                        final String cid = 'adhan_preview_${opt.keyName}';
                        final bool playing = audio.isPlaying(cid);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: selected
                                ? alarmTint
                                : theme.colorScheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: selected
                                    ? alarmFg
                                    : theme.colorScheme.outline,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                            key: ValueKey<String>(
                                'alarm_sound_sheet_${opt.keyName}'),
                            dense: true,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: selected
                                  ? alarmFg
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            title: Text(
                              opt.label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: selected
                                    ? alarmFg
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
                                        'alarm_sheet_preview_${opt.keyName}'),
                                    tooltip: playing ? 'Durdur' : 'Dinle',
                                    icon: Icon(
                                      playing
                                          ? Icons.stop_circle_rounded
                                          : Icons.play_circle_fill_rounded,
                                      size: 28,
                                      color: alarmFg,
                                    ),
                                    onPressed: () => ref
                                        .read(audioPlayerControllerProvider
                                            .notifier)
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
                        );
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAdhanAlarmsTab({
    required ThemeData theme,
    required NotificationCenterState notifState,
    required AlarmCenterState alarmState,
    required AudioPlayerState audioState,
    required DailyPrayerTimes today,
  }) {
    final PrayerNotificationPreferences prefs = notifState.preferences;
    final Brightness brightness = theme.brightness;
    final Color alarmFg = AppColors.accentAlarm.foreground(brightness);
    final Color alarmTint = AppColors.accentAlarm.tint(brightness);
    final bool masterOn = prefs.masterEnabled && prefs.prayerAlertsEnabled;
    final int activeCount = masterOn ? prefs.enabledPrayers.length : 0;
    final String activeSoundCid = 'adhan_preview_${alarmState.soundOption.keyName}';
    final bool isPreviewPlaying = audioState.isPlaying(activeSoundCid);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        // 1) Sade Özet + Tek Dokunuşla Ezan Sesi Seç & Dinle Kartı
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: alarmTint.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: alarmFg.withValues(alpha: 0.28)),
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
                      color: alarmFg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: brightness == Brightness.dark
                          ? AppColors.nightGround
                          : AppColors.ivoryCard,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$activeCount / 6 Vakit Alarmı Açık',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          '${alarmState.soundOption.label} • ${prefs.leadMinutes == 0 ? 'Tam vaktinde' : '${prefs.leadMinutes} dk önce'}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: alarmFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (alarmState.soundOption.audioAsset != null)
                    IconButton(
                      key: ValueKey<String>(
                          'alarm_preview_${alarmState.soundOption.keyName}'),
                      tooltip: isPreviewPlaying ? 'Durdur' : 'Ezanı Dinle',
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
                        color: alarmFg,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Hızlı Ezan Değiştir & Vakit Öncesi Uyarı Çubuğu
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('alarm_open_sound_sheet'),
                      onPressed: () => _openSoundPickerSheet(alarmState),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: alarmFg,
                        backgroundColor: theme.colorScheme.surfaceContainerLow,
                        side: BorderSide(color: alarmFg.withValues(alpha: 0.35)),
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.music_note_rounded, size: 17),
                      label: Text(
                        'Ezan Sesi: ${alarmState.soundOption.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2) Vakit Öncesi Uyarı — Nizami 4’lü tek satır seçici
        Text('Ne Zaman Hatırlatsın?', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final int mins in const <int>[0, 15, 30, 45]) ...[
              Expanded(
                child: InkWell(
                  key: ValueKey<String>('alarm_lead_$mins'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => ref
                      .read(notificationCenterProvider.notifier)
                      .setLeadMinutes(mins),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: prefs.leadMinutes == mins
                          ? alarmFg
                          : theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: prefs.leadMinutes == mins
                            ? alarmFg
                            : theme.colorScheme.outline,
                      ),
                    ),
                    child: Text(
                      mins == 0 ? 'Vaktinde' : '$mins dk önce',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: prefs.leadMinutes == mins
                            ? (brightness == Brightness.dark
                                ? AppColors.nightGround
                                : AppColors.ivoryCard)
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              if (mins != 45) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 14),

        // 3) 6 Vakit Ayrı Renkli & Saatli Alarm Kartları
        Text('Vakit Alarmları (${today.cityName})',
            style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        for (final PrayerName p in PrayerName.values) ...[
          Builder(
            builder: (_) {
              final ModuleAccent acc = _prayerAccent(p);
              final Color pFg = acc.foreground(brightness);
              final Color pTint = acc.tint(brightness);
              final bool on = masterOn && prefs.enabledPrayers.contains(p);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: theme.colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: on
                          ? pFg.withValues(alpha: 0.42)
                          : theme.colorScheme.outline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                  key: ValueKey<String>('alarm_prayer_${p.name}'),
                  secondary: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: on ? pTint : theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _prayerIcon(p),
                      color: on ? pFg : theme.colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    p.turkishLabel,
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Saat ${today.timeFor(p)} • ${on ? alarmState.soundOption.label : 'Kapalı'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: on ? pFg : theme.colorScheme.onSurfaceVariant,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  value: on,
                  activeThumbColor: brightness == Brightness.dark
                      ? AppColors.nightGround
                      : AppColors.ivoryCard,
                  activeTrackColor: pFg,
                  onChanged: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .togglePrayer(p),
                ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 6),

        // 4) Android Kalıcı Vakit Bildirim Çubuğu
        Card(
          child: SwitchListTile(
            key: const ValueKey<String>('alarm_persistent_bar_switch'),
            secondary: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.accentVakit.tint(brightness),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.view_day_outlined,
                color: AppColors.accentVakit.foreground(brightness),
                size: 19,
              ),
            ),
            title: Text(
              'Kalıcı Vakit Bildirim Çubuğu',
              style: theme.textTheme.titleSmall,
            ),
            subtitle: Text(
              'Üst bildirim çubuğunda sıradaki vakti gösterir.',
              style: theme.textTheme.labelSmall,
            ),
            value: alarmState.persistentPrayerBar,
            onChanged: (bool v) =>
                ref.read(alarmCenterProvider.notifier).setPersistentBar(v),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        for (final SmartReminderKind kind in SmartReminderKind.values) ...[
          Builder(
            builder: (_) {
              final bool enabled = alarmState.enabledReminders.contains(kind);
              final ModuleAccent acc = _reminderAccent(kind);
              final Color fg = acc.foreground(brightness);
              final Color tint = acc.tint(brightness);
              final String preview = SmartNotificationCopyBuilder.buildMessage(
                kind: kind,
                displayName: displayName,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Material(
                  color: theme.colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: enabled
                          ? fg.withValues(alpha: 0.36)
                          : theme.colorScheme.outline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                  key: ValueKey<String>('smart_reminder_${kind.keyName}'),
                  secondary: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(kind.icon, color: fg, size: 20),
                  ),
                  title: Text(
                    kind.title,
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        kind.defaultTimeLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(preview, style: theme.textTheme.bodySmall),
                    ],
                  ),
                  value: enabled,
                  activeTrackColor: fg,
                  onChanged: (_) => ref
                      .read(alarmCenterProvider.notifier)
                      .toggleReminder(kind),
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
