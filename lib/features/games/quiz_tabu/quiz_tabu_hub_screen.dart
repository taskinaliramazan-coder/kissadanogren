import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/config/ad_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/games/quiz_shuffle_engine.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/content_repository.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_visual_kit.dart';
import '../../../core/widgets/app_svg_icons.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../home_vakit/goodness_garden_provider.dart';

@immutable
class _QuizQuestion {
  const _QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
    this.category = 'Siyer',
    this.source = '',
    this.questionType = 'kavram_kaynak',
  });

  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;
  final String category;
  final String source;
  final String questionType;

  factory _QuizQuestion.fromJson(Map<String, dynamic> json) {
    final String qText = (json['question'] ?? '').toString();
    return _QuizQuestion(
      id: (json['id'] ?? qText.hashCode.toString()).toString(),
      question: qText,
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      note: (json['explanation'] ?? json['note'] ?? '').toString(),
      category: (json['category'] ?? 'Siyer').toString(),
      source: (json['source'] ?? 'Diyanet İşleri Başkanlığı').toString(),
      questionType: (json['question_type'] ?? 'kavram_kaynak').toString(),
    );
  }
}

const List<_QuizQuestion> _kFallbackQuiz = <_QuizQuestion>[
  _QuizQuestion(
    id: 'fb_01',
    category: "Kur'an",
    question: "Kur'an-ı Kerim'in ilk suresi hangisidir?",
    options: <String>['Fâtiha', 'Bakara', 'İhlâs'],
    correctIndex: 0,
    note: 'Fâtiha Suresi 7 ayettir ve namazın her rekâtında okunur.',
    source: "Kur'an-ı Kerim, Fâtiha Suresi, 1:1–7",
  ),
  _QuizQuestion(
    id: 'fb_02',
    category: 'Siyer',
    question:
        "'Ameller ancak niyetlere göredir' hadisi hangi iki temel eserde yer alır?",
    options: <String>['Buhârî ve Müslim', 'Yalnızca yerel anlatı', 'Şiir divanı'],
    correctIndex: 0,
    note: 'İmam Nevevî’nin 40 Hadis derlemesinin ilk hadisidir; ibadetin ruhu samimi niyettir.',
    source: "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1; Sahîh-i Müslim, İmâre, 155",
  ),
  _QuizQuestion(
    id: 'fb_03',
    category: 'Fıkıh',
    question: 'Namaza başlarken alınan ilk tekbire ne ad verilir?',
    options: <String>['İftitah Tekbiri', 'Teşrik Tekbiri', 'Kunut'],
    correctIndex: 0,
    note: "İftitah tekbiri namazın başlangıç şartlarındandır ('Allahu Ekber').",
    source: 'Diyanet İslam İlmihali, I, 232',
  ),
];

const List<({String id, String rawName, String l10nKey})> _kMeclisCategories =
    <({String id, String rawName, String l10nKey})>[
  (id: 'all', rawName: 'ALL', l10nKey: 'meclisCatAll'),
  (id: 'siyer', rawName: 'Siyer', l10nKey: 'meclisCatSiyer'),
  (id: 'fikih', rawName: 'Fıkıh', l10nKey: 'meclisCatFikih'),
  (id: 'kuran', rawName: "Kur'an", l10nKey: 'meclisCatKuran'),
  (id: 'sahabe', rawName: 'Sahabe', l10nKey: 'meclisCatSahabe'),
  (id: 'medeniyet', rawName: 'İslam Medeniyeti', l10nKey: 'meclisCatMedeniyet'),
];

/// Bağımsız tam ekran **Bilgi Yarışması** ekranı.
/// Seri/ilerleme HUD göstergesi, animasyonlu şıklar ve kaynaklı açıklama kartı sunar.
class QuizTabuHubScreen extends ConsumerStatefulWidget {
  const QuizTabuHubScreen({super.key});

