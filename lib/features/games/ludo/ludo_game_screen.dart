import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../home_vakit/goodness_garden_provider.dart';

@immutable
class _HikmetQuestion {
  const _HikmetQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;

  factory _HikmetQuestion.fromJson(Map<String, dynamic> json) {
    return _HikmetQuestion(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }
}

const List<_HikmetQuestion> _kFallbackHikmetQuestions = <_HikmetQuestion>[
  _HikmetQuestion(
    question: "Kur'an-ı Kerim'de toplam kaç sure vardır?",
    options: <String>['110', '114', '120'],
    correctIndex: 1,
    note: "Kur'an-ı Kerim Fâtiha ile başlayıp Nâs ile biten 114 sureden oluşur.",
  ),
  _HikmetQuestion(
    question: 'Kıblemiz olan Kâbe-i Muazzama hangi şehirdedir?',
    options: <String>['Medine', 'Mekke', 'Kudüs'],
    correctIndex: 1,
    note: 'Kâbe, Mekke-i Mükerreme’de Mescid-i Harâm’ın merkezindedir.',
  ),
  _HikmetQuestion(
    question: 'Abdestin farzları kaç tanedir?',
    options: <String>['3', '4', '5'],
    correctIndex: 1,
    note: 'Yüzü yıkamak, kolları yıkamak, başı meshetmek ve ayakları yıkamak.',
  ),
];

/// Bilgili Kızma Birader — Tek satır oyuncu sayısı, yön oklu / geçiş kareli tahta,
/// `#1E875F` / `#C94040` Hikmet Karesi geri bildirimi ve İyilik Bahçesi ödülü.
class LudoGameScreen extends ConsumerStatefulWidget {
  const LudoGameScreen({super.key});

  @override
  ConsumerState<LudoGameScreen> createState() => _LudoGameScreenState();
}

class _LudoGameScreenState extends ConsumerState<LudoGameScreen> {
  static const int _trackLength = 24;
  static const Set<int> _hikmetSquares = <int>{2, 5, 8, 11, 14, 17, 20, 23};

  final math.Random _rng = math.Random();

  bool _vsBotsMode = true;
  int _humanPlayers = 2;
  int _currentTurn = 0;
  int _lastDice = 1;
  bool _hasBonusRoll = false;
  int? _winnerIndex;
  String _statusText =
      'Zarı atarak yolculuğa başla! Yıldızlı kareler Hikmet sorusu açar.';

  final List<int> _positions = <int>[0, 0, 0, 0];
  final List<bool> _shieldActive = <bool>[false, false, false, false];
  List<_HikmetQuestion> _questions = _kFallbackHikmetQuestions;
  int _questionCursor = 0;

