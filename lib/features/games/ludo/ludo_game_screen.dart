import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/games/quiz_shuffle_engine.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/content_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_visual_kit.dart';
import '../../../core/widgets/app_svg_icons.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../home_vakit/goodness_garden_provider.dart';

/// 3 Etkileşimli Durak Türü (İlim, Ahlak & İmtihan, İbadet & Zikir).
enum MenzilStopKind {
  ilm,
  ahlak,
  ibadet,
}

/// Tahta üzerindeki 8 özel İslami Mekân (Menzil).
@immutable
class MenzilLandmark {
  const MenzilLandmark({
    required this.tileIndex,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.premiumIcon,
    required this.stopKind,
  });

  final int tileIndex;
  final String name;
  final String subtitle;
  final IconData icon;
  final PremiumIconId premiumIcon;
  final MenzilStopKind stopKind;
}

const List<MenzilLandmark> kMenzilLandmarks = <MenzilLandmark>[
  MenzilLandmark(
    tileIndex: 0,
    name: 'Kervansaray',
    subtitle: 'Yolculuğun ve misafirperverliğin başlangıç kapısı',
    icon: Icons.fort_outlined,
    premiumIcon: PremiumIconId.mekanKervansaray,
    stopKind: MenzilStopKind.ibadet,
  ),
  MenzilLandmark(
    tileIndex: 3,
    name: 'Medrese',
    subtitle: 'İlim tahsili ve hikmet meclisi durağı',
    icon: Icons.school_outlined,
    premiumIcon: PremiumIconId.mekanMedrese,
    stopKind: MenzilStopKind.ilm,
  ),
  MenzilLandmark(
    tileIndex: 6,
    name: 'Şifahâne',
    subtitle: 'Merhamet, şifa ve gönül onarma menzili',
    icon: Icons.local_hospital_outlined,
    premiumIcon: PremiumIconId.mekanSifahane,
    stopKind: MenzilStopKind.ahlak,
  ),
  MenzilLandmark(
    tileIndex: 9,
    name: 'Sebil',
    subtitle: 'Susuz yolculara su ve sadaka-i câriye menzili',
    icon: Icons.water_drop_outlined,
    premiumIcon: PremiumIconId.mekanSebil,
    stopKind: MenzilStopKind.ibadet,
  ),
  MenzilLandmark(
    tileIndex: 12,
    name: 'Kütüphane',
    subtitle: 'Yazma eserler ve tefekkür hazinesi',
    icon: Icons.menu_book_outlined,
    premiumIcon: PremiumIconId.mekanKutuphane,
    stopKind: MenzilStopKind.ilm,
  ),
  MenzilLandmark(
    tileIndex: 15,
    name: 'Çarşı',
    subtitle: 'Helal kazanç, dürüst ölçü ve emanet imtihanı',
    icon: Icons.storefront_outlined,
    premiumIcon: PremiumIconId.mekanCarsi,
    stopKind: MenzilStopKind.ahlak,
  ),
  MenzilLandmark(
    tileIndex: 18,
    name: 'Camii Avlusu',
    subtitle: 'Huzur, kardeşlik ve zikir durağı',
    icon: Icons.mosque_outlined,
    premiumIcon: PremiumIconId.camiler,
    stopKind: MenzilStopKind.ibadet,
  ),
  MenzilLandmark(
    tileIndex: 21,
    name: 'İlim Konağı',
    subtitle: 'İlim, hikmet ve istişare zirvesi',
    icon: Icons.auto_stories_outlined,
    premiumIcon: PremiumIconId.mekanCarsi,
    stopKind: MenzilStopKind.ilm,
  ),
];

/// Kurulabilir 5 Kalıcı Hayır Eseri (Vakıf).
@immutable
class WaqfBlueprint {
  const WaqfBlueprint({
    required this.id,
    required this.title,
    required this.cost,
    required this.wisdomNote,
    required this.source,
    required this.icon,
    required this.premiumIcon,
  });

  final String id;
  final String title;
  final int cost;
  final String wisdomNote;
  final String source;
  final IconData icon;
  final PremiumIconId premiumIcon;
}

const List<WaqfBlueprint> kWaqfBlueprints = <WaqfBlueprint>[
  WaqfBlueprint(
    id: 'sebil',
    title: 'Sebil Yaptır',
    cost: 30,
    wisdomNote: '“En faziletli sadaka, su ikram etmektir.”',
    source: 'Ebû Dâvûd, Zekât 41 · Nesâî, Vesâyâ 9',
    icon: Icons.water_drop_rounded,
    premiumIcon: PremiumIconId.mekanSebil,
  ),
  WaqfBlueprint(
    id: 'kutuphane',
    title: 'Kütüphane Bağışla',
    cost: 35,
    wisdomNote: '“Faydalanılan ilim, kesilmeyen sadaka-i câriyedir.”',
    source: 'Sahîh-i Müslim, Vasiyyet 14',
    icon: Icons.local_library_rounded,
    premiumIcon: PremiumIconId.mekanKutuphane,
  ),
  WaqfBlueprint(
    id: 'fidan',
    title: 'Fidan Dik',
    cost: 25,
    wisdomNote: '“Bir ağaç diken kimseye, ondan faydalanan her canlı kadar sadaka yazılır.”',
    source: 'Sahîh-i Buhârî, Hars 1',
    icon: Icons.park_rounded,
    premiumIcon: PremiumIconId.hayirFidan,
  ),
  WaqfBlueprint(
    id: 'iftar',
    title: 'İftar Sofrası Kur',
    cost: 30,
    wisdomNote: '“Bir oruçluyu iftar ettiren kimseye onun sevabı kadar sevap vardır.”',
    source: 'Tirmizî, Savm 82',
    icon: Icons.restaurant_rounded,
    premiumIcon: PremiumIconId.vakifMuhru,
  ),
  WaqfBlueprint(
    id: 'yetim',
    title: 'Yetim Sevindir',
    cost: 40,
    wisdomNote: '“Yetimin başını şefkatle okşa ve yoksulu doyur.”',
    source: 'Ahmed b. Hanbel, Müsned, II, 263',
    icon: Icons.volunteer_activism_rounded,
    premiumIcon: PremiumIconId.hayirFidan,
  ),
];

@immutable
class _EstablishedWaqf {
  const _EstablishedWaqf({
    required this.tileIndex,
    required this.ownerPlayerIndex,
    required this.blueprint,
  });

  final int tileIndex;
  final int ownerPlayerIndex;
  final WaqfBlueprint blueprint;
}

