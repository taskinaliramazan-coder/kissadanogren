import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/feature_flags.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/islamic_pattern_painter.dart';
import '../daily_content/daily_content_provider.dart'
    show contentAssetBundleProvider;
import 'taboo_models.dart';

enum _TabooPhase { setup, playing, roundSummary, gameOver }

/// Çevrimdışı 100+ kartlı "Kıssa Tabu" İslami Bilgi Oyunu ekranı.
class TabooGameScreen extends ConsumerStatefulWidget {
  const TabooGameScreen({super.key});

  @override
  ConsumerState<TabooGameScreen> createState() => _TabooGameScreenState();
}

class _TabooGameScreenState extends ConsumerState<TabooGameScreen> {
  static const int maxPassesPerRound = 3;

  final TextEditingController _teamACtrl =
      TextEditingController(text: 'Takım A');
  final TextEditingController _teamBCtrl =
      TextEditingController(text: 'Takım B');

  List<TabooCard> _allCards = const <TabooCard>[];
  List<TabooCard> _activeDeck = const <TabooCard>[];
  bool _isLoading = true;
  String? _loadError;

  _TabooPhase _phase = _TabooPhase.setup;
  String _selectedCategory = 'Tümü';
  int _roundDurationSeconds = 60;
  int _targetScore = 15;
  bool _soundEnabled = true;

  // Oyun içi durum
  int _activeTeamIndex = 0; // 0 = Takım A, 1 = Takım B
  int _scoreA = 0;
  int _scoreB = 0;
  int _roundCorrect = 0;
  int _roundTaboo = 0;
  int _roundPassesUsed = 0;
  int _remainingSeconds = 60;
  int _deckPointer = 0;
  int _roundNumber = 1;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadDeck();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _teamACtrl.dispose();
    _teamBCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDeck() async {
    try {
      final AssetBundle bundle = ref.read(contentAssetBundleProvider);
      final List<TabooCard> cards =
          await TabooDeckLoader.loadFromAssetBundle(bundle);
      if (!mounted) return;
      setState(() {
        _allCards = cards;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Tabu kartları yüklenemedi.';
        _isLoading = false;
      });
    }
  }

  String get _teamAName =>
      _teamACtrl.text.trim().isEmpty ? 'Takım A' : _teamACtrl.text.trim();
  String get _teamBName =>
      _teamBCtrl.text.trim().isEmpty ? 'Takım B' : _teamBCtrl.text.trim();
  String get _activeTeamName => _activeTeamIndex == 0 ? _teamAName : _teamBName;

  List<String> get _categories {
    final Set<String> set = <String>{'Tümü'};
    for (final TabooCard c in _allCards) {
      set.add(c.category);
    }
    return set.toList();
  }

  TabooCard? get _currentCard {
    if (_activeDeck.isEmpty) return null;
    return _activeDeck[_deckPointer % _activeDeck.length];
  }

  void _startNewGame() {
    final List<TabooCard> filtered = _selectedCategory == 'Tümü'
        ? List<TabooCard>.from(_allCards)
        : _allCards
            .where((TabooCard c) => c.category == _selectedCategory)
            .toList();
    if (filtered.isEmpty) return;
    filtered.shuffle(math.Random());

    setState(() {
      _activeDeck = filtered;
      _deckPointer = 0;
      _activeTeamIndex = 0;
      _scoreA = 0;
      _scoreB = 0;
      _roundNumber = 1;
    });
    _startRound();
  }