  static const List<Color> _playerColors = <Color>[
    AppColors.lapisPrimary,
    AppColors.aegeanPetrol,
    AppColors.matteBrass,
    Color(0xFF8E324D),
  ];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadQuestions);
  }

  Future<void> _loadQuestions() async {
    try {
      final Map<String, dynamic> raw = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.gamesData);
      final List<_HikmetQuestion> parsed =
          (raw['ludo_hikmet_questions'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_HikmetQuestion.fromJson)
              .toList();
      if (parsed.isNotEmpty && mounted) {
        setState(() => _questions = parsed);
      }
    } catch (_) {}
  }

  int get _activePlayerCount => _vsBotsMode ? 4 : _humanPlayers;

  String _playerName(int index) {
    if (_vsBotsMode) {
      return index == 0 ? 'Sen' : 'Bot $index';
    }
    return '${index + 1}. Oyuncu';
  }

  bool _isBot(int index) => _vsBotsMode && index > 0;

  void _resetGame() {
    setState(() {
      for (int i = 0; i < 4; i++) {
        _positions[i] = 0;
        _shieldActive[i] = false;
      }
      _currentTurn = 0;
      _lastDice = 1;
      _hasBonusRoll = false;
      _winnerIndex = null;
      _statusText = 'Yeni oyun hazır! ${_playerName(0)} zar atabilir.';
    });
  }

  Future<void> _rollDice() async {
    if (_winnerIndex != null) return;
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    final int roll = _rng.nextInt(6) + 1;
    final int player = _currentTurn;
    final int nextPos = math.min(_trackLength, _positions[player] + roll);

    setState(() {
      _lastDice = roll;
      _positions[player] = nextPos;
      _hasBonusRoll = false;
      _statusText =
          '${_playerName(player)} $roll attı → Kare $nextPos / $_trackLength.';
    });

    if (nextPos > 0 && nextPos < _trackLength) {
      for (int other = 0; other < _activePlayerCount; other++) {
        if (other != player && _positions[other] == nextPos) {
          if (_shieldActive[other]) {
            _shieldActive[other] = false;
            setState(() {
              _statusText =
                  '${_playerName(other)} Koruma Kalkanı sayesinde yerinde kaldı!';
            });
          } else {
            setState(() {
              _positions[other] = 0;
              _statusText =
                  '${_playerName(player)}, ${_playerName(other)} piyonunu başlangıca gönderdi!';
            });
          }
        }
      }
    }

    if (nextPos >= _trackLength) {
      setState(() {
        _winnerIndex = player;
        _statusText = 'Tebrikler! ${_playerName(player)} hedefe ilk ulaştı.';
      });
      if (!_isBot(player)) {
        await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
              drops: 1,
              reason: l10n.t('gameLudoTitle'),
            );
        if (mounted) {
          showAppSnackBar(
            context,
            l10n.t('gardenRewardEarned'),
            isSuccess: true,
          );
        }
      }
      return;
    }

    if (_hikmetSquares.contains(nextPos) && !_isBot(player)) {
      final bool answeredCorrect = await _openHikmetDialog(l10n);
      if (!mounted) return;
      if (answeredCorrect) {
        setState(() {
          _shieldActive[player] = true;
          _hasBonusRoll = true;
          _statusText =
              'Doğru cevap! ${_playerName(player)} Koruma Kalkanı ve +1 ekstra zar hakkı kazandı.';
        });
        return;
      }
    }

    _advanceTurn();
  }

  void _advanceTurn() {
    if (_winnerIndex != null) return;
    final int next = (_currentTurn + 1) % _activePlayerCount;
    setState(() => _currentTurn = next);

    if (_isBot(next)) {
      Future<void>.microtask(() {
        if (!mounted || _winnerIndex != null || _currentTurn != next) return;
        final int botRoll = _rng.nextInt(6) + 1;
        final int target = math.min(_trackLength, _positions[next] + botRoll);
        setState(() {
          _lastDice = botRoll;
          _positions[next] = target;
          if (target >= _trackLength) {
            _winnerIndex = next;
            _statusText = '${_playerName(next)} hedefe ulaştı. Tekrar dene!';
          } else {
            _statusText =
                '${_playerName(next)} $botRoll attı (Kare $target).';
          }
        });
        if (_winnerIndex == null) {
          _advanceTurn();
        }
      });
    }
  }

  Future<bool> _openHikmetDialog(AppL10n l10n) async {
    final _HikmetQuestion q = _questions[_questionCursor % _questions.length];
    _questionCursor++;
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        int? picked;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            final ThemeData theme = Theme.of(ctx);
            final bool isDark = theme.brightness == Brightness.dark;
            final bool isRight = picked != null && picked == q.correctIndex;

            return AlertDialog(
              title: Text(l10n.t('ludoHikmetTitle')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(q.question, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 12),
                    for (int i = 0; i < q.options.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Builder(
                          builder: (BuildContext context) {
                            final bool selected = picked == i;
                            final bool correctOpt = i == q.correctIndex;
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

                            if (picked != null) {
                              if (selected && correctOpt) {
                                bg = AppColors.success; // #1E875F
                                border = AppColors.success;
                                fg = Colors.white;
                                icon = Icons.check_circle_rounded;
                              } else if (selected && !correctOpt) {
                                bg = AppColors.error; // #C94040
                                border = AppColors.error;
                                fg = Colors.white;
                                icon = Icons.cancel_rounded;
                              } else if (correctOpt) {
                                bg = AppColors.success.withValues(alpha: 0.16);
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
                                key: ValueKey<String>('ludo_hikmet_opt_$i'),
                                onTap: picked != null
                                    ? null
                                    : () => setLocal(() => picked = i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          q.options[i],
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: fg,
                                            fontWeight: (selected ||
                                                    (picked != null &&
                                                        correctOpt))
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
                    if (picked != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isRight ? AppColors.success : AppColors.error)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isRight ? AppColors.success : AppColors.error,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isRight
                                  ? l10n.t('ludoCorrectBadge')
                                  : l10n.t('ludoWrongBadge'),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: isRight
                                    ? (isDark
                                        ? AppColors.successDark
                                        : AppColors.success)
                                    : (isDark
                                        ? AppColors.darkError
                                        : AppColors.error),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(q.note, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (picked != null)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          isRight ? AppColors.success : AppColors.lapisPrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(isRight),
                    child: Text(l10n.t('onboardingContinue')),
                  ),
              ],
            );
          },
        );
      },
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('gameLudoTitle')),
        actions: [
          IconButton(
            tooltip: l10n.t('historyReset'),
            onPressed: _resetGame,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('ludo_game_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            10,
            AppTheme.pageHorizontalPadding,
            28,
          ),
          children: [
            AppSectionHeader(
              title: l10n.t('gameLudoTitle'),
              subtitle: l10n.t('gameLudoSubtitle'),
            ),
            const SizedBox(height: 12),

            // 1. Satır: Mod seçici (tek satırda tam hizalı)
            Row(
              children: [
                Expanded(
                  child: _AlignedModeButton(
                    key: const ValueKey<String>('ludo_mode_bots'),
                    label: l10n.t('ludoVsBots'),
                    selected: _vsBotsMode,
                    onTap: () {
                      setState(() => _vsBotsMode = true);
                      _resetGame();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AlignedModeButton(
                    key: const ValueKey<String>('ludo_mode_local'),
                    label:
                        '${l10n.t('ludoSameDevice')} ($_humanPlayers)',
                    selected: !_vsBotsMode,
                    onTap: () {
                      setState(() => _vsBotsMode = false);
                      _resetGame();
                    },
                  ),
                ),
              ],
            ),

            // 2. Satır: Aynı Cihaz seçiliyse 2 · 3 · 4 kişi TEK SATIRDA eşit genişlikte
            if (!_vsBotsMode) ...[
              const SizedBox(height: 8),
              Row(
                key: const ValueKey<String>('ludo_player_count_row'),
                children: [
                  for (final int count in const <int>[2, 3, 4]) ...[
                    Expanded(
                      child: _AlignedModeButton(
                        key: ValueKey<String>('ludo_count_$count'),
                        label: '$count ${l10n.t('ludoPlayersUnit')}',
                        selected: _humanPlayers == count,
                        compact: true,
                        onTap: () {
                          setState(() => _humanPlayers = count);
                          _resetGame();
                        },
                      ),
                    ),
                    if (count != 4) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Yön oklu & geçiş kareli İznik Lapis Ludo Oyun Tahtası
            AppStandardCard(
              padding: const EdgeInsets.all(10),
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  key: const ValueKey<String>('ludo_board_canvas'),
                  painter: _SeljukLudoBoardPainter(
                    positions: _positions.take(_activePlayerCount).toList(),
                    shields: _shieldActive.take(_activePlayerCount).toList(),
                    playerColors: _playerColors,
                    hikmetSquares: _hikmetSquares,
                    trackLength: _trackLength,
                    lineColor: scheme.outline,
                    brassColor: brass,
                    petrolColor: isDark
                        ? AppColors.aegeanPetrolDark
                        : AppColors.aegeanPetrol,
                    surfaceColor:
                        isDark ? AppColors.nightCard : AppColors.cardSurface,
                    startLabel: l10n.t('ludoStartLabel'),
                    homeLabel: l10n.t('ludoHomeLabel'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Oyuncu durumları
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (int i = 0; i < _activePlayerCount; i++)
                  Chip(
                    avatar: CircleAvatar(
                      backgroundColor: _playerColors[i],
                      radius: 8,
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_playerName(i)}: ${_positions[i]}/$_trackLength',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: _currentTurn == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        if (_shieldActive[i]) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.shield_outlined,
                            size: 14,
                            color: _playerColors[i],
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            AppStandardCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_statusText, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _playerColors[_currentTurn]
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _playerColors[_currentTurn],
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '$_lastDice',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: AppTheme.bodyFontFamily,
                            color: _playerColors[_currentTurn],
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey<String>('ludo_roll_button'),
                          onPressed:
                              _winnerIndex == null ? _rollDice : _resetGame,
                          icon: Icon(
                            _winnerIndex == null
                                ? Icons.casino_rounded
                                : Icons.replay_rounded,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _winnerIndex == null
                                  ? (_hasBonusRoll
                                      ? '${_playerName(_currentTurn)} · Ekstra Zar At'
                                      : '${_playerName(_currentTurn)} · Zar At')
                                  : 'Yeniden Oyna',
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _AlignedModeButton extends StatelessWidget {
  const _AlignedModeButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color activeBg =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;
    final Color idleBg =
        isDark ? AppColors.darkSoftSurface : AppColors.lightSoftSurface;
    final Color idleBorder = isDark ? AppColors.darkLine : AppColors.lightLine;

    return Material(
      color: selected ? activeBg : idleBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
        side: BorderSide(color: selected ? activeBg : idleBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: compact ? 38 : 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected
                    ? Colors.white
                    : (isDark ? AppColors.darkInkText : AppColors.inkText),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SeljukLudoBoardPainter extends CustomPainter {
  const _SeljukLudoBoardPainter({
    required this.positions,
    required this.shields,
    required this.playerColors,
    required this.hikmetSquares,
    required this.trackLength,
    required this.lineColor,
    required this.brassColor,
    required this.petrolColor,
    required this.surfaceColor,
    required this.startLabel,
    required this.homeLabel,
  });

  final List<int> positions;
  final List<bool> shields;
  final List<Color> playerColors;
  final Set<int> hikmetSquares;
  final int trackLength;
  final Color lineColor;
  final Color brassColor;
  final Color petrolColor;
  final Color surfaceColor;
  final String startLabel;
  final String homeLabel;

  Offset _cellCenter(int step, Size size) {
    final double pad = size.width * 0.10;
    final double usable = size.width - pad * 2;
    final double stepLen = usable / 6;
    if (step >= trackLength) {
      return Offset(size.width / 2, size.height / 2);
    }
    final int s = step % trackLength;
    if (s <= 6) return Offset(pad + s * stepLen, pad);
    if (s <= 12) return Offset(pad + 6 * stepLen, pad + (s - 6) * stepLen);
    if (s <= 18) return Offset(pad + (18 - s) * stepLen, pad + 6 * stepLen);
    return Offset(pad, pad + (24 - s) * stepLen);
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final Offset mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const double head = 5.0;
    final Path p = Path()
      ..moveTo(mid.dx + math.cos(angle) * head, mid.dy + math.sin(angle) * head)
      ..lineTo(
        mid.dx + math.cos(angle + 2.4) * head,
        mid.dy + math.sin(angle + 2.4) * head,
      )
      ..lineTo(
        mid.dx + math.cos(angle - 2.4) * head,
        mid.dy + math.sin(angle - 2.4) * head,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _paintLabel(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize,
  ) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double cellR = size.width * 0.056;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // 1) Dış parkur bağlantı çizgisi + saat yönü akış okları
    final Paint trackLine = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (int s = 0; s < trackLength; s++) {
      final Offset a = _cellCenter(s, size);
      final Offset b = _cellCenter((s + 1) % trackLength, size);
      canvas.drawLine(a, b, trackLine);
      if (s == 0 || s == 3 || s == 9 || s == 15 || s == 21) {
        _drawArrow(canvas, a, b, petrolColor.withValues(alpha: 0.72));
      }
    }

    // 2) 4 köşe başlangıç evi + dış parkura geçiş köprüsü + ok
    final List<Offset> corners = <Offset>[
      Offset(size.width * 0.29, size.height * 0.29),
      Offset(size.width * 0.71, size.height * 0.29),
      Offset(size.width * 0.71, size.height * 0.71),
      Offset(size.width * 0.29, size.height * 0.71),
    ];
    final List<int> cornerEntrySteps = const <int>[0, 6, 12, 18];
    for (int i = 0; i < 4; i++) {
      final Offset entry = _cellCenter(cornerEntrySteps[i], size);
      canvas.drawLine(
        corners[i],
        entry,
        Paint()
          ..color = playerColors[i].withValues(alpha: 0.45)
          ..strokeWidth = 2.2,
      );
      _drawArrow(
        canvas,
        corners[i],
        entry,
        playerColors[i].withValues(alpha: 0.75),
      );
      canvas.drawCircle(
        corners[i],
        size.width * 0.095,
        Paint()..color = playerColors[i].withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        corners[i],
        size.width * 0.095,
        Paint()
          ..color = playerColors[i].withValues(alpha: 0.58)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // 3) Ev giriş yolu (23. kareden merkez hedef kubbeye geçiş kareleri + yön oku)
    final Offset lastSquare = _cellCenter(23, size);
    final Paint homeLanePaint = Paint()
      ..color = brassColor.withValues(alpha: 0.75)
      ..strokeWidth = 3.0;
    canvas.drawLine(lastSquare, center, homeLanePaint);
    for (final double t in const <double>[0.32, 0.54, 0.74]) {
      final Offset stepPt = Offset.lerp(lastSquare, center, t)!;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: stepPt, width: 10, height: 10),
          const Radius.circular(3),
        ),
        Paint()..color = brassColor.withValues(alpha: 0.30),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: stepPt, width: 10, height: 10),
          const Radius.circular(3),
        ),
        Paint()
          ..color = brassColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    _drawArrow(
      canvas,
      Offset.lerp(lastSquare, center, 0.55)!,
      center,
      brassColor,
    );

    // 4) Merkez hedef kubbe
    canvas.drawCircle(
      center,
      size.width * 0.11,
      Paint()..color = brassColor.withValues(alpha: 0.24),
    );
    canvas.drawCircle(
      center,
      size.width * 0.11,
      Paint()
        ..color = brassColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _paintLabel(canvas, homeLabel, center, brassColor, size.width * 0.032);

    // 5) 24 karelik dış parkur (0 = BAŞLA, 23 = EV GEÇİŞİ, yıldızlılar = Hikmet)
    for (int s = 0; s < trackLength; s++) {
      final Offset c = _cellCenter(s, size);
      final bool isStart = s == 0;
      final bool isGate = s == 23;
      final bool isHikmet = hikmetSquares.contains(s);
      canvas.drawCircle(
        c,
        isStart ? cellR * 1.15 : cellR,
        Paint()
          ..color = isStart
              ? petrolColor.withValues(alpha: 0.22)
              : (isGate
                  ? brassColor.withValues(alpha: 0.32)
                  : (isHikmet
                      ? brassColor.withValues(alpha: 0.18)
                      : surfaceColor)),
      );
      canvas.drawCircle(
        c,
        isStart ? cellR * 1.15 : cellR,
        Paint()
          ..color = isStart
              ? petrolColor
              : (isHikmet ? brassColor : lineColor)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isStart || isGate) ? 2.0 : (isHikmet ? 1.5 : 1.0),
      );
      if (isStart) {
        _paintLabel(
          canvas,
          startLabel.substring(0, math.min(3, startLabel.length)),
          c,
          petrolColor,
          size.width * 0.024,
        );
      } else if (isHikmet) {
        canvas.drawCircle(c, 2.7, Paint()..color = brassColor);
      }
    }

    // 6) Oyuncu piyonları
    for (int i = 0; i < positions.length; i++) {
      final Offset base = _cellCenter(positions[i], size);
      final double dx = (i.isEven ? -1 : 1) * 5.2;
      final double dy = (i < 2 ? -1 : 1) * 5.2;
      final Offset p = base + Offset(dx, dy);
      if (shields[i]) {
        canvas.drawCircle(
          p,
          11,
          Paint()
            ..color = brassColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
      canvas.drawCircle(p, 7.5, Paint()..color = playerColors[i]);
      canvas.drawCircle(
        p,
        7.5,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeljukLudoBoardPainter oldDelegate) => true;
}
