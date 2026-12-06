import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';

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

/// Şartname Bölüm 5.4 — Bilgili Kızma Birader (İslami Ludo).
///
/// Selçuklu 4 renk paleti (Selçuklu Petrolü, Fecir Bakırı, Mat Pirinç, Adaçayı),
/// 1 Oyuncu + 3 Bot veya 2–4 Kişi (Aynı Cihaz) modu ve 8 yıldızlı Hikmet Karesi.
class LudoGameScreen extends ConsumerStatefulWidget {
  const LudoGameScreen({super.key});

  @override
  ConsumerState<LudoGameScreen> createState() => _LudoGameScreenState();
}

class _LudoGameScreenState extends ConsumerState<LudoGameScreen> {
  static const int _trackLength = 24;
  static const Set<int> _hikmetSquares = <int>{2, 5, 8, 11, 14, 17, 20, 23};

  final math.Random _rng = math.Random();

  bool _vsBotsMode = true; // true: 1 Oyuncu + 3 Bot, false: 2-4 Kişi Aynı Cihaz
  int _humanPlayers = 2; // aynı cihaz modunda 2..4
  int _currentTurn = 0; // 0..3
  int _lastDice = 1;
  bool _hasBonusRoll = false;
  int? _winnerIndex;
  String _statusText = 'Zarı atarak yolculuğa başla! Yıldızlı kareler Hikmet sorusu açar.';

  // Her oyuncunun piyon konumu (-1: yuva, 0..23: tur, 24: hedefe ulaştı)
  final List<int> _positions = <int>[0, 0, 0, 0];
  final List<bool> _shieldActive = <bool>[false, false, false, false];
  List<_HikmetQuestion> _questions = _kFallbackHikmetQuestions;
  int _questionCursor = 0;

  static const List<Color> _playerColors = <Color>[
    AppColors.seljukTeal,
    AppColors.dawnCopper,
    AppColors.matteBrass,
    Color(0xFF4E7A66), // Adaçayı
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
    final int roll = _rng.nextInt(6) + 1;
    final int player = _currentTurn;
    final int nextPos = math.min(_trackLength, _positions[player] + roll);

    setState(() {
      _lastDice = roll;
      _positions[player] = nextPos;
      _hasBonusRoll = false;
      _statusText = '${_playerName(player)} $roll attı → Kare $nextPos / $_trackLength.';
    });

    // Aynı karedeki korumasız rakibi başa gönder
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
      return;
    }

