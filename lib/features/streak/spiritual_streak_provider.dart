import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;

enum SpiritualActivity {
  calendarTear('calendar', 'Takvim'),
  kissaRead('kissa', 'Kıssa'),
  zikir('zikir', 'Zikir');

  const SpiritualActivity(this.storageKey, this.label);
  final String storageKey;
  final String label;
}

@immutable
class SpiritualStreakState {
  const SpiritualStreakState({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDate,
    this.todayDateKey,
    this.todayActivities = const <String>{},
    this.totalTornLeaves = 0,
    this.totalKissaReads = 0,
    this.totalZikirDays = 0,
    this.isLoaded = false,
  });

  final int currentStreak;
  final int longestStreak;
  final String? lastActiveDate;
  final String? todayDateKey;
  final Set<String> todayActivities;
  final int totalTornLeaves;
  final int totalKissaReads;
  final int totalZikirDays;
  final bool isLoaded;

  bool hasCompletedToday(SpiritualActivity activity) =>
      todayActivities.contains(activity.storageKey);

  SpiritualStreakState copyWith({
    int? currentStreak,
    int? longestStreak,
    String? lastActiveDate,
    String? todayDateKey,
    Set<String>? todayActivities,
    int? totalTornLeaves,
    int? totalKissaReads,
    int? totalZikirDays,
    bool? isLoaded,
  }) {
    return SpiritualStreakState(
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      todayDateKey: todayDateKey ?? this.todayDateKey,
      todayActivities: todayActivities ?? this.todayActivities,
      totalTornLeaves: totalTornLeaves ?? this.totalTornLeaves,
      totalKissaReads: totalKissaReads ?? this.totalKissaReads,
      totalZikirDays: totalZikirDays ?? this.totalZikirDays,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

/// Günlük manevi seriyi (takvim yırtma, kıssa okuma, zikir) yerel Drift DB'de saklar.
class SpiritualStreakController extends Notifier<SpiritualStreakState> {
  static const String prefKey = 'spiritual_streak_v1';

  @override
  SpiritualStreakState build() {
    Future<void>.microtask(_hydrate);
    return const SpiritualStreakState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(prefKey);
      if (!ref.mounted) return;
      final String todayKey = formatDateKey(ref.read(clockProvider)());
      if (raw == null || raw.trim().isEmpty) {
        state = SpiritualStreakState(todayDateKey: todayKey, isLoaded: true);
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        state = SpiritualStreakState(todayDateKey: todayKey, isLoaded: true);
        return;
      }
      final String? storedDate = decoded['todayDateKey'] as String?;
      final Set<String> todaySet = storedDate == todayKey
          ? ((decoded['todayActivities'] as List<dynamic>? ?? const <dynamic>[])
              .map((Object? e) => e.toString())
              .toSet())
          : <String>{};
      state = SpiritualStreakState(
        currentStreak: (decoded['currentStreak'] as num?)?.toInt() ?? 0,
        longestStreak: (decoded['longestStreak'] as num?)?.toInt() ?? 0,
        lastActiveDate: decoded['lastActiveDate'] as String?,
        todayDateKey: todayKey,
        todayActivities: todaySet,
        totalTornLeaves: (decoded['totalTornLeaves'] as num?)?.toInt() ?? 0,
        totalKissaReads: (decoded['totalKissaReads'] as num?)?.toInt() ?? 0,
        totalZikirDays: (decoded['totalZikirDays'] as num?)?.toInt() ?? 0,
        isLoaded: true,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isLoaded: true);
      }
    }
  }

  Future<void> recordActivity(SpiritualActivity activity) async {
    final DateTime now = ref.read(clockProvider)();
    final String todayKey = formatDateKey(now);
    final String yesterdayKey =
        formatDateKey(now.subtract(const Duration(days: 1)));

    final Set<String> updatedToday = state.todayDateKey == todayKey
        ? Set<String>.from(state.todayActivities)
        : <String>{};
    final bool alreadyDoneToday = updatedToday.contains(activity.storageKey);
    updatedToday.add(activity.storageKey);

    int nextStreak = state.currentStreak;
    if (state.lastActiveDate == todayKey) {
      nextStreak = nextStreak == 0 ? 1 : nextStreak;
    } else if (state.lastActiveDate == yesterdayKey) {
      nextStreak = state.currentStreak + 1;
    } else {
      nextStreak = 1;
    }
    final int nextLongest =
        nextStreak > state.longestStreak ? nextStreak : state.longestStreak;

    final SpiritualStreakState nextState = state.copyWith(
      currentStreak: nextStreak,
      longestStreak: nextLongest,
      lastActiveDate: todayKey,
      todayDateKey: todayKey,
      todayActivities: updatedToday,
      totalTornLeaves: activity == SpiritualActivity.calendarTear
          ? state.totalTornLeaves + 1
          : state.totalTornLeaves,
      totalKissaReads:
          activity == SpiritualActivity.kissaRead && !alreadyDoneToday
              ? state.totalKissaReads + 1
              : state.totalKissaReads,
      totalZikirDays: activity == SpiritualActivity.zikir && !alreadyDoneToday
          ? state.totalZikirDays + 1
          : state.totalZikirDays,
      isLoaded: true,
    );
    state = nextState;

    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference(
        prefKey,
        jsonEncode(<String, Object?>{
          'currentStreak': nextState.currentStreak,
          'longestStreak': nextState.longestStreak,
          'lastActiveDate': nextState.lastActiveDate,
          'todayDateKey': nextState.todayDateKey,
          'todayActivities': nextState.todayActivities.toList(),
          'totalTornLeaves': nextState.totalTornLeaves,
          'totalKissaReads': nextState.totalKissaReads,
          'totalZikirDays': nextState.totalZikirDays,
        }),
      );
    } catch (_) {
      // Test ortamı veya geçici hata durumunda bellek içi seri korunur.
    }
  }
}

final spiritualStreakProvider =
    NotifierProvider<SpiritualStreakController, SpiritualStreakState>(
  SpiritualStreakController.new,
);

/// Ana ekranda günlük kıssa, takvim yaprağı ve zikir serisini sakin dille gösteren özet kart.
class SpiritualStreakCard extends ConsumerWidget {
  const SpiritualStreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SpiritualStreakState streak = ref.watch(spiritualStreakProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return Container(
      key: const ValueKey<String>('spiritual_streak_card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: isDark ? 0.32 : 0.45),
        ),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.champagneGold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.workspace_premium_outlined,
                  size: 18,
                  color: isDark
                      ? AppColors.champagneGoldLight
                      : AppColors.champagneGoldDeep,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Günlük Manevi Seri',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      streak.currentStreak > 0
                          ? '${streak.currentStreak} gündür düzenli devam ediyorsunuz'
                          : 'Bugün bir takvim yaprağı çevirin veya zikir çekin',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.champagneGold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${streak.currentStreak} gün',
                  key: const ValueKey<String>('spiritual_streak_count'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isDark
                        ? AppColors.champagneGoldLight
                        : AppColors.champagneGoldDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final SpiritualActivity act in SpiritualActivity.values)
                _StreakPill(
                  label: act.label,
                  done: streak.hasCompletedToday(act),
                  scheme: scheme,
                  isDark: isDark,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({
    required this.label,
    required this.done,
    required this.scheme,
    required this.isDark,
  });

  final String label;
  final bool done;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final Color fg = done
        ? (isDark ? AppColors.darkText : AppColors.deepSage)
        : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done
            ? AppColors.mintGreen.withValues(alpha: isDark ? 0.22 : 0.26)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: done ? AppColors.mintGreen : scheme.outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 14,
            color: done ? scheme.primary : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
