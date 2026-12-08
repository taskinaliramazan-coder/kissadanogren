import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/time/clock_provider.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;

/// Geriye dönük uyumluluk için 4 aşamalı özet durum (eski test ve rozet kontratı).
enum FlowerGrowthStage {
  seed('Tohum', 0),
  sprout('Filiz', 1),
  bud('Yapraklı Fidan', 2),
  bloom('Çiçek Açan Ağaç', 3);

  const FlowerGrowthStage(this.label, this.stepIndex);
  final String label;
  final int stepIndex;

  String localizedLabel(AppL10n l10n) {
    return switch (this) {
      FlowerGrowthStage.seed => l10n.t('gardenStageSeed'),
      FlowerGrowthStage.sprout => l10n.t('gardenStageSprout'),
      FlowerGrowthStage.bud => l10n.t('gardenStageSapling'),
      FlowerGrowthStage.bloom => l10n.t('gardenStageTree'),
    };
  }

  static FlowerGrowthStage fromTotalDeeds(int totalPoints) {
    if (totalPoints <= 0) return FlowerGrowthStage.seed;
    final int mod = totalPoints % 4;
    if (mod == 1) return FlowerGrowthStage.sprout;
    if (mod == 2 || mod == 3) return FlowerGrowthStage.bud;
    return FlowerGrowthStage.bloom;
  }
}

/// 7 Evreli Yavaş Büyüyen 3D Zeytin Ağacı modeli (`stage_1.webp` .. `stage_7.webp`).
/// 1. Tohum (1–3) → 2. Çimlenme (4–7) → 3. Filiz (8–12) → 4. Fidan (13–18) →
/// 5. Genç Ağaç (19–25) → 6. Çiçeklenme (26–32) → 7. Meyveli Zeytin Ağacı (33–40+).
enum OliveGrowthStage {
  seed(1, 0, 3, 'gardenOlive1', 'assets/images/garden/stage_1.webp'),
  germination(2, 4, 7, 'gardenOlive2', 'assets/images/garden/stage_2.webp'),
  sprout(3, 8, 12, 'gardenOlive3', 'assets/images/garden/stage_3.webp'),
  sapling(4, 13, 18, 'gardenOlive4', 'assets/images/garden/stage_4.webp'),
  youngTree(5, 19, 25, 'gardenOlive5', 'assets/images/garden/stage_5.webp'),
  blossom(6, 26, 32, 'gardenOlive6', 'assets/images/garden/stage_6.webp'),
  fruiting(7, 33, 40, 'gardenOlive7', 'assets/images/garden/stage_7.webp');

  const OliveGrowthStage(
    this.stageNumber,
    this.minPoints,
    this.maxPoints,
    this.l10nKey,
    this.assetPath,
  );

  final int stageNumber;
  final int minPoints;
  final int maxPoints;
  final String l10nKey;
  final String assetPath;

  String localizedLabel(AppL10n l10n) => l10n.t(l10nKey);

  static OliveGrowthStage fromPoints(int points) {
    if (points >= 33) return OliveGrowthStage.fruiting;
    if (points >= 26) return OliveGrowthStage.blossom;
    if (points >= 19) return OliveGrowthStage.youngTree;
    if (points >= 13) return OliveGrowthStage.sapling;
    if (points >= 8) return OliveGrowthStage.sprout;
    if (points >= 4) return OliveGrowthStage.germination;
    return OliveGrowthStage.seed;
  }

  /// Eski 4'lü evreden karşılık gelen 3D zeytin ağacı görselini verir.
  static OliveGrowthStage fromLegacyStage(FlowerGrowthStage legacy) {
    return switch (legacy) {
      FlowerGrowthStage.seed => OliveGrowthStage.seed,
      FlowerGrowthStage.sprout => OliveGrowthStage.sprout,
      FlowerGrowthStage.bud => OliveGrowthStage.sapling,
      FlowerGrowthStage.bloom => OliveGrowthStage.fruiting,
    };
  }
}

/// Kullanıcının meyveye ulaşıp bahçe koleksiyonuna kaydettiği zeytin ağacı.
@immutable
class HarvestedOliveTree {
  const HarvestedOliveTree({
    required this.id,
    required this.completedDate,
    required this.pointsSpent,
  });