@immutable
class _MenzilQuestion {
  const _MenzilQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
    required this.source,
    required this.kind,
  });

  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;
  final String source;
  final MenzilStopKind kind;
}

const List<_MenzilQuestion> _kFallbackIlmQuestions = <_MenzilQuestion>[
  _MenzilQuestion(
    id: 'mh_fb_1',
    question: "Kur'an-ı Kerim'de ilk nazil olan ayet hangi emirle başlar?",
    options: <String>['Oku (İkra)', 'Yaz', 'Dinlen'],
    correctIndex: 0,
    note: 'Alak Suresi 1. ayet “Yaratan Rabbinin adıyla oku!” hitabıyla başlar.',
    source: "Kur'an-ı Kerim, Alak 96:1",
    kind: MenzilStopKind.ilm,
  ),
  _MenzilQuestion(
    id: 'mh_fb_2',
    question: 'Hicrî takvimin başlangıcı kabul edilen olay hangisidir?',
    options: <String>['Medine’ye Hicret', 'Hudeybiye', 'Mekke’nin Fethi'],
    correctIndex: 0,
    note: '622 yılındaki Hicret, Hz. Ömer döneminde Hicrî takvimin başlangıcı kabul edildi.',
    source: 'TDV İslâm Ansiklopedisi, Hicrî Takvim',
    kind: MenzilStopKind.ilm,
  ),
  _MenzilQuestion(
    id: 'mh_fb_3',
    question: 'Zekâtın nakit ve altın varlıklardaki oranı nedir?',
    options: <String>['Kırkta bir (%2,5)', 'Onda bir (%10)', 'Beşte bir (%20)'],
    correctIndex: 0,
    note: 'Nisap miktarına ulaşan ve üzerinden bir yıl geçen maldan kırkta bir zekât verilir.',
    source: 'Ebû Dâvûd, Zekât 5 · Diyanet İlmihali',
    kind: MenzilStopKind.ilm,
  ),
];

const List<_MenzilQuestion> _kEthicsScenarios = <_MenzilQuestion>[
  _MenzilQuestion(
    id: 'eth_01',
    question:
        'Çarşıda alışveriş yaparken satıcının para üstünü fazla verdiğini fark ettin. Ne yaparsın?',
    options: <String>[
      'Fazla tutarı hemen nezaketle satıcıya iade ederim',
      'Fark etmemiş gibi uzaklaşırım',
      'Başka bir yere harcarım',
    ],
    correctIndex: 0,
    note: 'Emanet ve helal kazanç bilinci, kul hakkını anında iade etmeyi gerektirir.',
    source: 'Nisâ Suresi, 4:58 · Sahîh-i Müslim, Îmân 164',
    kind: MenzilStopKind.ahlak,
  ),
  _MenzilQuestion(
    id: 'eth_02',
    question:
        'Bir arkadaşın mecliste bulunmayan bir kişi hakkında kırıcı konuşmaya başladı. En güzel tavır nedir?',
    options: <String>[
      'Gıybetten kaçınıp konuyu hayırlı bir yöne çeviririm',
      'Ben de katılıp konuşmayı büyütürüm',
      'Kaydedip başkalarına gönderirim',
    ],
    correctIndex: 0,
    note: 'Hucurât 49:12 gıybeti kesin dille yasaklar; mümin kardeşinin onurunu korur.',
    source: 'Hucurât Suresi, 49:12 · Tirmizî, Birr 20',
    kind: MenzilStopKind.ahlak,
  ),
  _MenzilQuestion(
    id: 'eth_03',
    question:
        'Şifahânede yaşlı ve yolunu şaşırmış bir ziyaretçi gördün, fakat senin de acelen var. En faziletli davranış nedir?',
    options: <String>[
      'Birkaç dakikanı ayırıp gideceği yere kadar nezaketle eşlik ederim',
      'Görmezden gelip hızlıca geçerim',
      'Başkasına sor deyip yürürüm',
    ],
    correctIndex: 0,
    note: 'İnsanların en hayırlısı, insanlara en çok faydalı olandır.',
    source: 'Taberânî, el-Mu’cemü’l-Evsat 5787 · Sahîh-i Müslim, Birr 38',
    kind: MenzilStopKind.ahlak,
  ),
  _MenzilQuestion(
    id: 'eth_04',
    question:
        'Sana güvenilip emanet edilen bir kitabı yanlışlıkla yıprattın. Doğru davranış hangisidir?',
    options: <String>[
      'Dürüstçe özür dileyip temiz bir yenisini temin ederek teslim ederim',
      'Belli etmeden geri bırakırım',
      'Kaybettim diye söylerim',
    ],
    correctIndex: 0,
    note: 'Dürüstlük ve emanet sorumluluğu, hatayı telafi etmeyi gerektirir.',
    source: 'Sahîh-i Buhârî, Şehâdât 28 · Ebû Dâvûd, Büyû 88',
    kind: MenzilStopKind.ahlak,
  ),
];

const List<({String title, String arabic, String reading, String meaning, String source})>
    _kDhikrBonuses =
    <({String title, String arabic, String reading, String meaning, String source})>[
  (
    title: 'Şükür ve Hamd Durağı',
    arabic: 'الْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ',
    reading: 'Elhamdü lillâhi Rabbi’l-âlemîn',
    meaning: 'Bütün hamd ve şükür âlemlerin Rabbi Allah’a mahsustur.',
    source: 'Fâtiha Suresi, 1:2',
  ),
  (
    title: 'İlim Duası Durağı',
    arabic: 'رَبِّ زِدْنِي عِلْمًا',
    reading: 'Rabbi zidnî ilmâ',
    meaning: 'Rabbim! İlmimi ve anlayışımı artır.',
    source: 'Tâhâ Suresi, 20:114',
  ),
  (
    title: 'Sekînet ve Tesbih Durağı',
    arabic: 'سُبْحَانَ اللّٰهِ وَبِحَمْدِهِ',
    reading: 'Sübhânallâhi ve bihamdihî',
    meaning: 'Allah’ı hamdi ile her türlü eksiklikten tenzih ederim.',
    source: 'Sahîh-i Müslim, Zikir 29',
  ),
];

class _MenzilTraveler {
  _MenzilTraveler({
    required this.name,
    required this.color,
    required this.isBot,
  });

  final String name;
  final Color color;
  final bool isBot;
  int tilePos = 0; // 0..23
  int totalSteps = 0;
  int hikmetPoints = 40;
  int shieldCount = 0;
}

