import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../home_vakit/goodness_garden_provider.dart';

@immutable
class HistoryQuestion {
  const HistoryQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.historyNote,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String historyNote;

  factory HistoryQuestion.fromJson(Map<String, dynamic> json) {
    return HistoryQuestion(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      historyNote: (json['history_note'] ?? '').toString(),
    );
  }
}

@immutable
class HistoryChapter {
  const HistoryChapter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.questions,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<HistoryQuestion> questions;

  factory HistoryChapter.fromJson(Map<String, dynamic> json) {
    return HistoryChapter(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      questions: (json['questions'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(HistoryQuestion.fromJson)
          .toList(),
    );
  }
}

const List<HistoryChapter> _kFallbackChapters = <HistoryChapter>[
  HistoryChapter(
    id: 'peygamberler_tarihi',
    title: 'Peygamberler Tarihi',
    subtitle: "Hz. Âdem'den Hz. Îsâ'ya vahiy zinciri",
    questions: <HistoryQuestion>[
      HistoryQuestion(
        question:
            "Kâbe'nin temellerini oğlu Hz. İsmâil ile yükselten peygamber kimdir?",
        options: <String>[
          'Hz. İbrâhîm (a.s.)',
          'Hz. Yûsuf (a.s.)',
          'Hz. Süleyman (a.s.)',
        ],
        correctIndex: 0,
        historyNote:
            "Bakara Suresi 127. ayette Hz. İbrâhîm ve Hz. İsmâil'in Kâbe'nin temellerini yükselttiği bildirilir.",
      ),
    ],
  ),
  HistoryChapter(
    id: 'asr_i_saadet',
    title: 'Asr-ı Saadet',
    subtitle: 'İlk vahiy, Hicret ve Medine kardeşliği',
    questions: <HistoryQuestion>[
      HistoryQuestion(
        question: "Mekke'den Medine'ye Hicret hangi miladi yılda gerçekleşti?",
        options: <String>['610', '622', '630'],
        correctIndex: 1,
        historyNote:
            '622 yılındaki Hicret, Hz. Ömer döneminde Hicri takvimin başlangıcı kabul edildi.',
      ),
    ],
  ),
];

/// Dini Tarih Yolculuğu (4 Kademe + Kronoloji + Kalıcı Kilit Açma + Bahçe Ödülü).
class HistoryJourneyScreen extends ConsumerStatefulWidget {
  const HistoryJourneyScreen({super.key});

  @override
  ConsumerState<HistoryJourneyScreen> createState() =>
      _HistoryJourneyScreenState();
}

class _HistoryJourneyScreenState extends ConsumerState<HistoryJourneyScreen> {
  static const String _prefKey = 'history_completed_chapters_v1';

  List<HistoryChapter> _chapters = _kFallbackChapters;
  Set<String> _completedIds = <String>{};

  static const List<({int year, String title})> _milestones =
      <({int year, String title})>[
    (year: 610, title: 'Hira’da İlk Vahiy'),
    (year: 622, title: 'Mekke’den Medine’ye Hicret'),
    (year: 624, title: 'Bedir Mücadelesi'),
    (year: 630, title: 'Mekke’nin Fethi'),
  ];
  final List<int> _shuffledMilestones = <int>[2, 0, 3, 1];
  int _nextChronoIndex = 0;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> raw = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.gamesData);
      final List<HistoryChapter> parsed =
          (raw['history_chapters'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(HistoryChapter.fromJson)
              .toList();

      Set<String> done = <String>{};
      try {
        final String? saved =
            await ref.read(appDatabaseProvider).getPreference(_prefKey);
        if (saved != null && saved.isNotEmpty) {
          final Object? d = jsonDecode(saved);
          if (d is List) done = d.map((Object? e) => e.toString()).toSet();
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        if (parsed.isNotEmpty) _chapters = parsed;
        _completedIds = done;
      });
    } catch (_) {}
  }

  Future<void> _markChapterCompleted(HistoryChapter ch, AppL10n l10n) async {
    final bool isFirstTime = !_completedIds.contains(ch.id);
    final Set<String> updated = Set<String>.from(_completedIds)..add(ch.id);
    setState(() => _completedIds = updated);
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_prefKey, jsonEncode(updated.toList()));
    } catch (_) {}

