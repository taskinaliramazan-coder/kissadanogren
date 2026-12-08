import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/config/feature_flags.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../daily_content/daily_content_provider.dart'
    show contentAssetBundleProvider;
import 'taboo_models.dart';

enum _TabooPhase { setup, playing, roundSummary, gameOver }

/// Çevrimdışı 100+ kartlı "Kıssa Tabu" İslami Bilgi Oyunu ekranı.
/// Her kart ve başlık benzersiz `ValueKey` ile izole edilir; örtüşmesiz `AnimatedSwitcher`
/// geçişi, yasaklı kelime rozetleri ve canlı skor/süre geri bildirimi sunar.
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
  bool _hasLoadError = false;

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
  int _cardTransitionSeq = 0;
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
      List<TabooCard> cards;
      if (identical(bundle, rootBundle)) {
        try {
          cards = await ref
              .read(contentRepositoryProvider)
              .loadKelamCards(fallbackBundle: bundle);
        } catch (_) {
          cards = await TabooDeckLoader.loadFromAssetBundle(bundle);
        }
      } else {
        cards = await TabooDeckLoader.loadFromAssetBundle(bundle);
      }
      if (!mounted) return;
      setState(() {
        _allCards = cards;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasLoadError = true;
        _isLoading = false;
      });
    }
  }

  String _teamAName(AppL10n l10n) => _teamACtrl.text.trim().isEmpty
      ? l10n.t('tabooTeam1Default')
      : _teamACtrl.text.trim();

  String _teamBName(AppL10n l10n) => _teamBCtrl.text.trim().isEmpty
      ? l10n.t('tabooTeam2Default')
      : _teamBCtrl.text.trim();

  String _activeTeamName(AppL10n l10n) =>
      _activeTeamIndex == 0 ? _teamAName(l10n) : _teamBName(l10n);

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
      _cardTransitionSeq = 0;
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
          PlatformContentAudioService.playGameCardFlip();
        }
      }
    });
  }

  void _advanceCard() {
    setState(() {
      _cardTransitionSeq++;
      _deckPointer++;
      if (_deckPointer >= _activeDeck.length) {
        _activeDeck = List<TabooCard>.from(_activeDeck)..shuffle(math.Random());
        _deckPointer = 0;
      }
    });
  }

  void _onCorrect() {
    if (_phase != _TabooPhase.playing) return;
    HapticFeedback.mediumImpact();
    if (_soundEnabled) {
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_dogru.wav',
      );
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
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_yanlis.wav',
      );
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
    if (_soundEnabled) {
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_pas.wav',
      );
    }
    setState(() => _roundPassesUsed++);
    _advanceCard();
  }

  void _finishRound() {
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    if (_soundEnabled) {
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_sure_bitti.wav',
      );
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
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSvgIcon(AppSvgIconName.gameKelam, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.t('gameTabooTitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const ValueKey<String>('taboo_sound_toggle'),
            tooltip: _soundEnabled
                ? l10n.t('tabooSoundOff')
                : l10n.t('tabooSoundOn'),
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
              tooltip: l10n.t('tabooEndGame'),
              onPressed: _endGameNow,
              icon: const Icon(Icons.flag_outlined),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasLoadError
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.t('tabooLoadError'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : switch (_phase) {
                  _TabooPhase.setup => _buildSetupView(context, flags, l10n),
                  _TabooPhase.playing => _buildPlayingView(context, l10n),
                  _TabooPhase.roundSummary =>
                    _buildRoundSummaryView(context, l10n),
                  _TabooPhase.gameOver => _buildGameOverView(context, l10n),
                },
    );
  }

  Widget _buildSetupView(
    BuildContext context,
    FeatureFlags flags,
    AppL10n l10n,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return ListView(
      key: const ValueKey<String>('taboo_setup_view'),
      padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 28),
      children: [
        // Üst tanıtım kartı
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const <Color>[Color(0xFF13223A), Color(0xFF1B3A4B)]
                  : const <Color>[AppColors.lapisPrimary, AppColors.aegeanPetrol],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: brass.withValues(alpha: 0.65), width: 1.2),
            boxShadow: AppShadows.softCard(theme.brightness),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: brass.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: brass.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.style_rounded,
                        color: AppColors.champagneGoldLight,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${_allCards.length} ${l10n.t('tabooUniqueCardsSuffix')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.champagneGoldLight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.t('tabooHeroTitle'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: AppTheme.displayFontFamily,
                  color: AppColors.lightCream,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.t('tabooHeroDesc'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.sandCream.withValues(alpha: 0.92),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Takım Adları
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.t('tabooTeamsTitle'), style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('taboo_team_a_field'),
                      controller: _teamACtrl,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.t('tabooTeam1Label'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('taboo_team_b_field'),
                      controller: _teamBCtrl,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.t('tabooTeam2Label'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Tur Süresi & Hedef Skor
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.t('tabooRoundDuration'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  key: const ValueKey<String>('taboo_duration_segmented'),
                  showSelectedIcon: false,
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 60,
                      label: Text('60 ${l10n.t('tabooSecondsUnit')}'),
                    ),
                    ButtonSegment<int>(
                      value: 90,
                      label: Text('90 ${l10n.t('tabooSecondsUnit')}'),
                    ),
                  ],
                  selected: <int>{_roundDurationSeconds},
                  onSelectionChanged: (Set<int> s) =>
                      setState(() => _roundDurationSeconds = s.first),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.t('tabooTargetScore'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (int val, String lbl) in <(int, String)>[
                    (15, '15 ${l10n.t('tabooPointsSuffix')}'),
                    (25, '25 ${l10n.t('tabooPointsSuffix')}'),
                    (0, l10n.t('tabooUnlimited')),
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
        const SizedBox(height: 12),

        // Kategori Destesi
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.t('tabooDeckTitle'), style: theme.textTheme.titleMedium),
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
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          cat == 'Tümü' ? l10n.t('tabooAllCategory') : cat,
                        ),
                        selected: _selectedCategory == cat,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
                      ),
                ],
              ),
            ],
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
          label: Text(l10n.t('tabooStartGame')),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.t('tabooRulesHint'),
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayingView(BuildContext context, AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final TabooCard? card = _currentCard;
    final int passesLeft = maxPassesPerRound - _roundPassesUsed;
    final double timeProgress =
        (_remainingSeconds / _roundDurationSeconds).clamp(0.0, 1.0);
    final bool urgent = _remainingSeconds <= 10;

    return Padding(
      key: const ValueKey<String>('taboo_playing_view'),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sade Süre & Skor Üst Şeridi (0px çerçeve, sıfır kalabalık)
          AppStandardCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: 18,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _activeTeamName(l10n),
                            key: const ValueKey<String>(
                              'taboo_active_team_text',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: AppColors.sagePrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_teamAName(l10n)}: $_scoreA  ·  ${_teamBName(l10n)}: $_scoreB',
                            key: const ValueKey<String>('taboo_score_summary'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: urgent
                            ? AppColors.error.withValues(alpha: 0.16)
                            : AppColors.sagePrimary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$_remainingSeconds ${l10n.t('tabooSecondsUnit')}',
                        key: const ValueKey<String>('taboo_timer_text'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: urgent
                              ? (isDark ? AppColors.darkError : AppColors.error)
                              : AppColors.sagePrimary,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: timeProgress),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    builder: (_, double val, _) => LinearProgressIndicator(
                      value: val,
                      minHeight: 5,
                      backgroundColor: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.lightSoftSurface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        urgent ? AppColors.error : AppColors.sagePrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Sade Büyük Kavram Kartı — Örtüşmesiz AnimatedSwitcher + ValueKey
          Expanded(
            child: card == null
                ? Center(child: Text(l10n.t('tabooNoCards')))
                : ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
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
                              child: c,
                            );
                          },
                        );
                      },
                      child: _TabooPlayingCard(
                        key: ValueKey<String>(
                          'taboo_card_${card.id}_$_cardTransitionSeq',
                        ),
                        card: card,
                        seq: _cardTransitionSeq,
                        l10n: l10n,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),

          // 3 Net Alt Aksiyon: Tabu/Yanlış · Pas · Doğru
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const ValueKey<String>('taboo_btn_taboo'),
                  onPressed: _onTaboo,
                  style: FilledButton.styleFrom(
                    backgroundColor: (isDark
                            ? AppColors.darkError
                            : AppColors.error)
                        .withValues(alpha: 0.16),
                    foregroundColor:
                        isDark ? AppColors.darkError : AppColors.error,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 14,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('tabooBtnTaboo'),
                      maxLines: 1,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  key: const ValueKey<String>('taboo_btn_pass'),
                  onPressed: passesLeft > 0 ? _onPass : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 14,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${l10n.t('tabooBtnPass')} ($passesLeft)',
                      maxLines: 1,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const ValueKey<String>('taboo_btn_correct'),
                  onPressed: _onCorrect,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.sagePrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 14,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('tabooBtnCorrect'),
                      maxLines: 1,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundSummaryView(BuildContext context, AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String nextTeam =
        _activeTeamIndex == 0 ? _teamBName(l10n) : _teamAName(l10n);
    final int netRound = _roundCorrect - _roundTaboo;

    return ListView(
      key: const ValueKey<String>('taboo_round_summary_view'),
      padding: const EdgeInsets.all(20),
      children: [
        AppStandardCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.hourglass_bottom_rounded,
                size: 38,
                color: scheme.primary,
              ),
              const SizedBox(height: 8),
              Text(
                '$_roundNumber. ${l10n.t('tabooRoundCompleted')}',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '${_activeTeamName(l10n)} ${l10n.t('tabooNetScorePrefix')}: ${netRound >= 0 ? '+$netRound' : '$netRound'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _StatChip(
                    l10n.t('tabooStatCorrect'),
                    '+$_roundCorrect',
                    AppColors.success,
                  ),
                  _StatChip(
                    l10n.t('tabooStatTaboo'),
                    '-$_roundTaboo',
                    AppColors.error,
                  ),
                  _StatChip(
                    l10n.t('tabooStatPass'),
                    '$_roundPassesUsed',
                    AppColors.matteBrass,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ScoreBox(
                      name: _teamAName(l10n),
                      score: _scoreA,
                      highlighted: _activeTeamIndex == 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScoreBox(
                      name: _teamBName(l10n),
                      score: _scoreB,
                      highlighted: _activeTeamIndex == 1,
                    ),
                  ),
                ],
              ),
            ],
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
          label: Text('${l10n.t('tabooNextRoundPrefix')}: $nextTeam'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _endGameNow,
          child: Text(l10n.t('tabooFinishShowScore')),
        ),
      ],
    );
  }

  Widget _buildGameOverView(BuildContext context, AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    final String winnerHeadline = _scoreA > _scoreB
        ? '${_teamAName(l10n)} ${l10n.t('tabooWinnerSuffix')}'
        : (_scoreB > _scoreA
            ? '${_teamBName(l10n)} ${l10n.t('tabooWinnerSuffix')}'
            : l10n.t('tabooDrawTitle'));

    return ListView(
      key: const ValueKey<String>('taboo_game_over_view'),
      padding: const EdgeInsets.all(20),
      children: [
        AppStandardCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 52,
                color: AppColors.matteBrass,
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
                    child: _ScoreBox(
                      name: _teamAName(l10n),
                      score: _scoreA,
                      highlighted: _scoreA >= _scoreB,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScoreBox(
                      name: _teamBName(l10n),
                      score: _scoreB,
                      highlighted: _scoreB >= _scoreA,
                    ),
                  ),
                ],
              ),
            ],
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
          label: Text(l10n.t('tabooPlayAgain')),
        ),
      ],
    );
  }
}

