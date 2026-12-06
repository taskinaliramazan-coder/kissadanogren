import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/config/ad_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';

/// Şartname Bölüm 5.4 — Çocuk Oyunları (Minik Kâşifler).
///
/// Google Play Families Policy & İbadet Saygısı gereği kodla kilitli
/// **%100 reklamsız** alandır (`AdPolicyZone.kidsCorner`).
class KidsCornerScreen extends ConsumerStatefulWidget {
  const KidsCornerScreen({super.key});

  static const AdPolicyZone policyZone = AdPolicyZone.kidsCorner;

  @override
  ConsumerState<KidsCornerScreen> createState() => _KidsCornerScreenState();
}

class _KidsCornerScreenState extends ConsumerState<KidsCornerScreen> {
  int _section = 0; // 0: Hafıza Kartları, 1: Abdest Sıralama, 2: Sesli Masallar

  // 1) Elif-Ba Hafıza Kartları (6 çift = 12 büyük kart)
  late List<({String id, String arabic, String name})> _cards;
  final Set<int> _matchedIndices = <int>{};
  final List<int> _flippedIndices = <int>[];
  int _moves = 0;

  // 2) Resimli Abdest Sıralama Yapbozu (6 adım)
  static const List<({int order, String title, IconData icon})> _abdestSteps =
      <({int order, String title, IconData icon})>[
    (order: 0, title: 'Niyet & Elleri Yıka', icon: Icons.clean_hands_rounded),
    (order: 1, title: 'Ağza Su Ver (3 Kez)', icon: Icons.water_drop_rounded),
    (order: 2, title: 'Burna Su Çek (3 Kez)', icon: Icons.air_rounded),
    (order: 3, title: 'Yüzü Yıka (Farz)', icon: Icons.face_retouching_natural_rounded),
    (order: 4, title: 'Kolları Dirseğe Kadar Yıka', icon: Icons.accessibility_new_rounded),
    (order: 5, title: 'Başı Meshet & Ayakları Yıka', icon: Icons.verified_rounded),
  ];
  final List<int> _puzzleOrder = <int>[2, 0, 4, 1, 5, 3];
  int _nextExpectedStep = 0;
  String? _puzzleHint;

  // 3) 3 Kolay Sorulu Sesli Kıssa Masalları
  int _selectedTaleIndex = 0;
  final Map<int, int> _taleAnswers = <int, int>{};