    // Yıldızlı Hikmet Karesi (insan oyuncu için soru penceresi açılır)
    if (_hikmetSquares.contains(nextPos) && !_isBot(player)) {
      final bool answeredCorrect = await _openHikmetDialog();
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

    // Sıra Bot'taysa anında temiz bir hamle simüle edilir (asılı timer yok)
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

  Future<bool> _openHikmetDialog() async {
    final _HikmetQuestion q = _questions[_questionCursor % _questions.length];
    _questionCursor++;
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        int? picked;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            return AlertDialog(
              title: const Text('Hikmet Karesi Sorusu'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.question),
                  const SizedBox(height: 12),
                  for (int i = 0; i < q.options.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: picked != null
                              ? null
                              : () => setLocal(() => picked = i),
                          child: Text(q.options[i]),
                        ),
                      ),
                    ),
                  if (picked != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      picked == q.correctIndex
                          ? 'Doğru! ${q.note}'
                          : 'Bilgi Notu: ${q.note}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
              actions: [
                if (picked != null)
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(picked == q.correctIndex),
                    child: const Text('Devam Et'),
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
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bilgili Kızma Birader'),
        actions: [
          IconButton(
            tooltip: 'Yeni Oyun',
            onPressed: _resetGame,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        key: const ValueKey<String>('ludo_game_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          const SemseBrassHeader(
            title: 'Selçuklu Kızma Birader',
            subtitle: '8 yıldızlı Hikmet Karesi ile ekstra zar ve koruma kalkanı',
          ),
          const SizedBox(height: 10),
          // Mod Seçici (1 Oyuncu + 3 Bot | Aynı Cihaz 2–4 Kişi)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const ValueKey<String>('ludo_mode_bots'),
                label: const Text('1 Oyuncu + 3 Bot'),
                selected: _vsBotsMode,
                onSelected: (_) {
                  setState(() => _vsBotsMode = true);
                  _resetGame();
                },
              ),
              ChoiceChip(
                key: const ValueKey<String>('ludo_mode_local'),
                label: Text('Aynı Cihaz ($_humanPlayers Kişi)'),
                selected: !_vsBotsMode,
                onSelected: (_) {
                  setState(() => _vsBotsMode = false);
                  _resetGame();
                },
              ),
              if (!_vsBotsMode)
                for (final int count in const <int>[2, 3, 4])
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('$count'),
                    selected: _humanPlayers == count,
                    onSelected: (_) {
                      setState(() => _humanPlayers = count);
                      _resetGame();
                    },
                  ),
            ],
          ),
          const SizedBox(height: 12),

          // Selçuklu 4 Renk Vektör Oyun Tahtası
          TezhipFrameBox(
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
                  surfaceColor: scheme.surfaceContainerLow,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Oyuncu Durumları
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
          const SizedBox(height: 10),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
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
                          color: _playerColors[_currentTurn].withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _playerColors[_currentTurn],
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '$_lastDice',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: _playerColors[_currentTurn],
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey<String>('ludo_roll_button'),
                          onPressed: _winnerIndex == null ? _rollDice : _resetGame,
                          icon: Icon(
                            _winnerIndex == null
                                ? Icons.casino_rounded
                                : Icons.replay_rounded,
                          ),
                          label: Text(
                            _winnerIndex == null
                                ? (_hasBonusRoll
                                    ? '${_playerName(_currentTurn)} · Ekstra Zar At'
                                    : '${_playerName(_currentTurn)} · Zar At')
                                : 'Yeniden Oyna',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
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
    required this.surfaceColor,
  });

  final List<int> positions;
  final List<bool> shields;
  final List<Color> playerColors;
  final Set<int> hikmetSquares;
  final int trackLength;
  final Color lineColor;
  final Color brassColor;
  final Color surfaceColor;

  Offset _cellCenter(int step, Size size) {
    // 7x7 çevre halkası (24 kare)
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

  @override
  void paint(Canvas canvas, Size size) {
    final double cellR = size.width * 0.058;

    // 4 köşe Selçuklu renk evi
    final List<Offset> corners = <Offset>[
      Offset(size.width * 0.28, size.height * 0.28),
      Offset(size.width * 0.72, size.height * 0.28),
      Offset(size.width * 0.72, size.height * 0.72),
      Offset(size.width * 0.28, size.height * 0.72),
    ];
    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(
        corners[i],
        size.width * 0.11,
        Paint()..color = playerColors[i].withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        corners[i],
        size.width * 0.11,
        Paint()
          ..color = playerColors[i].withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Merkez hedef kubbe
    final Offset center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      size.width * 0.10,
      Paint()..color = brassColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      center,
      size.width * 0.10,
      Paint()
        ..color = brassColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // 24 karelik parkur
    for (int s = 0; s < trackLength; s++) {
      final Offset c = _cellCenter(s, size);
      final bool isHikmet = hikmetSquares.contains(s);
      canvas.drawCircle(
        c,
        cellR,
        Paint()
          ..color = isHikmet
              ? brassColor.withValues(alpha: 0.24)
              : surfaceColor,
      );
      canvas.drawCircle(
        c,
        cellR,
        Paint()
          ..color = isHikmet ? brassColor : lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHikmet ? 1.5 : 1.0,
      );
      if (isHikmet) {
        canvas.drawCircle(c, 2.5, Paint()..color = brassColor);
      }
    }

    // Oyuncu piyonları
    for (int i = 0; i < positions.length; i++) {
      final Offset base = _cellCenter(positions[i], size);
      final double dx = (i.isEven ? -1 : 1) * 5.0;
      final double dy = (i < 2 ? -1 : 1) * 5.0;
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
