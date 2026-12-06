import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/ad_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';
import '../../taboo/taboo_game_screen.dart';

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
    question: "'Ameller ancak niyetlere göredir' hadisi hangi iki temel eserde yer alır?",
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

/// Kıssa & Bilgi Yarışması (opsiyonel Tabu giriş kartı ile).
class QuizTabuHubScreen extends ConsumerStatefulWidget {
  const QuizTabuHubScreen({super.key, this.showTabooCard = true});

  final bool showTabooCard;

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
        final List<_QuizQuestion> combined = <_QuizQuestion>[...loaded, ...extra];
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

  Future<void> _nextQuestion() async {
    if (_index + 1 >= _questions.length) {
      setState(() => _roundFinished = true);
      await _incrementStreak();
      // Yetişkin tur sonu politika noktası (Alpha'da AdConfig.adsEnabled=false → no-op)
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
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    final _QuizQuestion q = _questions[_index % _questions.length];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.showTabooCard ? 'Bilgi Yarışması & Tabu' : 'Bilgi Yarışması',
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('quiz_tabu_hub_screen'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (widget.showTabooCard) ...[
              // 105 Kartlı İslami Tabu Hızlı Giriş Kartı
              TezhipFrameBox(
                child: ListTile(
                  key: const ValueKey<String>('launch_islamic_taboo_tile'),
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: copper.withValues(alpha: 0.16),
                    child: Icon(Icons.groups_2_rounded, color: copper),
                  ),
                  title: Text(
                    'Kıssa Tabu (105 Kart)',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: const Text(
                    'Ailece oynanan çevrimdışı İslami kelime ve kavram oyunu',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TabooGameScreen(),
                      ),
                    ),
                    child: const Text('Oyna'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Hızlı Kıssa & Bilgi Yarışması
            SemseBrassHeader(
              title: 'Kıssa & Bilgi Yarışması',
              subtitle: 'Günlük Seri: $_dailyStreak · Puan: $_stars',
            ),
          const SizedBox(height: 10),

          if (_roundFinished)
            TezhipFrameBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tur Tamamlandı!',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toplam $_stars / ${_questions.length} yıldız kazandın. Günlük öğrenme serin $_dailyStreak oldu.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _restartQuiz,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Yeni Tur Başlat'),
                  ),
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_stars',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: copper,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(Icons.star_rounded, size: 16, color: copper),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      q.question,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: AppTheme.displayFontFamily,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (int oi = 0; oi < q.options.length; oi++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          key: ValueKey<String>('quiz_opt_$oi'),
                          style: OutlinedButton.styleFrom(
                            alignment: AlignmentDirectional.centerStart,
                            backgroundColor: _selectedOption == oi
                                ? (oi == q.correctIndex ? scheme.primary : copper)
                                    .withValues(alpha: 0.14)
                                : null,
                          ),
                          onPressed: _selectedOption != null
                              ? null
                              : () {
                                  setState(() {
                                    _selectedOption = oi;
                                    if (oi == q.correctIndex) _stars++;
                                  });
                                },
                          child: Text(q.options[oi]),
                        ),
                      ),
                    if (_selectedOption != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (_selectedOption == q.correctIndex
                                  ? scheme.primary
                                  : copper)
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _selectedOption == q.correctIndex
                              ? 'Doğru! ${q.note}'
                              : 'Doğrulama Notu: ${q.note}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _selectedOption == q.correctIndex
                                ? scheme.primary
                                : copper,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        key: const ValueKey<String>('quiz_next_button'),
                        onPressed: _nextQuestion,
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
            ),
          ],
        ),
      ),
    );
  }
}