    if (isFirstTime) {
      final bool rewarded = await ref
          .read(goodnessGardenProvider.notifier)
          .awardWaterDrop(
            drops: 1,
            reason: ch.title,
            uniqueKey: 'history_${ch.id}',
          );
      if (rewarded && mounted) {
        showAppSnackBar(
          context,
          l10n.t('gardenRewardEarned'),
          isSuccess: true,
        );
      }
    }
  }

  bool _isUnlocked(int index) {
    if (index == 0) return true;
    return _completedIds.contains(_chapters[index - 1].id);
  }

  int get _completedValidCount =>
      _chapters.where((HistoryChapter c) => _completedIds.contains(c.id)).length;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color successColor = isDark ? AppColors.successDark : AppColors.success;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('gameHistoryTitle'))),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('history_journey_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            12,
            AppTheme.pageHorizontalPadding,
            28,
          ),
          children: [
            AppSectionHeader(
              title: l10n.t('historyHeaderTitle'),
              subtitle:
                  '$_completedValidCount/${_chapters.length} · ${l10n.t('historyNotePrefix')}',
            ),
            const SizedBox(height: 8),
            // Görsel ilerleme çubuğu (0/4 -> 1/4 ...)
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                key: const ValueKey<String>('history_progress_bar'),
                value: _chapters.isEmpty
                    ? 0
                    : (_completedValidCount / _chapters.length).clamp(0.0, 1.0),
                minHeight: 6,
                color: successColor,
                backgroundColor: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
              ),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < _chapters.length; i++) ...[
              Builder(
                builder: (BuildContext context) {
                  final HistoryChapter ch = _chapters[i];
                  final bool unlocked = _isUnlocked(i);
                  final bool completed = _completedIds.contains(ch.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppStandardCard(
                      padding: EdgeInsets.zero,
                      borderColor: completed
                          ? successColor.withValues(alpha: 0.45)
                          : null,
                      child: ListTile(
                        key: ValueKey<String>('history_chapter_${ch.id}'),
                        leading: CircleAvatar(
                          backgroundColor: completed
                              ? successColor.withValues(alpha: 0.16)
                              : (unlocked
                                  ? scheme.secondary.withValues(alpha: 0.14)
                                  : scheme.surfaceContainerHigh),
                          child: Icon(
                            completed
                                ? Icons.check_circle_rounded
                                : (unlocked
                                    ? Icons.explore_outlined
                                    : Icons.lock_outline_rounded),
                            color: completed
                                ? successColor
                                : (unlocked
                                    ? (isDark
                                        ? AppColors.darkAccent
                                        : AppColors.aegeanPetrol)
                                    : scheme.onSurfaceVariant),
                          ),
                        ),
                        title: Text(
                          '${i + 1}. ${ch.title}',
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          ch.subtitle,
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: unlocked
                            ? const Icon(Icons.chevron_right_rounded)
                            : Text(
                                l10n.t('historyLocked'),
                                style: theme.textTheme.labelSmall,
                              ),
                        onTap: !unlocked
                            ? () => showAppSnackBar(
                                  context,
                                  l10n.t('historyUnlockHint'),
                                )
                            : () async {
                                final bool? ok =
                                    await Navigator.of(context).push<bool>(
                                  MaterialPageRoute<bool>(
                                    builder: (_) => _HistoryChapterPlayScreen(
                                      chapter: ch,
                                    ),
                                  ),
                                );
                                if (ok == true && mounted) {
                                  await _markChapterCompleted(ch, l10n);
                                }
                              },
                      ),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 16),
            AppSectionHeader(
              title: l10n.t('historyChronoTitle'),
              subtitle: '$_nextChronoIndex / ${_milestones.length}',
              trailing: TextButton(
                onPressed: () => setState(() => _nextChronoIndex = 0),
                child: Text(l10n.t('historyReset')),
              ),
            ),
            const SizedBox(height: 10),
            AppStandardCard(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final int idx in _shuffledMilestones)
                    FilledButton.tonal(
                      key: ValueKey<String>('chrono_item_$idx'),
                      onPressed: idx < _nextChronoIndex
                          ? null
                          : () {
                              if (idx == _nextChronoIndex) {
                                setState(() => _nextChronoIndex++);
                              }
                            },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (idx < _nextChronoIndex) ...[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: successColor,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(
                              idx < _nextChronoIndex
                                  ? '${_milestones[idx].year} · ${_milestones[idx].title}'
                                  : _milestones[idx].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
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

class _HistoryChapterPlayScreen extends ConsumerStatefulWidget {
  const _HistoryChapterPlayScreen({required this.chapter});

  final HistoryChapter chapter;

  @override
  ConsumerState<_HistoryChapterPlayScreen> createState() =>
      _HistoryChapterPlayScreenState();
}

class _HistoryChapterPlayScreenState
    extends ConsumerState<_HistoryChapterPlayScreen> {
  final Map<int, int> _picked = <int, int>{};

  bool get _allAnsweredCorrect {
    if (widget.chapter.questions.isEmpty) return false;
    for (int i = 0; i < widget.chapter.questions.length; i++) {
      if (_picked[i] != widget.chapter.questions[i].correctIndex) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    const Color correctBg = AppColors.success; // #1E875F
    const Color wrongBg = AppColors.error; // #C94040

    return Scaffold(
      appBar: AppBar(title: Text(widget.chapter.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            12,
            AppTheme.pageHorizontalPadding,
            28,
          ),
          children: [
            for (int i = 0; i < widget.chapter.questions.length; i++) ...[
              Builder(
                builder: (BuildContext context) {
                  final HistoryQuestion q = widget.chapter.questions[i];
                  final int? chosen = _picked[i];
                  final bool isChosenCorrect =
                      chosen != null && chosen == q.correctIndex;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: AppStandardCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${i + 1}. ${q.question}',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 12),
                          for (int oi = 0; oi < q.options.length; oi++) ...[
                            Builder(
                              builder: (BuildContext context) {
                                final bool isSelected = chosen == oi;
                                final bool isRightOption = oi == q.correctIndex;
                                final bool showCorrectSolid =
                                    isSelected && isRightOption;
                                final bool showWrongSolid =
                                    isSelected && !isRightOption;
                                final bool showCorrectHint =
                                    chosen != null && !isChosenCorrect && isRightOption;

                                Color bgColor = isDark
                                    ? AppColors.darkSoftSurface
                                    : AppColors.lightSoftSurface;
                                Color borderColor = isDark
                                    ? AppColors.darkLine
                                    : AppColors.lightLine;
                                Color fgColor = isDark
                                    ? AppColors.darkInkText
                                    : AppColors.inkText;
                                IconData? trailingIcon;
                                Color? iconColor;

                                if (showCorrectSolid) {
                                  bgColor = correctBg;
                                  borderColor = correctBg;
                                  fgColor = Colors.white;
                                  trailingIcon = Icons.check_circle_rounded;
                                  iconColor = Colors.white;
                                } else if (showWrongSolid) {
                                  bgColor = wrongBg;
                                  borderColor = wrongBg;
                                  fgColor = Colors.white;
                                  trailingIcon = Icons.cancel_rounded;
                                  iconColor = Colors.white;
                                } else if (showCorrectHint) {
                                  bgColor = correctBg.withValues(alpha: 0.14);
                                  borderColor = correctBg;
                                  fgColor = isDark
                                      ? AppColors.successDark
                                      : correctBg;
                                  trailingIcon = Icons.check_circle_outline_rounded;
                                  iconColor = fgColor;
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: bgColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: BorderSide(
                                        color: borderColor,
                                        width: (showCorrectSolid ||
                                                showWrongSolid ||
                                                showCorrectHint)
                                            ? 1.5
                                            : 1,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      key: ValueKey<String>('hist_q_${i}_$oi'),
                                      onTap: () =>
                                          setState(() => _picked[i] = oi),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                q.options[oi],
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: fgColor,
                                                  fontWeight: (isSelected ||
                                                          showCorrectHint)
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            if (trailingIcon != null) ...[
                                              const SizedBox(width: 8),
                                              Icon(
                                                trailingIcon,
                                                size: 20,
                                                color: iconColor,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                          if (chosen != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (isChosenCorrect ? correctBg : wrongBg)
                                    .withValues(alpha: isDark ? 0.18 : 0.10),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (isChosenCorrect ? correctBg : wrongBg)
                                      .withValues(alpha: 0.40),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        isChosenCorrect
                                            ? Icons.check_circle_rounded
                                            : Icons.cancel_rounded,
                                        size: 16,
                                        color: isChosenCorrect
                                            ? (isDark
                                                ? AppColors.successDark
                                                : correctBg)
                                            : (isDark
                                                ? AppColors.darkError
                                                : wrongBg),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          isChosenCorrect
                                              ? l10n.t('historyCorrectFeedback')
                                              : l10n.t('historyWrongFeedback'),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: isChosenCorrect
                                                ? (isDark
                                                    ? AppColors.successDark
                                                    : correctBg)
                                                : (isDark
                                                    ? AppColors.darkError
                                                    : wrongBg),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${l10n.t('historyNotePrefix')}: ${q.historyNote}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isDark
                                          ? AppColors.darkInkText
                                          : AppColors.inkText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 4),
            FilledButton.icon(
              key: const ValueKey<String>('history_complete_chapter'),
              onPressed: _allAnsweredCorrect
                  ? () => Navigator.of(context).pop(true)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: correctBg,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.verified_rounded, size: 19),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _allAnsweredCorrect
                      ? l10n.t('historyCompleteUnlockBtn')
                      : l10n.t('historyAnswerAllHint'),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
