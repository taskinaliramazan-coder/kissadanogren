import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/narration_audio_service.dart';
import '../../../core/config/ad_config.dart';
import '../../../core/games/quiz_shuffle_engine.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_visual_kit.dart';
import '../../../core/widgets/app_svg_icons.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../core/widgets/custom_icons.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../home_vakit/goodness_garden_provider.dart';

/// Takma ad: şartnamedeki `MinikCinarlarScreen` (`Aile & Başlangıç Köşesi`).
typedef MinikCinarlarScreen = KidsCornerScreen;

/// Minik Çınarlar — Aile & Başlangıç Köşesi (%100 Reklamsız).
/// - Harf Hafıza: 3D çevrilme animasyonu + eşleşme parlama/rozet geri bildirimi.
/// - Abdest Yapbozu: 1-7 adım ilerleme şeridi + anlık onay ve numara animasyonu.
/// - Sahih Kıssa Masalları: Özel çizimli hikâye sahnesi + ayrı okuma/test aşamaları.
class KidsCornerScreen extends ConsumerStatefulWidget {
  const KidsCornerScreen({super.key});

  /// Aile & başlangıç ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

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
  String? _lastMatchedName;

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
  List<int> _puzzleOrder = <int>[3, 0, 5, 1, 6, 2, 4];
  bool _abdestChecked = false;
  bool _abdestAllCorrect = false;
  String? _puzzleHint;
  bool _lastPuzzleCorrect = false;
  bool _abdestRewarded = false;
  bool _memoryRewarded = false;

  // 3) 24+ Masallı Ayrı Okuma & Karıştırılmış Test Aşaması
  List<_KidsTale> _loadedTales = _kFallbackTales;
  int _selectedTaleIndex = 0;
  bool _inTaleQuizMode = false;
  List<ShuffledQuizItem<({String q, List<String> opts, int ans})>> _shuffledTaleQuiz =
      const <ShuffledQuizItem<({String q, List<String> opts, int ans})>>[];
  final Map<int, int> _taleAnswers = <int, int>{};

  static const List<_KidsTale> _kFallbackTales = <_KidsTale>[
    _KidsTale(
      id: 'kids_nuh',
      title: 'Hz. Nûh’un Büyük Gemisi',
      tag: 'Sahih Kur’an Kıssası (Hûd Suresi)',
      readMinutes: 2,
      moral: 'Sabır ve Allah’a güvenmek her zaman kurtuluşa götürür.',
      storyText:
          'Çok uzun zaman önce Hz. Nûh (a.s.) insanlara iyiliği, doğruluğu ve Allah’a şükretmeyi anlattı. Allah’ın emriyle sabırla kocaman bir gemi yaptı. Tufan geldiğinde inananlar ve her canlıdan çiftler güvenle gemiye bindi. Yağmurlar dinince gemi selametle karaya oturdu. Sabır ve Allah’a güvenmek her zaman kurtuluş getirir.',
      source: 'Kur’an-ı Kerim, Hûd Suresi, 11:37-44 (Diyanet Meali)',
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
      readMinutes: 2,
      moral: 'Her canlıya merhamet etmek büyük bir iyilik ve sevaptır.',
      storyText:
          'Peygamber Efendimiz (s.a.v.) bir gün ashâbına şöyle anlattı: Çölde yürüyen bir adam çok susamıştı. Kuyudan su içip çıktığında susuzluktan bitkin düşmüş bir köpek gördü. Hemen kuyuya tekrar indi, ayakkabısına su doldurup hayvana içirdi. Allah bu merhametinden dolayı onu bağışladı. Peygamberimiz "Her canlıya yapılan iyilikte sevap vardır" buyurdu.',
      source: 'Sahîh-i Buhârî, Müsâkât 9 · Sahîh-i Müslim, Selâm 153',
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
    Future<void>.microtask(_loadMinikMasallar);
  }

  Future<void> _loadMinikMasallar() async {
    try {
      final ByteData bytes =
          await rootBundle.load('assets/data/games/minik_masallar.json');
      final String raw = utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        allowMalformed: true,
      );
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final List<dynamic> list =
          decoded['stories'] as List<dynamic>? ?? const <dynamic>[];
      final List<_KidsTale> parsed = list
          .whereType<Map<String, dynamic>>()
          .map(_KidsTale.fromJson)
          .where((_KidsTale t) => t.title.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty && mounted) {
        setState(() {
          _loadedTales = parsed;
          if (_selectedTaleIndex >= parsed.length) _selectedTaleIndex = 0;
        });
      }
    } catch (_) {}
  }

