import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/config/ad_config.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../core/widgets/custom_icons.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';
import '../../home_vakit/goodness_garden_provider.dart';

/// Çocuk Oyunları (Minik Kâşifler) — %100 Reklamsız, Sıfır Yapay Ses!
/// Hafıza kartlarında gerçek insan Arapça harf telaffuzu + akustik tını;
/// Masallarda önce okuma ekranı, sonra ayrı 3 soruluk pekiştirme testi!
class KidsCornerScreen extends ConsumerStatefulWidget {
  const KidsCornerScreen({super.key});

  static const AdPolicyZone policyZone = AdPolicyZone.kidsCorner;

  @override
  ConsumerState<KidsCornerScreen> createState() => _KidsCornerScreenState();
}

class _KidsCornerScreenState extends ConsumerState<KidsCornerScreen> {
  int _section = 0; // 0: Hafıza Kartları, 1: Abdest Sıralama, 2: Kıssa Masalları

  // 1) Elif-Ba Hafıza Kartları (6 çift = 12 büyük kart)
  late List<({String id, String arabic, String name})> _cards;
  final Set<int> _matchedIndices = <int>{};
  final List<int> _flippedIndices = <int>[];
  int _moves = 0;

  // 2) Resimli Abdest Sıralama Yapbozu (7 adım — Başı Meshet & Ayakları Yıka ayrı 2 Farz!)
  static const List<({int order, String titleKey, bool isFarz, IconData icon})>
      _abdestSteps =
      <({int order, String titleKey, bool isFarz, IconData icon})>[
    (
      order: 0,
      titleKey: 'abdestStep0',
      isFarz: false,
      icon: Icons.clean_hands_rounded,
    ),
    (
      order: 1,
      titleKey: 'abdestStep1',
      isFarz: false,
      icon: Icons.water_drop_rounded,
    ),
    (
      order: 2,
      titleKey: 'abdestStep2',
      isFarz: false,
      icon: Icons.air_rounded,
    ),
    (
      order: 3,
      titleKey: 'abdestStep3',
      isFarz: true,
      icon: Icons.face_retouching_natural_rounded,
    ),
    (
      order: 4,
      titleKey: 'abdestStep4',
      isFarz: true,
      icon: Icons.accessibility_new_rounded,
    ),
    (
      order: 5,
      titleKey: 'abdestStep5',
      isFarz: true,
      icon: Icons.front_hand_outlined,
    ),
    (
      order: 6,
      titleKey: 'abdestStep6',
      isFarz: true,
      icon: Icons.directions_walk_rounded,
    ),
  ];
  final List<int> _puzzleOrder = <int>[3, 0, 5, 1, 6, 2, 4];
  int _nextExpectedStep = 0;
  String? _puzzleHint;
  bool _abdestRewarded = false;
  bool _memoryRewarded = false;

