import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';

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
        question: "Kâbe'nin temellerini oğlu Hz. İsmâil ile yükselten peygamber kimdir?",
        options: <String>['Hz. İbrâhîm (a.s.)', 'Hz. Yûsuf (a.s.)', 'Hz. Süleyman (a.s.)'],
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

/// Şartname Bölüm 5.4 — Dini Tarih Yolculuğu (4 Bölüm + Kronoloji + Doğrulanmış Tarih Notu).
class HistoryJourneyScreen extends ConsumerStatefulWidget {
  const HistoryJourneyScreen({super.key});

  @override
  ConsumerState<HistoryJourneyScreen> createState() =>
      _HistoryJourneyScreenState();
}

class _HistoryJourneyScreenState extends ConsumerState<HistoryJourneyScreen> {
  static const String _prefKey = 'history_completed_chapters_v1';

  List<HistoryChapter> _chapters = _kFallbackChapters;
  Set<String> _completedIds = <String>{};

  // Kronoloji sıralama mini turu (610 -> 622 -> 624 -> 630)
  static const List<({int year, String title})> _milestones =
      <({int year, String title})>[
    (year: 610, title: 'Hira’da İlk Vahiy'),
    (year: 622, title: 'Mekke’den Medine’ye Hicret'),
    (year: 624, title: 'Bedir Mücadelesi'),
    (year: 630, title: 'Mekke’nin Fethi'),
  ];
  final List<int> _shuffledMilestones = <int>[2, 0, 3, 1];
  int _nextChronoIndex = 0;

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
      final List<HistoryChapter> parsed =
          (raw['history_chapters'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(HistoryChapter.fromJson)
              .toList();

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
        _completedIds = done;
      });
    } catch (_) {}
  }

  Future<void> _markChapterCompleted(String id) async {
    setState(() {
      _completedIds = Set<String>.from(_completedIds)..add(id);
    });
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_prefKey, jsonEncode(_completedIds.toList()));
    } catch (_) {}
  }

  bool _isUnlocked(int index) {
    if (index == 0) return true;
    return _completedIds.contains(_chapters[index - 1].id);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Scaffold(
      appBar: AppBar(title: const Text('Dini Tarih Yolculuğu')),
      body: ListView(
        key: const ValueKey<String>('history_journey_screen'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          SemseBrassHeader(
            title: '4 Kademeli Tarih Serüveni',
            subtitle:
                '${_completedIds.length} / ${_chapters.length} bölüm tamamlandı · Her soruda Tarih Notu',
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < _chapters.length; i++) ...[
            Builder(
              builder: (BuildContext context) {
                final HistoryChapter ch = _chapters[i];
                final bool unlocked = _isUnlocked(i);
                final bool completed = _completedIds.contains(ch.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    key: ValueKey<String>('history_chapter_${ch.id}'),
                    leading: CircleAvatar(
                      backgroundColor: completed
                          ? copper.withValues(alpha: 0.16)
                          : (unlocked
                              ? scheme.primary.withValues(alpha: 0.12)
                              : scheme.surfaceContainerHigh),
                      child: Icon(
                        completed
                            ? Icons.verified_rounded
                            : (unlocked
                                ? Icons.explore_rounded
                                : Icons.lock_outline_rounded),
                        color: completed
                            ? copper
                            : (unlocked
                                ? scheme.primary
                                : scheme.onSurfaceVariant),
                      ),
                    ),
                    title: Text('${i + 1}. ${ch.title}',
                        style: theme.textTheme.titleMedium),
                    subtitle: Text(ch.subtitle, style: theme.textTheme.bodySmall),
                    trailing: unlocked
                        ? const Icon(Icons.chevron_right_rounded)
                        : Text('Kilitli', style: theme.textTheme.labelSmall),
                    onTap: !unlocked
                        ? () {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Önceki bölümü tamamladığında bu kademe açılır.',
                                  ),
                                ),
                              );
                          }
                        : () async {
                            final bool? ok =
                                await Navigator.of(context).push<bool>(
                              MaterialPageRoute<bool>(
                                builder: (_) => _HistoryChapterPlayScreen(
                                  chapter: ch,
                                ),
                              ),
                            );
                            if (ok == true) {
                              await _markChapterCompleted(ch.id);
                            }
                          },
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          SemseBrassHeader(
            title: 'Kronoloji Sıralama',
            subtitle:
                'Asr-ı Saadet dönüm noktalarını eskiden yeniye diz ($_nextChronoIndex / 4)',
            trailing: TextButton(
              onPressed: () => setState(() => _nextChronoIndex = 0),
              child: const Text('Sıfırla'),
            ),
          ),
          const SizedBox(height: 10),
          TezhipFrameBox(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final int idx in _shuffledMilestones)
                  FilledButton.tonal(
                    key: ValueKey<String>('chrono_item_$idx'),
                    onPressed: idx < _nextChronoIndex
                        ? null
                        : () {
                            if (idx == _nextChronoIndex) {
                              setState(() => _nextChronoIndex++);
                            }
                          },
                    child: Text(
                      idx < _nextChronoIndex
                          ? '${_milestones[idx].year} · ${_milestones[idx].title} ✓'
                          : _milestones[idx].title,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryChapterPlayScreen extends StatefulWidget {
  const _HistoryChapterPlayScreen({required this.chapter});

  final HistoryChapter chapter;

  @override
  State<_HistoryChapterPlayScreen> createState() =>
      _HistoryChapterPlayScreenState();
}

class _HistoryChapterPlayScreenState extends State<_HistoryChapterPlayScreen> {
  final Map<int, int> _picked = <int, int>{};

  bool get _allAnsweredCorrect {
    for (int i = 0; i < widget.chapter.questions.length; i++) {
      if (_picked[i] != widget.chapter.questions[i].correctIndex) return false;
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
      appBar: AppBar(title: Text(widget.chapter.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          for (int i = 0; i < widget.chapter.questions.length; i++) ...[
            Builder(
              builder: (BuildContext context) {
                final HistoryQuestion q = widget.chapter.questions[i];
                final int? chosen = _picked[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${i + 1}. ${q.question}',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (int oi = 0; oi < q.options.length; oi++)
                              ChoiceChip(
                                key: ValueKey<String>('hist_q_${i}_$oi'),
                                label: Text(q.options[oi]),
                                selected: chosen == oi,
                                onSelected: (_) =>
                                    setState(() => _picked[i] = oi),
                              ),
                          ],
                        ),
                        if (chosen != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (chosen == q.correctIndex
                                      ? scheme.primary
                                      : copper)
                                  .withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Tarih Notu: ${q.historyNote}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: chosen == q.correctIndex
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
          FilledButton.icon(
            key: const ValueKey<String>('history_complete_chapter'),
            onPressed:
                _allAnsweredCorrect ? () => Navigator.of(context).pop(true) : null,
            icon: const Icon(Icons.verified_rounded, size: 18),
            label: Text(
              _allAnsweredCorrect
                  ? 'Bölümü Tamamla ve Sonraki Kilidi Aç'
                  : 'Sonraki bölüm için soruları doğru yanıtla',
            ),
          ),
        ],
      ),
    );
  }
}