  static const List<_KidsTale> _tales = <_KidsTale>[
    _KidsTale(
      id: 'kids_nuh',
      title: 'Hz. Nûh’un Büyük Gemisi',
      tag: 'Sahih Kur’an Kıssası (Hûd Suresi)',
      storyText:
          'Çok uzun zaman önce Hz. Nûh (a.s.) insanlara iyiliği, doğruluğu ve Allah’a şükretmeyi anlattı. Allah’ın emriyle sabırla kocaman bir gemi yaptı. Tufan geldiğinde inananlar ve her canlıdan çiftler güvenle gemiye bindi. Yağmurlar dinince gemi selametle karaya oturdu. Sabır ve Allah’a güvenmek her zaman kurtuluş getirir.',
      questions: <({String q, List<String> opts, int ans})>[
        (
          q: 'Hz. Nûh (a.s.) Allah’ın emriyle ne yaptı?',
          opts: <String>['Büyük bir gemi', 'Taş bir kale', 'Uzun bir köprü'],
          ans: 0,
        ),
        (
          q: 'Gemiye inananlarla birlikte neler bindi?',
          opts: <String>['Sadece kitaplar', 'Canlılardan çiftler', 'Sadece çiçekler'],
          ans: 1,
        ),
        (
          q: 'Bu kıssadan hangi güzel huyu öğreniriz?',
          opts: <String>['Sabır ve Allah’a güvenmek', 'Acele etmek', 'Küs kalmak'],
          ans: 0,
        ),
      ],
    ),
    _KidsTale(
      id: 'kids_merhamet',
      title: 'Susuz Canlıya İkram',
      tag: 'Sahih Hadis (Sahîh-i Buhârî, Müsâkât, 9)',
      storyText:
          'Peygamber Efendimiz (s.a.v.) bir gün ashâbına şöyle anlattı: Çölde yürüyen bir adam çok susamıştı. Kuyudan su içip çıktığında susuzluktan bitkin düşmüş bir köpek gördü. Hemen kuyuya tekrar indi, ayakkabısına su doldurup hayvana içirdi. Allah bu merhametinden dolayı onu bağışladı. Peygamberimiz "Her canlıya yapılan iyilikte sevap vardır" buyurdu.',
      questions: <({String q, List<String> opts, int ans})>[
        (
          q: 'Yolcu susamış canlıyı görünce ne yaptı?',
          opts: <String>['Ona su içirdi', 'Yoluna devam etti', 'Uzaklaştı'],
          ans: 0,
        ),
        (
          q: 'Peygamberimiz (s.a.v.) ne buyurdu?',
          opts: <String>[
            'Her canlıya yapılan iyilikte sevap vardır',
            'Sadece büyükler yardım edebilir',
            'Yalnızca yazın yardım edilir',
          ],
          ans: 0,
        ),
        (
          q: 'Bugün sen nasıl bir merhamet gösterebilirsin?',
          opts: <String>[
            'Kuşlara veya kedilere temiz su bırakmak',
            'Oyuncakları saklamak',
            'Hiç konuşmamak',
          ],
          ans: 0,
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initMemoryDeck();
  }

  void _initMemoryDeck() {
    const List<({String id, String arabic, String name})> base =
        <({String id, String arabic, String name})>[
      (id: 'elif', arabic: 'ا', name: 'Elif'),
      (id: 'be', arabic: 'ب', name: 'Be'),
      (id: 'te', arabic: 'ت', name: 'Te'),
      (id: 'cim', arabic: 'ج', name: 'Cim'),
      (id: 'sin', arabic: 'س', name: 'Sin'),
      (id: 'mim', arabic: 'م', name: 'Mim'),
    ];
    // Deterministik ama eşler ayrık dizilim
    _cards = <({String id, String arabic, String name})>[
      base[0], base[3], base[1], base[4],
      base[2], base[0], base[5], base[1],
      base[3], base[5], base[4], base[2],
    ];
    _matchedIndices.clear();
    _flippedIndices.clear();
    _moves = 0;
  }

  void _onTapMemoryCard(int idx) {
    if (_matchedIndices.contains(idx) || _flippedIndices.contains(idx)) return;
    setState(() {
      if (_flippedIndices.length == 2) {
        _flippedIndices.clear();
      }
      _flippedIndices.add(idx);
      if (_flippedIndices.length == 2) {
        _moves++;
        final int a = _flippedIndices[0];
        final int b = _flippedIndices[1];
        if (_cards[a].id == _cards[b].id) {
          _matchedIndices.add(a);
          _matchedIndices.add(b);
          _flippedIndices.clear();
          ref.read(audioPlayerControllerProvider.notifier).togglePlay(
                contentId: 'kids_match_${_cards[a].id}',
                fallbackText: 'Aferin! ${_cards[a].name} harfini eşleştirdin.',
                title: 'Minik Kâşifler · ${_cards[a].name}',
                sourceTag: 'kids',
              );
        }
      }
    });
  }

  void _onTapPuzzleStep(int order) {
    setState(() {
      if (order == _nextExpectedStep) {
        _nextExpectedStep++;
        _puzzleHint = _nextExpectedStep == _abdestSteps.length
            ? 'Tebrikler! Tüm abdest adımlarını doğru sırayla tamamladın.'
            : 'Harika! Şimdi sıradaki adımı seç.';
      } else {
        _puzzleHint =
            'İpucu: Sıradaki adım "${_abdestSteps[_nextExpectedStep].title}" olmalı.';
      }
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minik Kâşifler'),
      ),
      body: ListView(
        key: const ValueKey<String>('kids_corner_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: brass.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_rounded, color: scheme.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Çocuk Dostu Güvenli Alan · %100 Reklamsız',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const ValueKey<String>('kids_tab_memory'),
                label: const Text('Harf Hafıza'),
                selected: _section == 0,
                onSelected: (_) => setState(() => _section = 0),
              ),
              ChoiceChip(
                key: const ValueKey<String>('kids_tab_abdest'),
                label: const Text('Abdest Yapbozu'),
                selected: _section == 1,
                onSelected: (_) => setState(() => _section = 1),
              ),
              ChoiceChip(
                key: const ValueKey<String>('kids_tab_tales'),
                label: const Text('Sesli Masallar'),
                selected: _section == 2,
                onSelected: (_) => setState(() => _section = 2),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_section == 0) ...[
            SemseBrassHeader(
              title: 'Elif-Ba Hafıza Kartları',
              subtitle:
                  'Eşleşen çift: ${_matchedIndices.length ~/ 2} / 6 · Hamle: $_moves',
              trailing: TextButton(
                onPressed: () => setState(_initMemoryDeck),
                child: const Text('Yenile'),
              ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
              ),
              itemCount: _cards.length,
              itemBuilder: (BuildContext context, int idx) {
                final bool matched = _matchedIndices.contains(idx);
                final bool revealed = matched || _flippedIndices.contains(idx);
                final card = _cards[idx];
                return InkWell(
                  key: ValueKey<String>('kids_mem_card_$idx'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _onTapMemoryCard(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: matched
                          ? copper.withValues(alpha: 0.16)
                          : (revealed
                              ? scheme.surface
                              : scheme.primary.withValues(alpha: 0.12)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: matched
                            ? copper
                            : (revealed ? brass : scheme.outline),
                        width: matched ? 1.8 : 1.1,
                      ),
                    ),
                    child: Center(
                      child: revealed
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  card.arabic,
                                  style: TextStyle(
                                    fontFamily: AppTheme.arabicFontFamily,
                                    fontSize: 34,
                                    height: 1.15,
                                    color: scheme.primary,
                                  ),
                                ),
                                Text(
                                  card.name,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Icon(
                              Icons.auto_awesome_rounded,
                              size: 28,
                              color: scheme.primary,
                            ),
                    ),
                  ),
                );
              },
            ),
          ] else if (_section == 1) ...[
            SemseBrassHeader(
              title: 'Abdest Sıralama Yapbozu',
              subtitle:
                  'Adımları 1’den 6’ya doğru sırayla dokunarak diz ($_nextExpectedStep / 6)',
              trailing: TextButton(
                onPressed: () => setState(() {
                  _nextExpectedStep = 0;
                  _puzzleHint = null;
                }),
                child: const Text('Baştan'),
              ),
            ),
            const SizedBox(height: 10),
            if (_puzzleHint != null) ...[
              TezhipFrameBox(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _puzzleHint!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: _nextExpectedStep == _abdestSteps.length
                        ? scheme.primary
                        : copper,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (final int stepOrder in _puzzleOrder) ...[
              Builder(
                builder: (BuildContext context) {
                  final step = _abdestSteps[stepOrder];
                  final bool done = stepOrder < _nextExpectedStep;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      key: ValueKey<String>('kids_abdest_step_$stepOrder'),
                      leading: CircleAvatar(
                        backgroundColor: done
                            ? scheme.primary
                            : scheme.primary.withValues(alpha: 0.12),
                        child: done
                            ? Text(
                                '${stepOrder + 1}',
                                style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : Icon(step.icon, color: scheme.primary),
                      ),
                      title: Text(step.title, style: theme.textTheme.titleSmall),
                      trailing: done
                          ? Icon(Icons.check_circle_rounded, color: copper)
                          : const Icon(Icons.touch_app_rounded),
                      onTap: done ? null : () => _onTapPuzzleStep(stepOrder),
                    ),
                  );
                },
              ),
            ],
          ] else ...[
            const SemseBrassHeader(
              title: 'Sesli Kıssa Masalları',
              subtitle: 'Dinle ve 3 kolay soruyu cevapla',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (int i = 0; i < _tales.length; i++)
                  ChoiceChip(
                    label: Text(_tales[i].title),
                    selected: _selectedTaleIndex == i,
                    onSelected: (_) => setState(() {
                      _selectedTaleIndex = i;
                      _taleAnswers.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (BuildContext context) {
                final _KidsTale tale = _tales[_selectedTaleIndex];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TezhipFrameBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tale.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: AppTheme.displayFontFamily,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tale.tag,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: copper,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(tale.storyText, style: theme.textTheme.bodyLarge),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            key: const ValueKey<String>('kids_play_tale'),
                            onPressed: () => ref
                                .read(audioPlayerControllerProvider.notifier)
                                .togglePlay(
                                  contentId: tale.id,
                                  fallbackText: tale.storyText,
                                  title: tale.title,
                                  subtitle: tale.tag,
                                  sourceTag: 'kids',
                                ),
                            icon: const Icon(Icons.volume_up_rounded),
                            label: const Text('Masalı Sesli Dinle'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (int qi = 0; qi < tale.questions.length; qi++) ...[
                      Builder(
                        builder: (BuildContext context) {
                          final q = tale.questions[qi];
                          final int? chosen = _taleAnswers[qi];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${qi + 1}. ${q.q}',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      for (int oi = 0; oi < q.opts.length; oi++)
                                        ChoiceChip(
                                          key: ValueKey<String>(
                                            'kids_tale_q_${qi}_$oi',
                                          ),
                                          label: Text(q.opts[oi]),
                                          selected: chosen == oi,
                                          onSelected: (_) => setState(
                                            () => _taleAnswers[qi] = oi,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (chosen != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      chosen == q.ans
                                          ? 'Aferin! Doğru bildin.'
                                          : 'Tekrar dene, masalda ipucu var!',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: chosen == q.ans
                                            ? scheme.primary
                                            : copper,
                                        fontWeight: FontWeight.w700,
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
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _KidsTale {
  const _KidsTale({
    required this.id,
    required this.title,
    required this.tag,
    required this.storyText,
    required this.questions,
  });

  final String id;
  final String title;
  final String tag;
  final String storyText;
  final List<({String q, List<String> opts, int ans})> questions;
}