  final String id;
  final String completedDate;
  final int pointsSpent;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'date': completedDate,
        'points': pointsSpent,
      };

  factory HarvestedOliveTree.fromJson(Map<String, dynamic> json) {
    return HarvestedOliveTree(
      id: (json['id'] ?? '').toString(),
      completedDate: (json['date'] ?? '').toString(),
      pointsSpent: (json['points'] as num?)?.toInt() ?? 40,
    );
  }
}

/// Günlük hızlı iyilik niyet önerileri (tek dokunuşla zeytin ağacını sular).
const List<String> kQuickGoodnessDeeds = <String>[
  'Tebessüm ettim',
  'Gönülden dua ettim',
  'Sadaka / ikram verdim',
  'Bir büyüğümü aradım',
  'Kuşlara / canlara su bıraktım',
  'Bir gönül aldım',
];

/// 5 kategorili hızlı iyilik niyetleri (gerçek dokunulabilir hap butonlar).
@immutable
class GoodnessDeedCategory {
  const GoodnessDeedCategory({
    required this.id,
    required this.l10nKey,
    required this.icon,
    required this.deeds,
  });

  final String id;
  final String l10nKey;
  final IconData icon;
  final List<String> deeds;
}

const List<GoodnessDeedCategory> kCategorizedGoodnessDeeds =
    <GoodnessDeedCategory>[
  GoodnessDeedCategory(
    id: 'family',
    l10nKey: 'gardenCatFamily',
    icon: Icons.family_restroom_rounded,
    deeds: <String>[
      'Anne veya babamın halini sordum',
      'Bir büyüğümü arayıp duasını aldım',
      'Aile sofrasında tatlı söz söyledim',
      'Akrabamla sıla-i rahim kurdum',
    ],
  ),
  GoodnessDeedCategory(
    id: 'neighbor',
    l10nKey: 'gardenCatNeighbor',
    icon: Icons.handshake_outlined,
    deeds: <String>[
      'Komşuma veya arkadaşıma ikramda bulundum',
      'Güler yüzle selam verip gönül aldım',
      'İhtiyaç sahibine sessizce destek oldum',
      'Kırgın bir gönlü yumuşak sözle onardım',
    ],
  ),
  GoodnessDeedCategory(
    id: 'worship',
    l10nKey: 'gardenCatWorship',
    icon: Icons.mosque_outlined,
    deeds: <String>[
      'Namazımı vaktinde ve huşu ile kıldım',
      'Bir sayfa Kur’an-ı Kerim okudum',
      'Gönülden salavat ve istiğfar getirdim',
      'Sevdiklerim için gıyabında dua ettim',
    ],
  ),
  GoodnessDeedCategory(
    id: 'nature',
    l10nKey: 'gardenCatNature',
    icon: Icons.eco_outlined,
    deeds: <String>[
      'Kuşlara veya sokak canlarına su bıraktım',
      'İsraftan kaçınıp nimete şükrettim',
      'Yoldaki rahatsız edici bir engeli kaldırdım',
      'Bir bitkiyi sulayıp toprağa emek verdim',
    ],
  ),
  GoodnessDeedCategory(
    id: 'self',
    l10nKey: 'gardenCatSelf',
    icon: Icons.self_improvement_rounded,
    deeds: <String>[
      'Öfkemi tutup yumuşak karşılık verdim',
      'Gıybet ve boş sözden dilimi korudum',
      'Günün sonunda kısa bir nefis muhasebesi yaptım',
      'Faydalı bir ilim okuyup not aldım',
    ],
  ),
];

/// 7 zeytin büyüme evresi için sahih kaynaklı hadis/hikmet sözü.
@immutable
class OliveStageWisdom {
  const OliveStageWisdom({
    required this.quote,
    required this.source,
  });

  final String quote;
  final String source;
}

