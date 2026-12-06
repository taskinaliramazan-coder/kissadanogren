import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';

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

/// Şartname Bölüm 5.4 — Dinimi Öğreniyorum (Diyanet Uyumlu İnteraktif İlmihal).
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
    setState(() {
      _completedUnitIds = Set<String>.from(_completedUnitIds)..add(unitId);
    });
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_prefKey, jsonEncode(_completedUnitIds.toList()));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Scaffold(
      appBar: AppBar(title: const Text('Dinimi Öğreniyorum')),
      body: ListView(
        key: const ValueKey<String>('dinimi_ogreniyorum_screen'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          SemseBrassHeader(
            title: 'İnteraktif İlmihal Akademisi',
            subtitle:
                '${_completedUnitIds.length} / ${_units.length} ünite tamamlandı · Diyanet kaynaklı',
          ),
          const SizedBox(height: 12),
          for (final IlmihalUnit unit in _units) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                key: ValueKey<String>('ilmihal_unit_${unit.id}'),
                leading: CircleAvatar(
                  backgroundColor: _completedUnitIds.contains(unit.id)
                      ? copper.withValues(alpha: 0.16)
                      : scheme.primary.withValues(alpha: 0.10),
                  child: Icon(
                    _completedUnitIds.contains(unit.id)
                        ? Icons.verified_rounded
                        : Icons.menu_book_rounded,
                    color: _completedUnitIds.contains(unit.id)
                        ? copper
                        : scheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(unit.title, style: theme.textTheme.titleMedium),
                subtitle: Text(
                  '${unit.cards.length} bilgi kartı · ${unit.quiz.length} pekiştirme sorusu',
                  style: theme.textTheme.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final bool? passed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => _IlmihalUnitDetailScreen(unit: unit),
                    ),
                  );
                  if (passed == true) {
                    await _markCompleted(unit.id);
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IlmihalUnitDetailScreen extends StatefulWidget {
  const _IlmihalUnitDetailScreen({required this.unit});

  final IlmihalUnit unit;

  @override
  State<_IlmihalUnitDetailScreen> createState() =>
      _IlmihalUnitDetailScreenState();
}

class _IlmihalUnitDetailScreenState extends State<_IlmihalUnitDetailScreen> {
  final Map<int, int> _answers = <int, int>{};

  bool get _allCorrect {
    if (widget.unit.quiz.isEmpty) return true;
    for (int i = 0; i < widget.unit.quiz.length; i++) {
      if (_answers[i] != widget.unit.quiz[i].correctIndex) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Scaffold(
      appBar: AppBar(title: Text(widget.unit.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          TezhipFrameBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kaynak: ${widget.unit.source}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (final String card in widget.unit.cards) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(card, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SemseBrassHeader(
            title: 'Pekiştirme Soruları',
            subtitle: 'Her cevaptan sonra kaynaklı bilgi notu görünür',
          ),
          const SizedBox(height: 10),
          for (int qIdx = 0; qIdx < widget.unit.quiz.length; qIdx++) ...[
            Builder(
              builder: (BuildContext context) {
                final IlmihalQuestion q = widget.unit.quiz[qIdx];
                final int? picked = _answers[qIdx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${qIdx + 1}. ${q.question}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (int oIdx = 0; oIdx < q.options.length; oIdx++)
                              ChoiceChip(
                                key: ValueKey<String>(
                                  'ilmihal_q_${qIdx}_$oIdx',
                                ),
                                label: Text(q.options[oIdx]),
                                selected: picked == oIdx,
                                onSelected: (_) =>
                                    setState(() => _answers[qIdx] = oIdx),
                              ),
                          ],
                        ),
                        if (picked != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (picked == q.correctIndex
                                      ? scheme.primary
                                      : copper)
                                  .withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              picked == q.correctIndex
                                  ? 'Doğru! ${q.note}'
                                  : 'Doğrulama Notu: ${q.note}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: picked == q.correctIndex
                                    ? scheme.primary
                                    : copper,
                                fontWeight: FontWeight.w600,
                              ),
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
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const ValueKey<String>('ilmihal_complete_btn'),
            onPressed: _allCorrect ? () => Navigator.of(context).pop(true) : null,
            icon: const Icon(Icons.verified_rounded, size: 18),
            label: Text(
              _allCorrect
                  ? 'Üniteyi Tamamla ve Rozeti Al'
                  : 'Tüm soruları doğru yanıtlayarak tamamla',
            ),
          ),
        ],
      ),
    );
  }
}