  @override
  ConsumerState<QuizTabuHubScreen> createState() => _QuizTabuHubScreenState();
}

class _QuizTabuHubScreenState extends ConsumerState<QuizTabuHubScreen> {
  static const String _streakPrefKey = 'games_daily_streak_v1';

  List<_QuizQuestion> _allQuestions = _kFallbackQuiz;
  List<ShuffledQuizItem<_QuizQuestion>> _sessionQuestions =
      const <ShuffledQuizItem<_QuizQuestion>>[];
  String _selectedCatId = 'all';
  int _index = 0;

  List<ShuffledQuizItem<_QuizQuestion>> _buildShuffledDeck(
    List<_QuizQuestion> source,
    String catId,
  ) {
    List<_QuizQuestion> pool = source;
    if (catId != 'all') {
      final String? match = _kMeclisCategories
          .where((c) => c.id == catId)
          .map((c) => c.rawName)
          .firstOrNull;
      if (match != null) {
        final List<_QuizQuestion> filtered =
            source.where((q) => q.category == match).toList();
        if (filtered.isNotEmpty) pool = filtered;
      }
    }
    return QuizShuffleEngine.instance.prepareSession<_QuizQuestion>(
      poolKey: 'ilim_meclisi_$catId',
      items: pool,
      idOf: (_QuizQuestion q) => q.id,
      optionsOf: (_QuizQuestion q) => q.options,
      correctIndexOf: (_QuizQuestion q) => q.correctIndex,
      questionTypeOf: (_QuizQuestion q) => q.questionType,
      limit: pool.length > 12 ? 12 : pool.length,
    );
  }

  List<_QuizQuestion> get _questions {
    if (_sessionQuestions.isEmpty) {
      _sessionQuestions = _buildShuffledDeck(_allQuestions, _selectedCatId);
    }
    return _sessionQuestions
        .map(
          (ShuffledQuizItem<_QuizQuestion> item) => _QuizQuestion(
            id: item.id,
            question: item.original.question,
            options: item.options,
            correctIndex: item.correctIndex,
            note: item.original.note,
            category: item.original.category,
            source: item.original.source,
            questionType: item.questionType.key,
          ),
        )
        .toList();
  }
  int? _selectedOption;
  int _stars = 0;
  int _currentCombo = 0;
  int _bestCombo = 0;
  int _dailyStreak = 1;
  bool _roundFinished = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final List<SourcedQuizQuestion> meclis =
          await ref.read(contentRepositoryProvider).loadIlimMeclisiQuestions();
      List<_QuizQuestion> combined = meclis
          .map(
            (SourcedQuizQuestion q) => _QuizQuestion(
              id: q.id.isEmpty ? q.question.hashCode.toString() : q.id,
              category: q.category.isEmpty ? 'Siyer' : q.category,
              question: q.question,
              options: q.options,
              correctIndex: q.correctIndex,
              note: q.explanation,
              source: q.source,
              questionType: q.questionType,
            ),
          )
          .toList();

      if (combined.isEmpty) {
        final Map<String, dynamic> raw = await ref
            .read(remoteSyncServiceProvider)
            .loadModuleJson(RemoteModuleKey.gamesData);
        final List<_QuizQuestion> loaded =
            (raw['quiz_questions'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(_QuizQuestion.fromJson)
                .toList();
        final List<_QuizQuestion> extra =
            (raw['ludo_hikmet_questions'] as List<dynamic>? ??
                    const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(_QuizQuestion.fromJson)
                .toList();
        combined = <_QuizQuestion>[...loaded, ...extra];
      }

      int savedStreak = 1;
      try {
        final String? s =
            await ref.read(appDatabaseProvider).getPreference(_streakPrefKey);
        savedStreak = int.tryParse(s ?? '') ?? 1;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        if (combined.isNotEmpty) {
          _allQuestions = combined;
          _sessionQuestions = _buildShuffledDeck(combined, _selectedCatId);
          _index = 0;
          _selectedOption = null;
        }
        _dailyStreak = savedStreak;
      });
    } catch (_) {}
  }