/// Takma ad: şartnamedeki `MenzilHikmetScreen` adı doğrudan bu ekrana işaret eder.
typedef MenzilHikmetScreen = LudoGameScreen;

/// **Menzil & Hikmet** — %100 Zarsız, Usturlap Adım Çarklı, 8 İslami Mekânlı ve Vakıf Kurmalı
/// Stratejik İslami Masa Oyunu (1–4 Oyuncu + Akıllı Kâşif Bot).
class LudoGameScreen extends ConsumerStatefulWidget {
  const LudoGameScreen({super.key});

  @override
  ConsumerState<LudoGameScreen> createState() => _LudoGameScreenState();
}

class _LudoGameScreenState extends ConsumerState<LudoGameScreen>
    with SingleTickerProviderStateMixin {
  static const int _boardTileCount = 24;
  static const int _targetJourneySteps = 24;
  static const int _targetHikmetWin = 180;

  static const List<Color> _travelerColors = <Color>[
    Color(0xFF4F948A), // Mat Adaçayı
    Color(0xFF3E698C), // Gece Mavisi
    Color(0xFF9F7A47), // Mat Pirinç
    Color(0xFF6A5D8F), // Mat Mor-Lacivert
  ];

  final math.Random _rng = math.Random();
  final Set<Timer> _activeTimers = <Timer>{};
  late final AnimationController _wheelCtrl;
  double _wheelStartAngle = 0;
  double _wheelTargetAngle = 0;

  bool _vsBotMode = true;
  int _localPlayerCount = 2;
  int _activePlayerIndex = 0;
  int _lastStepResult = 1;
  bool _isAnimatingTurn = false;
  int? _winnerIndex;
  String _statusMessage = 'Usturlap Adım Çarkını çevirerek hikmet yolculuğuna başla!';

  List<_MenzilTraveler> _players = <_MenzilTraveler>[];
  final Map<int, _EstablishedWaqf> _waqfsByTile = <int, _EstablishedWaqf>{};
  List<_MenzilQuestion> _ilmPool = _kFallbackIlmQuestions;

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    _initMatch();
    Future<void>.microtask(_loadQuestionBank);
  }

  @override
  void dispose() {
    for (final Timer t in _activeTimers) {
      t.cancel();
    }
    _activeTimers.clear();
    _wheelCtrl.dispose();
    super.dispose();
  }

  Future<bool> _delay(Duration duration) {
    final Completer<bool> completer = Completer<bool>();
    late final Timer timer;
    timer = Timer(duration, () {
      _activeTimers.remove(timer);
      if (!completer.isCompleted) {
        completer.complete(mounted);
      }
    });
    _activeTimers.add(timer);
    return completer.future;
  }

  Future<void> _loadQuestionBank() async {
    try {
      final List<SourcedQuizQuestion> loaded =
          await ref.read(contentRepositoryProvider).loadMenzilQuestions();
      if (!mounted || loaded.isEmpty) return;
      final List<_MenzilQuestion> mapped = loaded
          .map(
            (SourcedQuizQuestion q) => _MenzilQuestion(
              id: q.id.isEmpty ? q.question.hashCode.toString() : q.id,
              question: q.question,
              options: q.options,
              correctIndex: q.correctIndex,
              note: q.explanation,
              source: q.source,
              kind: MenzilStopKind.ilm,
            ),
          )
          .toList();
      setState(() => _ilmPool = mapped);
    } catch (_) {}
  }

  void _initMatch() {
    final int count = _vsBotMode ? 4 : _localPlayerCount.clamp(2, 4);
    final List<String> botNames = <String>[
      'Sen',
      'Kâşif Bot 1',
      'Kâşif Bot 2',
      'Kâşif Bot 3',
    ];
    final List<String> localNames = <String>[
      '1. Yolcu',
      '2. Yolcu',
      '3. Yolcu',
      '4. Yolcu',
    ];
    _players = List<_MenzilTraveler>.generate(
      count,
      (int i) => _MenzilTraveler(
        name: _vsBotMode ? botNames[i] : localNames[i],
        color: _travelerColors[i],
        isBot: _vsBotMode && i > 0,
      ),
    );
    _waqfsByTile.clear();
    _activePlayerIndex = 0;
    _lastStepResult = 1;
    _isAnimatingTurn = false;
    _winnerIndex = null;
    _statusMessage = 'Usturlap Adım Çarkını çevirerek hikmet yolculuğuna başla!';
  }

  int _waqfCountForPlayer(int playerIndex) => _waqfsByTile.values
      .where((_EstablishedWaqf w) => w.ownerPlayerIndex == playerIndex)
      .length;

  MenzilLandmark _nearestLandmarkForTile(int tile) {
    for (final MenzilLandmark lm in kMenzilLandmarks) {
      if (lm.tileIndex == tile) return lm;
    }
    final int bucket = (tile ~/ 3) % kMenzilLandmarks.length;
    return kMenzilLandmarks[bucket];
  }

  MenzilLandmark? _exactLandmarkAt(int tile) {
    for (final MenzilLandmark lm in kMenzilLandmarks) {
      if (lm.tileIndex == tile) return lm;
    }
    return null;
  }

  MenzilStopKind _stopKindForTile(int tile) {
    final MenzilLandmark? exact = _exactLandmarkAt(tile);
    if (exact != null) return exact.stopKind;
    return switch (tile % 3) {
      0 => MenzilStopKind.ilm,
      1 => MenzilStopKind.ahlak,
      _ => MenzilStopKind.ibadet,
    };
  }

  Future<void> _spinAstrolabeWheel() async {
    if (_isAnimatingTurn || _winnerIndex != null) return;
    final _MenzilTraveler traveler = _players[_activePlayerIndex];

    HapticFeedback.mediumImpact();
    PlatformContentAudioService.playGameAssetSound(
      'assets/audio/games/usturlap_tik.wav',
    );

    final int steps = _rng.nextInt(6) + 1;
    // Usturlap çarkı 1..6 arası bir dilime akıcı biçimde döner
    final double targetSegmentAngle = ((steps - 1) / 6.0) * (2 * math.pi);
    final double fullTurns = (3 + _rng.nextInt(2)) * 2 * math.pi;

    setState(() {
      _isAnimatingTurn = true;
      _wheelStartAngle = _wheelTargetAngle % (2 * math.pi);
      _wheelTargetAngle = _wheelStartAngle + fullTurns + targetSegmentAngle;
      _statusMessage = '${traveler.name} Usturlap çarkını çeviriyor...';
    });

    await _wheelCtrl.forward(from: 0);
    if (!mounted) return;

    setState(() {
      _lastStepResult = steps;
      _statusMessage = '${traveler.name} $steps adım ilerliyor...';
    });

    // Kare kare zıplayarak ilerle
    for (int s = 0; s < steps; s++) {
      final bool alive = await _delay(const Duration(milliseconds: 115));
      if (!alive || !mounted) return;
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/usturlap_tik.wav',
      );
      setState(() {
        traveler.tilePos = (traveler.tilePos + 1) % _boardTileCount;
        traveler.totalSteps += 1;
        traveler.hikmetPoints += 2;
      });
    }

    await _resolveLanding(traveler, _activePlayerIndex);
  }

  Future<void> _resolveLanding(_MenzilTraveler traveler, int pIndex) async {
    final int tile = traveler.tilePos;
    final MenzilLandmark landmark = _nearestLandmarkForTile(tile);

    // 1) Başkasının kurduğu Vakıf durağına geldiyse bereket puanı ver!
    final _EstablishedWaqf? existingWaqf = _waqfsByTile[tile];
    if (existingWaqf != null && existingWaqf.ownerPlayerIndex != pIndex) {
      final _MenzilTraveler owner = _players[existingWaqf.ownerPlayerIndex];
      setState(() {
        owner.hikmetPoints += 15;
        traveler.hikmetPoints += 5;
        _statusMessage =
            '${traveler.name}, ${owner.name} vakfına (${existingWaqf.blueprint.title}) uğradı! ${owner.name} +15 Hikmet kazandı.';
      });
      if (!traveler.isBot && mounted) {
        await _showWaqfVisitDialog(existingWaqf, owner.name);
      }
    }

    // 2) Durak türüne göre etkileşim (İlim / Ahlak / İbadet)
    final MenzilStopKind kind = _stopKindForTile(tile);
    if (traveler.isBot) {
      await _resolveBotStop(traveler, pIndex, tile, kind, landmark);
    } else {
      if (kind == MenzilStopKind.ilm) {
        await _showQuestionDialog(
          traveler: traveler,
          kind: MenzilStopKind.ilm,
          landmarkName: landmark.name,
        );
      } else if (kind == MenzilStopKind.ahlak) {
        await _showQuestionDialog(
          traveler: traveler,
          kind: MenzilStopKind.ahlak,
          landmarkName: landmark.name,
        );
      } else {
        await _showDhikrStopDialog(traveler, landmark.name);
      }

      // Boş bir Menzil mekânındaysa ve Hikmet puanı yetiyorsa Vakıf kurma fırsatı sun
      if (mounted &&
          _exactLandmarkAt(tile) != null &&
          !_waqfsByTile.containsKey(tile) &&
          traveler.hikmetPoints >= 25) {
        await _showWaqfBuildDialog(traveler, pIndex, tile, landmark.name);
      }
    }

    if (!mounted) return;

    // 3) Galibiyet kontrolü
    final bool wonByJourney = traveler.totalSteps >= _targetJourneySteps &&
        traveler.hikmetPoints >= 100;
    final bool wonByHikmet =
        traveler.hikmetPoints >= _targetHikmetWin && _waqfCountForPlayer(pIndex) >= 2;

    if (wonByJourney || wonByHikmet) {
      setState(() {
        _winnerIndex = pIndex;
        _isAnimatingTurn = false;
        _statusMessage =
            'Tebrikler! ${traveler.name} hikmet yolculuğunu ve vakıf eserlerini tamamladı!';
      });
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_dogru.wav',
      );
      if (pIndex == 0 || !_vsBotMode) {
        final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
        ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
              drops: 1,
              reason: l10n.t('gameLudoTitle'),
            );
      }
      return;
    }

    // 4) Sırayı sonraki oyuncuya geçir
    final int nextIdx = (_activePlayerIndex + 1) % _players.length;
    setState(() {
      _activePlayerIndex = nextIdx;
      _isAnimatingTurn = false;
      _statusMessage = 'Sıra ${_players[nextIdx].name} yolcusunda.';
    });

    if (_players[nextIdx].isBot && mounted) {
      final bool alive = await _delay(const Duration(milliseconds: 420));
      if (alive && mounted && _winnerIndex == null && _activePlayerIndex == nextIdx) {
        unawaited(_spinAstrolabeWheel());
      }
    }
  }

  Future<void> _resolveBotStop(
    _MenzilTraveler bot,
    int botIdx,
    int tile,
    MenzilStopKind kind,
    MenzilLandmark landmark,
  ) async {
    final bool alive = await _delay(const Duration(milliseconds: 220));
    if (!alive || !mounted) return;
    final bool solved = _rng.nextDouble() < 0.72;
    setState(() {
      if (solved) {
        bot.hikmetPoints += kind == MenzilStopKind.ahlak ? 20 : 15;
        if (kind == MenzilStopKind.ilm) {
          bot.tilePos = (bot.tilePos + 1) % _boardTileCount;
          bot.totalSteps += 1;
        }
        _statusMessage =
            '${bot.name}, ${landmark.name} durağında hikmet sorusunu bilip +15 puan aldı.';
      } else {
        bot.hikmetPoints += 5;
        _statusMessage = '${bot.name}, ${landmark.name} durağından geçti.';
      }

      if (_exactLandmarkAt(tile) != null &&
          !_waqfsByTile.containsKey(tile) &&
          bot.hikmetPoints >= 40) {
        final WaqfBlueprint bp =
            kWaqfBlueprints[_rng.nextInt(kWaqfBlueprints.length)];
        if (bot.hikmetPoints >= bp.cost) {
          bot.hikmetPoints -= bp.cost;
          _waqfsByTile[tile] = _EstablishedWaqf(
            tileIndex: tile,
            ownerPlayerIndex: botIdx,
            blueprint: bp,
          );
          _statusMessage =
              '${bot.name}, ${landmark.name} durağında "${bp.title}" vakfı kurdu!';
        }
      }
    });
  }

  Future<void> _showQuestionDialog({
    required _MenzilTraveler traveler,
    required MenzilStopKind kind,
    required String landmarkName,
  }) async {
    final List<_MenzilQuestion> sourcePool =
        kind == MenzilStopKind.ahlak ? _kEthicsScenarios : _ilmPool;
    final ShuffledQuizItem<_MenzilQuestion> drawn =
        QuizShuffleEngine.instance.drawNext<_MenzilQuestion>(
      poolKey: kind == MenzilStopKind.ahlak
          ? 'menzil_ahlak_pool'
          : 'menzil_ilm_pool',
      items: sourcePool,
      idOf: (_MenzilQuestion q) => q.id,
      optionsOf: (_MenzilQuestion q) => q.options,
      correctIndexOf: (_MenzilQuestion q) => q.correctIndex,
    );

    final bool? correct = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        int? chosen;
        return StatefulBuilder(
          builder: (BuildContext sCtx, StateSetter setModalState) {
            final ThemeData theme = Theme.of(sCtx);
            final bool isDark = theme.brightness == Brightness.dark;
            final bool isEthics = kind == MenzilStopKind.ahlak;
            final bool isRight = chosen != null && chosen == drawn.correctIndex;
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Row(
                children: [
                  PremiumIcon(
                    isEthics
                        ? PremiumIconId.ilimKalkani
                        : PremiumIconId.mekanMedrese,
                    size: 32,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$landmarkName · ${isEthics ? 'Ahlak & İmtihan' : 'İlim & Hikmet'}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VisualKitCardSurface(
                      assetPath: isEthics
                          ? AppVisualKit.cardAhlakImtihan
                          : AppVisualKit.cardMeclisQuestion,
                      borderRadius: 16,
                      overlayColor: const Color(0xFF0D1317),
                      overlayOpacity: 0.42,
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        drawn.original.question,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFFF3F6F5),
                          fontWeight: FontWeight.w700,
                          height: 1.42,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (int i = 0; i < drawn.options.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          key: ValueKey<String>('ludo_hikmet_opt_$i'),
                          onPressed: chosen != null
                              ? null
                              : () {
                                  final bool ok = i == drawn.correctIndex;
                                  if (ok) {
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
                                  setModalState(() => chosen = i);
                                },
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            backgroundColor: chosen == null
                                ? null
                                : (i == drawn.correctIndex
                                    ? AppColors.success.withValues(alpha: 0.16)
                                    : (chosen == i
                                        ? AppColors.error.withValues(alpha: 0.15)
                                        : null)),
                          ),
                          child: Text(drawn.options[i]),
                        ),
                      ),
                    ],
                    if (chosen != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isRight ? AppColors.success : AppColors.sagePrimary)
                              .withValues(alpha: isDark ? 0.18 : 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isRight
                                  ? (isEthics
                                      ? 'Doğru karar! +25 Hikmet kazandın.'
                                      : 'Doğru cevap! +20 Hikmet ve +2 adım kazandın.')
                                  : 'Bilgi Notu: ${drawn.original.note}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (isRight) ...[
                              const SizedBox(height: 4),
                              Text(
                                drawn.original.note,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              'Kaynak: ${drawn.original.source}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (chosen != null)
                  FilledButton(
                    key: const ValueKey<String>('ludo_hikmet_continue_btn'),
                    onPressed: () => Navigator.of(sCtx).pop(isRight),
                    child: const Text('Devam Et'),
                  ),
              ],
            );
          },
        );
      },
    );

    if (!mounted) return;
    if (correct == true) {
      setState(() {
        if (kind == MenzilStopKind.ahlak) {
          traveler.hikmetPoints += 25;
          _statusMessage =
              '${traveler.name} Ahlak durağından +25 Hikmet kazandı!';
        } else {
          traveler.hikmetPoints += 20;
          traveler.shieldCount += 1;
          traveler.tilePos = (traveler.tilePos + 2) % _boardTileCount;
          traveler.totalSteps += 2;
          _statusMessage =
              '${traveler.name} İlim durağından +20 Hikmet, +2 adım ve İlim Kalkanı kazandı!';
        }
      });
    }
  }

  Future<void> _showDhikrStopDialog(
    _MenzilTraveler traveler,
    String landmarkName,
  ) async {
    final bonus = _kDhikrBonuses[_rng.nextInt(_kDhikrBonuses.length)];
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        final ThemeData theme = Theme.of(ctx);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              const Icon(Icons.mosque_outlined, color: AppColors.sagePrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$landmarkName · İbadet & Zikir',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                bonus.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.arabicFontFamily,
                  fontSize: 22,
                  height: 1.65,
                  color: AppColors.sagePrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                bonus.reading,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                bonus.meaning,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Kaynak: ${bonus.source}',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          actions: [
            FilledButton(
              key: const ValueKey<String>('menzil_dhikr_collect_btn'),
              onPressed: () {
                PlatformContentAudioService.playGameAssetSound(
                  'assets/audio/games/tabu_dogru.wav',
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('+15 Hikmet Al'),
            ),
          ],
        );
      },
    );
    if (mounted) {
      setState(() {
        traveler.hikmetPoints += 15;
        _statusMessage =
            '${traveler.name} İbadet & Zikir durağından +15 Hikmet kazandı!';
      });
    }
  }

  Future<void> _showWaqfVisitDialog(
    _EstablishedWaqf waqf,
    String ownerName,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        final ThemeData theme = Theme.of(ctx);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              PremiumIcon(waqf.blueprint.premiumIcon, size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$ownerName · ${waqf.blueprint.title}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: VisualKitCardSurface(
            assetPath: AppVisualKit.cardVakifWaqf,
            borderRadius: 16,
            overlayColor: Colors.white,
            overlayOpacity: 0.22,
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  waqf.blueprint.wisdomNote,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF1E2A2E),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kaynak: ${waqf.blueprint.source}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF475A60),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Vakıf Bereketi: $ownerName +15 Hikmet, ziyaretçi +5 Hikmet kazandı!',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.sagePrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Bereketli Olsun'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showWaqfBuildDialog(
    _MenzilTraveler traveler,
    int pIndex,
    int tile,
    String landmarkName,
  ) async {
    final WaqfBlueprint? picked = await showModalBottomSheet<WaqfBlueprint>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        final ThemeData theme = Theme.of(ctx);
        return AppBottomSheetShell(
          key: const ValueKey<String>('menzil_waqf_dialog'),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$landmarkName · Hayır Eseri & Vakıf Kur',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mevcut Hikmet Puanın: ${traveler.hikmetPoints} · Başka bir yolcu uğradığında +15 Bereket kazanırsın.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final WaqfBlueprint bp in kWaqfBlueprints) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppStandardCard(
                      padding: const EdgeInsets.all(12),
                      borderRadius: 16,
                      onTap: traveler.hikmetPoints >= bp.cost
                          ? () => Navigator.of(ctx).pop(bp)
                          : null,
                      child: Row(
                        children: [
                          PremiumIcon(bp.premiumIcon, size: 40),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bp.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  bp.wisdomNote,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: traveler.hikmetPoints >= bp.cost
                                  ? AppColors.sagePrimary
                                  : Colors.grey.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${bp.cost}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Şimdilik Geç'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted && traveler.hikmetPoints >= picked.cost) {
      PlatformContentAudioService.playGameAssetSound(
        'assets/audio/games/tabu_dogru.wav',
      );
      setState(() {
        traveler.hikmetPoints -= picked.cost;
        _waqfsByTile[tile] = _EstablishedWaqf(
          tileIndex: tile,
          ownerPlayerIndex: pIndex,
          blueprint: picked,
        );
        _statusMessage =
            '${traveler.name}, $landmarkName menzilinde "${picked.title}" vakfını kurdu!';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final _MenzilTraveler activePlayer = _players[_activePlayerIndex];
    final MenzilLandmark activeLandmark =
        _nearestLandmarkForTile(activePlayer.tilePos);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSvgIcon(AppSvgIconName.gameMenzil, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.t('gameLudoTitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Yeni Yolculuk',
            onPressed: () => setState(_initMatch),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('menzil_hikmet_screen'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
          children: [
            // 1) Mod & Oyuncu Seçimi (1 Oyuncu + 3 Bot | 2-4 Oyuncu)
            Row(
              children: [
                Expanded(
                  child: AppPillChip(
                    key: const ValueKey<String>('ludo_mode_bot'),
                    label: '1 Oyuncu + 3 Bot',
                    selected: _vsBotMode,
                    onTap: () => setState(() {
                      _vsBotMode = true;
                      _initMatch();
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppPillChip(
                    key: const ValueKey<String>('ludo_mode_local'),
                    label: 'Çok Oyunculu (2-4)',
                    selected: !_vsBotMode,
                    onTap: () => setState(() {
                      _vsBotMode = false;
                      _initMatch();
                    }),
                  ),
                ),
              ],
            ),
            if (!_vsBotMode) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final int c in const <int>[2, 3, 4]) ...[
                    Expanded(
                      child: AppPillChip(
                        key: ValueKey<String>('ludo_count_$c'),
                        label: '$c Oyuncu',
                        selected: _localPlayerCount == c,
                        onTap: () => setState(() {
                          _localPlayerCount = c;
                          _initMatch();
                        }),
                      ),
                    ),
                    if (c < 4) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 12),

            // 2) Oyuncu HUD Kartları (Hikmet Puanı · Vakıf Sayısı · Aktif Menzil)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _players.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 74,
              ),
              itemBuilder: (_, int i) {
                final _MenzilTraveler p = _players[i];
                final bool turn = i == _activePlayerIndex && _winnerIndex == null;
                final int waqfs = _waqfCountForPlayer(i);
                final String stopName = _nearestLandmarkForTile(p.tilePos).name;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: turn
                        ? p.color.withValues(alpha: isDark ? 0.28 : 0.16)
                        : (isDark ? AppColors.nightCard : AppColors.cardSurface),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppShadows.softCard(theme.brightness),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: p.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${p.hikmetPoints} H',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: p.color,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              stopName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10.5,
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : AppColors.lightMutedText,
                              ),
                            ),
                          ),
                          Text(
                            '${l10n.t('menzilWaqfCount')}: $waqfs',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 3) 8 İslami Mekânlı & Merkez Usturlap Çarklı Strateji Tahtası
            AppStandardCard(
              padding: const EdgeInsets.all(12),
              borderRadius: 24,
              child: AspectRatio(
                aspectRatio: 1.0,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        key: const ValueKey<String>('ludo_board_canvas'),
                        painter: _MenzilBoardPainter(
                          players: _players,
                          waqfsByTile: _waqfsByTile,
                          isDark: isDark,
                          activeTile: activePlayer.tilePos,
                        ),
                      ),
                    ),
                    // Merkezde Dönen Özgün `.webp` Usturlap Adım Çarkı (`wheel_usturlap_6.webp` — %100 ZARSIZ!)
                    GestureDetector(
                      key: const ValueKey<String>('menzil_astrolabe_wheel'),
                      onTap: (_isAnimatingTurn ||
                              activePlayer.isBot ||
                              _winnerIndex != null)
                          ? null
                          : _spinAstrolabeWheel,
                      child: AnimatedBuilder(
                        animation: _wheelCtrl,
                        builder: (_, _) {
                          final double t =
                              Curves.easeOutCubic.transform(_wheelCtrl.value);
                          final double angle = _wheelStartAngle +
                              (_wheelTargetAngle - _wheelStartAngle) * t;
                          return SizedBox(
                            width: 140,
                            height: 140,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.rotate(
                                  angle: angle,
                                  child: Image.asset(
                                    AppVisualKit.wheelUsturlap6,
                                    width: 134,
                                    height: 134,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) => CustomPaint(
                                      size: const Size(134, 134),
                                      painter: _AstrolabeWheelPainter(
                                        rotationAngle: angle,
                                        selectedStep: _lastStepResult,
                                        isDark: isDark,
                                        accentColor: activePlayer.color,
                                      ),
                                    ),
                                  ),
                                ),
                                // Üst sabit ibre oku
                                Positioned(
                                  top: 0,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: activePlayer.color,
                                      shape: BoxShape.circle,
                                      boxShadow: AppShadows.softCard(
                                        theme.brightness,
                                      ),
                                    ),
                                  ),
                                ),
                                // Merkez adım sonuç diski
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: activePlayer.color,
                                    shape: BoxShape.circle,
                                    boxShadow: AppShadows.elevatedCard(
                                      theme.brightness,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$_lastStepResult',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 4) Canlı Durum & Usturlap Çevirme Kontrolü
            AppStandardCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      PremiumIcon(
                        activeLandmark.premiumIcon,
                        size: 28,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${l10n.t('menzilActiveStop')}: ${activeLandmark.name} · $_lastStepResult ${l10n.t('menzilStepUnit')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      if (activePlayer.shieldCount > 0) ...[
                        const SizedBox(width: 6),
                        VisualKitCardSurface(
                          assetPath: AppVisualKit.cardIlimKalkani,
                          borderRadius: 99,
                          overlayColor: const Color(0xFF0D1317),
                          overlayOpacity: 0.35,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const PremiumIcon(
                                PremiumIconId.ilimKalkani,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${activePlayer.shieldCount}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _statusMessage,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          key: const ValueKey<String>('menzil_spin_button'),
                          onPressed: (_isAnimatingTurn ||
                                  activePlayer.isBot ||
                                  _winnerIndex != null)
                              ? null
                              : _spinAstrolabeWheel,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.sagePrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const Icon(Icons.explore_rounded, size: 20),
                          label: Text(
                            _isAnimatingTurn
                                ? l10n.t('menzilSpinningLabel')
                                : l10n.t('menzilSpinWheelBtn'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const ValueKey<String>('menzil_build_waqf_btn'),
                          onPressed: (_isAnimatingTurn ||
                                  activePlayer.isBot ||
                                  _winnerIndex != null ||
                                  _waqfsByTile.containsKey(activePlayer.tilePos) ||
                                  activePlayer.hikmetPoints < 25)
                              ? null
                              : () => _showWaqfBuildDialog(
                                    activePlayer,
                                    _activePlayerIndex,
                                    activePlayer.tilePos,
                                    activeLandmark.name,
                                  ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const PremiumIcon(
                            PremiumIconId.vakifMuhru,
                            size: 22,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(l10n.t('menzilBuildWaqfBtn')),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 5) 8 İslami Mekân (Menzil) Rehberi
            AppStandardCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 20,
              surfaceVariant: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '8 İslami Mekân & Kurulan Vakıflar (${_waqfsByTile.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final MenzilLandmark lm in kMenzilLandmarks)
                        Builder(
                          builder: (_) {
                            final _EstablishedWaqf? w =
                                _waqfsByTile[lm.tileIndex];
                            final bool hasWaqf = w != null;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: hasWaqf
                                    ? _players[w.ownerPlayerIndex]
                                        .color
                                        .withValues(alpha: 0.18)
                                    : (isDark
                                        ? AppColors.darkSoftSurface
                                        : AppColors.lightSoftSurface),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PremiumIcon(
                                    hasWaqf
                                        ? w.blueprint.premiumIcon
                                        : lm.premiumIcon,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    hasWaqf
                                        ? '${lm.name} (${w.blueprint.title})'
                                        : lm.name,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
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

/// 24 karelik Selçuklu çevre yolunu, 8 İslami Mekânı, kurulu Vakıf işaretlerini ve piyonları çizer.
class _MenzilBoardPainter extends CustomPainter {
  const _MenzilBoardPainter({
    required this.players,
    required this.waqfsByTile,
    required this.isDark,
    required this.activeTile,
  });

  final List<_MenzilTraveler> players;
  final Map<int, _EstablishedWaqf> waqfsByTile;
  final bool isDark;
  final int activeTile;

  /// 7×7 dış çevre üzerinde 24 kare merkezi döndürür (saat yönünde).
  Offset _tileCenter(int index, double cell) {
    final int i = index % 24;
    int col;
    int row;
    if (i < 6) {
      col = i;
      row = 0;
    } else if (i < 12) {
      col = 6;
      row = i - 6;
    } else if (i < 18) {
      col = 6 - (i - 12);
      row = 6;
    } else {
      col = 0;
      row = 6 - (i - 18);
    }
    return Offset((col + 0.5) * cell, (row + 0.5) * cell);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double cell = size.width / 7.0;
    final Offset boardCenter = Offset(size.width / 2, size.height / 2);

    // 1) Sakin mat Selçuklu avlusu zemini
    final Paint bgPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.78,
        colors: isDark
            ? const <Color>[Color(0xFF1D2E38), Color(0xFF121D24)]
            : const <Color>[Color(0xFFF7FAF8), Color(0xFFEAF1EE)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)),
      bgPaint,
    );

    // 2) Orta avluda zarif 8-köşeli usturlap yıldız pusula halkası
    final double innerR = cell * 1.95;
    final Paint courtRing = Paint()
      ..color = AppColors.sagePrimary.withValues(alpha: isDark ? 0.16 : 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(boardCenter, innerR, courtRing);
    canvas.drawCircle(boardCenter, innerR * 0.84, courtRing);
    final Path courtStar = Path();
    for (int k = 0; k < 16; k++) {
      final double ang = k * math.pi / 8.0 - math.pi / 2.0;
      final double r = k.isEven ? innerR * 0.96 : innerR * 0.74;
      final Offset p = Offset(
        boardCenter.dx + r * math.cos(ang),
        boardCenter.dy + r * math.sin(ang),
      );
      if (k == 0) {
        courtStar.moveTo(p.dx, p.dy);
      } else {
        courtStar.lineTo(p.dx, p.dy);
      }
    }
    courtStar.close();
    canvas.drawPath(
      courtStar,
      Paint()
        ..color = AppColors.sagePrimary.withValues(alpha: isDark ? 0.09 : 0.06)
        ..style = PaintingStyle.fill,
    );

    // 3) 24 kareyi birbirine bağlayan ince saat yönü rota çizgisi
    final Path routePath = Path();
    for (int i = 0; i < 24; i++) {
      final Offset c = _tileCenter(i, cell);
      if (i == 0) {
        routePath.moveTo(c.dx, c.dy);
      } else {
        routePath.lineTo(c.dx, c.dy);
      }
    }
    routePath.close();
    canvas.drawPath(
      routePath,
      Paint()
        ..color = AppColors.sagePrimary.withValues(alpha: isDark ? 0.30 : 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    const List<String> landmarkTags = <String>[
      'KRV',
      'SBL',
      'MDR',
      'ŞFH',
      'KTB',
      'ÇRŞ',
      'VQF',
      'HZN',
    ];

    // 4) 24 numaralı, mekan rozetli ve derinlikli strateji karesi
    for (int i = 0; i < 24; i++) {
      final Offset center = _tileCenter(i, cell);
      final Rect rect = Rect.fromCenter(
        center: center,
        width: cell * 0.86,
        height: cell * 0.86,
      );
      final RRect rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(11),
      );
      final bool isLandmark = i % 3 == 0;
      final bool isActive = i == activeTile;
      final _EstablishedWaqf? waqf = waqfsByTile[i];

      // Yumuşak kart gölgesi
      canvas.drawRRect(
        rrect.shift(const Offset(0, 1.5)),
        Paint()
          ..color = Colors.black.withValues(alpha: isDark ? 0.24 : 0.06),
      );

      Color tileColor;
      if (waqf != null) {
        tileColor = players[waqf.ownerPlayerIndex]
            .color
            .withValues(alpha: isDark ? 0.38 : 0.24);
      } else if (isLandmark) {
        tileColor = isDark
            ? const Color(0xFF234248)
            : const Color(0xFFDCEEE9);
      } else {
        tileColor = i.isEven
            ? (isDark ? const Color(0xFF1E2D38) : Colors.white)
            : (isDark ? const Color(0xFF192630) : const Color(0xFFF0F5F3));
      }
      canvas.drawRRect(rrect, Paint()..color = tileColor);

      // Mekan üst renk şeridi veya aktif parlama halkası
      if (isLandmark || waqf != null) {
        final Color stripCol = waqf != null
            ? players[waqf.ownerPlayerIndex].color
            : AppColors.sagePrimary;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(rect.left + 5, rect.top + 3.5, rect.width - 10, 3.2),
            const Radius.circular(99),
          ),
          Paint()..color = stripCol.withValues(alpha: 0.85),
        );
      }

      if (isActive) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = AppColors.sagePrimary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      // Kare numarası (sol üst) veya Mekan kısa kodu (alt merkez)
      final TextPainter numTp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: (isDark ? AppColors.darkMutedText : AppColors.lightMutedText)
                .withValues(alpha: isLandmark ? 0.85 : 0.60),
            fontSize: cell * 0.19,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numTp.paint(canvas, Offset(rect.left + 4.5, rect.top + 7.5));

      if (isLandmark) {
        final String tag = landmarkTags[(i ~/ 3) % landmarkTags.length];
        final TextPainter tagTp = TextPainter(
          text: TextSpan(
            text: tag,
            style: TextStyle(
              color: isDark ? const Color(0xFFA9DFD5) : AppColors.sagePrimary,
              fontSize: cell * 0.18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tagTp.paint(
          canvas,
          Offset(center.dx - tagTp.width / 2, rect.bottom - tagTp.height - 3.5),
        );
      } else {
        // Yol karelerinde ince yön noktası
        canvas.drawCircle(
          Offset(center.dx, rect.bottom - 7),
          2.0,
          Paint()
            ..color = AppColors.sagePrimary
                .withValues(alpha: isDark ? 0.35 : 0.25),
        );
      }
    }

    // 5) Gölgeli, baş harfli yolcu piyonları (aynı karede dengeli ofsetli)
    final Map<int, List<int>> grouped = <int, List<int>>{};
    for (int p = 0; p < players.length; p++) {
      grouped.putIfAbsent(players[p].tilePos, () => <int>[]).add(p);
    }
    grouped.forEach((int tile, List<int> indices) {
      final Offset base = _tileCenter(tile, cell);
      for (int k = 0; k < indices.length; k++) {
        final int pIdx = indices[k];
        final double dx = indices.length == 1
            ? 0
            : (k.isEven ? -cell * 0.17 : cell * 0.17);
        final double dy = indices.length <= 2
            ? 0
            : (k < 2 ? -cell * 0.15 : cell * 0.15);
        final Offset pos = base.translate(dx, dy);
        final double pr = cell * 0.22;

        // Piyon gölgesi
        canvas.drawCircle(
          pos.translate(0, 2.0),
          pr,
          Paint()..color = Colors.black.withValues(alpha: 0.28),
        );
        // Ana disk
        canvas.drawCircle(pos, pr, Paint()..color = players[pIdx].color);
        // Parlak beyaz halka
        canvas.drawCircle(
          pos,
          pr,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.7,
        );
        // Oyuncu kısa etiketi ('S' / '1'..'3')
        final String badge = pIdx == 0 ? 'S' : '$pIdx';
        final TextPainter pTp = TextPainter(
          text: TextSpan(
            text: badge,
            style: TextStyle(
              color: Colors.white,
              fontSize: pr * 0.95,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        pTp.paint(canvas, pos - Offset(pTp.width / 2, pTp.height / 2));
      }
    });
  }

  @override
  bool shouldRepaint(covariant _MenzilBoardPainter oldDelegate) => true;
}

/// Dönen Pirinç / Adaçayı Usturlap Adım Çarkı (1–6 arası adım belirler — ZARSIZ).
class _AstrolabeWheelPainter extends CustomPainter {
  const _AstrolabeWheelPainter({
    required this.rotationAngle,
    required this.selectedStep,
    required this.isDark,
    required this.accentColor,
  });

  final double rotationAngle;
  final int selectedStep;
  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = size.width / 2 - 4;

    // Dış pirinç halka
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            isDark ? const Color(0xFF28424A) : const Color(0xFFF6F8F7),
            isDark ? const Color(0xFF182933) : const Color(0xFFE1EBE8),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppColors.matteBrass.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Dönen 6 dilimli usturlap kadranı
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotationAngle);

    final Paint spokePaint = Paint()
      ..color = AppColors.sagePrimary.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (int i = 0; i < 6; i++) {
      final double a = (i * math.pi) / 3.0;
      canvas.drawLine(
        Offset(math.cos(a) * (r * 0.34), math.sin(a) * (r * 0.34)),
        Offset(math.cos(a) * (r * 0.92), math.sin(a) * (r * 0.92)),
        spokePaint,
      );
      final double midA = a + math.pi / 6.0;
      final Offset numPos = Offset(
        math.cos(midA) * (r * 0.68),
        math.sin(midA) * (r * 0.68),
      );
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: isDark ? AppColors.mistWhite : AppColors.inkText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, numPos - Offset(tp.width / 2, tp.height / 2));
    }

    // 8 köşeli ince usturlap yıldız göbeği
    final Path star = Path();
    for (int i = 0; i < 16; i++) {
      final double a = (i * math.pi) / 8.0;
      final double sr = i.isEven ? r * 0.42 : r * 0.28;
      final Offset p = Offset(math.cos(a) * sr, math.sin(a) * sr);
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()
        ..color = AppColors.matteBrass.withValues(alpha: 0.26)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();

    // Üst sabit pirinç ibre
    final Path pointer = Path()
      ..moveTo(c.dx, c.dy - r - 2)
      ..lineTo(c.dx - 7, c.dy - r + 11)
      ..lineTo(c.dx + 7, c.dy - r + 11)
      ..close();
    canvas.drawPath(pointer, Paint()..color = AppColors.matteBrass);

    // Merkez sonuç diski
    canvas.drawCircle(c, r * 0.34, Paint()..color = accentColor);
    final TextPainter centerNum = TextPainter(
      text: TextSpan(
        text: '$selectedStep',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    centerNum.paint(
      canvas,
      c - Offset(centerNum.width / 2, centerNum.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _AstrolabeWheelPainter oldDelegate) =>
      oldDelegate.rotationAngle != rotationAngle ||
      oldDelegate.selectedStep != selectedStep ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isDark != isDark;
}
