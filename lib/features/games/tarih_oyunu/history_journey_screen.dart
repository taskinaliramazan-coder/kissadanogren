import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/games/quiz_shuffle_engine.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/content_repository.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_visual_kit.dart';
import '../../../core/widgets/app_svg_icons.dart';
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

/// Dini Tarih Yolculuğu — Zaman çizelgeli 4 Kademe kartları, canlı kronoloji şeridi,
/// kalıcı kilit açma ve İyilik Bahçesi ödülü.
class HistoryJourneyScreen extends ConsumerStatefulWidget {
  const HistoryJourneyScreen({super.key});

  @override
  ConsumerState<HistoryJourneyScreen> createState() =>
      _HistoryJourneyScreenState();
}

class _HistoryJourneyScreenState extends ConsumerState<HistoryJourneyScreen> {
  static const String _prefKey = 'history_completed_chapters_v1';

  List<HistoryChapter> _chapters = _kFallbackChapters;
  List<AtlasHistoryEvent> _atlasEvents = const <AtlasHistoryEvent>[];
  String _selectedEra = 'ALL';
  Set<String> _completedIds = <String>{};

  static const List<AtlasChronoRound> _kFallbackChronoRounds =
      <AtlasChronoRound>[
    AtlasChronoRound(
      id: 'round_siyer_fallback',
      title: 'Asr-ı Saâdet Kronolojisi',
      eraBadge: '610 – 630',
      items: <AtlasChronoItem>[
        AtlasChronoItem(
          year: 610,
          label: 'Hira’da İlk Vahiy',
          source: 'Sahîh-i Buhârî, Bed’ü’l-vahy, 3',
        ),
        AtlasChronoItem(
          year: 622,
          label: 'Mekke’den Medine’ye Hicret',
          source: 'Tevbe Suresi, 9:40',
        ),
        AtlasChronoItem(
          year: 624,
          label: 'Bedir Mücadelesi',
          source: 'Âl-i İmrân Suresi, 3:123',
        ),
        AtlasChronoItem(
          year: 630,
          label: 'Mekke’nin Fethi',
          source: 'İbn Hişâm, es-Sîre, IV, 31',
        ),
      ],
    ),
  ];

  List<AtlasChronoRound> _chronoRounds = _kFallbackChronoRounds;
  int _activeChronoRoundIdx = 0;
  final Set<String> _solvedChronoRoundIds = <String>{};
  List<int> _chronoOrder = <int>[2, 0, 3, 1];
  bool _chronoChecked = false;
  bool _chronoAllCorrect = false;

  AtlasChronoRound get _activeRound =>
      _chronoRounds[_activeChronoRoundIdx.clamp(0, _chronoRounds.length - 1)];

  List<AtlasChronoItem> get _milestones => _activeRound.items;

  List<int> _scrambledIndices(int count) {
    if (count == 4) return <int>[2, 0, 3, 1];
    if (count == 5) return <int>[3, 0, 4, 1, 2];
    final List<int> list = List<int>.generate(count, (int i) => i);
    if (count >= 2) {
      final int first = list.removeAt(0);
      list.add(first);
    }
    return list;
  }

  void _selectChronoRound(int idx) {
    if (idx < 0 || idx >= _chronoRounds.length) return;
    HapticFeedback.selectionClick();
    PlatformContentAudioService.playGameTap();
    setState(() {
      _activeChronoRoundIdx = idx;
      _chronoOrder = _scrambledIndices(_chronoRounds[idx].items.length);
      _chronoChecked = false;
      _chronoAllCorrect = false;
    });
  }

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      List<HistoryChapter> parsed = const <HistoryChapter>[];
      List<AtlasHistoryEvent> atlasEvents = const <AtlasHistoryEvent>[];
      List<AtlasChronoRound> chronoRounds = const <AtlasChronoRound>[];
      try {
        final AtlasBundle bundle =
            await ref.read(contentRepositoryProvider).loadTarihAtlas();
        atlasEvents = bundle.events;
        chronoRounds = bundle.chronologyRounds;
        if (bundle.chapters.isNotEmpty) {
          parsed = bundle.chapters
              .map(
                (AtlasChapterData c) => HistoryChapter(
                  id: c.id,
                  title: c.title,
                  subtitle:
                      '${c.period}${c.summary.isNotEmpty ? ' · ${c.summary}' : ''}',
                  questions: c.questions
                      .map(
                        (SourcedQuizQuestion q) => HistoryQuestion(
                          question: q.question,
                          options: q.options,
                          correctIndex: q.correctIndex,
                          historyNote: '${q.explanation} (${q.source})',
                        ),
                      )
                      .toList(),
                ),
              )
              .toList();
        }
      } catch (_) {}