const Map<OliveGrowthStage, OliveStageWisdom> kOliveStageWisdomMap =
    <OliveGrowthStage, OliveStageWisdom>{
  OliveGrowthStage.seed: OliveStageWisdom(
    quote:
        'Ameller ancak niyetlere göredir; herkes için sadece niyet ettiği şey vardır.',
    source: 'Sahîh-i Buhârî, Bed’ü’l-vahy, 1',
  ),
  OliveGrowthStage.germination: OliveStageWisdom(
    quote:
        'Allah’a en sevimli amel, az da olsa devamlı yapılan ameldir.',
    source: 'Sahîh-i Buhârî, Rikâk, 18; Müslim, Müsâfirîn, 218',
  ),
  OliveGrowthStage.sprout: OliveStageWisdom(
    quote:
        'Kardeşine gülümsemen sadakadır; güzel söz söylemek de sadakadır.',
    source: 'Sünen-i Tirmizî, Birr, 36; Sahîh-i Buhârî, Edeb, 34',
  ),
  OliveGrowthStage.sapling: OliveStageWisdom(
    quote:
        'Bir Müslüman bir ağaç diker veya ekin eker de ondan kuş, insan yahut hayvan yerse bu onun için sadaka olur.',
    source: 'Sahîh-i Buhârî, Hars ve’l-Müzâraa, 1',
  ),
  OliveGrowthStage.youngTree: OliveStageWisdom(
    quote:
        'Merhamet edenlere Rahmân da merhamet eder. Yeryüzündekilere merhamet edin ki göktekiler de size merhamet etsin.',
    source: 'Sünen-i Tirmizî, Birr, 16; Ebû Dâvûd, Edeb, 58',
  ),
  OliveGrowthStage.blossom: OliveStageWisdom(
    quote:
        'İyiliğin karşılığı iyilikten başka bir şey midir?',
    source: 'Rahmân Suresi, 55:60',
  ),
  OliveGrowthStage.fruiting: OliveStageWisdom(
    quote:
        'Müminin hâli ne hoştur! Her işi kendisi için hayırdır; bollukta şükreder, darlıkta sabreder.',
    source: 'Sahîh-i Müslim, Zühd, 64',
  ),
};

@immutable
class GoodnessGardenState {
  const GoodnessGardenState({
    this.completedDates = const <String>[],
    this.notesByDate = const <String, String>{},
    this.deedsByDate = const <String, List<String>>{},
    this.waterDrops = 0,
    this.harvestedPointsOffset = 0,
    this.harvestedTrees = const <HarvestedOliveTree>[],
    this.rewardedEventKeys = const <String>[],
    this.recentRewards = const <String>[],
    this.fridaySalawatCount = 0,
    this.fridaySalawatDate = '',
    this.isLoaded = false,
  });

  final List<String> completedDates;
  final Map<String, String> notesByDate;
  final Map<String, List<String>> deedsByDate;
  final int waterDrops;
  final int harvestedPointsOffset;
  final List<HarvestedOliveTree> harvestedTrees;
  final List<String> rewardedEventKeys;
  final List<String> recentRewards;
  final int fridaySalawatCount;
  final String fridaySalawatDate;
  final bool isLoaded;

  /// Belirli bir gündeki en güncel (anlık) iyilik niyetini döndürür.
  String? activeIntentionOn(String dateKey) {
    final List<String>? list = deedsByDate[dateKey];
    if (list != null && list.isNotEmpty) {
      final String last = list.first.trim();
      if (last.isNotEmpty) return last;
    }
    final String? single = notesByDate[dateKey]?.trim();
    if (single != null && single.isNotEmpty) return single;
    return null;
  }

  /// Belirli bir günde kaydedilen tüm niyetlerin listesi (en yeni en başta).
  List<String> intentionsOn(String dateKey) {
    final List<String>? list = deedsByDate[dateKey];
    if (list != null && list.isNotEmpty) return list;
    final String? single = notesByDate[dateKey]?.trim();
    if (single != null && single.isNotEmpty) return <String>[single];
    return const <String>[];
  }

  int get totalDeeds => completedDates.length;

  /// Günlük iyilikler + modüllerden kazanılan su damlalarının toplam büyüme puanı.
  int get totalGrowthPoints => totalDeeds + waterDrops;

  /// Aktif yetiştirilen zeytin ağacındaki puan (hasat edildikçe sıfırlanır).
  int get activeTreePoints =>
      (totalGrowthPoints - harvestedPointsOffset).clamp(0, 999999);

  /// 7 evreli yavaş büyüyen 3D zeytin ağacı evresi.
  OliveGrowthStage get oliveStage =>
      OliveGrowthStage.fromPoints(activeTreePoints);

  /// Meyveli evreye (33+) ulaşıldığında bahçeye kaydedilip yeni fidan dikilebilir.
  bool get canHarvestTree => oliveStage == OliveGrowthStage.fruiting;

  /// Aktif ağacın 40 puanlık hedefe göre ilerleme oranı (`0.0..1.0`).
  double get oliveProgress => (activeTreePoints / 40.0).clamp(0.0, 1.0);

