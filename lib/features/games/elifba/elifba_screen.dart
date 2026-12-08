import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/config/ad_config.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';
import '../../../core/widgets/safe_3d_asset.dart';
import '../../home_vakit/goodness_garden_provider.dart';
import 'pronunciation_evaluator.dart';

@immutable
class ElifbaLetter {
  const ElifbaLetter({
    required this.id,
    required this.arabic,
    required this.name,
    required this.makhraj,
    required this.initial,
    required this.medial,
    required this.finalForm,
    required this.ttsPhonetic,
  });

  final String id;
  final String arabic;
  final String name;
  final String makhraj;
  final String initial;
  final String medial;
  final String finalForm;
  final String ttsPhonetic;

  bool get isNonJoiningAfter =>
      id == 'elif' ||
      id == 'dal' ||
      id == 'zel' ||
      id == 'ra' ||
      id == 'ze' ||
      id == 'vav';

  factory ElifbaLetter.fromJson(Map<String, dynamic> json) {
    return ElifbaLetter(
      id: (json['id'] ?? '').toString(),
      arabic: (json['arabic'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      makhraj: (json['makhraj'] ?? '').toString(),
      initial: (json['initial'] ?? '').toString(),
      medial: (json['medial'] ?? '').toString(),
      finalForm: (json['final'] ?? '').toString(),
      ttsPhonetic: (json['tts_phonetic'] ?? json['name'] ?? '').toString(),
    );
  }
}

@immutable
class ElifbaExample {
  const ElifbaExample({
    required this.arabic,
    required this.reading,
    required this.rule,
  });

  final String arabic;
  final String reading;
  final String rule;

  factory ElifbaExample.fromJson(Map<String, dynamic> json) {
    return ElifbaExample(
      arabic: (json['arabic'] ?? '').toString(),
      reading: (json['reading'] ?? '').toString(),
      rule: (json['rule'] ?? '').toString(),
    );
  }
}

const List<ElifbaLetter> _kBuiltInLetters = <ElifbaLetter>[
  ElifbaLetter(
    id: 'elif',
    arabic: 'ا',
    name: 'Elif',
    makhraj: 'Boğaz boşluğundan ince ve düz okunur.',
    initial: 'ا',
    medial: 'ـا',
    finalForm: 'ـا',
    ttsPhonetic: 'Elif',
  ),
  ElifbaLetter(
    id: 'be',
    arabic: 'ب',
    name: 'Be',
    makhraj: 'İki dudağın hafifçe kapanıp açılmasıyla okunur.',
    initial: 'بـ',
    medial: 'ـبـ',
    finalForm: 'ـب',
    ttsPhonetic: 'Be',
  ),
  ElifbaLetter(
    id: 'te',
    arabic: 'ت',
    name: 'Te',
    makhraj: 'Dil ucu üst ön dişlerin köküne değerek ince okunur.',
    initial: 'تـ',
    medial: 'ـتـ',
    finalForm: 'ـت',
    ttsPhonetic: 'Te',
  ),
  ElifbaLetter(
    id: 'se',
    arabic: 'ث',
    name: 'Peltek Se',
    makhraj: 'Dil ucu üst ön dişlerin ucuna hafifçe değerek peltek okunur.',
    initial: 'ثـ',
    medial: 'ـثـ',
    finalForm: 'ـث',
    ttsPhonetic: 'Peltek Se',
  ),
  ElifbaLetter(
    id: 'cim',
    arabic: 'ج',
    name: 'Cim',
    makhraj: 'Dil ortası üst damağa değdirilerek okunur.',
    initial: 'جـ',
    medial: 'ـجـ',
    finalForm: 'ـج',
    ttsPhonetic: 'Cim',
  ),
  ElifbaLetter(
    id: 'ha_ince',
    arabic: 'ح',
    name: 'Ha (Boğaz)',
    makhraj: 'Boğazın ortasından hırıltısız, nefesli ve temiz çıkar.',
    initial: 'حـ',
    medial: 'ـحـ',
    finalForm: 'ـح',
    ttsPhonetic: 'Ha',
  ),
];

const List<ElifbaExample> _kBuiltInHarekeExamples = <ElifbaExample>[
  ElifbaExample(
    arabic: 'بَ بِ بُ',
    reading: 'be - bi - bu',
    rule: 'Harekeler (Üstün, Esre, Ötre)',
  ),
  ElifbaExample(
    arabic: 'أَبْ',
    reading: 'eb',
    rule: 'Cezm (Sükûn): Harfi önceki harekeye bağlar',
  ),
  ElifbaExample(
    arabic: 'رَبِّ',
    reading: 'rabbi',
    rule: 'Şedde: Harfi iki kere vurgulu okutur',
  ),
  ElifbaExample(
    arabic: 'كِتَابٌ',
    reading: 'kitâbun',
    rule: 'Tenvin: İki üstün/esre/ötre (-en/-in/-un)',
  ),
  ElifbaExample(
    arabic: 'قَالَ',
    reading: 'kâle',
    rule: 'Med (Elif): Bir elif miktarı uzatır',
  ),
];

const List<ElifbaExample> _kBuiltInShortSurahExamples = <ElifbaExample>[
  ElifbaExample(
    arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    reading: 'Bismillâhirrahmânirrahîm',
    rule: 'Besmele',
  ),
  ElifbaExample(
    arabic: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
    reading: "İnnâ a'taynâkel kevser",
    rule: 'Kevser Suresi, 1',
  ),
  ElifbaExample(
    arabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
    reading: 'Kul huvallâhu ehad',
    rule: 'İhlâs Suresi, 1',
  ),
];

/// Şartname Bölüm 5.4 — Diyanet Uyumlu Elif-Ba & Kur'an'a Geçiş Akademisi.
///
/// Kodla korumalı kesin reklamsız bölgedir (`AdPolicyZone.elifbaActiveLesson`).
class ElifbaScreen extends ConsumerStatefulWidget {
  const ElifbaScreen({super.key});

  static const AdPolicyZone policyZone = AdPolicyZone.elifbaActiveLesson;

  @override
  ConsumerState<ElifbaScreen> createState() => _ElifbaScreenState();
}

class _ElifbaScreenState extends ConsumerState<ElifbaScreen> {
  static const String _progressPrefKey = 'elifba_progress_v1';

  List<ElifbaLetter> _letters = _kBuiltInLetters;
  List<ElifbaExample> _harekeExamples = _kBuiltInHarekeExamples;
  List<ElifbaExample> _surahExamples = _kBuiltInShortSurahExamples;

  Set<String> _masteredIds = <String>{};
  int _selectedStage = 0; // 0: 28 Harf, 1: Yazılışlar, 2: Harekeler, 3: Sure & Pratik
  ElifbaLetter? _selectedLetter;
  String? _lastFeedback;

  // Dinle & Doğru Harfi Seç pratik durumu
  int _quizTargetIndex = 0;
  int _quizCorrectCount = 0;
  String? _quizStatusMessage;

  bool _revealQuizHint = false;

  @override
  void initState() {
    super.initState();
    _selectedLetter = _kBuiltInLetters.first;
    Future<void>.microtask(_loadCurriculumAndProgress);
  }

  Future<void> _loadCurriculumAndProgress() async {
    try {
      final RemoteSyncService sync = ref.read(remoteSyncServiceProvider);
      final Map<String, dynamic> raw =
          await sync.loadModuleJson(RemoteModuleKey.elifbaCurriculum);

      final List<ElifbaLetter> loadedLetters =
          (raw['letters'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(ElifbaLetter.fromJson)
              .where((ElifbaLetter l) => l.arabic.isNotEmpty)
              .toList();

      final List<dynamic> levels =
          raw['levels'] as List<dynamic>? ?? const <dynamic>[];
      List<ElifbaExample> hareke = _kBuiltInHarekeExamples;
      List<ElifbaExample> surahs = _kBuiltInShortSurahExamples;
      for (final Object? entry in levels) {
        if (entry is! Map<String, dynamic>) continue;
        final int lvl = (entry['level'] as num?)?.toInt() ?? 0;
        final List<ElifbaExample> ex =
            (entry['examples'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(ElifbaExample.fromJson)
                .toList();
        if (lvl == 3 && ex.isNotEmpty) hareke = ex;
        if (lvl == 4 && ex.isNotEmpty) surahs = ex;
      }

      Set<String> savedMastered = <String>{};
      try {
        final String? rawPref =
            await ref.read(appDatabaseProvider).getPreference(_progressPrefKey);
        if (rawPref != null && rawPref.isNotEmpty) {
          final Object? dec = jsonDecode(rawPref);
          if (dec is List) {
            savedMastered = dec.map((Object? e) => e.toString()).toSet();
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        if (loadedLetters.isNotEmpty) {
          _letters = loadedLetters;
          _selectedLetter = loadedLetters.first;
        }
        _harekeExamples = hareke;
        _surahExamples = surahs;
        _masteredIds = savedMastered;
      });
    } catch (_) {}
  }

  Future<void> _persistProgress() async {
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_progressPrefKey, jsonEncode(_masteredIds.toList()));
    } catch (_) {}
  }

  Future<void> _speakLetter(ElifbaLetter letter) async {
    // 28/28 gerçek anadili Arapça insan sesi (Lingua Libre CC-BY-SA, sıfır yapay ses)
    await ref.read(audioPlayerControllerProvider.notifier).togglePlay(
          contentId: 'elifba_${letter.id}',
          audioAsset: 'assets/audio/elifba/${letter.id}.mp3',
          fallbackText: '',
          title: 'Elif-Ba · ${letter.name}',
          subtitle: 'Gerçek Arapça Harf Telaffuzu',
          sourceTag: 'elifba',
        );
  }

  String? _surahAudioAssetFor(ElifbaExample ex) {
    final String lower = ex.rule.toLowerCase();
    if (lower.contains('besmele')) return 'assets/audio/surahs/besmele.mp3';
    if (lower.contains('kevser')) return 'assets/audio/surahs/kevser.mp3';
    if (lower.contains('ihl')) return 'assets/audio/surahs/ihlas.mp3';
    if (lower.contains('fâtiha') || lower.contains('fatiha')) {
      return 'assets/audio/surahs/fatiha.mp3';
    }
    return null;
  }

  Future<void> _practiceAndEvaluate(ElifbaLetter letter) async {
    final PronunciationEvaluation eval = await ref
        .read(pronunciationEvaluatorProvider)
        .evaluateLetter(
          letterId: letter.id,
          expectedPhonetic: letter.ttsPhonetic,
        );
    if (!mounted) return;
    final bool wasMastered = _masteredIds.contains(letter.id);
    setState(() {
      if (eval.isAccepted) {
        _masteredIds = Set<String>.from(_masteredIds)..add(letter.id);
      }
      _lastFeedback = eval.feedback;
    });
    if (eval.isAccepted && !wasMastered) {
      await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
            drops: 1,
            reason: 'Elif-Ba · ${letter.name}',
            uniqueKey: 'elifba_${letter.id}',
          );
    }
    if (eval.isAccepted) {
      await _persistProgress();
    }
  }

  double get _progressRatio {
    final int total = math.max(_letters.length, 1);
    return (_masteredIds.length / total).clamp(0.0, 1.0);
  }

  List<ElifbaLetter> _quizOptions() {
    if (_letters.length < 4) return _letters;
    final int target = _quizTargetIndex % _letters.length;
    final List<ElifbaLetter> pool = <ElifbaLetter>[
      _letters[target],
      _letters[(target + 3) % _letters.length],
      _letters[(target + 7) % _letters.length],
      _letters[(target + 11) % _letters.length],
    ];
    // Deterministik ama sıralaması karıştırılmış görünüm
    pool.sort((ElifbaLetter a, ElifbaLetter b) => a.id.compareTo(b.id));
    return pool;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Elif-Ba & Kur'an'a Geçiş"),
      ),
      body: ListView(
        key: const ValueKey<String>('elifba_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          // Fecir Bakırı yolda ilerledikçe büyüyen Kur'an-ı Kerim ikonu (soğuk % rakamı yok)
          _MushafGrowthProgressBar(
            key: const ValueKey<String>('elifba_mushaf_progress'),
            progress: _progressRatio,
            masteredCount: _masteredIds.length,
            totalCount: _letters.length,
          ),
          const SizedBox(height: 12),

          // 4 Aşamalı Diyanet Müfredatı seçici
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (int idx, String label) in const <(int, String)>[
                (0, '1. 28 Harf'),
                (1, '2. Yazılışlar'),
                (2, '3. Harekeler'),
                (3, '4. Sure & Pratik'),
              ])
                ChoiceChip(
                  key: ValueKey<String>('elifba_stage_$idx'),
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _selectedStage == idx,
                  onSelected: (_) => setState(() => _selectedStage = idx),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (_selectedStage == 0) ...[
            if (_selectedLetter != null)
              TezhipFrameBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: brass.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            _selectedLetter!.arabic,
                            style: TextStyle(
                              fontFamily: AppTheme.arabicFontFamily,
                              fontSize: 38,
                              height: 1.2,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedLetter!.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFamily: AppTheme.displayFontFamily,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedLetter!.makhraj,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          key: const ValueKey<String>('elifba_listen_letter'),
                          onPressed: () => _speakLetter(_selectedLetter!),
                          icon: const Icon(Icons.volume_up_rounded, size: 18),
                          label: const Text('Mahreci Dinle'),
                        ),
                        FilledButton.icon(
                          key: const ValueKey<String>('elifba_mark_practiced'),
                          onPressed: () =>
                              _practiceAndEvaluate(_selectedLetter!),
                          icon: Icon(
                            _masteredIds.contains(_selectedLetter!.id)
                                ? Icons.verified_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _masteredIds.contains(_selectedLetter!.id)
                                ? 'Pekiştirildi'
                                : 'Tekrar Ettim',
                          ),
                        ),
                      ],
                    ),
                    if (_lastFeedback != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _lastFeedback!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 14),
            SemseBrassHeader(
              title: 'Kur’an Harfleri (${_letters.length})',
              subtitle: 'Diyanet Elif-Ba sırasıyla dokunup dinleyin',
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.92,
              ),
              itemCount: _letters.length,
              itemBuilder: (BuildContext context, int index) {
                final ElifbaLetter letter = _letters[index];
                final bool selected = _selectedLetter?.id == letter.id;
                final bool mastered = _masteredIds.contains(letter.id);
                return InkWell(
                  key: ValueKey<String>('elifba_letter_${letter.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() => _selectedLetter = letter);
                    _speakLetter(letter);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary.withValues(alpha: 0.14)
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? copper
                            : (mastered ? brass : scheme.outline),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          letter.arabic,
                          style: TextStyle(
                            fontFamily: AppTheme.arabicFontFamily,
                            fontSize: 28,
                            height: 1.15,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            letter.name,
                            maxLines: 1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: mastered
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: mastered ? copper : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ] else if (_selectedStage == 1) ...[
            const SemseBrassHeader(
              title: 'Başta · Ortada · Sonda',
              subtitle: 'Kendinden sonrakiyle birleşmeyen 6 harf (ا د ذ ر ز و) işaretlidir',
            ),
            const SizedBox(height: 10),
            for (final ElifbaLetter letter in _letters)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              letter.name,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (letter.isNonJoiningAfter)
                              Text(
                                'Sonrakiyle birleşmez',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: copper,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _FormChip(label: 'Başta', arabic: letter.initial),
                      const SizedBox(width: 6),
                      _FormChip(label: 'Ortada', arabic: letter.medial),
                      const SizedBox(width: 6),
                      _FormChip(label: 'Sonda', arabic: letter.finalForm),
                    ],
                  ),
                ),
              ),
          ] else if (_selectedStage == 2) ...[
            const SemseBrassHeader(
              title: 'Harekeler, Cezm, Şedde ve Med',
              subtitle: 'Üstün (e/a), Esre (i/ı), Ötre (u/ü) temel okuma kuralları',
            ),
            const SizedBox(height: 10),
            for (final ElifbaExample ex in _harekeExamples)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    ex.arabic,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.arabicFontFamily,
                      fontSize: 28,
                      color: scheme.primary,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        ex.reading,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: copper,
                        ),
                      ),
                      Text(ex.rule, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
          ] else ...[
            const SemseBrassHeader(
              title: 'Dinle & Doğru Harfi Seç',
              subtitle: 'Sesli harf tanıma pratiği',
            ),
            const SizedBox(height: 10),
            if (_letters.isNotEmpty) ...[
              Builder(
                builder: (BuildContext context) {
                  final ElifbaLetter target =
                      _letters[_quizTargetIndex % _letters.length];
                  final List<ElifbaLetter> options = _quizOptions();
                  return TezhipFrameBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _revealQuizHint
                                    ? 'İpucu: ${target.name}'
                                    : 'Sesi dinle ve doğru harfi bul',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(
                                () => _revealQuizHint = !_revealQuizHint,
                              ),
                              child: Text(
                                _revealQuizHint ? 'Gizle' : 'İpucu',
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () => _speakLetter(target),
                              icon: const Icon(Icons.volume_up_rounded, size: 18),
                              label: const Text('Dinle'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final ElifbaLetter opt in options)
                              OutlinedButton(
                                key: ValueKey<String>('elifba_quiz_${opt.id}'),
                                onPressed: () {
                                  final bool right = opt.id == target.id;
                                  setState(() {
                                    if (right) {
                                      PlatformContentAudioService.playGameCorrect();
                                      _quizCorrectCount++;
                                      _revealQuizHint = false;
                                      _masteredIds =
                                          Set<String>.from(_masteredIds)
                                            ..add(target.id);
                                      _quizStatusMessage =
                                          'Maşallah! ${target.name} (${target.arabic}) doğru seçildi.';
                                      _quizTargetIndex =
                                          (_quizTargetIndex + 1) % _letters.length;
                                    } else {
                                      PlatformContentAudioService.playGameWrong();
                                      _quizStatusMessage =
                                          '${opt.name} seçildi. "${target.name}" harfini tekrar deneyebilirsin.';
                                    }
                                  });
                                  if (right) {
                                    _persistProgress();
                                  }
                                },
                                child: Text(
                                  opt.arabic,
                                  style: TextStyle(
                                    fontFamily: AppTheme.arabicFontFamily,
                                    fontSize: 28,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (_quizStatusMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _quizStatusMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: copper,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          'Doğru eşleştirme: $_quizCorrectCount',
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
            ],
            const SemseBrassHeader(
              title: 'Hece Birleştirme ve Kısa Sureler',
              subtitle: 'Fâtiha, Kevser ve İhlâs sureleriyle ilk okuyuş',
            ),
            const SizedBox(height: 10),
            for (final ElifbaExample ex in _surahExamples)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ex.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.arabicFontFamily,
                          fontSize: 24,
                          height: 1.7,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ex.reading,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: copper,
                        ),
                      ),
                      Text(ex.rule, style: theme.textTheme.bodySmall),
                      if (_surahAudioAssetFor(ex) != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton.tonalIcon(
                            onPressed: () => ref
                                .read(audioPlayerControllerProvider.notifier)
                                .togglePlay(
                                  contentId: 'elifba_surah_${ex.rule}',
                                  audioAsset: _surahAudioAssetFor(ex),
                                  fallbackText: '',
                                  title: ex.rule,
                                  subtitle: 'Kâri: Mişâri Râşid el-Afâsî',
                                  sourceTag: 'elifba',
                                ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: const Text('Tilaveti Dinle'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FormChip extends StatelessWidget {
  const _FormChip({required this.label, required this.arabic});

  final String label;
  final String arabic;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        children: [
          Text(
            arabic,
            style: TextStyle(
              fontFamily: AppTheme.arabicFontFamily,
              fontSize: 22,
              height: 1.15,
              color: scheme.primary,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: theme.textTheme.labelSmall),
          ),
        ],
      ),
    );
  }
}

/// Şartname Bölüm 5.4 — Soğuk yüzde rakamı yerine sıcak Fecir Bakırı yolda ilerledikçe
/// büyüyen, Mat Pirinç parıltısı kazanan ve finalde açık Mushaf rozetine dönüşen ilerleme çubuğu.
class _MushafGrowthProgressBar extends StatelessWidget {
  const _MushafGrowthProgressBar({
    super.key,
    required this.progress,
    required this.masteredCount,
    required this.totalCount,
  });

  final double progress;
  final int masteredCount;
  final int totalCount;

  String get _stageTitle {
    if (progress >= 0.99) return 'Açık Mushaf — Kur’an Okumaya Hazırsın';
    if (progress >= 0.60) return 'Hece ve Surelere Yaklaşıyorsun';
    if (progress >= 0.25) return 'Harfler Kalbine Yerleşiyor';
    return 'Kur’an Yolculuğunun İlk Adımları';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
    final double iconSize = 30.0 + (progress * 14.0);
    final bool isComplete = progress >= 0.99;

    return TezhipFrameBox(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _stageTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFamily: AppTheme.displayFontFamily,
                    color: scheme.primary,
                  ),
                ),
              ),
              Text(
                '$masteredCount / $totalCount harf',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: copper,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double badgeDim = iconSize + 8;
              final double usableW =
                  math.max(constraints.maxWidth - badgeDim, 40.0);
              final double fillW = usableW * progress;
              return SizedBox(
                height: 54,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Zemin rayı
                    Container(
                      height: 8,
                      margin: EdgeInsets.symmetric(horizontal: badgeDim * 0.35),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: brass.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                    ),
                    // Sıcak Fecir Bakırı dolum yolu
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      height: 8,
                      width: math.max(16.0, fillW + badgeDim * 0.35),
                      margin: EdgeInsets.only(left: badgeDim * 0.35),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[copper, brass],
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    // Yol ucunda 4 aşamada açılan Blender 3D Mushaf rozeti
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      left: fillW,
                      child: Container(
                        width: badgeDim,
                        height: badgeDim,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isComplete
                              ? brass.withValues(alpha: 0.25)
                              : scheme.surface,
                          border: Border.all(
                            color: progress > 0.3 ? brass : copper,
                            width: progress > 0.3 ? 1.6 : 1.1,
                          ),
                          boxShadow: progress > 0.2
                              ? <BoxShadow>[
                                  BoxShadow(
                                    color: brass.withValues(
                                      alpha: 0.18 + progress * 0.28,
                                    ),
                                    blurRadius: 8 + progress * 8,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Safe3DAsset(
                          key: const ValueKey<String>('elifba_3d_mushaf_stage'),
                          assetPath: Safe3DAsset.quranLevelForProgress(progress),
                          width: iconSize * 0.90,
                          height: iconSize * 0.90,
                          excludeFromSemantics: true,
                          fallbackBuilder: (_) => CustomPaint(
                            size: Size(iconSize * 0.68, iconSize * 0.68),
                            painter: _MushafVectorPainter(
                              color: isComplete ? copper : scheme.primary,
                              brass: brass,
                              isOpenMushaf: isComplete,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MushafVectorPainter extends CustomPainter {
  const _MushafVectorPainter({
    required this.color,
    required this.brass,
    required this.isOpenMushaf,
  });

  final Color color;
  final Color brass;
  final bool isOpenMushaf;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    // Açık Mushaf yaprakları
    final Path leftPage = Path()
      ..moveTo(w * 0.50, h * 0.26)
      ..quadraticBezierTo(w * 0.25, h * 0.16, w * 0.08, h * 0.26)
      ..lineTo(w * 0.08, h * 0.78)
      ..quadraticBezierTo(w * 0.28, h * 0.70, w * 0.50, h * 0.80);

    final Path rightPage = Path()
      ..moveTo(w * 0.50, h * 0.26)
      ..quadraticBezierTo(w * 0.75, h * 0.16, w * 0.92, h * 0.26)
      ..lineTo(w * 0.92, h * 0.78)
      ..quadraticBezierTo(w * 0.72, h * 0.70, w * 0.50, h * 0.80);

    canvas.drawPath(leftPage, stroke);
    canvas.drawPath(rightPage, stroke);
    canvas.drawLine(Offset(w * 0.50, h * 0.26), Offset(w * 0.50, h * 0.80), stroke);

    if (isOpenMushaf) {
      final Paint star = Paint()
        ..color = brass
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(w * 0.50, h * 0.11), 2.4, star);
    }
  }

  @override
  bool shouldRepaint(covariant _MushafVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.brass != brass ||
        oldDelegate.isOpenMushaf != isOpenMushaf;
  }
}