class _TabooPlayingCard extends StatelessWidget {
  const _TabooPlayingCard({
    super.key,
    required this.card,
    required this.seq,
    required this.l10n,
  });

  final TabooCard card;
  final int seq;
  final AppL10n l10n;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.elevatedCard(theme.brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Özgün `.webp` Kelâm & Kavram Kart Başlığı (`card_tabu_front.webp`)
            VisualKitCardSurface(
              key: ValueKey<String>('taboo_card_header_${card.id}_$seq'),
              assetPath: AppVisualKit.cardTabuFront,
              borderRadius: 0,
              overlayColor: const Color(0xFF0D1317),
              overlayOpacity: 0.28,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                children: [
                  Text(
                    card.category,
                    key: ValueKey<String>('taboo_card_cat_${card.id}_$seq'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      card.word,
                      key: const ValueKey<String>('taboo_main_word'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 5 Sade Yasaklı Kelime
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < card.forbidden.length; i++) ...[
                      Container(
                        key: ValueKey<String>(
                          'taboo_forbidden_${card.id}_${seq}_$i',
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSoftSurface
                              : AppColors.lightSoftSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          card.forbidden[i],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (i < card.forbidden.length - 1)
                        const SizedBox(height: 8),
                    ],
                    if (card.source.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        '${l10n.t('sourceLabelPrefix')}: ${card.source}',
                        key: ValueKey<String>('taboo_card_source_${card.id}'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.lightMutedText,
                          fontWeight: FontWeight.w600,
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

class _StatChip extends StatelessWidget {
  const _StatChip(this.label, this.value, this.tone);
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$label: $value',
        style: theme.textTheme.labelMedium?.copyWith(
          color: tone,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({
    required this.name,
    required this.score,
    this.highlighted = false,
  });
  final String name;
  final int score;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted
            ? brass.withValues(alpha: isDark ? 0.18 : 0.11)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? brass : scheme.outline,
          width: highlighted ? 1.5 : 1,
        ),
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
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