      if (parsed.isEmpty) {
        final Map<String, dynamic> raw = await ref
            .read(remoteSyncServiceProvider)
            .loadModuleJson(RemoteModuleKey.gamesData);
        parsed =
            (raw['history_chapters'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(HistoryChapter.fromJson)
                .toList();
      }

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
        if (atlasEvents.isNotEmpty) _atlasEvents = atlasEvents;
        if (chronoRounds.isNotEmpty) {
          _chronoRounds = chronoRounds;
          _activeChronoRoundIdx = 0;
          _chronoOrder = _scrambledIndices(chronoRounds.first.items.length);
          _chronoChecked = false;
          _chronoAllCorrect = false;
        }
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

  int get _chronoCorrectSlots {
    int ok = 0;
    for (int i = 0; i < _chronoOrder.length; i++) {
      if (_chronoOrder[i] == i) ok++;
    }
    return ok;
  }

  void _onReorderChrono(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    setState(() {
      final int moved = _chronoOrder.removeAt(oldIndex);
      _chronoOrder.insert(newIndex.clamp(0, _chronoOrder.length), moved);
      _chronoChecked = false;
      _chronoAllCorrect = false;
    });
  }

  void _checkChronoOrder() {
    final bool ok = _chronoCorrectSlots == _milestones.length;
    setState(() {
      _chronoChecked = true;
      _chronoAllCorrect = ok;
      if (ok) {
        _solvedChronoRoundIds.add(_activeRound.id);
      }
    });
    if (ok) {
      HapticFeedback.mediumImpact();
      PlatformContentAudioService.playGameVictory();
    } else {
      HapticFeedback.lightImpact();
      PlatformContentAudioService.playGameWrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color successColor =
        isDark ? AppColors.successDark : AppColors.success;
    final Color petrol =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
    final double progressVal = _chapters.isEmpty
        ? 0.0
        : (_completedValidCount / _chapters.length).clamp(0.0, 1.0);
    final bool chronoDone = _chronoAllCorrect;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSvgIcon(AppSvgIconName.gameAtlas, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.t('gameHistoryTitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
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
            // Üst İlerleme Özeti Kartı
            AppStandardCard(
              padding: const EdgeInsets.all(16),
              borderColor: brass.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppIconBadge(
                        foreground: petrol,
                        background: petrol.withValues(alpha: 0.14),
                        size: 42,
                        borderRadius: 13,
                        child: const AppSvgIcon(
                          AppSvgIconName.gameAtlas,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('historyHeaderTitle'),
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$_completedValidCount/${_chapters.length} ${l10n.t('historyChaptersDoneSuffix')}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: brass,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progressVal),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      builder: (_, double val, _) => LinearProgressIndicator(
                        key: const ValueKey<String>('history_progress_bar'),
                        value: val,
                        minHeight: 7,
                        color: successColor,
                        backgroundColor: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Dikey Zaman Çizelgeli Kademe Kartları
            for (int i = 0; i < _chapters.length; i++)
              Builder(
                builder: (BuildContext context) {
                  final HistoryChapter ch = _chapters[i];
                  final bool unlocked = _isUnlocked(i);
                  final bool completed = _completedIds.contains(ch.id);
                  final bool isCurrentActive = unlocked && !completed;
                  final bool isLast = i == _chapters.length - 1;

                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Sol zaman çizgisi düğümü & bağlantı rayı
                          SizedBox(
                            width: 34,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: completed
                                        ? successColor
                                        : (isCurrentActive
                                            ? petrol
                                            : (isDark
                                                ? AppColors.darkSoftSurface
                                                : AppColors.lightSoftSurface)),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: completed
                                          ? successColor
                                          : (isCurrentActive
                                              ? brass
                                              : scheme.outline),
                                      width: isCurrentActive ? 2.0 : 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: completed
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : (unlocked
                                          ? Text(
                                              '${i + 1}',
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            )
                                          : Icon(
                                              Icons.lock_outline_rounded,
                                              size: 14,
                                              color: scheme.onSurfaceVariant,
                                            )),
                                ),
                                if (!isLast)
                                  Expanded(
                                    child: Container(
                                      width: 2.5,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: completed
                                            ? successColor.withValues(
                                                alpha: 0.65,
                                              )
                                            : scheme.outline,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppStandardCard(
                              key: ValueKey<String>('history_chapter_${ch.id}'),
                              padding: const EdgeInsets.all(14),
                              borderColor: completed
                                  ? successColor.withValues(alpha: 0.48)
                                  : (isCurrentActive
                                      ? petrol.withValues(alpha: 0.48)
                                      : null),
                              onTap: !unlocked
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      showAppSnackBar(
                                        context,
                                        l10n.t('historyUnlockHint'),
                                      );
                                    }
                                  : () async {
                                      final bool? ok =
                                          await Navigator.of(context)
                                              .push<bool>(
                                        MaterialPageRoute<bool>(
                                          builder: (_) =>
                                              _HistoryChapterPlayScreen(
                                            chapter: ch,
                                            stageNumber: i + 1,
                                          ),
                                        ),
                                      );
                                      if (ok == true && mounted) {
                                        await _markChapterCompleted(ch, l10n);
                                      }
                                    },
                              child: Opacity(
                                opacity: unlocked ? 1.0 : 0.72,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 5,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: completed
                                                ? successColor.withValues(
                                                    alpha: 0.15,
                                                  )
                                                : (unlocked
                                                    ? petrol.withValues(
                                                        alpha: 0.13,
                                                      )
                                                    : scheme
                                                        .surfaceContainerHigh),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            '${i + 1}. ${l10n.t('historyStageLabel')}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: completed
                                                  ? successColor
                                                  : (unlocked
                                                      ? petrol
                                                      : scheme
                                                          .onSurfaceVariant),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: completed
                                                ? successColor.withValues(
                                                    alpha: 0.14,
                                                  )
                                                : (unlocked
                                                    ? brass.withValues(
                                                        alpha: 0.16,
                                                      )
                                                    : scheme
                                                        .surfaceContainerHigh),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            completed
                                                ? l10n.t(
                                                    'historyCompletedBadge',
                                                  )
                                                : (unlocked
                                                    ? l10n.t('historyPlayBadge')
                                                    : l10n.t('historyLocked')),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: completed
                                                  ? successColor
                                                  : (unlocked
                                                      ? brass
                                                      : scheme
                                                          .onSurfaceVariant),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${ch.questions.length} ${l10n.t('historyQuestionsUnit')}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                ch.title,
                                                style: theme
                                                    .textTheme.titleMedium,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                ch.subtitle,
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (unlocked) ...[
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            color: completed
                                                ? successColor
                                                : petrol,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 20),

            // Yenilikçi İnteraktif Kronoloji Zaman Çizelgesi (`ReorderableListView` · 6 Tur)
            AppSectionHeader(
              title: l10n.t('historyChronoTitle'),
              trailing: TextButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _chronoOrder = _scrambledIndices(_milestones.length);
                    _chronoChecked = false;
                    _chronoAllCorrect = false;
                  });
                },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(l10n.t('historyReset')),
              ),
            ),
            const SizedBox(height: 8),
            // 6 Tematik Kronoloji Turu Seçicisi
            if (_chronoRounds.length > 1) ...[
              SizedBox(
                height: 38,
                child: ListView.separated(
                  key: const ValueKey<String>('history_chrono_rounds_bar'),
                  scrollDirection: Axis.horizontal,
                  itemCount: _chronoRounds.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, int rIdx) {
                    final AtlasChronoRound rnd = _chronoRounds[rIdx];
                    final bool solved = _solvedChronoRoundIds.contains(rnd.id);
                    return AppPillChip(
                      key: ValueKey<String>('chrono_round_${rnd.id}'),
                      label: solved ? '✓ ${rnd.title}' : rnd.title,
                      selected: rIdx == _activeChronoRoundIdx,
                      onTap: () => _selectChronoRound(rIdx),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            VisualKitCardSurface(
              assetPath: isDark
                  ? AppVisualKit.cardAtlasDark
                  : AppVisualKit.cardAtlasLight,
              borderRadius: 22,
              overlayColor: isDark
                  ? const Color(0xFF0D1317)
                  : const Color(0xFFFAFBFA),
              overlayOpacity: isDark ? 0.56 : 0.72,
              boxShadow: AppShadows.softCard(theme.brightness),
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_activeRound.eraBadge.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: AppColors.primaryGradient,
                            ),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _activeRound.eraBadge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          chronoDone
                              ? l10n.t('dragOrderCorrect')
                              : (_chronoChecked
                                  ? l10n.t('dragOrderRetry')
                                  : l10n.t('dragReorderHint')),
                          key: const ValueKey<String>('history_chrono_feedback'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: chronoDone
                                ? successColor
                                : (_chronoChecked
                                    ? (isDark
                                        ? AppColors.darkError
                                        : AppColors.error)
                                    : scheme.onSurfaceVariant),
                            fontWeight: (chronoDone || _chronoChecked)
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        key: const ValueKey<String>(
                          'history_chrono_counter_badge',
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (chronoDone ? successColor : petrol)
                              .withValues(alpha: isDark ? 0.22 : 0.13),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$_chronoCorrectSlots / ${_milestones.length}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: chronoDone ? successColor : petrol,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Bağlı Dikey Zaman Çizelgesi + Yön İpuçlu Gerçek Sürükle-Bırak
                  ReorderableListView.builder(
                    key: const ValueKey<String>('history_chrono_reorderable'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _chronoOrder.length,
                    onReorderItem: _onReorderChrono,
                    proxyDecorator: (
                      Widget child,
                      int index,
                      Animation<double> animation,
                    ) {
                      return Material(
                        color: Colors.transparent,
                        elevation: 10,
                        shadowColor: Colors.black.withValues(alpha: 0.26),
                        borderRadius: BorderRadius.circular(16),
                        child: child,
                      );
                    },
                    itemBuilder: (BuildContext context, int pos) {
                      final int milestoneIdx = _chronoOrder[pos];
                      final AtlasChronoItem item = _milestones[milestoneIdx];
                      final bool slotRight =
                          _chronoChecked && milestoneIdx == pos;
                      final bool slotWrong =
                          _chronoChecked && milestoneIdx != pos;
                      final bool belongsEarlier = milestoneIdx < pos;
                      final bool isLastSlot = pos == _chronoOrder.length - 1;
                      final Color errorCol =
                          isDark ? AppColors.darkError : AppColors.error;

                      return Padding(
                        key: ValueKey<String>(
                          'chrono_item_${_activeRound.id}_$milestoneIdx',
                        ),
                        padding: EdgeInsets.only(bottom: isLastSlot ? 0 : 8),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Sol bağlı zaman rayı & düğüm noktası
                              SizedBox(
                                width: 30,
                                child: Column(
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      width: 26,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: slotRight
                                            ? successColor
                                            : (slotWrong
                                                ? errorCol.withValues(
                                                    alpha: 0.18,
                                                  )
                                                : AppColors.sagePrimary
                                                    .withValues(alpha: 0.16)),
                                      ),
                                      alignment: Alignment.center,
                                      child: slotRight
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: Colors.white,
                                            )
                                          : Text(
                                              '${pos + 1}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: slotWrong
                                                    ? errorCol
                                                    : AppColors.sagePrimary,
                                                fontWeight: FontWeight.w800,
                                                fontFeatures:
                                                    AppTheme.tabularFigures,
                                              ),
                                            ),
                                    ),
                                    if (!isLastSlot)
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          margin: const EdgeInsets.symmetric(
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: slotRight
                                                ? successColor.withValues(
                                                    alpha: 0.55,
                                                  )
                                                : AppColors.sagePrimary
                                                    .withValues(alpha: 0.25),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: slotRight
                                        ? successColor.withValues(
                                            alpha: isDark ? 0.22 : 0.13,
                                          )
                                        : (slotWrong
                                            ? errorCol.withValues(
                                                alpha: isDark ? 0.16 : 0.10,
                                              )
                                            : (isDark
                                                ? AppColors.darkSoftSurface
                                                : AppColors.cardSurface)),
                                    borderRadius: BorderRadius.circular(15),
                                    boxShadow:
                                        AppShadows.softCard(theme.brightness),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                if (slotRight || chronoDone) ...[
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    margin:
                                                        const EdgeInsets.only(
                                                      right: 7,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: successColor
                                                          .withValues(
                                                        alpha: 0.18,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '${item.year}',
                                                      style: theme
                                                          .textTheme.labelSmall
                                                          ?.copyWith(
                                                        color: successColor,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontFeatures: AppTheme
                                                            .tabularFigures,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                                Expanded(
                                                  child: Text(
                                                    item.label,
                                                    style: theme
                                                        .textTheme.titleSmall
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: slotRight
                                                          ? successColor
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (slotWrong) ...[
                                              const SizedBox(height: 4),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    belongsEarlier
                                                        ? Icons
                                                            .arrow_upward_rounded
                                                        : Icons
                                                            .arrow_downward_rounded,
                                                    size: 13,
                                                    color: errorCol,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    belongsEarlier
                                                        ? l10n.t(
                                                            'chronoHintEarlier',
                                                          )
                                                        : l10n.t(
                                                            'chronoHintLater',
                                                          ),
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: errorCol,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ] else if ((slotRight ||
                                                    chronoDone) &&
                                                item.source.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                item.source,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  fontSize: 10.5,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      ReorderableDragStartListener(
                                        index: pos,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                          child: Icon(
                                            Icons.drag_indicator_rounded,
                                            color: isDark
                                                ? AppColors.darkMutedText
                                                : AppColors.lightMutedText,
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
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const ValueKey<String>('history_chrono_check_btn'),
                    onPressed: _checkChronoOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.sagePrimary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(l10n.t('dragCheckOrderBtn')),
                  ),

                  // Doğrulanan Kronoloji Şeridi
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: !chronoDone
                        ? const SizedBox.shrink()
                        : Container(
                            key: const ValueKey<String>(
                              'history_chrono_timeline',
                            ),
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: successColor.withValues(
                                alpha: isDark ? 0.14 : 0.08,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                for (int k = 0; k < _milestones.length; k++) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.nightCard
                                          : AppColors.cardSurface,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${_milestones[k].year} · ${_milestones[k].label}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (k < _milestones.length - 1)
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 14,
                                      color: brass,
                                    ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
            if (_atlasEvents.isNotEmpty) ...[
              const SizedBox(height: 18),
              _AtlasVerticalTimelineSection(
                key: const ValueKey<String>('history_atlas_timeline_section'),
                events: _atlasEvents,
                selectedEra: _selectedEra,
                onSelectEra: (String era) =>
                    setState(() => _selectedEra = era),
                l10n: l10n,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AtlasVerticalTimelineSection extends StatelessWidget {
  const _AtlasVerticalTimelineSection({
    super.key,
    required this.events,
    required this.selectedEra,
    required this.onSelectEra,
    required this.l10n,
  });

  final List<AtlasHistoryEvent> events;
  final String selectedEra;
  final ValueChanged<String> onSelectEra;
  final AppL10n l10n;

  Color _eraColor(String era, bool isDark) {
    final String low = era.toLowerCase();
    if (low.contains('saadet')) {
      return isDark ? const Color(0xFF6BB7AA) : const Color(0xFF4F948A);
    }
    if (low.contains('hulef') || low.contains('râşid') || low.contains('rasid')) {
      return isDark ? const Color(0xFF7CA8D6) : const Color(0xFF3E698C);
    }
    if (low.contains('endül') || low.contains('endul')) {
      return isDark ? const Color(0xFFC8A772) : const Color(0xFF9A7742);
    }
    if (low.contains('selçuk') || low.contains('selcuk')) {
      return isDark ? const Color(0xFF75B5C8) : const Color(0xFF2D7689);
    }
    if (low.contains('osman')) {
      return isDark ? const Color(0xFF9F91C9) : const Color(0xFF5D4F8C);
    }
    return isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;
  }

  void _openEventDetail(BuildContext context, AtlasHistoryEvent ev, Color col) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        final ThemeData theme = Theme.of(ctx);
        final bool isDark = theme.brightness == Brightness.dark;
        return AppBottomSheetShell(
          key: const ValueKey<String>('history_event_detail_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${ev.yearLabel} · ${ev.era}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: col,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ev.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  ev.summary,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSoftSurface
                        : AppColors.lightSoftSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.verified_outlined, size: 15, color: col),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${l10n.t('sourceLabelPrefix')}: ${ev.source}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color accent =
        isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;

    final List<String> eras = <String>['ALL'];
    for (final AtlasHistoryEvent e in events) {
      if (e.era.isNotEmpty && !eras.contains(e.era)) eras.add(e.era);
    }
    final List<AtlasHistoryEvent> visible = selectedEra == 'ALL'
        ? events
        : events.where((AtlasHistoryEvent e) => e.era == selectedEra).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const AppSvgIcon(AppSvgIconName.gameAtlas, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('atlasTimelineTitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    l10n.t('atlasTapDetailHint'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isDark
                          ? AppColors.darkMutedText
                          : AppColors.lightMutedText,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${visible.length}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final String era in eras) ...[
                AppPillChip(
                  label: era == 'ALL' ? l10n.t('meclisCatAll') : era,
                  selected: selectedEra == era,
                  onTap: () => onSelectEra(era),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < visible.length; i++) ...[
          if (selectedEra == 'ALL' &&
              (i == 0 || visible[i].era != visible[i - 1].era))
            Builder(
              builder: (_) {
                final Color eraCol = _eraColor(visible[i].era, isDark);
                return Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12, bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: eraCol.withValues(alpha: isDark ? 0.24 : 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          visible[i].era,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: eraCol,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 1.4,
                          color: eraCol.withValues(alpha: 0.22),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          Builder(
            builder: (_) {
              final Color eraCol = _eraColor(visible[i].era, isDark);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kesintisiz dönem renkli bağlantı rayı + hizalı yıl kapsülü
                    SizedBox(
                      width: 58,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          if (i > 0)
                            Positioned(
                              top: 0,
                              height: 16,
                              child: Container(
                                width: 2.5,
                                color: eraCol.withValues(alpha: 0.34),
                              ),
                            ),
                          if (i < visible.length - 1)
                            Positioned(
                              top: 28,
                              bottom: 0,
                              child: Container(
                                width: 2.5,
                                color: eraCol.withValues(alpha: 0.34),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: 56,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: eraCol.withValues(
                                  alpha: isDark ? 0.26 : 0.16,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  visible[i].yearLabel,
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: eraCol,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: i == visible.length - 1 ? 0 : 12,
                        ),
                        child: AppStandardCard(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 18,
                          surfaceVariant: i % 2,
                          onTap: () =>
                              _openEventDetail(context, visible[i], eraCol),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      visible[i].title,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: eraCol,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                visible[i].summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : AppColors.lightMutedText,
                                  height: 1.42,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${l10n.t('sourceLabelPrefix')}: ${visible[i].source}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: eraCol,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _HistoryChapterPlayScreen extends ConsumerStatefulWidget {
  const _HistoryChapterPlayScreen({
    required this.chapter,
    required this.stageNumber,
  });

  final HistoryChapter chapter;
  final int stageNumber;

  @override
  ConsumerState<_HistoryChapterPlayScreen> createState() =>
      _HistoryChapterPlayScreenState();
}

class _HistoryChapterPlayScreenState
    extends ConsumerState<_HistoryChapterPlayScreen> {
  late final List<ShuffledQuizItem<HistoryQuestion>> _shuffledQuestions;
  final Map<int, int> _picked = <int, int>{};

  @override
  void initState() {
    super.initState();
    _shuffledQuestions =
        QuizShuffleEngine.instance.prepareSession<HistoryQuestion>(
      poolKey: 'history_chapter_${widget.chapter.id}',
      items: widget.chapter.questions,
      idOf: (HistoryQuestion q) => '${widget.chapter.id}_${q.question}',
      optionsOf: (HistoryQuestion q) => q.options,
      correctIndexOf: (HistoryQuestion q) => q.correctIndex,
      recordAsSeen: false,
    );
  }

  int get _correctCount {
    int count = 0;
    for (int i = 0; i < _shuffledQuestions.length; i++) {
      if (_picked[i] == _shuffledQuestions[i].correctIndex) count++;
    }
    return count;
  }

  bool get _allAnsweredCorrect {
    if (_shuffledQuestions.isEmpty) return false;
    return _correctCount == _shuffledQuestions.length;
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    const Color correctBg = AppColors.success; // #1E875F
    const Color wrongBg = AppColors.error; // #C94040
    final int total = widget.chapter.questions.length;
    final double ratio = total == 0 ? 0.0 : (_correctCount / total).clamp(0.0, 1.0);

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
            // Bölüm ilerleme şeridi
            AppStandardCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.stageNumber}. ${l10n.t('historyStageLabel')}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${l10n.t('historyChapterProgress')}: $_correctCount / $total',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark ? AppColors.successDark : correctBg,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: ratio),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      builder: (_, double val, _) => LinearProgressIndicator(
                        value: val,
                        minHeight: 6,
                        color: correctBg,
                        backgroundColor: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            for (int i = 0; i < _shuffledQuestions.length; i++)
              Builder(
                builder: (BuildContext context) {
                  final ShuffledQuizItem<HistoryQuestion> item =
                      _shuffledQuestions[i];
                  final HistoryQuestion q = HistoryQuestion(
                    question: item.original.question,
                    options: item.options,
                    correctIndex: item.correctIndex,
                    historyNote: item.original.historyNote,
                  );
                  final int? chosen = _picked[i];
                  final bool isChosenCorrect =
                      chosen != null && chosen == q.correctIndex;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: AppStandardCard(
                      padding: const EdgeInsets.all(16),
                      borderColor: isChosenCorrect
                          ? correctBg.withValues(alpha: 0.45)
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${i + 1}. ${q.question}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (int oi = 0; oi < q.options.length; oi++)
                            Builder(
                              builder: (BuildContext context) {
                                final bool isSelected = chosen == oi;
                                final bool isRightOption =
                                    oi == q.correctIndex;
                                final bool showCorrectSolid =
                                    isSelected && isRightOption;
                                final bool showWrongSolid =
                                    isSelected && !isRightOption;
                                final bool showCorrectHint = chosen != null &&
                                    !isChosenCorrect &&
                                    isRightOption;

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
                                  trailingIcon =
                                      Icons.check_circle_outline_rounded;
                                  iconColor = fgColor;
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: AppTactileScale(
                                    key: ValueKey<String>('hist_q_${i}_$oi'),
                                    borderRadius: 14,
                                    onTap: () {
                                      if (oi == q.correctIndex) {
                                        HapticFeedback.mediumImpact();
                                        PlatformContentAudioService
                                            .playGameCorrect();
                                      } else {
                                        HapticFeedback.lightImpact();
                                        PlatformContentAudioService
                                            .playGameWrong();
                                      }
                                      setState(() => _picked[i] = oi);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 190),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bgColor,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: borderColor,
                                          width: (showCorrectSolid ||
                                                  showWrongSolid ||
                                                  showCorrectHint)
                                              ? 1.5
                                              : 1.0,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 26,
                                            height: 26,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: (showCorrectSolid ||
                                                      showWrongSolid)
                                                  ? Colors.white.withValues(
                                                      alpha: 0.22,
                                                    )
                                                  : (isDark
                                                      ? AppColors.nightCard
                                                      : AppColors.cardSurface),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              String.fromCharCode(65 + oi),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: fgColor,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              q.options[oi],
                                              style: theme.textTheme.bodyMedium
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
                                );
                              },
                            ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: chosen == null
                                ? const SizedBox.shrink()
                                : Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: (isChosenCorrect
                                              ? correctBg
                                              : wrongBg)
                                          .withValues(
                                        alpha: isDark ? 0.18 : 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: (isChosenCorrect
                                                ? correctBg
                                                : wrongBg)
                                            .withValues(alpha: 0.40),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                                    ? l10n.t(
                                                        'historyCorrectFeedback',
                                                      )
                                                    : l10n.t(
                                                        'historyWrongFeedback',
                                                      ),
                                                style: theme
                                                    .textTheme.labelMedium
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
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: isDark
                                                ? AppColors.darkInkText
                                                : AppColors.inkText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 4),
            FilledButton.icon(
              key: const ValueKey<String>('history_complete_chapter'),
              onPressed: _allAnsweredCorrect
                  ? () => Navigator.of(context).pop(true)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: correctBg,
                foregroundColor: Colors.white,
                disabledBackgroundColor: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
                disabledForegroundColor: isDark
                    ? AppColors.darkInkText.withValues(alpha: 0.75)
                    : AppColors.lapisPrimary.withValues(alpha: 0.75),
              ),
              icon: Icon(
                _allAnsweredCorrect
                    ? Icons.verified_rounded
                    : Icons.lock_outline_rounded,
                size: 19,
              ),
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