  /// Geriye dönük 4'lü çiçek sayacı (eski bileşenler için korunur).
  int get bloomedFlowersCount => totalGrowthPoints ~/ 4;

  int get petalsInCurrentCycle => totalGrowthPoints == 0
      ? 0
      : (totalGrowthPoints % 4 == 0 ? 4 : totalGrowthPoints % 4);

  FlowerGrowthStage get currentStage =>
      FlowerGrowthStage.fromTotalDeeds(totalGrowthPoints);

  bool isCompletedOn(String dateKey) => completedDates.contains(dateKey);

  /// Son 7 günde kesintisiz (veya bugünden geriye) iyilik serisi gün sayısı.
  int streakDays(DateTime now) {
    if (completedDates.isEmpty) return 0;
    final Set<String> doneSet = completedDates.toSet();
    final DateTime today = DateTime(now.year, now.month, now.day);
    int streak = 0;
    DateTime cursor = doneSet.contains(formatDateKey(today))
        ? today
        : today.subtract(const Duration(days: 1));
    while (doneSet.contains(formatDateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Son 7 günlük pencerede iyilik kaydedilen gün sayısı (0..7).
  int completedInLast7Days(DateTime now) {
    if (completedDates.isEmpty) return 0;
    final Set<String> doneSet = completedDates.toSet();
    final DateTime today = DateTime(now.year, now.month, now.day);
    int count = 0;
    for (int i = 0; i < 7; i++) {
      if (doneSet.contains(formatDateKey(today.subtract(Duration(days: i))))) {
        count++;
      }
    }
    return count;
  }

  GoodnessGardenState copyWith({
    List<String>? completedDates,
    Map<String, String>? notesByDate,
    Map<String, List<String>>? deedsByDate,
    int? waterDrops,
    int? harvestedPointsOffset,
    List<HarvestedOliveTree>? harvestedTrees,
    List<String>? rewardedEventKeys,
    List<String>? recentRewards,
    int? fridaySalawatCount,
    String? fridaySalawatDate,
    bool? isLoaded,
  }) {
    return GoodnessGardenState(
      completedDates: completedDates ?? this.completedDates,
      notesByDate: notesByDate ?? this.notesByDate,
      deedsByDate: deedsByDate ?? this.deedsByDate,
      waterDrops: waterDrops ?? this.waterDrops,
      harvestedPointsOffset:
          harvestedPointsOffset ?? this.harvestedPointsOffset,
      harvestedTrees: harvestedTrees ?? this.harvestedTrees,
      rewardedEventKeys: rewardedEventKeys ?? this.rewardedEventKeys,
      recentRewards: recentRewards ?? this.recentRewards,
      fridaySalawatCount: fridaySalawatCount ?? this.fridaySalawatCount,
      fridaySalawatDate: fridaySalawatDate ?? this.fridaySalawatDate,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class GoodnessGardenController extends Notifier<GoodnessGardenState> {
  static const String prefKey = 'goodness_garden_v1';

  Future<void>? _hydrationFuture;

  @override
  GoodnessGardenState build() {
    _hydrationFuture = _hydrate();
    return const GoodnessGardenState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(prefKey);
      if (!ref.mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final List<String> dates =
              (decoded['dates'] as List<dynamic>? ?? const <dynamic>[])
                  .map((Object? e) => e.toString())
                  .toList();
          final Map<String, String> notes = <String, String>{};
          final Object? notesObj = decoded['notes'];
          if (notesObj is Map) {
            notesObj.forEach((Object? k, Object? v) {
              if (k != null && v != null) notes[k.toString()] = v.toString();
            });
          }
          final List<String> rewarded =
              (decoded['rewarded_keys'] as List<dynamic>? ?? const <dynamic>[])
                  .map((Object? e) => e.toString())
                  .toList();
          final List<String> recent =
              (decoded['recent_rewards'] as List<dynamic>? ?? const <dynamic>[])
                  .map((Object? e) => e.toString())
                  .toList();
          final List<HarvestedOliveTree> trees =
              (decoded['harvested_trees'] as List<dynamic>? ??
                      const <dynamic>[])
                  .whereType<Map<String, dynamic>>()
                  .map(HarvestedOliveTree.fromJson)
                  .toList();
          final Map<String, List<String>> deedsByDate = <String, List<String>>{};
          final Object? deedsObj = decoded['deeds_by_date'];
          if (deedsObj is Map) {
            deedsObj.forEach((Object? k, Object? v) {
              if (k != null && v is List) {
                final List<String> clean = v
                    .map((Object? e) => e.toString().trim())
                    .where((String s) => s.isNotEmpty)
                    .toList();
                if (clean.isNotEmpty) {
                  deedsByDate[k.toString()] = clean;
                }
              }
            });
          }
          notes.forEach((String k, String v) {
            final String clean = v.trim();
            if (clean.isNotEmpty && !deedsByDate.containsKey(k)) {
              deedsByDate[k] = <String>[clean];
            }
          });
          state = GoodnessGardenState(
            completedDates: dates,
            notesByDate: notes,
            deedsByDate: deedsByDate,
            waterDrops: ((decoded['water_drops'] as num?)?.toInt() ?? 0)
                .clamp(0, 999999),
            harvestedPointsOffset:
                ((decoded['harvested_offset'] as num?)?.toInt() ?? 0)
                    .clamp(0, 999999),
            harvestedTrees: trees,
            rewardedEventKeys: rewarded,
            recentRewards: recent,
            fridaySalawatCount:
                (decoded['friday_salawat'] as num?)?.toInt() ?? 0,
            fridaySalawatDate:
                (decoded['friday_salawat_date'] ?? '').toString(),
            isLoaded: true,
          );
          return;
        }
      }
    } catch (_) {}
    if (ref.mounted) state = state.copyWith(isLoaded: true);
  }

  Future<void> _persist(GoodnessGardenState next) async {
    state = next;
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference(
        prefKey,
        jsonEncode(<String, Object?>{
          'dates': next.completedDates,
          'notes': next.notesByDate,
          'deeds_by_date': next.deedsByDate,
          'water_drops': next.waterDrops,
          'harvested_offset': next.harvestedPointsOffset,
          'harvested_trees':
              next.harvestedTrees.map((HarvestedOliveTree t) => t.toJson()).toList(),
          'rewarded_keys': next.rewardedEventKeys,
          'recent_rewards': next.recentRewards,
          'friday_salawat': next.fridaySalawatCount,
          'friday_salawat_date': next.fridaySalawatDate,
        }),
      );
    } catch (_) {}
  }

  /// Kıssa, Akademi veya Oyun tamamlandığında İyilik Bahçesi'ne su damlası ekler.
  Future<bool> awardWaterDrop({
    int drops = 1,
    required String reason,
    String? uniqueKey,
  }) async {
    if (drops <= 0) return false;
    await _hydrationFuture;
    if (!ref.mounted) return false;
    if (uniqueKey != null && state.rewardedEventKeys.contains(uniqueKey)) {
      return false;
    }
    final List<String> nextKeys = uniqueKey == null
        ? state.rewardedEventKeys
        : <String>[...state.rewardedEventKeys, uniqueKey];
    final List<String> nextRecent = <String>[
      '+$drops · $reason',
      ...state.recentRewards,
    ].take(8).toList();
    PlatformContentAudioService.playSuccessChimeSound();
    await _persist(
      state.copyWith(
        waterDrops: (state.waterDrops + drops).clamp(0, 999999),
        rewardedEventKeys: nextKeys,
        recentRewards: nextRecent,
        isLoaded: true,
      ),
    );
    return true;
  }

  /// Yeni bir iyilik kaydeder ve aktif zeytin ağacını 1 damla sular.
  Future<void> markTodayDone({String? note}) async {
    await _hydrationFuture;
    if (!ref.mounted) return;
    final String todayKey = formatDateKey(ref.read(clockProvider)());
    final List<String> nextDates = List<String>.from(state.completedDates);
    final bool isNewToday = !nextDates.contains(todayKey);
    if (isNewToday) {
      nextDates.add(todayKey);
    }
    final Map<String, String> nextNotes =
        Map<String, String>.from(state.notesByDate);
    final Map<String, List<String>> nextDeedsByDate =
        <String, List<String>>{
      for (final MapEntry<String, List<String>> e in state.deedsByDate.entries)
        e.key: List<String>.from(e.value),
    };
    final String cleanNote = note?.trim() ?? '';
    if (cleanNote.isNotEmpty) {
      nextNotes[todayKey] = cleanNote;
      final List<String> dayList = nextDeedsByDate[todayKey] ?? <String>[];
      dayList.remove(cleanNote);
      dayList.insert(0, cleanNote);
      nextDeedsByDate[todayKey] = dayList.take(12).toList();
    }
    final List<String> nextRecent = cleanNote.isEmpty
        ? state.recentRewards
        : <String>['+1 · $cleanNote', ...state.recentRewards].take(8).toList();
    PlatformContentAudioService.playSuccessChimeSound();
    await _persist(
      state.copyWith(
        completedDates: nextDates,
        notesByDate: nextNotes,
        deedsByDate: nextDeedsByDate,
        waterDrops: (state.waterDrops + 1).clamp(0, 999999),
        recentRewards: nextRecent,
        isLoaded: true,
      ),
    );
  }

  /// Meyveli evreye (7. evre) ulaşan zeytin ağacını koleksiyona ekler ve yeni fidan diker.
  Future<bool> harvestAndPlantNew() async {
    await _hydrationFuture;
    if (!ref.mounted) return false;
    if (!state.canHarvestTree) return false;
    final String todayKey = formatDateKey(ref.read(clockProvider)());
    final int spent = state.activeTreePoints;
    final HarvestedOliveTree entry = HarvestedOliveTree(
      id: 'olive_${state.harvestedTrees.length + 1}_${todayKey.replaceAll('-', '')}',
      completedDate: todayKey,
      pointsSpent: spent,
    );
    PlatformContentAudioService.playSuccessChimeSound();
    await _persist(
      state.copyWith(
        harvestedPointsOffset: state.totalGrowthPoints,
        harvestedTrees: <HarvestedOliveTree>[entry, ...state.harvestedTrees],
        recentRewards: <String>[
          'Zeytin #${state.harvestedTrees.length + 1} bahçeye eklendi',
          ...state.recentRewards,
        ].take(8).toList(),
        isLoaded: true,
      ),
    );
    return true;
  }

  Future<void> incrementFridaySalawat() async {
    final String todayKey = formatDateKey(ref.read(clockProvider)());
    final int current =
        state.fridaySalawatDate == todayKey ? state.fridaySalawatCount : 0;
    await _persist(
      state.copyWith(
        fridaySalawatCount: current + 1,
        fridaySalawatDate: todayKey,
        isLoaded: true,
      ),
    );
  }
}

final goodnessGardenProvider =
    NotifierProvider<GoodnessGardenController, GoodnessGardenState>(
  GoodnessGardenController.new,
);

/// 7 Aşamalı Şeffaf 3D Zeytin Ağacı bileşeni (`stage_1.webp` .. `stage_7.webp`).
/// Eski 2D CustomPainter çiziminin yerini alır; yumuşak crossfade ve nefes ölçeği uygular.
class GoodnessFlowerWidget extends StatelessWidget {
  const GoodnessFlowerWidget({
    super.key,
    this.stage,
    this.oliveStage,
    this.size = 128,
    this.petalsFilled = 0,
    this.breathScale = 1.0,
    this.shimmerOpacity = 0.0,
  });

  final FlowerGrowthStage? stage;
  final OliveGrowthStage? oliveStage;
  final double size;
  final int petalsFilled;
  final double breathScale;
  final double shimmerOpacity;

  OliveGrowthStage get _resolvedStage {
    if (oliveStage != null) return oliveStage!;
    if (stage != null) return OliveGrowthStage.fromLegacyStage(stage!);
    return OliveGrowthStage.seed;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final OliveGrowthStage resolved = _resolvedStage;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Yumuşak adaçayı ortam ışığı ve saksı gölgesi
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(0, 0.25),
                  radius: 0.62,
                  colors: <Color>[
                    AppColors.sagePrimary.withValues(
                      alpha: (isDark ? 0.22 : 0.16) + shimmerOpacity * 0.24,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Saksı altı yumuşak temas gölgesi
          Positioned(
            bottom: size * 0.04,
            child: Container(
              width: size * 0.46,
              height: size * 0.09,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.12),
              ),
            ),
          ),
          // 3D şeffaf WebP zeytin ağacı (yumuşak crossfade + nefes/parıltı)
          Transform.scale(
            scale: breathScale,
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: Image.asset(
                resolved.assetPath,
                key: ValueKey<String>(resolved.assetPath),
                width: size,
                height: size,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.park_rounded,
                  size: size * 0.55,
                  color: AppColors.sagePrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
