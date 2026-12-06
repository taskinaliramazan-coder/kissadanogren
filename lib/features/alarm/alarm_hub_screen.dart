import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/notification_provider.dart';
import '../prayer_times/prayer_times_models.dart';

/// Ezan ve uyarı sesi seçenekleri (Bölüm 5.4 — anında önizlemeli).
enum AdhanSoundOption {
  sabah('sabah', 'Sabah Ezanı', 'Sabah makamı ezan önizlemesi. Allahu Ekber.'),
  hicaz('hicaz', 'Hicaz Makamı', 'Hicaz makamı ezan önizlemesi. Hayye ales salâh.'),
  shortAdhan('short', 'Kısa Ezan', 'Kısa ezan çağrısı. Namaz vakti girdi.'),
  softTone('soft', 'Yumuşak Ton', 'Huzurlu vakit hatırlatma tonu.'),
  silent('silent', 'Sessiz', '');

  const AdhanSoundOption(this.keyName, this.label, this.previewText);
  final String keyName;
  final String label;
  final String previewText;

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
  ),
  eveningTesbihat(
    'tesbihat',
    'Namaz Sonrası / Akşam Tesbihat',
    '21:00',
    'tasbih',
  ),
  dailyKissa(
    'kissa',
    'Günün Kıssası',
    '13:30',
    'kissa',
  ),
  elifbaLesson(
    'elifba',
    'Elif-Ba Günlük Ders',
    '17:00',
    'games',
  ),
  fridayKehf(
    'friday_kehf',
    'Cuma Kehf & Salavat',
    'Cuma 10:00',
    'quran',
  ),
  sunnahFasting(
    'sunnah_fast',
    'Pazartesi / Perşembe Orucu',
    'Pzr/Çrş 20:30',
    'days',
  ),
  holyDaysMorning(
    'holy_days',
    'Kandil ve Dini Gün Sabahları',
    '08:30',
    'days',
  );

  const SmartReminderKind(
    this.keyName,
    this.title,
    this.defaultTimeLabel,
    this.routePayload,
  );

  final String keyName;
  final String title;
  final String defaultTimeLabel;
  final String routePayload;
}

/// İsimli akıllı bildirim metni oluşturucu — isim boşsa asla kırık noktalama üretmez,
/// sıcak ve doğal genel hitaba düşer.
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

/// Bölüm 5.4 — 2 Üst Haplı Alarm ve Kişiye Özel Akıllı Bildirim Merkezi.
class AlarmHubScreen extends ConsumerStatefulWidget {
  const AlarmHubScreen({super.key});

  @override
  ConsumerState<AlarmHubScreen> createState() => _AlarmHubScreenState();
}

class _AlarmHubScreenState extends ConsumerState<AlarmHubScreen> {
  int _section = 0; // 0: Ezan Alarmları, 1: Akıllı Hatırlatmalar

  @override
  Widget build(BuildContext context) {
    final NotificationCenterState notifState =
        ref.watch(notificationCenterProvider);
    final AlarmCenterState alarmState = ref.watch(alarmCenterProvider);
    final String displayName = ref.watch(userDisplayNameProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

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
              ? _buildAdhanAlarmsTab(theme, scheme, notifState, alarmState)
              : _buildSmartRemindersTab(theme, scheme, alarmState, displayName),
        ),
      ],
    );
  }

  Widget _buildAdhanAlarmsTab(
    ThemeData theme,
    ColorScheme scheme,
    NotificationCenterState notifState,
    AlarmCenterState alarmState,
  ) {
    final PrayerNotificationPreferences prefs = notifState.preferences;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        // 6 Vakit Ayrı Aç/Kapa
        Card(
          child: Column(
            children: [
              for (final PrayerName p in PrayerName.values) ...[
                SwitchListTile(
                  key: ValueKey<String>('alarm_prayer_${p.name}'),
                  dense: true,
                  title: Text(p.turkishLabel, style: theme.textTheme.bodyLarge),
                  value: prefs.masterEnabled &&
                      prefs.prayerAlertsEnabled &&
                      prefs.enabledPrayers.contains(p),
                  onChanged: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .togglePrayer(p),
                ),
                if (p != PrayerName.isha) const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Vakit Öncesi Uyarı (Kapalı, 15, 30, 45 dk)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Vakit Öncesi Uyarı', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final int mins in const <int>[0, 15, 30, 45])
                      ChoiceChip(
                        key: ValueKey<String>('alarm_lead_$mins'),
                        label: Text(mins == 0 ? 'Kapalı' : '$mins dk önce'),
                        selected: prefs.leadMinutes == mins,
                        onSelected: (_) => ref
                            .read(notificationCenterProvider.notifier)
                            .setLeadMinutes(mins),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Anında Dinlemeli (Önizlemeli) Ezan / Uyarı Sesi Seçici
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ezan / Uyarı Sesi (Önizlemeli)',
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                for (final AdhanSoundOption opt in AdhanSoundOption.values)
                  ListTile(
                    key: ValueKey<String>('alarm_sound_${opt.keyName}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      alarmState.soundOption == opt
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: alarmState.soundOption == opt
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    title: Text(opt.label),
                    trailing: opt.previewText.isEmpty
                        ? null
                        : IconButton(
                            key: ValueKey<String>(
                                'alarm_preview_${opt.keyName}'),
                            tooltip: 'Önizle',
                            icon: const Icon(Icons.volume_up_outlined, size: 20),
                            onPressed: () => ref
                                .read(audioPlayerControllerProvider.notifier)
                                .togglePlay(
                                  contentId: 'adhan_preview_${opt.keyName}',
                                  fallbackText: opt.previewText,
                                  title: opt.label,
                                  subtitle: 'Ezan Önizleme',
                                  sourceTag: 'alarm',
                                ),
                          ),
                    onTap: () =>
                        ref.read(alarmCenterProvider.notifier).setSound(opt),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Android Kalıcı Vakit Bildirim Çubuğu
        Card(
          child: SwitchListTile(
            key: const ValueKey<String>('alarm_persistent_bar_switch'),
            title: Text('Kalıcı Vakit Bildirim Çubuğu',
                style: theme.textTheme.titleSmall),
            subtitle: Text(
              'Android bildirim çubuğunda sıradaki vakti ve kalan süreyi gösterir.',
              style: theme.textTheme.bodySmall,
            ),
            value: alarmState.persistentPrayerBar,
            onChanged: (bool v) =>
                ref.read(alarmCenterProvider.notifier).setPersistentBar(v),
          ),
        ),
      ],
    );
  }

  Widget _buildSmartRemindersTab(
    ThemeData theme,
    ColorScheme scheme,
    AlarmCenterState alarmState,
    String displayName,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        Card(
          child: Column(
            children: [
              for (int i = 0; i < SmartReminderKind.values.length; i++) ...[
                Builder(
                  builder: (_) {
                    final SmartReminderKind kind = SmartReminderKind.values[i];
                    final bool enabled =
                        alarmState.enabledReminders.contains(kind);
                    final String preview =
                        SmartNotificationCopyBuilder.buildMessage(
                      kind: kind,
                      displayName: displayName,
                    );
                    return SwitchListTile(
                      key: ValueKey<String>('smart_reminder_${kind.keyName}'),
                      title: Text(
                        '${kind.title} (${kind.defaultTimeLabel})',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        preview,
                        style: theme.textTheme.bodySmall,
                      ),
                      value: enabled,
                      onChanged: (_) => ref
                          .read(alarmCenterProvider.notifier)
                          .toggleReminder(kind),
                    );
                  },
                ),
                if (i < SmartReminderKind.values.length - 1)
                  const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