  Future<void> _incrementStreak() async {
    final int next = _dailyStreak + 1;
    setState(() => _dailyStreak = next);
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_streakPrefKey, '$next');
    } catch (_) {}
  }

  void _pickOption(int optionIndex, _QuizQuestion q) {
    if (_selectedOption != null) return;
    final bool isRight = optionIndex == q.correctIndex;
    if (isRight) {
      HapticFeedback.mediumImpact();
      PlatformContentAudioService.playGameCorrect();
    } else {
      HapticFeedback.lightImpact();
      PlatformContentAudioService.playGameWrong();
    }
    setState(() {
      _selectedOption = optionIndex;
      if (isRight) {
        _stars++;
        _currentCombo++;
        if (_currentCombo > _bestCombo) {
          _bestCombo = _currentCombo;
        }
      } else {
        _currentCombo = 0;
      }
    });
  }

  Future<void> _nextQuestion(AppL10n l10n) async {
    if (_index + 1 >= _questions.length) {
      PlatformContentAudioService.playGameVictory();
      setState(() => _roundFinished = true);
      await _incrementStreak();
      await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
            drops: 1,
            reason: l10n.t('gameQuizTitle'),
          );
      if (mounted) {
        showAppSnackBar(
          context,
          l10n.t('gardenRewardEarned'),
          isSuccess: true,
        );
      }
      await ref
          .read(adServiceProvider)
          .showInterstitialIfAllowed(AdPolicyZone.adultGameRoundEnd);
    } else {
      setState(() {
        _index++;
        _selectedOption = null;
      });
    }
  }

  void _restartQuiz() {
    setState(() {
      _sessionQuestions = _buildShuffledDeck(_allQuestions, _selectedCatId);
      _index = 0;
      _selectedOption = null;
      _stars = 0;
      _currentCombo = 0;
      _bestCombo = 0;
      _roundFinished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
    final Color petrol =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;

    final int total = _questions.length;
    final _QuizQuestion q = _questions[_index % total];
    final double progress =
        _roundFinished ? 1.0 : ((_index + (_selectedOption != null ? 1 : 0)) / total).clamp(0.0, 1.0);
    final int accuracyPct = total == 0 ? 0 : ((_stars / total) * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSvgIcon(AppSvgIconName.gameMeclis, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.t('gameQuizTitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('quiz_tabu_hub_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            12,
            AppTheme.pageHorizontalPadding,
            28,
          ),
          children: [
            // Kategori Seçimi (Siyer, Fıkıh, Kur'an, Sahabe, İslam Medeniyeti)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final cat in _kMeclisCategories) ...[
                    AppPillChip(
                      key: ValueKey<String>('quiz_cat_${cat.id}'),
                      label: l10n.t(cat.l10nKey),
                      selected: _selectedCatId == cat.id,
                      onTap: () {
                        if (_selectedCatId == cat.id) return;
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedCatId = cat.id;
                          _sessionQuestions =
                              _buildShuffledDeck(_allQuestions, cat.id);
                          _index = 0;
                          _selectedOption = null;
                          _stars = 0;
                          _currentCombo = 0;
                          _roundFinished = false;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Seri, Combo & İlerleme HUD Kartı
            AppStandardCard(
              key: const ValueKey<String>('quiz_hud_card'),
              padding: const EdgeInsets.all(14),
              borderColor: brass.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _QuizMetricPill(
                        icon: Icons.local_fire_department_rounded,
                        label: '${l10n.t('quizDailyStreak')}: $_dailyStreak',
                        color: brass,
                      ),
                      _QuizMetricPill(
                        icon: Icons.star_rounded,
                        label: '${l10n.t('quizPointsLabel')}: $_stars',
                        color: petrol,
                      ),
                      if (_currentCombo >= 2)
                        AnimatedScale(
                          scale: 1.0,
                          duration: const Duration(milliseconds: 220),
                          child: _QuizMetricPill(
                            key: const ValueKey<String>('quiz_combo_badge'),
                            icon: Icons.bolt_rounded,
                            label: '$_currentCombo× ${l10n.t('quizComboBadge')}',
                            color: isDark
                                ? AppColors.successDark
                                : AppColors.success,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.t('quizQuestionProgress')} ${_roundFinished ? total : _index + 1} / $total',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: brass,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      builder: (_, double val, _) => LinearProgressIndicator(
                        key: const ValueKey<String>('quiz_progress_bar'),
                        value: val,
                        minHeight: 7,
                        color: petrol,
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

            if (_roundFinished)
              AppStandardCard(
                key: const ValueKey<String>('quiz_summary_card'),
                padding: const EdgeInsets.all(22),
                borderColor: brass.withValues(alpha: 0.55),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AppIconBadge(
                        foreground: brass,
                        background: brass.withValues(alpha: 0.16),
                        size: 56,
                        borderRadius: 18,
                        child: Icon(
                          Icons.emoji_events_rounded,
                          size: 30,
                          color: brass,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.t('quizRoundFinishedTitle'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_stars / $total ${l10n.t('quizRoundFinishedSummary')} · ${l10n.t('quizAccuracyLabel')}: %$accuracyPct',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_bestCombo >= 2) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PremiumIcon(
                              PremiumIconId.basariRozet,
                              size: 28,
                            ),
                            const SizedBox(width: 6),
                            _QuizMetricPill(
                              icon: Icons.bolt_rounded,
                              label:
                                  '${l10n.t('quizComboBadge')}: $_bestCombo×',
                              color: isDark
                                  ? AppColors.successDark
                                  : AppColors.success,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      key: const ValueKey<String>('quiz_restart_button'),
                      onPressed: _restartQuiz,
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(l10n.t('quizStartNewRound')),
                    ),
                  ],
                ),
              )
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: const Interval(
                  0.52,
                  1.0,
                  curve: Curves.easeOutCubic,
                ),
                switchOutCurve: const Interval(
                  0.52,
                  1.0,
                  curve: Curves.easeInCubic,
                ),
                transitionBuilder:
                    (Widget child, Animation<double> animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    child: child,
                    builder: (_, Widget? c) {
                      if (animation.value <= 0.01) {
                        return const SizedBox.shrink();
                      }
                      return Opacity(
                        opacity: animation.value.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 0.97 + 0.03 * animation.value,
                          child: c,
                        ),
                      );
                    },
                  );
                },
                child: VisualKitCardSurface(
                  key: ValueKey<String>(
                    'quiz_question_card_${_selectedCatId}_$_index',
                  ),
                  assetPath: AppVisualKit.cardMeclisQuestion,
                  borderRadius: 22,
                  overlayColor: isDark
                      ? const Color(0xFF0D1317)
                      : AppColors.cardSurface,
                  overlayOpacity: isDark ? 0.56 : 0.84,
                  boxShadow: AppShadows.softCard(theme.brightness),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (q.category.isNotEmpty) ...[
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: petrol.withValues(
                                alpha: isDark ? 0.18 : 0.11,
                              ),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              q.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: petrol,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        q.question,
                        style: theme.textTheme.titleLarge?.copyWith(
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (int oi = 0; oi < q.options.length; oi++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _QuizOptionTile(
                            key: ValueKey<String>('quiz_opt_$oi'),
                            letter: String.fromCharCode(65 + oi),
                            text: q.options[oi],
                            answered: _selectedOption != null,
                            selected: _selectedOption == oi,
                            isRight: oi == q.correctIndex,
                            onTap: _selectedOption != null
                                ? null
                                : () => _pickOption(oi, q),
                          ),
                        ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: _selectedOption == null
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 6),
                                  _QuizExplanationCard(
                                    key: const ValueKey<String>(
                                      'quiz_explanation_card',
                                    ),
                                    isCorrect:
                                        _selectedOption == q.correctIndex,
                                    note: q.note,
                                    source: q.source,
                                    l10n: l10n,
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    key: const ValueKey<String>(
                                      'quiz_next_button',
                                    ),
                                    onPressed: () => _nextQuestion(l10n),
                                    icon: Icon(
                                      _index + 1 >= total
                                          ? Icons.flag_rounded
                                          : Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _index + 1 >= total
                                          ? l10n.t('quizFinishRoundBtn')
                                          : l10n.t('quizNextQuestionBtn'),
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
        ),
      ),
    );
  }
}

class _QuizMetricPill extends StatelessWidget {
  const _QuizMetricPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizOptionTile extends StatelessWidget {
  const _QuizOptionTile({
    super.key,
    required this.letter,
    required this.text,
    required this.answered,
    required this.selected,
    required this.isRight,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool answered;
  final bool selected;
  final bool isRight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    Color bg = isDark ? AppColors.darkSoftSurface : AppColors.lightSoftSurface;
    Color fg = isDark ? AppColors.darkInkText : AppColors.inkText;
    Color border = isDark ? AppColors.darkLine : AppColors.lightLine;
    Color badgeBg = isDark ? AppColors.nightCard : AppColors.cardSurface;
    Color badgeFg = theme.colorScheme.primary;
    IconData? icon;

    if (answered) {
      if (selected && isRight) {
        bg = AppColors.success;
        border = AppColors.success;
        fg = Colors.white;
        badgeBg = Colors.white.withValues(alpha: 0.22);
        badgeFg = Colors.white;
        icon = Icons.check_circle_rounded;
      } else if (selected && !isRight) {
        bg = AppColors.error;
        border = AppColors.error;
        fg = Colors.white;
        badgeBg = Colors.white.withValues(alpha: 0.22);
        badgeFg = Colors.white;
        icon = Icons.cancel_rounded;
      } else if (isRight) {
        bg = AppColors.success.withValues(alpha: 0.14);
        border = AppColors.success;
        fg = isDark ? AppColors.successDark : AppColors.success;
        badgeBg = AppColors.success.withValues(alpha: 0.22);
        badgeFg = fg;
        icon = Icons.check_circle_outline_rounded;
      }
    }

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 15,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: border,
            width: (selected || (answered && isRight)) ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: border.withValues(alpha: 0.6)),
              ),
              child: Text(
                letter,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: badgeFg,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: (selected || (answered && isRight))
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 20, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuizExplanationCard extends StatelessWidget {
  const _QuizExplanationCard({
    super.key,
    required this.isCorrect,
    required this.note,
    required this.l10n,
    this.source = '',
  });

  final bool isCorrect;
  final String note;
  final String source;
  final AppL10n l10n;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color tone = isCorrect ? AppColors.success : AppColors.error;
    final Color toneFg = isCorrect
        ? (isDark ? AppColors.successDark : AppColors.success)
        : (isDark ? AppColors.darkError : AppColors.error);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: tone.withValues(alpha: 0.42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            foreground: toneFg,
            background: tone.withValues(alpha: 0.16),
            size: 34,
            borderRadius: 10,
            child: Icon(
              isCorrect
                  ? Icons.verified_rounded
                  : Icons.menu_book_rounded,
              size: 18,
              color: toneFg,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrect
                      ? l10n.t('historyCorrectFeedback')
                      : l10n.t('quizSourceExplanation'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: toneFg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkInkText : AppColors.inkText,
                    height: 1.45,
                  ),
                ),
                if (source.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    key: const ValueKey<String>('quiz_explanation_source'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.cardSurface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 13,
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.aegeanPetrol,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${l10n.t('sourceLabelPrefix')}: $source',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