  void _startTaleQuiz(_KidsTale tale) {
    HapticFeedback.lightImpact();
    final List<ShuffledQuizItem<({String q, List<String> opts, int ans})>> deck =
        QuizShuffleEngine.instance
            .prepareSession<({String q, List<String> opts, int ans})>(
      poolKey: 'kids_tale_${tale.id}',
      items: tale.questions,
      idOf: (({String q, List<String> opts, int ans}) item) =>
          '${tale.id}_${item.q}',
      optionsOf: (({String q, List<String> opts, int ans}) item) => item.opts,
      correctIndexOf: (({String q, List<String> opts, int ans}) item) =>
          item.ans,
      recordAsSeen: false,
    );
    setState(() {
      _shuffledTaleQuiz = deck;
      _taleAnswers.clear();
      _inTaleQuizMode = true;
    });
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
    _lastMatchedName = null;
  }

  void _onTapMemoryCard(int idx) {
    if (_matchedIndices.contains(idx) || _flippedIndices.contains(idx)) return;
    HapticFeedback.lightImpact();
    PlatformContentAudioService.playGameCardFlip();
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
          _lastMatchedName = _cards[a].name;
          HapticFeedback.mediumImpact();
          if (_matchedIndices.length == _cards.length) {
            PlatformContentAudioService.playGameVictory();
          } else {
            PlatformContentAudioService.playGameCorrect();
          }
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
        } else {
          _lastMatchedName = null;
          PlatformContentAudioService.playGameWrong();
        }
      }
    });
  }

  int get _correctAbdestSlotCount {
    int count = 0;
    for (int i = 0; i < _puzzleOrder.length; i++) {
      if (_puzzleOrder[i] == i) count++;
    }
    return count;
  }

  void _onReorderAbdest(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    setState(() {
      final int moved = _puzzleOrder.removeAt(oldIndex);
      _puzzleOrder.insert(newIndex.clamp(0, _puzzleOrder.length), moved);
      _abdestChecked = false;
      _abdestAllCorrect = false;
    });
  }

  void _checkAbdestOrder() {
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    final bool allDone = _correctAbdestSlotCount == _abdestSteps.length;
    setState(() {
      _abdestChecked = true;
      _abdestAllCorrect = allDone;
      _lastPuzzleCorrect = allDone;
      _puzzleHint =
          allDone ? l10n.t('abdestCompleted') : l10n.t('dragOrderRetry');
    });
    if (allDone) {
      HapticFeedback.mediumImpact();
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_dogru.wav',
      );
      if (!_abdestRewarded) {
        _abdestRewarded = true;
        ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
              drops: 1,
              reason: l10n.t('kidsAbdestTitle'),
            );
        showAppSnackBar(
          context,
          l10n.t('gardenRewardEarned'),
          isSuccess: true,
        );
      }
    } else {
      HapticFeedback.lightImpact();
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_yanlis.wav',
      );
    }
  }

  void _onTapAbdestGuideHint() {
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    HapticFeedback.lightImpact();
    setState(() {
      _lastPuzzleCorrect = false;
      _puzzleHint = l10n.t('kidsAbdestDragHint');
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color blossomFg = AppColors.accentBlossom.foreground(brightness);
    final Color blossomTint = AppColors.accentBlossom.tint(brightness);
    final Color quranFg = AppColors.accentQuran.foreground(brightness);
    final Color successColor =
        isDark ? AppColors.successDark : AppColors.success;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSvgIcon(AppSvgIconName.gameCinar, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.t('gameKidsTitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('kids_corner_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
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
                      l10n.t('kidsSafeBanner'),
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

            // 3 Sekmeli Çocuk Modülü Seçici
            Row(
              children: [
                for (final (
                  int idx,
                  String keyName,
                  String label,
                  IconData icon,
                  ModuleAccent acc
                ) in <(int, String, String, IconData, ModuleAccent)>[
                  (
                    0,
                    'kids_tab_memory',
                    l10n.t('kidsTabMemory'),
                    Icons.grid_view_rounded,
                    AppColors.accentBlossom,
                  ),
                  (
                    1,
                    'kids_tab_abdest',
                    l10n.t('kidsTabAbdest'),
                    Icons.water_drop_rounded,
                    AppColors.accentSky,
                  ),
                  (
                    2,
                    'kids_tab_tales',
                    l10n.t('kidsTabTales'),
                    Icons.auto_stories_rounded,
                    AppColors.accentKissa,
                  ),
                ]) ...[
                  Expanded(
                    child: AppTactileScale(
                      key: ValueKey<String>(keyName),
                      borderRadius: 13,
                      onTap: () => setState(() => _section = idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _section == idx
                              ? acc.foreground(brightness)
                              : acc.tint(brightness),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: acc
                                .foreground(brightness)
                                .withValues(alpha: _section == idx ? 0.9 : 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              size: 14,
                              color: _section == idx
                                  ? (isDark
                                      ? AppColors.nightGround
                                      : AppColors.ivoryCard)
                                  : acc.foreground(brightness),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _section == idx
                                      ? (isDark
                                          ? AppColors.nightGround
                                          : AppColors.ivoryCard)
                                      : acc.foreground(brightness),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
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
                title: l10n.t('kidsMemoryTitle'),
                subtitle:
                    '${l10n.t('kidsMemoryPairsLabel')}: ${_matchedIndices.length ~/ 2} / 6 · ${l10n.t('kidsMemoryMovesLabel')}: $_moves',
                trailing: TextButton(
                  onPressed: () => setState(_initMemoryDeck),
                  child: Text(l10n.t('kidsMemoryRefresh')),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _matchedIndices.length == _cards.length
                    ? Container(
                        key: const ValueKey<String>('kids_memory_done_banner'),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: successColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: successColor),
                        ),
                        child: Row(
                          children: [
                            const PremiumIcon(
                              PremiumIconId.basariRozet,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.t('kidsMemoryDoneBanner'),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: successColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : (_lastMatchedName != null
                        ? Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: quranFg.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: quranFg.withValues(alpha: 0.42),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: quranFg,
                                  size: 17,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    '$_lastMatchedName · ${l10n.t('kidsMemoryMatchedToast')}',
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color: quranFg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink()),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                ),
                itemCount: _cards.length,
                itemBuilder: (BuildContext context, int idx) {
                  final bool matched = _matchedIndices.contains(idx);
                  final bool revealed = matched || _flippedIndices.contains(idx);
                  final card = _cards[idx];
                  return _MemoryFlipCard(
                    key: ValueKey<String>('kids_mem_card_$idx'),
                    arabic: card.arabic,
                    name: card.name,
                    revealed: revealed,
                    matched: matched,
                    blossomFg: blossomFg,
                    blossomTint: blossomTint,
                    matchedColor: quranFg,
                    onTap: () => _onTapMemoryCard(idx),
                  );
                },
              ),
            ] else if (_section == 1) ...[
              Builder(
                builder: (BuildContext context) {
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
                  final int matchedSlots = _correctAbdestSlotCount;
                  final bool allDone = _abdestAllCorrect;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SemseBrassHeader(
                        title: l10n.t('kidsAbdestTitle'),
                        subtitle:
                            '${l10n.t('kidsAbdestDragHint')} ($matchedSlots / ${_abdestSteps.length})',
                        trailing: TextButton(
                          onPressed: () => setState(() {
                            _puzzleOrder = <int>[3, 0, 5, 1, 6, 2, 4];
                            _abdestChecked = false;
                            _abdestAllCorrect = false;
                            _puzzleHint = null;
                            _lastPuzzleCorrect = false;
                            _abdestRewarded = false;
                          }),
                          child: Text(l10n.t('historyReset')),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 1..7 Adım Canlı Onay Şeridi
                      AppStandardCard(
                        key: const ValueKey<String>(
                          'kids_abdest_progress_strip',
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        borderColor: allDone ? AppColors.success : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (int s = 0; s < _abdestSteps.length; s++) ...[
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _puzzleOrder[s] == s
                                      ? AppColors.success
                                      : (isDark
                                          ? AppColors.darkSoftSurface
                                          : AppColors.lightSoftSurface),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${s + 1}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _puzzleOrder[s] == s
                                        ? Colors.white
                                        : scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                              if (s < _abdestSteps.length - 1)
                                Expanded(
                                  child: Container(
                                    height: 2,
                                    color: _puzzleOrder[s] == s
                                        ? AppColors.success
                                        : scheme.outline,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      if (_puzzleHint != null) ...[
                        AnimatedContainer(
                          key: const ValueKey<String>('kids_abdest_hint_box'),
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: (allDone || _lastPuzzleCorrect)
                                ? AppColors.success.withValues(alpha: 0.12)
                                : AppColors.matteBrass.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                (allDone || _lastPuzzleCorrect)
                                    ? Icons.check_circle_rounded
                                    : Icons.drag_indicator_rounded,
                                size: 19,
                                color: (allDone || _lastPuzzleCorrect)
                                    ? successColor
                                    : (isDark
                                        ? AppColors.matteBrassDark
                                        : AppColors.matteBrass),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  _puzzleHint!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: (allDone || _lastPuzzleCorrect)
                                        ? successColor
                                        : (isDark
                                            ? AppColors.darkInkText
                                            : AppColors.inkText),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Gerçek Sürükle-Bırak Abdest Sıralama (`ReorderableListView`)
                      ReorderableListView.builder(
                        key: const ValueKey<String>('kids_abdest_reorderable'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _puzzleOrder.length,
                        onReorderItem: _onReorderAbdest,
                        proxyDecorator: (
                          Widget child,
                          int index,
                          Animation<double> animation,
                        ) {
                          return Material(
                            color: Colors.transparent,
                            elevation: 8,
                            shadowColor: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                            child: child,
                          );
                        },
                        itemBuilder: (BuildContext context, int pos) {
                          final int stepOrder = _puzzleOrder[pos];
                          final step = _abdestSteps[stepOrder];
                          final bool inExactSlot =
                              _abdestChecked && stepOrder == pos;
                          final String ruleLabel = step.isFarz
                              ? l10n.t('abdestRuleFarz')
                              : l10n.t('abdestRuleSunnet');
                          return Padding(
                            key: ValueKey<String>('kids_abdest_step_$stepOrder'),
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              onTap: _onTapAbdestGuideHint,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: inExactSlot
                                      ? AppColors.success.withValues(
                                          alpha: isDark ? 0.16 : 0.10,
                                        )
                                      : (isDark
                                          ? AppColors.nightCard
                                          : AppColors.cardSurface),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.cardRadius,
                                  ),
                                  boxShadow: AppShadows.softCard(brightness),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 19,
                                      backgroundColor: inExactSlot
                                          ? AppColors.success
                                          : skyTint,
                                      child: inExactSlot
                                          ? Text(
                                              '#${pos + 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            )
                                          : Icon(
                                              step.icon,
                                              color: skyFg,
                                              size: 19,
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: skyTint,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '#${pos + 1}',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: skyFg,
                                                    fontWeight: FontWeight.w800,
                                                    fontFeatures:
                                                        AppTheme.tabularFigures,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  l10n.t(step.titleKey),
                                                  style: theme
                                                      .textTheme.titleSmall,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: step.isFarz
                                                  ? farzBg
                                                  : sunnetBg,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              ruleLabel,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: step.isFarz
                                                    ? farzFg
                                                    : sunnetFg,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ReorderableDragStartListener(
                                      index: pos,
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.drag_indicator_rounded,
                                          color: skyFg,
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
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        key: const ValueKey<String>('kids_abdest_check_btn'),
                        onPressed: _checkAbdestOrder,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.sagePrimary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.fact_check_outlined, size: 18),
                        label: Text(l10n.t('dragCheckOrderBtn')),
                      ),
                    ],
                  );
                },
              ),
            ] else ...[
              SemseBrassHeader(
                title: '${l10n.t('kidsTalesTitle')} (${_loadedTales.length})',
                subtitle: _inTaleQuizMode
                    ? l10n.t('kidsTalesStageQuiz')
                    : l10n.t('kidsTalesStageRead'),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _loadedTales.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, int i) => AppPillChip(
                    key: ValueKey<String>('kids_tale_chip_$i'),
                    label: '${i + 1}. ${_loadedTales[i].title}',
                    selected: _selectedTaleIndex == i,
                    onTap: () => setState(() {
                      _selectedTaleIndex = i;
                      _inTaleQuizMode = false;
                      _taleAnswers.clear();
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (BuildContext context) {
                  final _KidsTale tale = _loadedTales[_selectedTaleIndex];
                  final Color kissaFg =
                      AppColors.accentKissa.foreground(brightness);
                  final Color kissaTint =
                      AppColors.accentKissa.tint(brightness);

                  if (!_inTaleQuizMode) {
                    // SADECE OKUMA AŞAMASI (`card_minik_story.webp` masal yüzeyi — sorular gizli!)
                    return VisualKitCardSurface(
                      key: const ValueKey<String>('kids_tale_read_stage'),
                      assetPath: AppVisualKit.cardMinikStory,
                      borderRadius: 22,
                      overlayColor: isDark
                          ? const Color(0xFF151E24)
                          : const Color(0xFFFAFBFA),
                      overlayOpacity: isDark ? 0.84 : 0.42,
                      boxShadow: AppShadows.softCard(theme.brightness),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 112,
                            child: CustomPaint(
                              key: const ValueKey<String>(
                                'kids_tale_scene_banner',
                              ),
                              painter: _KidsTaleScenePainter(
                                isArkScene: tale.id.contains('nuh'),
                                isDark: isDark,
                                accentColor: kissaFg,
                              ),
                            ),
                          ),
                          Padding(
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
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kissaTint,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        tale.tag,
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          color: kissaFg,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.sagePrimary
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        '${tale.readMinutes} ${l10n.t('kidsTalesReadTimeSuffix')}',
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          color: AppColors.sagePrimary,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                NarrationPlayerBar(
                                  itemId: tale.id,
                                  category: 'minik_masallar',
                                  title: tale.title,
                                  compact: true,
                                  margin: const EdgeInsets.only(bottom: 12),
                                ),
                                Text(
                                  tale.storyText,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 16.0,
                                    height: 1.65,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: kissaTint.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.favorite_rounded,
                                        size: 17,
                                        color: kissaFg,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.t('kidsTalesMoralTitle'),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: kissaFg,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              tale.moral,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  key: ValueKey<String>(
                                    'kids_tale_source_${tale.id}',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSoftSurface
                                        : AppColors.lightSoftSurface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.verified_outlined,
                                        size: 14,
                                        color: kissaFg,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '${l10n.t('sourceLabelPrefix')}: ${tale.source}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: isDark
                                                ? AppColors.darkMutedText
                                                : AppColors.lightMutedText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  key: const ValueKey<String>(
                                    'kids_start_tale_quiz',
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: kissaFg,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => _startTaleQuiz(tale),
                                  icon: const Icon(
                                    Icons.quiz_rounded,
                                    size: 19,
                                  ),
                                  label: Text(l10n.t('kidsTalesStartQuizBtn')),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // SADECE TEST AŞAMASI (`QuizShuffleEngine` ile karıştırılmış!)
                  final int rightCount = _shuffledTaleQuiz
                      .asMap()
                      .entries
                      .where((e) => _taleAnswers[e.key] == e.value.correctIndex)
                      .length;

                  return Column(
                    key: const ValueKey<String>('kids_tale_quiz_stage'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppStandardCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        borderColor: kissaFg.withValues(alpha: 0.35),
                        child: Row(
                          children: [
                            Icon(
                              Icons.stars_rounded,
                              color: kissaFg,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tale.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${l10n.t('kidsTalesScoreLabel')}: $rightCount / ${_shuffledTaleQuiz.length}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: successColor,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (int qi = 0; qi < _shuffledTaleQuiz.length; qi++)
                        Builder(
                          builder: (BuildContext context) {
                            final item = _shuffledTaleQuiz[qi];
                            final int? chosen = _taleAnswers[qi];
                            final bool isCorrect =
                                chosen != null && chosen == item.correctIndex;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppStandardCard(
                                padding: const EdgeInsets.all(14),
                                borderColor: isCorrect
                                    ? AppColors.success.withValues(alpha: 0.45)
                                    : null,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${qi + 1}. ${item.original.q}',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        for (int oi = 0;
                                            oi < item.options.length;
                                            oi++)
                                          ChoiceChip(
                                            key: ValueKey<String>(
                                              'kids_tale_q_${qi}_$oi',
                                            ),
                                            avatar: chosen == oi
                                                ? Icon(
                                                    oi == item.correctIndex
                                                        ? Icons
                                                            .check_circle_rounded
                                                        : Icons.cancel_rounded,
                                                    size: 16,
                                                    color: oi == item.correctIndex
                                                        ? AppColors.success
                                                        : AppColors.error,
                                                  )
                                                : null,
                                            label: Text(item.options[oi]),
                                            selected: chosen == oi,
                                            onSelected: (_) {
                                              setState(
                                                () => _taleAnswers[qi] = oi,
                                              );
                                              if (oi == item.correctIndex) {
                                                HapticFeedback.mediumImpact();
                                                PlatformContentAudioService
                                                    .playGameAssetSound(
                                                  'assets/audio/games/tabu_dogru.wav',
                                                );
                                              } else {
                                                HapticFeedback.lightImpact();
                                                PlatformContentAudioService
                                                    .playGameAssetSound(
                                                  'assets/audio/games/tabu_yanlis.wav',
                                                );
                                              }
                                            },
                                          ),
                                      ],
                                    ),
                                    if (chosen != null) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        isCorrect
                                            ? l10n.t('kidsTalesCorrectFeedback')
                                            : l10n.t('kidsTalesWrongFeedback'),
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: isCorrect
                                              ? successColor
                                              : (isDark
                                                  ? AppColors.darkError
                                                  : AppColors.error),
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
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _inTaleQuizMode = false),
                        icon: const Icon(Icons.auto_stories_rounded, size: 18),
                        label: Text(l10n.t('kidsTalesReadAgainBtn')),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 3D Y-ekseni çevrilme ve eşleşme kutlama ölçekli Elif-Ba hafıza kartı.
class _MemoryFlipCard extends StatelessWidget {
  const _MemoryFlipCard({
    super.key,
    required this.arabic,
    required this.name,
    required this.revealed,
    required this.matched,
    required this.blossomFg,
    required this.blossomTint,
    required this.matchedColor,
    required this.onTap,
  });

  final String arabic;
  final String name;
  final bool revealed;
  final bool matched;
  final Color blossomFg;
  final Color blossomTint;
  final Color matchedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: revealed ? math.pi : 0.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double angle, _) {
          final bool showFront = angle >= math.pi / 2;
          final Matrix4 transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(angle);

          Widget face;
          if (showFront) {
            face = Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(math.pi),
              child: AnimatedScale(
                scale: matched ? 1.03 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Container(
                  decoration: BoxDecoration(
                    color: matched
                        ? matchedColor.withValues(alpha: isDark ? 0.22 : 0.14)
                        : (isDark
                            ? AppColors.nightCard
                            : AppColors.cardSurface),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: matched ? matchedColor : AppColors.matteBrass,
                      width: matched ? 2.0 : 1.4,
                    ),
                    boxShadow: matched
                        ? <BoxShadow>[
                            BoxShadow(
                              color: matchedColor.withValues(alpha: 0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : AppShadows.softCard(theme.brightness),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: isDark ? 0.22 : 0.65,
                              child: Image.asset(
                                AppVisualKit.cardMinikFront,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.medium,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                arabic,
                                style: TextStyle(
                                  fontFamily: AppTheme.arabicFontFamily,
                                  fontSize: 34,
                                  height: 1.15,
                                  color: matched ? matchedColor : scheme.primary,
                                ),
                              ),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: matched
                                      ? matchedColor
                                      : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (matched)
                          PositionedDirectional(
                            top: 6,
                            end: 6,
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: matchedColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          } else {
            face = ClipRRect(
              key: const ValueKey<String>('memory_card_back_tile'),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const <Color>[Color(0xFF285350), Color(0xFF1D3847)]
                        : const <Color>[Color(0xFF5A9A8F), Color(0xFF3E6C8A)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppShadows.softCard(theme.brightness),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: 0.22,
                      child: Image.asset(
                        AppVisualKit.cardGameBack,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        alignment: Alignment.center,
                        child: const KoCustomIcon(
                          type: KoIconType.tileStar,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: face,
          );
        },
      ),
    );
  }
}

/// Sahih Kıssa Masalları için çocuk dostu vektörel hikâye başlık sahnesi.
class _KidsTaleScenePainter extends CustomPainter {
  const _KidsTaleScenePainter({
    required this.isArkScene,
    required this.isDark,
    required this.accentColor,
  });

  final bool isArkScene;
  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect full = Offset.zero & size;
    final Paint sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isArkScene
            ? (isDark
                ? const <Color>[Color(0xFF142A49), Color(0xFF1E4858)]
                : const <Color>[Color(0xFF18365A), Color(0xFF2B6F72)])
            : (isDark
                ? const <Color>[Color(0xFF1F2A44), Color(0xFF473726)]
                : const <Color>[Color(0xFF213A5C), Color(0xFF9C7242)]),
      ).createShader(full);
    canvas.drawRect(full, sky);

    // Yıldızlar ve hilal
    final Paint starPaint = Paint()..color = const Color(0xDDF4E1B8);
    for (final Offset s in <Offset>[
      Offset(size.width * 0.14, size.height * 0.24),
      Offset(size.width * 0.28, size.height * 0.17),
      Offset(size.width * 0.72, size.height * 0.20),
      Offset(size.width * 0.86, size.height * 0.30),
    ]) {
      canvas.drawCircle(s, 1.8, starPaint);
    }
    final Offset moonCenter = Offset(size.width * 0.82, size.height * 0.24);
    canvas.drawCircle(moonCenter, 12, Paint()..color = const Color(0xFFF6DFAB));
    canvas.drawCircle(
      moonCenter + const Offset(5, -2),
      10.5,
      Paint()
        ..color = isArkScene
            ? (isDark ? const Color(0xFF173150) : const Color(0xFF1D4363))
            : (isDark ? const Color(0xFF282F42) : const Color(0xFF3E4A5C)),
    );

    if (isArkScene) {
      // Hz. Nûh'un Gemisi ve sakin dalgalar
      final double cx = size.width * 0.50;
      final double baseY = size.height * 0.72;
      final Path hull = Path()
        ..moveTo(cx - 56, baseY - 12)
        ..lineTo(cx + 56, baseY - 12)
        ..quadraticBezierTo(cx + 42, baseY + 12, cx + 26, baseY + 12)
        ..lineTo(cx - 26, baseY + 12)
        ..quadraticBezierTo(cx - 42, baseY + 12, cx - 56, baseY - 12)
        ..close();
      canvas.drawPath(hull, Paint()..color = const Color(0xFF8C5A32));

      final RRect cabin = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, baseY - 22), width: 56, height: 20),
        const Radius.circular(5),
      );
      canvas.drawRRect(cabin, Paint()..color = const Color(0xFFB57C47));
      // Küçük pencereler
      for (final double dx in const <double>[-16, 0, 16]) {
        canvas.drawCircle(
          Offset(cx + dx, baseY - 22),
          3.2,
          Paint()..color = const Color(0xFFF8E7BE),
        );
      }
      // Dalga katmanları
      final Path wave = Path()
        ..moveTo(0, size.height * 0.78)
        ..quadraticBezierTo(
          size.width * 0.25,
          size.height * 0.68,
          size.width * 0.50,
          size.height * 0.78,
        )
        ..quadraticBezierTo(
          size.width * 0.75,
          size.height * 0.88,
          size.width,
          size.height * 0.76,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(wave, Paint()..color = const Color(0xCC1B6B68));
    } else {
      // Çöl tepeleri + vaha kuyusu & su damlası
      final Path dune1 = Path()
        ..moveTo(0, size.height * 0.74)
        ..quadraticBezierTo(
          size.width * 0.30,
          size.height * 0.56,
          size.width * 0.62,
          size.height * 0.78,
        )
        ..lineTo(size.width, size.height * 0.72)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(dune1, Paint()..color = const Color(0xFFC59657));

      final Path dune2 = Path()
        ..moveTo(0, size.height * 0.86)
        ..quadraticBezierTo(
          size.width * 0.55,
          size.height * 0.66,
          size.width,
          size.height * 0.84,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(dune2, Paint()..color = const Color(0xFF9F713B));

      // Parlak merhamet su damlası
      final double cx = size.width * 0.50;
      final double cy = size.height * 0.54;
      final Path drop = Path()
        ..moveTo(cx, cy - 16)
        ..quadraticBezierTo(cx + 14, cy + 4, cx, cy + 14)
        ..quadraticBezierTo(cx - 14, cy + 4, cx, cy - 16)
        ..close();
      canvas.drawPath(drop, Paint()..color = const Color(0xFF66C5C1));
      canvas.drawCircle(
        Offset(cx - 3, cy + 1),
        2.5,
        Paint()..color = const Color(0xB3FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KidsTaleScenePainter oldDelegate) =>
      oldDelegate.isArkScene != isArkScene ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accentColor != accentColor;
}

class _KidsTale {
  const _KidsTale({
    required this.id,
    required this.title,
    required this.tag,
    required this.readMinutes,
    required this.moral,
    required this.storyText,
    required this.source,
    required this.questions,
  });

  final String id;
  final String title;
  final String tag;
  final int readMinutes;
  final String moral;
  final String storyText;
  final String source;
  final List<({String q, List<String> opts, int ans})> questions;

  factory _KidsTale.fromJson(Map<String, dynamic> m) {
    final List<({String q, List<String> opts, int ans})> qs =
        (m['questions'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> qm) => (
                q: (qm['question'] ?? '').toString(),
                opts: (qm['options'] as List<dynamic>? ?? const <dynamic>[])
                    .map((Object? e) => e.toString())
                    .toList(),
                ans: (qm['correct_index'] as num?)?.toInt() ?? 0,
              ),
            )
            .toList();
    return _KidsTale(
      id: (m['id'] ?? '').toString(),
      title: (m['title'] ?? '').toString(),
      tag: (m['tag'] ?? 'Değerler Eğitimi').toString(),
      readMinutes: (m['read_minutes'] as num?)?.toInt() ?? 2,
      moral: (m['moral'] ?? '').toString(),
      storyText: (m['story_text'] ?? '').toString(),
      source: (m['source'] ?? '').toString(),
      questions: qs,
    );
  }
}