  void _startRound() {
    _timer?.cancel();
    setState(() {
      _roundCorrect = 0;
      _roundTaboo = 0;
      _roundPassesUsed = 0;
      _remainingSeconds = _roundDurationSeconds;
      _phase = _TabooPhase.playing;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        _finishRound();
        return;
      }
      setState(() => _remainingSeconds--);
      if (_remainingSeconds <= 10) {
        HapticFeedback.selectionClick();
        if (_soundEnabled) {
          SystemSound.play(SystemSoundType.click);
        }
      }
    });
  }

  void _advanceCard() {
    setState(() {
      _deckPointer++;
      if (_deckPointer >= _activeDeck.length) {
        _activeDeck = List<TabooCard>.from(_activeDeck)..shuffle(math.Random());
        _deckPointer = 0;
      }
    });
  }

  void _onCorrect() {
    if (_phase != _TabooPhase.playing) return;
    HapticFeedback.lightImpact();
    if (_soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      _roundCorrect++;
      if (_activeTeamIndex == 0) {
        _scoreA++;
      } else {
        _scoreB++;
      }
    });
    _advanceCard();
  }

  void _onTaboo() {
    if (_phase != _TabooPhase.playing) return;
    HapticFeedback.heavyImpact();
    if (_soundEnabled) {
      SystemSound.play(SystemSoundType.alert);
    }
    setState(() {
      _roundTaboo++;
      if (_activeTeamIndex == 0) {
        _scoreA--;
      } else {
        _scoreB--;
      }
    });
    _advanceCard();
  }

  void _onPass() {
    if (_phase != _TabooPhase.playing) return;
    if (_roundPassesUsed >= maxPassesPerRound) return;
    HapticFeedback.selectionClick();
    setState(() => _roundPassesUsed++);
    _advanceCard();
  }

  void _finishRound() {
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    if (_soundEnabled) {
      SystemSound.play(SystemSoundType.alert);
    }

    final bool reachedTarget = _targetScore > 0 &&
        (_scoreA >= _targetScore || _scoreB >= _targetScore) &&
        _activeTeamIndex == 1 &&
        _scoreA != _scoreB;

    setState(() {
      _phase = reachedTarget ? _TabooPhase.gameOver : _TabooPhase.roundSummary;
    });
  }

  void _nextTeamRound() {
    setState(() {
      if (_activeTeamIndex == 1) {
        _roundNumber++;
      }
      _activeTeamIndex = _activeTeamIndex == 0 ? 1 : 0;
    });
    _startRound();
  }

  void _endGameNow() {
    _timer?.cancel();
    setState(() => _phase = _TabooPhase.gameOver);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureFlags flags = ref.watch(featureFlagsProvider);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kıssa Tabu'),
        actions: [
          IconButton(
            key: const ValueKey<String>('taboo_sound_toggle'),
            tooltip: _soundEnabled ? 'Sesi Kapat' : 'Sesi Aç',
            onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
            icon: Icon(
              _soundEnabled
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
            ),
          ),
          if (_phase == _TabooPhase.playing ||
              _phase == _TabooPhase.roundSummary)
            IconButton(
              key: const ValueKey<String>('taboo_end_game_button'),
              tooltip: 'Oyunu Bitir',
              onPressed: _endGameNow,
              icon: const Icon(Icons.flag_outlined),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_loadError!, style: theme.textTheme.bodyMedium),
                  ),
                )
              : switch (_phase) {
                  _TabooPhase.setup => _buildSetupView(context, flags),
                  _TabooPhase.playing => _buildPlayingView(context),
                  _TabooPhase.roundSummary => _buildRoundSummaryView(context),
                  _TabooPhase.gameOver => _buildGameOverView(context),
                },
    );
  }

  Widget _buildSetupView(BuildContext context, FeatureFlags flags) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return ListView(
      key: const ValueKey<String>('taboo_setup_view'),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        // Üst tanıtım kartı
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const <Color>[Color(0xFF1A2D27), Color(0xFF233931)]
                  : const <Color>[AppColors.deepSage, Color(0xFF356756)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.champagneGold.withValues(alpha: 0.55),
            ),
            boxShadow: AppShadows.softCard(theme.brightness),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.style_outlined,
                    color: AppColors.champagneGoldLight,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_allCards.length} Benzersiz İslami Kart',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.champagneGoldLight,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Ailece ve Arkadaşlarla İlim Oyunu',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: AppTheme.displayFontFamily,
                  color: AppColors.lightCream,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '5 yasaklı kelimeyi kullanmadan ana kavramı takımınıza anlatın. İnternet gerekmeden her yerde oynanır.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.sandCream.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Takım Adları
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Takımlar', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey<String>('taboo_team_a_field'),
                        controller: _teamACtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: '1. Takım',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: const ValueKey<String>('taboo_team_b_field'),
                        controller: _teamBCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: '2. Takım',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Tur Süresi & Hedef Skor
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tur Süresi', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    key: const ValueKey<String>('taboo_duration_segmented'),
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 60, label: Text('60 sn')),
                      ButtonSegment<int>(value: 90, label: Text('90 sn')),
                    ],
                    selected: <int>{_roundDurationSeconds},
                    onSelectionChanged: (Set<int> s) =>
                        setState(() => _roundDurationSeconds = s.first),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Hedef Skor', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (int val, String lbl) in const <(int, String)>[
                      (15, '15 Puan'),
                      (25, '25 Puan'),
                      (0, 'Sınırsız'),
                    ])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(lbl),
                        selected: _targetScore == val,
                        onSelected: (_) => setState(() => _targetScore = val),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Kategori Destesi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kart Destesi', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final String cat in _categories)
                      if (flags.canAccessTabooDeck(cat))
                        ChoiceChip(
                          key: ValueKey<String>('taboo_cat_$cat'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(cat),
                          selected: _selectedCategory == cat,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        FilledButton.icon(
          key: const ValueKey<String>('taboo_start_button'),
          onPressed: _startNewGame,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Oyunu Başlat'),
        ),
        const SizedBox(height: 8),
        Text(
          'Her turda 3 pas hakkı • Doğru +1 • Tabu -1',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayingView(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final TabooCard? card = _currentCard;
    final int passesLeft = maxPassesPerRound - _roundPassesUsed;
    final double timeProgress =
        (_remainingSeconds / _roundDurationSeconds).clamp(0.0, 1.0);
    final bool urgent = _remainingSeconds <= 10;

    return Padding(
      key: const ValueKey<String>('taboo_playing_view'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Skor & Süre Üst Barı
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sıra: $_activeTeamName',
                          key: const ValueKey<String>('taboo_active_team_text'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                        Text(
                          '$_teamAName: $_scoreA  •  $_teamBName: $_scoreB',
                          key: const ValueKey<String>('taboo_score_summary'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: urgent
                          ? scheme.error.withValues(alpha: 0.16)
                          : AppColors.champagneGold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: urgent ? scheme.error : AppColors.champagneGold,
                      ),
                    ),
                    child: Text(
                      '$_remainingSeconds sn',
                      key: const ValueKey<String>('taboo_timer_text'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: urgent ? scheme.error : scheme.primary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: timeProgress,
              minHeight: 5,
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                urgent ? scheme.error : AppColors.champagneGold,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Ana Tabu Kartı (hızlı animasyonlu kart geçişi)
          Expanded(
            child: card == null
                ? const Center(child: Text('Kart kalmadı.'))
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.14, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          )),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      key: ValueKey<String>('taboo_card_${card.id}_$_deckPointer'),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.lightCream,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.champagneGold,
                          width: 1.4,
                        ),
                        boxShadow: AppShadows.softCard(theme.brightness),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(23),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: IslamicGeometricPatternPainter(
                                  lineColor: AppColors.champagneGold,
                                  opacity: 0.055,
                                  cellSize: 68,
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Kart Başlığı (Ana Kelime)
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    18,
                                    16,
                                    18,
                                    16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF172721)
                                        : AppColors.deepSage,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        card.category,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: AppColors.champagneGoldLight,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        card.word,
                                        key: const ValueKey<String>(
                                          'taboo_main_word',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.headlineMedium
                                            ?.copyWith(
                                          fontFamily:
                                              AppTheme.displayFontFamily,
                                          color: AppColors.lightCream,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // 5 Yasaklı Kelime Listesi
                                Expanded(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 14,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'Yasaklı Kelimeler',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelMedium,
                                        ),
                                        const SizedBox(height: 10),
                                        for (int i = 0;
                                            i < card.forbidden.length;
                                            i++) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppColors.darkSoftSurface
                                                  : AppColors.sandCream,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: scheme.outline,
                                              ),
                                            ),
                                            child: Text(
                                              card.forbidden[i],
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.titleSmall,
                                            ),
                                          ),
                                          if (i < card.forbidden.length - 1)
                                            const SizedBox(height: 8),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),

          // Alt Oyun Butonları: Tabu (-1) · Pas (kalan) · Doğru (+1)
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey<String>('taboo_btn_taboo'),
                  onPressed: _onTaboo,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Tabu (-1)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey<String>('taboo_btn_pass'),
                  onPressed: passesLeft > 0 ? _onPass : null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Pas ($passesLeft)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const ValueKey<String>('taboo_btn_correct'),
                  onPressed: _onCorrect,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Doğru (+1)'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundSummaryView(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String nextTeam = _activeTeamIndex == 0 ? _teamBName : _teamAName;
    final int netRound = _roundCorrect - _roundTaboo;

    return ListView(
      key: const ValueKey<String>('taboo_round_summary_view'),
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.hourglass_bottom_rounded,
                    size: 38, color: scheme.primary),
                const SizedBox(height: 8),
                Text(
                  '$_roundNumber. Tur Tamamlandı',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '$_activeTeamName tur net skoru: ${netRound >= 0 ? '+$netRound' : '$netRound'}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _StatChip('Doğru', '+$_roundCorrect'),
                    _StatChip('Tabu', '-$_roundTaboo'),
                    _StatChip('Pas', '$_roundPassesUsed'),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ScoreBox(name: _teamAName, score: _scoreA),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ScoreBox(name: _teamBName, score: _scoreB),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey<String>('taboo_next_round_button'),
          onPressed: _nextTeamRound,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text('Sıradaki Tur: $nextTeam'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _endGameNow,
          child: const Text('Skoru Göster ve Bitir'),
        ),
      ],
    );
  }

  Widget _buildGameOverView(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String winnerHeadline = _scoreA > _scoreB
        ? '$_teamAName Kazandı!'
        : (_scoreB > _scoreA ? '$_teamBName Kazandı!' : 'Berabere Bitti!');

    return ListView(
      key: const ValueKey<String>('taboo_game_over_view'),
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  size: 48,
                  color: AppColors.champagneGold,
                ),
                const SizedBox(height: 12),
                Text(
                  winnerHeadline,
                  key: const ValueKey<String>('taboo_winner_text'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontFamily: AppTheme.displayFontFamily,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ScoreBox(name: _teamAName, score: _scoreA),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ScoreBox(name: _teamBName, score: _scoreB),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey<String>('taboo_play_again_button'),
          onPressed: () => setState(() => _phase = _TabooPhase.setup),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Yeni Oyun Kur'),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Chip(
      label: Text('$label: $value', style: theme.textTheme.labelMedium),
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({required this.name, required this.score});
  final String name;
  final int score;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '$score',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: scheme.primary,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
