import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';
import '../../home_vakit/goodness_garden_provider.dart';

@immutable
class IlmihalQuestion {
  const IlmihalQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;

  factory IlmihalQuestion.fromJson(Map<String, dynamic> json) {
    return IlmihalQuestion(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }
}

@immutable
class IlmihalUnit {
  const IlmihalUnit({
    required this.id,
    required this.title,
    required this.source,
    required this.cards,
    required this.quiz,
  });

  final String id;
  final String title;
  final String source;
  final List<String> cards;
  final List<IlmihalQuestion> quiz;

  factory IlmihalUnit.fromJson(Map<String, dynamic> json) {
    return IlmihalUnit(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      source: (json['source'] ?? 'Diyanet İslam İlmihali').toString(),
      cards: (json['cards'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      quiz: (json['quiz'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(IlmihalQuestion.fromJson)
          .toList(),
    );
  }
}

const List<IlmihalUnit> _kBuiltInUnits = <IlmihalUnit>[
  IlmihalUnit(
    id: 'iman_sartlari',
    title: 'İmanın 6 Şartı',
    source: 'Diyanet İslam İlmihali; Sahîh-i Müslim, Îmân, 1',
    cards: <String>[
      "1. Allah'a iman: Kâinatın tek yaratıcısı ve sahibi Yüce Allah'a inanmak.",
      '2. Meleklere iman: Nurdan yaratılmış, emirlere tam itaat eden meleklere inanmak.',
      "3. Kitaplara iman: Tevrat, Zebur, İncil ve son kitap Kur'an-ı Kerim'e inanmak.",
      "4. Peygamberlere iman: Hz. Âdem'den Hz. Muhammed'e (s.a.v.) tüm elçilere inanmak.",
      '5. Ahiret gününe iman: Dirilişe ve hesap gününe inanmak.',
      "6. Kadere iman: Hayır ve şerrin Allah'ın ilmi ve takdiriyle gerçekleştiğine inanmak.",
    ],
    quiz: <IlmihalQuestion>[
      IlmihalQuestion(
        question: 'İmanın şartları kaç tanedir?',
        options: <String>['5', '6', '7'],
        correctIndex: 1,
        note: 'Cibrîl hadisinde bildirildiği üzere imanın 6 şartı vardır.',
      ),
    ],
  ),
  IlmihalUnit(
    id: 'islam_sartlari',
    title: "İslam'ın 5 Şartı",
    source: 'Sahîh-i Buhârî, Îmân, 2; Diyanet Temel Dini Bilgiler',
    cards: <String>[
      '1. Kelime-i Şehadet getirmek.',
      '2. Beş vakit namaz kılmak.',
      '3. Zekât vermek (%2,5).',
      '4. Ramazan ayında oruç tutmak.',
      '5. Gücü yetenlerin ömürde bir kez hacca gitmesi.',
    ],
    quiz: <IlmihalQuestion>[
      IlmihalQuestion(
        question: 'Günde kaç vakit farz namaz vardır?',
        options: <String>['3', '5', '6'],
        correctIndex: 1,
        note: 'Sabah, Öğle, İkindi, Akşam ve Yatsı olmak üzere 5 vakittir.',
      ),
    ],
  ),
];

const List<ModuleAccent> _kUnitAccents = <ModuleAccent>[
  AppColors.accentDays,
  AppColors.accentQuran,
  AppColors.accentKissa,
  AppColors.accentGames,
  AppColors.accentAlarm,
  AppColors.accentQibla,
];

/// Dinimi Öğreniyorum — İki Aşamalı Pedagojik İlmihal Akademisi:
/// 1) Önce tek tek ilerleyen Bilgi Kartları (sorular gizli!)
/// 2) Sonra ayrı Pekiştirme Testi ekranı (bilgi kartları gizli!)
class DinimiOgreniyorumScreen extends ConsumerStatefulWidget {
  const DinimiOgreniyorumScreen({super.key});

  @override
  ConsumerState<DinimiOgreniyorumScreen> createState() =>
      _DinimiOgreniyorumScreenState();
}

class _DinimiOgreniyorumScreenState
    extends ConsumerState<DinimiOgreniyorumScreen> {
  static const String _prefKey = 'dinimi_completed_v1';

  List<IlmihalUnit> _units = _kBuiltInUnits;
  Set<String> _completedUnitIds = <String>{};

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
      final List<IlmihalUnit> parsed =
          (raw['dinimi_ogreniyorum'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(IlmihalUnit.fromJson)
              .toList();

      Set<String> completed = <String>{};
      try {
        final String? saved =
            await ref.read(appDatabaseProvider).getPreference(_prefKey);
        if (saved != null && saved.isNotEmpty) {
          final Object? d = jsonDecode(saved);
          if (d is List) completed = d.map((Object? e) => e.toString()).toSet();
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        if (parsed.isNotEmpty) _units = parsed;
        _completedUnitIds = completed;
      });
    } catch (_) {}
  }

  Future<void> _markCompleted(String unitId) async {
    final bool isFirstTime = !_completedUnitIds.contains(unitId);
    setState(() {
      _completedUnitIds = Set<String>.from(_completedUnitIds)..add(unitId);
    });
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_prefKey, jsonEncode(_completedUnitIds.toList()));
    } catch (_) {}
    if (isFirstTime) {
      await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
            drops: 1,
            reason: 'Dinimi Öğreniyorum',
            uniqueKey: 'ilmihal_$unitId',
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;

    return Scaffold(
      appBar: AppBar(title: const Text('Dinimi Öğreniyorum')),
      body: ListView(
        key: const ValueKey<String>('dinimi_ogreniyorum_screen'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          SemseBrassHeader(
            title: 'İnteraktif İlmihal Akademisi',
            subtitle:
                '${_completedUnitIds.length} / ${_units.length} ünite tamamlandı · Önce kart, sonra test',
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < _units.length; i++) ...[
            Builder(
              builder: (_) {
                final IlmihalUnit unit = _units[i];
                final ModuleAccent acc = _kUnitAccents[i % _kUnitAccents.length];
                final Color fg = acc.foreground(brightness);
                final Color tint = acc.tint(brightness);
                final bool done = _completedUnitIds.contains(unit.id);

                return Container(
                  margin: const EdgeInsets.only(bottom: 11),
                  child: InkWell(
                    key: ValueKey<String>('ilmihal_unit_${unit.id}'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      final bool? passed = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => _IlmihalStudyCardsScreen(
                            unit: unit,
                            accent: acc,
                          ),
                        ),
                      );
                      if (passed == true) {
                        await _markCompleted(unit.id);
                      }
                    },
                    child: TezhipFrameBox(
                      accentColor: fg,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: done ? fg : tint,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              done
                                  ? Icons.verified_rounded
                                  : Icons.style_rounded,
                              color: done ? AppColors.ivoryCard : fg,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unit.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontFamily: AppTheme.displayFontFamily,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '1. Adım: ${unit.cards.length} Bilgi Kartı  →  2. Adım: ${unit.quiz.length} Soru',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: fg),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// AŞAMA 1 — Bilgi Kartları (Sorular burada KESİNLİKLE gösterilmez!).
class _IlmihalStudyCardsScreen extends StatefulWidget {
  const _IlmihalStudyCardsScreen({
    required this.unit,
    required this.accent,
  });

  final IlmihalUnit unit;
  final ModuleAccent accent;

  @override
  State<_IlmihalStudyCardsScreen> createState() =>
      _IlmihalStudyCardsScreenState();
}

class _IlmihalStudyCardsScreenState extends State<_IlmihalStudyCardsScreen> {
  int _cardIndex = 0;

  Future<void> _startQuiz() async {
    final bool? passed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _IlmihalQuizScreen(
          unit: widget.unit,
          accent: widget.accent,
        ),
      ),
    );
    if (passed == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color fg = widget.accent.foreground(brightness);
    final Color tint = widget.accent.tint(brightness);
    final int total = widget.unit.cards.length;
    final bool isLast = total == 0 || _cardIndex >= total - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.unit.title),
        actions: [
          if (widget.unit.quiz.isNotEmpty)
            TextButton(
              key: const ValueKey<String>('ilmihal_skip_to_quiz_btn'),
              onPressed: _startQuiz,
              child: Text('Teste Geç', style: TextStyle(color: fg)),
            ),
        ],
      ),
      body: Padding(
        key: const ValueKey<String>('ilmihal_study_stage'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Aşama göstergesi
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_stories_rounded, size: 17, color: fg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '1. Aşama · Bilgi Kartı (${_cardIndex + 1} / $total)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: total > 0 ? (_cardIndex + 1) / total : 1.0,
                minHeight: 6,
                color: fg,
                backgroundColor: tint,
              ),
            ),
            const SizedBox(height: 18),

            // Odaklı tek bilgi kartı
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: TezhipFrameBox(
                    accentColor: fg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: tint,
                            child: Text(
                              '${_cardIndex + 1}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          total > 0 ? widget.unit.cards[_cardIndex] : '',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                            fontSize: 20,
                            height: 1.48,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Kaynak: ${widget.unit.source}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Alt ileri/geri ve Teste Geç butonları
            Row(
              children: [
                if (_cardIndex > 0) ...[
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _cardIndex--),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Önceki'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    key: ValueKey<String>(
                      isLast ? 'ilmihal_start_quiz_btn' : 'ilmihal_next_card_btn',
                    ),
                    style: FilledButton.styleFrom(backgroundColor: fg),
                    onPressed: isLast
                        ? (widget.unit.quiz.isEmpty
                            ? () => Navigator.of(context).pop(true)
                            : _startQuiz)
                        : () => setState(() => _cardIndex++),
                    icon: Icon(
                      isLast
                          ? Icons.quiz_rounded
                          : Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isLast
                          ? 'Kartları Bitirdim · Teste Geç'
                          : 'Sonraki Bilgi Kartı',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// AŞAMA 2 — Ayrı Pekiştirme Testi (Bilgi kartları kapalıdır; gerçek hatırlama ölçülür!).
class _IlmihalQuizScreen extends StatefulWidget {
  const _IlmihalQuizScreen({
    required this.unit,
    required this.accent,
  });

  final IlmihalUnit unit;
  final ModuleAccent accent;

  @override
  State<_IlmihalQuizScreen> createState() => _IlmihalQuizScreenState();
}

class _IlmihalQuizScreenState extends State<_IlmihalQuizScreen> {
  int _qIdx = 0;
  final Map<int, int> _answers = <int, int>{};

  bool get _allCorrect {
    for (int i = 0; i < widget.unit.quiz.length; i++) {
      if (_answers[i] != widget.unit.quiz[i].correctIndex) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color fg = widget.accent.foreground(brightness);
    final Color tint = widget.accent.tint(brightness);
    final Color copper =
        brightness == Brightness.dark ? AppColors.dawnCopperDark : AppColors.dawnCopper;
    final IlmihalQuestion q = widget.unit.quiz[_qIdx];
    final int? picked = _answers[_qIdx];
    final bool isLastQ = _qIdx >= widget.unit.quiz.length - 1;
    final int correctSoFar = widget.unit.quiz
        .asMap()
        .entries
        .where((e) => _answers[e.key] == e.value.correctIndex)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.unit.title} · Test'),
      ),
      body: ListView(
        key: const ValueKey<String>('ilmihal_quiz_stage'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.quiz_rounded, size: 17, color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '2. Aşama · Soru ${_qIdx + 1} / ${widget.unit.quiz.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'Doğru: $correctSoFar',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (_qIdx + 1) / widget.unit.quiz.length,
              minHeight: 6,
              color: fg,
              backgroundColor: tint,
            ),
          ),
          const SizedBox(height: 18),

          TezhipFrameBox(
            accentColor: fg,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  q.question,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppTheme.displayFontFamily,
                  ),
                ),
                const SizedBox(height: 16),
                for (int oIdx = 0; oIdx < q.options.length; oIdx++) ...[
                  Builder(
                    builder: (_) {
                      final bool chosen = picked == oIdx;
                      final bool isRight = oIdx == q.correctIndex;
                      Color borderCol = theme.colorScheme.outline;
                      Color bgCol = theme.colorScheme.surfaceContainerLow;
                      if (chosen) {
                        borderCol = isRight ? fg : copper;
                        bgCol = (isRight ? fg : copper).withValues(alpha: 0.14);
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          key: ValueKey<String>('ilmihal_q_${_qIdx}_$oIdx'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() => _answers[_qIdx] = oIdx);
                            if (isRight) {
                              PlatformContentAudioService.playSuccessChimeSound();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: bgCol,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: borderCol,
                                width: chosen ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: chosen
                                      ? borderCol
                                      : theme.colorScheme.surfaceContainerHigh,
                                  child: Text(
                                    String.fromCharCode(65 + oIdx),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: chosen
                                          ? AppColors.ivoryCard
                                          : theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    q.options[oIdx],
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: chosen
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (picked != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (picked == q.correctIndex ? fg : copper)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      picked == q.correctIndex
                          ? 'Doğru! ${q.note}'
                          : 'Doğrulama Notu: ${q.note}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: picked == q.correctIndex ? fg : copper,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!isLastQ)
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: fg),
              onPressed: picked != null ? () => setState(() => _qIdx++) : null,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Sonraki Soru'),
            )
          else
            FilledButton.icon(
              key: const ValueKey<String>('ilmihal_complete_btn'),
              style: FilledButton.styleFrom(backgroundColor: fg),
              onPressed:
                  _allCorrect ? () => Navigator.of(context).pop(true) : null,
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: Text(
                _allCorrect
                    ? 'Üniteyi Tamamla ve Rozeti Al'
                    : 'Tüm soruları doğru yanıtlayarak tamamla',
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.style_outlined, size: 18),
            label: const Text('Bilgi Kartlarına Dön ve Tekrar Et'),
          ),
        ],
      ),
    );
  }
}
