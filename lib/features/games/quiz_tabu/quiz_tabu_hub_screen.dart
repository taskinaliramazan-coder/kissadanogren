import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/ad_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../home_vakit/goodness_garden_provider.dart';

@immutable
class _QuizQuestion {
  const _QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;

  factory _QuizQuestion.fromJson(Map<String, dynamic> json) {
    return _QuizQuestion(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }
}

const List<_QuizQuestion> _kFallbackQuiz = <_QuizQuestion>[
  _QuizQuestion(
    question: "Kur'an-ı Kerim'in ilk suresi hangisidir?",
    options: <String>['Fâtiha', 'Bakara', 'İhlâs'],
    correctIndex: 0,
    note: 'Fâtiha Suresi 7 ayettir ve namazın her rekâtında okunur.',
  ),
  _QuizQuestion(
    question:
        "'Ameller ancak niyetlere göredir' hadisi hangi iki temel eserde yer alır?",
    options: <String>['Buhârî ve Müslim', 'Yalnızca yerel anlatı', 'Şiir divanı'],
    correctIndex: 0,
    note: "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1 ve Sahîh-i Müslim, İmâre, 155.",
  ),
  _QuizQuestion(
    question: 'Namaza başlarken alınan ilk tekbire ne ad verilir?',
    options: <String>['İftitah Tekbiri', 'Teşrik Tekbiri', 'Kunut'],
    correctIndex: 0,
    note: "İftitah tekbiri namazın başlangıç şartlarındandır ('Allahu Ekber').",
  ),
];

/// Bağımsız tam ekran **Bilgi Yarışması** ekranı.
/// (Kıssa Tabu ile üst üste bindirilmez; Kıssa Tabu ayrı `TabooGameScreen` rotasındadır.)
class QuizTabuHubScreen extends ConsumerStatefulWidget {
  const QuizTabuHubScreen({super.key});

  @override
  ConsumerState<QuizTabuHubScreen> createState() => _QuizTabuHubScreenState();
}

class _QuizTabuHubScreenState extends ConsumerState<QuizTabuHubScreen> {
  static const String _streakPrefKey = 'games_daily_streak_v1';

  List<_QuizQuestion> _questions = _kFallbackQuiz;
  int _index = 0;
  int? _selectedOption;
  int _stars = 0;
  int _dailyStreak = 1;
  bool _roundFinished = false;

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
      final List<_QuizQuestion> loaded =
          (raw['quiz_questions'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_QuizQuestion.fromJson)
              .toList();
      final List<_QuizQuestion> extra =
          (raw['ludo_hikmet_questions'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_QuizQuestion.fromJson)
              .toList();

      int savedStreak = 1;
      try {
        final String? s =
            await ref.read(appDatabaseProvider).getPreference(_streakPrefKey);
        savedStreak = int.tryParse(s ?? '') ?? 1;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        final List<_QuizQuestion> combined = <_QuizQuestion>[
          ...loaded,
          ...extra,
        ];
        if (combined.isNotEmpty) _questions = combined;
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

  Future<void> _nextQuestion(AppL10n l10n) async {
    if (_index + 1 >= _questions.length) {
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
      _index = 0;
      _selectedOption = null;
      _stars = 0;
      _roundFinished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    final _QuizQuestion q = _questions[_index % _questions.length];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('gameQuizTitle'))),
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
            AppSectionHeader(
              title: l10n.t('gameQuizTitle'),
              subtitle: 'Günlük Seri: $_dailyStreak · Puan: $_stars',
            ),
            const SizedBox(height: 12),

            if (_roundFinished)
              AppStandardCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tur Tamamlandı!',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Toplam $_stars / ${_questions.length} doğru cevap. Günlük serin $_dailyStreak oldu.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _restartQuiz,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Yeni Tur Başlat'),
                    ),
                  ],
                ),
              )
            else
              AppStandardCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Soru ${_index + 1} / ${_questions.length}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: brass,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_stars',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: brass,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(Icons.star_rounded, size: 17, color: brass),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q.question,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    for (int oi = 0; oi < q.options.length; oi++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Builder(
                          builder: (BuildContext context) {
                            final bool selected = _selectedOption == oi;
                            final bool isRight = oi == q.correctIndex;
                            Color bg = isDark
                                ? AppColors.darkSoftSurface
                                : AppColors.lightSoftSurface;
                            Color fg = isDark
                                ? AppColors.darkInkText
                                : AppColors.inkText;
                            Color border = isDark
                                ? AppColors.darkLine
                                : AppColors.lightLine;
                            IconData? icon;

                            if (_selectedOption != null) {
                              if (selected && isRight) {
                                bg = AppColors.success;
                                border = AppColors.success;
                                fg = Colors.white;
                                icon = Icons.check_circle_rounded;
                              } else if (selected && !isRight) {
                                bg = AppColors.error;
                                border = AppColors.error;
                                fg = Colors.white;
                                icon = Icons.cancel_rounded;
                              } else if (isRight) {
                                bg = AppColors.success.withValues(alpha: 0.14);
                                border = AppColors.success;
                                fg = isDark
                                    ? AppColors.successDark
                                    : AppColors.success;
                                icon = Icons.check_circle_outline_rounded;
                              }
                            }

                            return Material(
                              color: bg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: border, width: 1.3),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                key: ValueKey<String>('quiz_opt_$oi'),
                                onTap: _selectedOption != null
                                    ? null
                                    : () {
                                        setState(() {
                                          _selectedOption = oi;
                                          if (oi == q.correctIndex) _stars++;
                                        });
                                      },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          q.options[oi],
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: fg,
                                            fontWeight: (selected ||
                                                    (_selectedOption != null &&
                                                        isRight))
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
                              ),
                            );
                          },
                        ),
                      ),
                    if (_selectedOption != null) ...[
                      const SizedBox(height: 6),
                      Builder(
                        builder: (BuildContext context) {
                          final bool ok = _selectedOption == q.correctIndex;
                          final Color tone =
                              ok ? AppColors.success : AppColors.error;
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tone.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: tone.withValues(alpha: 0.40),
                              ),
                            ),
                            child: Text(
                              ok
                                  ? '${l10n.t('historyCorrectFeedback')} · ${q.note}'
                                  : '${l10n.t('historyNotePrefix')}: ${q.note}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? AppColors.darkInkText
                                    : AppColors.inkText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const ValueKey<String>('quiz_next_button'),
                        onPressed: () => _nextQuestion(l10n),
                        child: Text(
                          _index + 1 >= _questions.length
                              ? 'Turu Bitir'
                              : 'Sonraki Soru',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
