import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../home_vakit/goodness_garden_provider.dart';
import '../kissa/kissa_library_screen.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;
import 'zakat_calculator_screen.dart';

/// 7 Evreli Yavaş Büyüyen 3D Zeytin Ağacı (`İyilik Bahçesi`) ekranı:
/// - Tek başlık (`AppBar` — tekrarlı üst gradient başlık kaldırıldı)
/// - %30 büyütülmüş 3D zeytin saksısı (`278px`) + haftalık seri rozeti + evreye özel sahih hadis/hikmet kartı
/// - 5 kategorili dokunulabilir hızlı iyilik hapları + özel iyilik girişi
/// - 7 evre rehberi ve yetişen zeytin ağaçları koleksiyonu.
class GoodnessGardenScreen extends ConsumerStatefulWidget {
  const GoodnessGardenScreen({super.key});

  @override
  ConsumerState<GoodnessGardenScreen> createState() =>
      _GoodnessGardenScreenState();
}

class _GoodnessGardenScreenState extends ConsumerState<GoodnessGardenScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _customDeedController = TextEditingController();
  late final AnimationController _waterFxCtrl;
  int _selectedCategoryIdx = 0;

  @override
  void initState() {
    super.initState();
    _waterFxCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
  }

  @override
  void dispose() {
    _waterFxCtrl.dispose();
    _customDeedController.dispose();
    super.dispose();
  }

  Future<void> _recordDeed(String note, AppL10n l10n) async {
    HapticFeedback.lightImpact();
    _waterFxCtrl.forward(from: 0);
    await ref.read(goodnessGardenProvider.notifier).markTodayDone(note: note);
    if (!mounted) return;
    _customDeedController.clear();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('${l10n.t('gardenDeedLogged')}: $note'),
        ),
      );
  }

  Future<void> _harvestTree(AppL10n l10n) async {
    HapticFeedback.mediumImpact();
    final bool ok =
        await ref.read(goodnessGardenProvider.notifier).harvestAndPlantNew();
    if (!ok || !mounted) return;
    _waterFxCtrl.forward(from: 0);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(l10n.t('gardenHarvestSuccess')),
        ),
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
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final DateTime now = ref.watch(clockProvider)();
    final String todayKey = formatDateKey(now);
    final bool doneToday = garden.isCompletedOn(todayKey);
    final String? activeIntention = garden.activeIntentionOn(todayKey);
    final List<String> todayIntentions = garden.intentionsOn(todayKey);
    final OliveGrowthStage stage = garden.oliveStage;
    final OliveStageWisdom wisdom = kOliveStageWisdomMap[stage]!;
    final int streak = garden.streakDays(now);
    final int weeklyCount = garden.completedInLast7Days(now);
    final GoodnessDeedCategory activeCategory =
        kCategorizedGoodnessDeeds[_selectedCategoryIdx];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goodnessGardenTitle(displayName))),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey<String>('goodness_garden_screen'),
            padding: const EdgeInsets.fromLTRB(
              AppTheme.pageHorizontalPadding,
              8,
              AppTheme.pageHorizontalPadding,
              32,
            ),
            children: [
              // 1) Canlı 7 Evreli Büyütülmüş (%30) 3D Zeytin Ağacı Vitrini + Seri & Özet Kapsülleri
              AppStandardCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                borderRadius: 24,
                child: Column(
                  children: [
                    // Kompakt metrik kapsülleri (çift başlık yok!)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _GardenStatChip(
                          key: const ValueKey<String>('garden_stat_drops'),
                          icon: Icons.water_drop_rounded,
                          label:
                              '${garden.activeTreePoints} / 40 ${l10n.t('gardenWaterDrops')}',
                          accent: tokens.accentStart,
                        ),
                        _GardenStatChip(
                          key: const ValueKey<String>('garden_stat_streak'),
                          icon: Icons.local_fire_department_rounded,
                          label:
                              '$streak ${l10n.t('gardenStreakDaysSuffix')} ($weeklyCount/7)',
                          accent: tokens.accentEnd,
                        ),
                        _GardenStatChip(
                          key: const ValueKey<String>('garden_stat_trees'),
                          icon: Icons.park_rounded,
                          label:
                              '${garden.harvestedTrees.length} ${l10n.t('gardenOliveCollectionShort')}',
                          accent: tokens.accentStart,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 3D zeytin saksısı (ekran dengesi için 228px)
                    SizedBox(
                      height: 232,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _waterFxCtrl,
                        builder: (_, _) {
                          final double t = _waterFxCtrl.value;
                          final double breath = t > 0 && t < 1
                              ? 1.0 + 0.045 * math.sin(t * math.pi)
                              : 1.0;
                          final double shimmer =
                              t > 0 && t < 1 ? math.sin(t * math.pi) : 0.0;
                          return Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              GoodnessFlowerWidget(
                                key: const ValueKey<String>(
                                  'olive_tree_3d_widget',
                                ),
                                oliveStage: stage,
                                size: 222,
                                breathScale: breath,
                                shimmerOpacity: shimmer,
                              ),
                              if (t > 0.02 && t < 0.92)
                                Positioned(
                                  top: 14 + t * 145,
                                  child: Opacity(
                                    opacity: (1.0 - t).clamp(0.0, 1.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.water_drop_rounded,
                                          size: 20,
                                          color: tokens.accentStart
                                              .withValues(alpha: 0.92),
                                        ),
                                        const SizedBox(width: 10),
                                        Icon(
                                          Icons.water_drop_rounded,
                                          size: 14,
                                          color: tokens.accentEnd
                                              .withValues(alpha: 0.8),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: tokens.primaryLinearGradient,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${stage.stageNumber}/7 · ${stage.localizedLabel(l10n)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: tokens.onAccent,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 7 Evreli ilerleme şeridi
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final OliveGrowthStage s
                            in OliveGrowthStage.values) ...[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            width: s.stageNumber == stage.stageNumber ? 28 : 14,
                            height: 7,
                            decoration: BoxDecoration(
                              color: s.stageNumber <= stage.stageNumber
                                  ? tokens.accentStart
                                  : tokens.accentStart.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          if (s.stageNumber < 7) const SizedBox(width: 5),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ANLIK NİYET VİTRİNİ (seçildiği/kaydedildiği an hemen görünür!)
                    AnimatedContainer(
                      key: const ValueKey<String>('garden_active_intention_card'),
                      duration: const Duration(milliseconds: 260),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: activeIntention != null
                            ? tokens.accentStart.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              )
                            : tokens.surfaceElevated.withValues(
                                alpha: isDark ? 0.65 : 0.90,
                              ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                activeIntention != null
                                    ? Icons.check_circle_rounded
                                    : Icons.spa_outlined,
                                size: 17,
                                color: tokens.accentStart,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.t('gardenActiveIntentionLabel'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: tokens.accentStart,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              if (activeIntention != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: tokens.primaryLinearGradient,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    todayIntentions.length > 1
                                        ? '${todayIntentions.length} ${l10n.t('gardenTodayDeedsCount')}'
                                        : l10n.t('gardenIntentionSavedBadge'),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                      color: tokens.onAccent,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            activeIntention ?? l10n.t('gardenNoIntentionHint'),
                            key: const ValueKey<String>(
                              'garden_active_intention_text',
                            ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: activeIntention != null
                                  ? tokens.textPrimary
                                  : tokens.textSecondary,
                              fontWeight: activeIntention != null
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              height: 1.38,
                            ),
                          ),
                          if (todayIntentions.length > 1) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final String extra
                                    in todayIntentions.skip(1).take(3))
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.surface
                                          .withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '✓ $extra',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10.5,
                                        color: tokens.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Evreye özel sahih hadis / hikmet kutusu
                    Container(
                      key: const ValueKey<String>('garden_stage_wisdom_card'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated.withValues(
                          alpha: isDark ? 0.72 : 0.85,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '“${wisdom.quote}”',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w500,
                              height: 1.44,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                Icons.verified_outlined,
                                size: 13,
                                color: tokens.accentStart,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  wisdom.source,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: tokens.accentStart,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      garden.canHarvestTree
                          ? l10n.t('gardenReadyToHarvestHint')
                          : (doneToday
                              ? l10n.t('gardenWateredTodayHint')
                              : l10n.t('gardenSevenStageDesc')),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.42,
                        color: tokens.textSecondary,
                      ),
                    ),

                    // Meyveli evrede koleksiyona ekle & yeni fidan dik
                    if (garden.canHarvestTree) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const ValueKey<String>('garden_harvest_btn'),
                          onPressed: () => _harvestTree(l10n),
                          icon: const Icon(Icons.park_rounded, size: 19),
                          label: Text(l10n.t('gardenHarvestBtn')),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2) 5 Kategorili Dokunulabilir Hızlı İyilik Hapları + Özel İyilik Girişi
              AppStandardCard(
                padding: const EdgeInsets.all(16),
                borderRadius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.t('gardenQuickDeedsHeading'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (int i = 0;
                              i < kCategorizedGoodnessDeeds.length;
                              i++) ...[
                            AppPillChip(
                              key: ValueKey<String>(
                                'garden_cat_${kCategorizedGoodnessDeeds[i].id}',
                              ),
                              label:
                                  l10n.t(kCategorizedGoodnessDeeds[i].l10nKey),
                              leadingIcon: kCategorizedGoodnessDeeds[i].icon,
                              selected: _selectedCategoryIdx == i,
                              onTap: () =>
                                  setState(() => _selectedCategoryIdx = i),
                            ),
                            if (i < kCategorizedGoodnessDeeds.length - 1)
                              const SizedBox(width: 7),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (int j = 0; j < activeCategory.deeds.length; j++) ...[
                          Builder(
                            builder: (_) {
                              final String deedText = activeCategory.deeds[j];
                              final bool isPickedToday =
                                  todayIntentions.contains(deedText);
                              return AppTactileScale(
                                key: ValueKey<String>(
                                  'garden_deed_${activeCategory.id}_$j',
                                ),
                                borderRadius: 16,
                                pressedScale: 0.96,
                                onTap: () => _recordDeed(deedText, l10n),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isPickedToday
                                        ? tokens.primaryLinearGradient
                                        : null,
                                    color: isPickedToday
                                        ? null
                                        : tokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isPickedToday
                                            ? Icons.check_circle_rounded
                                            : Icons.add_circle_outline_rounded,
                                        size: 16,
                                        color: isPickedToday
                                            ? tokens.onAccent
                                            : tokens.accentStart,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          deedText,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: isPickedToday
                                                ? tokens.onAccent
                                                : tokens.textPrimary,
                                            fontWeight: isPickedToday
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: tokens.surfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: TextField(
                              controller: _customDeedController,
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: l10n.t('gardenCustomDeedHint'),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          key: const ValueKey<String>('garden_add_deed_btn'),
                          onPressed: () {
                            final String txt =
                                _customDeedController.text.trim();
                            _recordDeed(
                              txt.isEmpty
                                  ? 'Bugün bir gönle dokundum'
                                  : txt,
                              l10n,
                            );
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(56, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: Text(l10n.t('add')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 3) 7 Evre Rehber Şeridi (yatay mini kartlar)
              const SizedBox(height: 16),
              Text(
                l10n.t('gardenStagesHeading'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 114,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: OliveGrowthStage.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, int i) {
                    final OliveGrowthStage s = OliveGrowthStage.values[i];
                    final bool unlocked =
                        garden.activeTreePoints >= s.minPoints || i == 0;
                    final bool current = s == stage;
                    return Container(
                      width: 98,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: current
                            ? tokens.accentStart.withValues(alpha: 0.18)
                            : tokens.surface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: AppShadows.softCard(brightness),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: unlocked ? 1.0 : 0.36,
                            child: Image.asset(
                              s.assetPath,
                              width: 52,
                              height: 52,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.localizedLabel(l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight:
                                  current ? FontWeight.w800 : FontWeight.w600,
                              color: current ? tokens.accentStart : null,
                            ),
                          ),
                          Text(
                            i == 6
                                ? '33+'
                                : '${i == 0 ? 1 : s.minPoints}–${s.maxPoints}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontFeatures: AppTheme.tabularFigures,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // 4) Yetişen Zeytin Ağaçları Koleksiyonum
              if (garden.harvestedTrees.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.t('gardenCollectionTitle'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                AppStandardCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 20,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      for (int i = 0; i < garden.harvestedTrees.length; i++)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GoodnessFlowerWidget(
                              oliveStage: OliveGrowthStage.fruiting,
                              size: 74,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '#${garden.harvestedTrees.length - i} · ${garden.harvestedTrees[i].completedDate}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],

              // 5) Kayıtlı İyilik Günlüğü
              if (garden.notesByDate.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.t('gardenJournalTitle'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final MapEntry<String, String> e
                    in garden.notesByDate.entries.toList().reversed.take(7))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppStandardCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      borderRadius: 16,
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: tokens.accentStart.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.spa_rounded,
                              color: tokens.accentStart,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.value,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                Text(
                                  e.key,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],

              const SizedBox(height: 12),
              AppStandardCard(
                key: const ValueKey<String>('open_zakat_calculator_tile'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                borderRadius: 18,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ZakatCalculatorScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.accentEnd.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.calculate_rounded,
                        color: tokens.accentEnd,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('worshipZakatTitle'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l10n.t('worshipZakatSubtitle'),
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),

              if (kissaProgress.reflectionNotes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.t('gardenReflectionNotesTitle'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final MapEntry<String, String> entry
                    in kissaProgress.reflectionNotes.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppStandardCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(entry.value, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GardenStatChip extends StatelessWidget {
  const _GardenStatChip({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isDark ? AppColors.darkInkText : AppColors.inkText,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
