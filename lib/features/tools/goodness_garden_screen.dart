import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/ornate_headers.dart';
import '../../core/widgets/pattern_painters.dart';
import '../home_vakit/goodness_garden_provider.dart';
import '../kissa/kissa_library_screen.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;
import 'zakat_calculator_screen.dart';

/// İnovatif `[İsim]'in İyilik Bahçesi`, Günlük İyilik Niyeti Seçici,
/// Tefekkür Notları ve Zekât Hesaplayıcı ekranı.
class GoodnessGardenScreen extends ConsumerStatefulWidget {
  const GoodnessGardenScreen({super.key});

  @override
  ConsumerState<GoodnessGardenScreen> createState() =>
      _GoodnessGardenScreenState();
}

class _GoodnessGardenScreenState extends ConsumerState<GoodnessGardenScreen> {
  final TextEditingController _customDeedController = TextEditingController();

  @override
  void dispose() {
    _customDeedController.dispose();
    super.dispose();
  }

  Future<void> _recordDeed(String note) async {
    await ref.read(goodnessGardenProvider.notifier).markTodayDone(note: note);
    if (!mounted) return;
    _customDeedController.clear();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(duration: const Duration(seconds: 2), content: Text('İyilik çiçeğine işlendi: $note')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final GoodnessGardenState garden = ref.watch(goodnessGardenProvider);
    final KissaProgressState kissaProgress = ref.watch(kissaProgressProvider);
    final String displayName = ref.watch(userDisplayNameProvider);
    final AppL10n l10n = AppL10n.of(ref);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color blossomFg = AppColors.accentBlossom.foreground(brightness);
    final Color blossomTint = AppColors.accentBlossom.tint(brightness);
    final Color qiblaFg = AppColors.accentQibla.foreground(brightness);
    final Color qiblaTint = AppColors.accentQibla.tint(brightness);
    final DateTime now = ref.watch(clockProvider)();
    final String todayKey = formatDateKey(now);
    final bool doneToday = garden.isCompletedOn(todayKey);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goodnessGardenTitle(displayName))),
      body: ListView(
        key: const ValueKey<String>('goodness_garden_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          SemseBrassHeader(
            title: l10n.goodnessGardenTitle(displayName),
            subtitle:
                '${garden.totalDeeds} iyilik • ${garden.waterDrops} ${l10n.t('gardenWaterDrops')} • ${garden.bloomedFlowersCount} ${l10n.t('gardenStageTree')}',
          ),
          const SizedBox(height: 14),

          // Canlı İyilik Çiçeği Vitrini
          TezhipFrameBox(
            accentColor: blossomFg,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                GoodnessFlowerWidget(
                  stage: garden.currentStage,
                  size: 138,
                  petalsFilled: garden.petalsInCurrentCycle,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: blossomTint,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${garden.currentStage.localizedLabel(l10n)} (${garden.petalsInCurrentCycle} / 4) · ${garden.waterDrops} ${l10n.t('gardenWaterDrops')}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: blossomFg,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // 4 Aşamalı görsel ilerleme noktaları
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 4; i++) ...[
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: i < garden.petalsInCurrentCycle ? 26 : 12,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i < garden.petalsInCurrentCycle
                              ? blossomFg
                              : blossomFg.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      if (i < 3) const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  doneToday
                      ? 'Bugünün iyilik tohumu sulandı. Kıssa okuyup oyun/akademi tamamladıkça ağacın büyümeye devam eder.'
                      : 'Tohum → Filiz → Yapraklı Fidan → Çiçek Açan Ağaç. Her 4 iyilik veya su damlasıyla yeni bir ağaç çiçek açar.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                if (garden.recentRewards.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final String r in garden.recentRewards.take(4))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: qiblaTint,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.water_drop_outlined,
                                size: 13,
                                color: qiblaFg,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                r,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: qiblaFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                // Hızlı iyilik niyet hapları
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final String deed in kQuickGoodnessDeeds)
                      ActionChip(
                        avatar: Icon(
                          Icons.local_florist_rounded,
                          size: 16,
                          color: blossomFg,
                        ),
                        label: Text(deed),
                        onPressed: () => _recordDeed(deed),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customDeedController,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Kendi iyilik notunu yaz...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final String txt = _customDeedController.text.trim();
                        _recordDeed(
                          txt.isEmpty ? 'Bugün bir gönle dokundum' : txt,
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: blossomFg,
                        minimumSize: const Size(48, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Text('Ekle'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Açan Çiçekler Koleksiyonu
          if (garden.bloomedFlowersCount > 0) ...[
            const SizedBox(height: 16),
            Text('Açan Çiçek Koleksiyonum', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 0; i < garden.bloomedFlowersCount; i++)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GoodnessFlowerWidget(
                            stage: FlowerGrowthStage.bloom,
                            size: 64,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Çiçek #${i + 1}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],

          // Kayıtlı İyilik Günlüğü
          if (garden.notesByDate.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('İyilik Günlüğüm', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final MapEntry<String, String> e
                in garden.notesByDate.entries.toList().reversed.take(7)) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: blossomTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.spa_rounded,
                      color: blossomFg,
                      size: 20,
                    ),
                  ),
                  title: Text(e.value, style: theme.textTheme.bodyMedium),
                  subtitle: Text(e.key, style: theme.textTheme.labelSmall),
                ),
              ),
            ],
          ],

          const SizedBox(height: 14),
          Card(
            child: ListTile(
              key: const ValueKey<String>('open_zakat_calculator_tile'),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: qiblaTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calculate_rounded,
                  color: qiblaFg,
                ),
              ),
              title: const Text('Zekât & Fitre Hesaplayıcı'),
              subtitle: const Text('Diyanet esaslı çevrimdışı hesaplama'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ZakatCalculatorScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('Kıssa Tefekkür Notlarım', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (kissaProgress.reflectionNotes.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Henüz tefekkür notu eklenmedi. Bir kıssa okurken kendi notunuzu kaydedebilirsiniz.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          else
            for (final MapEntry<String, String> entry
                in kissaProgress.reflectionNotes.entries) ...[
              Card(
                child: ListTile(
                  title: Text(entry.value, style: theme.textTheme.bodyMedium),
                  subtitle: Text(entry.key, style: theme.textTheme.labelSmall),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}