  // 3) Ayrı Okuma & Test Adımlı Kıssa Masalları
  int _selectedTaleIndex = 0;
  bool _inTaleQuizMode = false;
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
    PlatformContentAudioService.playBeadClickSound();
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
          // Gerçek insan Arapça harf kaydı + yumuşak tını (sıfır yapay ses!)
          ref.read(audioPlayerControllerProvider.notifier).togglePlay(
                contentId: 'kids_match_${_cards[a].id}',
                audioAsset: 'assets/audio/elifba/${_cards[a].id}.mp3',
                fallbackText: '',
                title: 'Minik Kaşifler · ${_cards[a].name}',
                subtitle: 'Gerçek Arapça Telaffuz',
                sourceTag: 'kids',
              );
          if (_matchedIndices.length == _cards.length && !_memoryRewarded) {
            _memoryRewarded = true;
            final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
            ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
                  drops: 1,
                  reason: l10n.t('gameKidsTitle'),
                );
            showAppSnackBar(
              context,
              l10n.t('gardenRewardEarned'),
              isSuccess: true,
            );
          }
        }
      }
    });
  }

  void _onTapPuzzleStep(int order) {
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    setState(() {
      if (order == _nextExpectedStep) {
        _nextExpectedStep++;
        PlatformContentAudioService.playSuccessChimeSound();
        final bool allDone = _nextExpectedStep == _abdestSteps.length;
        _puzzleHint = allDone
            ? l10n.t('abdestCompleted')
            : l10n.t('abdestNextGood');
        if (allDone && !_abdestRewarded) {
          _abdestRewarded = true;
          ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
                drops: 1,
                reason: 'Abdest Yapbozu',
              );
          showAppSnackBar(
            context,
            l10n.t('gardenRewardEarned'),
            isSuccess: true,
          );
        }
      } else {
        // İlk veya sıradaki adımı doğrudan ifşa etmeyen genel yönlendirme ipucu
        _puzzleHint = l10n.t('abdestGeneralHint');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final Color blossomFg = AppColors.accentBlossom.foreground(brightness);
    final Color blossomTint = AppColors.accentBlossom.tint(brightness);
    final Color quranFg = AppColors.accentQuran.foreground(brightness);
    final Color copper =
        brightness == Brightness.dark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Scaffold(
      appBar: AppBar(title: const Text('Minik Kâşifler')),
      body: ListView(
        key: const ValueKey<String>('kids_corner_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: blossomTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: blossomFg.withValues(alpha: 0.32)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_rounded, color: blossomFg, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Çocuk Dostu Güvenli Alan · %100 Reklamsız',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: blossomFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (int idx, String keyName, String label, ModuleAccent acc)
                  in const <(int, String, String, ModuleAccent)>[
                (0, 'kids_tab_memory', 'Harf Hafıza', AppColors.accentBlossom),
                (1, 'kids_tab_abdest', 'Abdest', AppColors.accentSky),
                (2, 'kids_tab_tales', 'Masallar', AppColors.accentKissa),
              ]) ...[
                Expanded(
                  child: InkWell(
                    key: ValueKey<String>(keyName),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _section = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _section == idx
                            ? acc.foreground(brightness)
                            : acc.tint(brightness),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _section == idx
                              ? (brightness == Brightness.dark
                                  ? AppColors.nightGround
                                  : AppColors.ivoryCard)
                              : acc.foreground(brightness),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                if (idx < 2) const SizedBox(width: 7),
              ],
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
                          ? quranFg.withValues(alpha: 0.16)
                          : (revealed ? scheme.surfaceContainerLow : blossomTint),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: matched
                            ? quranFg
                            : (revealed
                                ? AppColors.matteBrass
                                : blossomFg.withValues(alpha: 0.35)),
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
                                    color: matched ? quranFg : scheme.primary,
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
                          : KoCustomIcon(
                              key: const ValueKey<String>('memory_card_back_tile'),
                              type: KoIconType.tileStar,
                              size: 30,
                              color: blossomFg,
                            ),
                    ),
                  ),
                );
              },
            ),
          ] else if (_section == 1) ...[
            Builder(
              builder: (BuildContext context) {
                final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
                final bool isDark = brightness == Brightness.dark;
                final Color farzFg =
                    isDark ? AppColors.darkAccent : AppColors.aegeanPetrol;
                final Color farzBg = isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.accentQuran.tint(brightness);
                final Color sunnetFg = isDark
                    ? AppColors.matteBrassDark
                    : AppColors.champagneGoldDeep;
                final Color sunnetBg = AppColors.accentTasbih.tint(brightness);
                final Color skyFg = AppColors.accentSky.foreground(brightness);
                final Color skyTint = AppColors.accentSky.tint(brightness);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SemseBrassHeader(
                      title: 'Abdest Sıralama Yapbozu',
                      subtitle:
                          'Adımları 1’den ${_abdestSteps.length}’ye doğru sırayla diz ($_nextExpectedStep / ${_abdestSteps.length})',
                      trailing: TextButton(
                        onPressed: () => setState(() {
                          _nextExpectedStep = 0;
                          _puzzleHint = null;
                          _abdestRewarded = false;
                        }),
                        child: Text(l10n.t('historyReset')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_puzzleHint != null) ...[
                      AppStandardCard(
                        key: const ValueKey<String>('kids_abdest_hint_box'),
                        padding: const EdgeInsets.all(12),
                        borderColor: _nextExpectedStep == _abdestSteps.length
                            ? AppColors.success
                            : AppColors.matteBrass,
                        child: Text(
                          _puzzleHint!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _nextExpectedStep == _abdestSteps.length
                                ? (isDark
                                    ? AppColors.successDark
                                    : AppColors.success)
                                : (isDark
                                    ? AppColors.darkInkText
                                    : AppColors.inkText),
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
                          final String ruleLabel = step.isFarz
                              ? l10n.t('abdestRuleFarz')
                              : l10n.t('abdestRuleSunnet');
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppStandardCard(
                              padding: EdgeInsets.zero,
                              borderColor: done ? AppColors.success : null,
                              child: ListTile(
                                key: ValueKey<String>(
                                  'kids_abdest_step_$stepOrder',
                                ),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      done ? AppColors.success : skyTint,
                                  child: done
                                      ? Text(
                                          '${stepOrder + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )
                                      : Icon(step.icon, color: skyFg),
                                ),
                                title: Text(
                                  l10n.t(step.titleKey),
                                  style: theme.textTheme.titleSmall,
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Align(
                                    alignment:
                                        AlignmentDirectional.centerStart,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: step.isFarz ? farzBg : sunnetBg,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        ruleLabel,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color:
                                              step.isFarz ? farzFg : sunnetFg,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                trailing: done
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                      )
                                    : Icon(
                                        Icons.touch_app_outlined,
                                        color: skyFg,
                                      ),
                                onTap: done
                                    ? null
                                    : () => _onTapPuzzleStep(stepOrder),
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
          ] else ...[
            SemseBrassHeader(
              title: 'Sahih Kıssa Masalları',
              subtitle: _inTaleQuizMode
                  ? '2. Aşama · Masal kapalı, şimdi 3 soruyu cevapla!'
                  : '1. Aşama · Önce masalı dikkatle oku, sonra teste geç',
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
                      _inTaleQuizMode = false;
                      _taleAnswers.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (BuildContext context) {
                final _KidsTale tale = _tales[_selectedTaleIndex];
                final Color kissaFg = AppColors.accentKissa.foreground(brightness);
                if (!_inTaleQuizMode) {
                  // SADECE OKUMA AŞAMASI (Sorular gizli!)
                  return TezhipFrameBox(
                    key: const ValueKey<String>('kids_tale_read_stage'),
                    accentColor: kissaFg,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          tale.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tale.tag,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: kissaFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          tale.storyText,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                            fontSize: 17,
                            height: 1.65,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          key: const ValueKey<String>('kids_start_tale_quiz'),
                          style: FilledButton.styleFrom(backgroundColor: kissaFg),
                          onPressed: () =>
                              setState(() => _inTaleQuizMode = true),
                          icon: const Icon(Icons.quiz_rounded, size: 19),
                          label: const Text('Okudum · 3 Soruluk Teste Geç'),
                        ),
                      ],
                    ),
                  );
                }

                // SADECE TEST AŞAMASI (Masal metni gizli!)
                return Column(
                  key: const ValueKey<String>('kids_tale_quiz_stage'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                                          onSelected: (_) {
                                            setState(() => _taleAnswers[qi] = oi);
                                            if (oi == q.ans) {
                                              PlatformContentAudioService
                                                  .playSuccessChimeSound();
                                            }
                                          },
                                        ),
                                    ],
                                  ),
                                  if (chosen != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      chosen == q.ans
                                          ? 'Aferin! Doğru bildin.'
                                          : 'Tekrar dene veya masala dönüp kontrol et!',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: chosen == q.ans ? quranFg : copper,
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
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _inTaleQuizMode = false),
                      icon: const Icon(Icons.auto_stories_rounded, size: 18),
                      label: const Text('Masalı Tekrar Oku'),
                    ),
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
