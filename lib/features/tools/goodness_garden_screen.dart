import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ornate_headers.dart';
import '../../core/widgets/pattern_painters.dart';
import '../home_vakit/goodness_garden_provider.dart';
import '../kissa/kissa_library_screen.dart';
import 'zakat_calculator_screen.dart';

/// `[İsim]'in İyilik Bahçesi`, Tefekkür Notları ve Zekât Hesaplayıcı araçları.
class GoodnessGardenScreen extends ConsumerWidget {
  const GoodnessGardenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoodnessGardenState garden = ref.watch(goodnessGardenProvider);
    final KissaProgressState kissaProgress = ref.watch(kissaProgressProvider);
    final String displayName = ref.watch(userDisplayNameProvider);
    final AppL10n l10n = AppL10n.of(ref);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goodnessGardenTitle(displayName))),
      body: ListView(
        key: const ValueKey<String>('goodness_garden_screen'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          SemseBrassHeader(
            title: l10n.goodnessGardenTitle(displayName),
            subtitle:
                '${garden.totalDeeds} iyilik günü • ${garden.bloomedFlowersCount} açan çiçek',
          ),
          const SizedBox(height: 14),
          TezhipFrameBox(
            child: Column(
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 0; i < garden.bloomedFlowersCount; i++)
                      const GoodnessFlowerWidget(
                        stage: FlowerGrowthStage.bloom,
                        size: 56,
                      ),
                    GoodnessFlowerWidget(stage: garden.currentStage, size: 64),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Mevcut aşama: ${garden.currentStage.label}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.dawnCopper,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Her 4 iyilik onayında bahçende yeni bir çiçek açar.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              key: const ValueKey<String>('open_zakat_calculator_tile'),
              leading: Icon(
                Icons.calculate_outlined,
                color: theme.colorScheme.primary,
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
