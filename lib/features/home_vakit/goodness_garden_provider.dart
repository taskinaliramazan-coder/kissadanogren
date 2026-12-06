import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/time/clock_provider.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;

/// İyilik Bahçesi 4 görsel büyüme aşaması:
/// Tohum -> Filiz -> Yapraklı Fidan -> Çiçek Açan Ağaç.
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

/// Günlük hızlı iyilik niyet önerileri (tek dokunuşla bahçeyi sular).
const List<String> kQuickGoodnessDeeds = <String>[
  'Tebessüm ettim',
  'Gönülden dua ettim',
  'Sadaka / ikram verdim',
  'Bir büyüğümü aradım',
  'Kuşlara / canlara su bıraktım',
  'Bir gönül aldım',
];

@immutable
class GoodnessGardenState {
  const GoodnessGardenState({
    this.completedDates = const <String>[],
    this.notesByDate = const <String, String>{},
    this.waterDrops = 0,
    this.rewardedEventKeys = const <String>[],
    this.recentRewards = const <String>[],
    this.fridaySalawatCount = 0,
    this.fridaySalawatDate = '',
    this.isLoaded = false,
  });

  final List<String> completedDates;
  final Map<String, String> notesByDate;
  final int waterDrops;
  final List<String> rewardedEventKeys;
  final List<String> recentRewards;
  final int fridaySalawatCount;
  final String fridaySalawatDate;
  final bool isLoaded;

  int get totalDeeds => completedDates.length;

  /// Günlük iyilikler + modüllerden kazanılan su damlalarının toplam büyüme puanı.
  int get totalGrowthPoints => totalDeeds + waterDrops;

  int get bloomedFlowersCount => totalGrowthPoints ~/ 4;

  int get petalsInCurrentCycle => totalGrowthPoints == 0
      ? 0
      : (totalGrowthPoints % 4 == 0 ? 4 : totalGrowthPoints % 4);

  FlowerGrowthStage get currentStage =>
      FlowerGrowthStage.fromTotalDeeds(totalGrowthPoints);

  bool isCompletedOn(String dateKey) => completedDates.contains(dateKey);

  GoodnessGardenState copyWith({
    List<String>? completedDates,
    Map<String, String>? notesByDate,
    int? waterDrops,
    List<String>? rewardedEventKeys,
    List<String>? recentRewards,
    int? fridaySalawatCount,
    String? fridaySalawatDate,
    bool? isLoaded,
  }) {
    return GoodnessGardenState(
      completedDates: completedDates ?? this.completedDates,
      notesByDate: notesByDate ?? this.notesByDate,
      waterDrops: waterDrops ?? this.waterDrops,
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
          state = GoodnessGardenState(
            completedDates: dates,
            notesByDate: notes,
            waterDrops: ((decoded['water_drops'] as num?)?.toInt() ?? 0)
                .clamp(0, 999999),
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
          'water_drops': next.waterDrops,
          'rewarded_keys': next.rewardedEventKeys,
          'recent_rewards': next.recentRewards,
          'friday_salawat': next.fridaySalawatCount,
          'friday_salawat_date': next.fridaySalawatDate,
        }),
      );
    } catch (_) {}
  }

  /// Kıssa, Akademi veya Oyun tamamlandığında İyilik Bahçesi'ne otomatik su damlası ekler.
  /// `uniqueKey` verilirse aynı ders/kıssa tekrar tekrar puan vermez; gerçekten eklendiyse `true` döner.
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
    if (note != null && note.trim().isNotEmpty) {
      nextNotes[todayKey] = note.trim();
    }
    PlatformContentAudioService.playSuccessChimeSound();
    await _persist(
      state.copyWith(
        completedDates: nextDates,
        notesByDate: nextNotes,
        waterDrops: isNewToday ? state.waterDrops + 1 : state.waterDrops,
        isLoaded: true,
      ),
    );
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

/// 4 Aşamalı Botanik İyilik Ağacı / Çiçeği çizicisi:
/// `seed` (Tohum) -> `sprout` (Filiz) -> `bud` (Yapraklı Fidan) -> `bloom` (Çiçek Açan Ağaç).
class GoodnessFlowerWidget extends StatelessWidget {
  const GoodnessFlowerWidget({
    super.key,
    required this.stage,
    this.size = 86,
    this.petalsFilled = 0,
  });

  final FlowerGrowthStage stage;
  final double size;
  final int petalsFilled;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final double targetProgress = switch (stage) {
      FlowerGrowthStage.seed => 0.22,
      FlowerGrowthStage.sprout => 0.48,
      FlowerGrowthStage.bud => 0.76,
      FlowerGrowthStage.bloom => 1.0,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: targetProgress),
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _BotanicalGardenTreePainter(
              stage: stage,
              progress: progress.clamp(0.0, 1.0),
              petalsFilled: petalsFilled,
              trunkColor: isDark
                  ? const Color(0xFF9C7B56)
                  : const Color(0xFF6B4F35),
              foliageDark: isDark
                  ? AppColors.aegeanPetrolDark
                  : AppColors.aegeanPetrol,
              foliageLight: isDark
                  ? AppColors.successDark
                  : AppColors.success,
              blossomColor: AppColors.accentBlossom.foreground(brightness),
              goldColor:
                  isDark ? AppColors.matteBrassDark : AppColors.matteBrass,
              auraColor: AppColors.accentQuran.tint(brightness),
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

class _BotanicalGardenTreePainter extends CustomPainter {
  const _BotanicalGardenTreePainter({
    required this.stage,
    required this.progress,
    required this.petalsFilled,
    required this.trunkColor,
    required this.foliageDark,
    required this.foliageLight,
    required this.blossomColor,
    required this.goldColor,
    required this.auraColor,
    required this.isDark,
  });

  final FlowerGrowthStage stage;
  final double progress;
  final int petalsFilled;
  final Color trunkColor;
  final Color foliageDark;
  final Color foliageLight;
  final Color blossomColor;
  final Color goldColor;
  final Color auraColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w * 0.5, h * 0.48);

    // 1) Dairesel madalyon ve ince pirinç çerçeve
    canvas.drawCircle(
      center,
      w * 0.47,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            goldColor.withValues(alpha: isDark ? 0.18 : 0.22),
            auraColor.withValues(alpha: isDark ? 0.35 : 0.78),
            auraColor.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.65, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: w * 0.47)),
    );
    canvas.drawCircle(
      center,
      w * 0.44,
      Paint()
        ..color = goldColor.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // 2) Toprak tepesi
    final double groundY = h * 0.84;
    final Path mound = Path()
      ..moveTo(w * 0.19, groundY)
      ..quadraticBezierTo(w * 0.50, h * 0.72, w * 0.81, groundY)
      ..close();
    canvas.drawPath(
      mound,
      Paint()
        ..color = isDark ? const Color(0xFF3A2D24) : const Color(0xFF7D6249),
    );

    final double soilTopY = h * 0.77;

    if (stage == FlowerGrowthStage.seed) {
      // TOHUM: Toprakta altın ışıklı tohum + küçük su damlası
      final double s = 0.7 + 0.3 * (progress / 0.22).clamp(0.0, 1.0);
      final Rect seedRect = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.72),
        width: w * 0.18 * s,
        height: h * 0.14 * s,
      );
      canvas.drawOval(seedRect, Paint()..color = goldColor);
      canvas.drawOval(
        seedRect,
        Paint()
          ..color = trunkColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _drawWaterDrop(canvas, Offset(w * 0.50, h * 0.47), w * 0.085);
      return;
    }

    if (stage == FlowerGrowthStage.sprout) {
      // FİLİZ: Narin kavisli gövde + 2 taze yaprak
      final double t = (progress / 0.48).clamp(0.0, 1.0);
      final double topY = soilTopY - h * 0.30 * t;
      final Path stem = Path()
        ..moveTo(w * 0.50, soilTopY + 2)
        ..quadraticBezierTo(w * 0.47, (soilTopY + topY) / 2, w * 0.50, topY);
      canvas.drawPath(
        stem,
        Paint()
          ..color = foliageDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.042
          ..strokeCap = StrokeCap.round,
      );
      _drawLeaf(
        canvas,
        Offset(w * 0.50, topY + 2),
        w * 0.20 * t,
        -math.pi * 0.78,
        foliageLight,
      );
      _drawLeaf(
        canvas,
        Offset(w * 0.50, topY + 2),
        w * 0.20 * t,
        -math.pi * 0.22,
        foliageDark,
      );
      return;
    }

    if (stage == FlowerGrowthStage.bud) {
      // YAPRAKLI FİDAN: Genç gövde, iki yan dal, 5 yaprak + açmaya hazır tomurcuklar
      final double t = (progress / 0.76).clamp(0.0, 1.0);
      final double topY = soilTopY - h * 0.44 * t;
      final Paint trunkPaint = Paint()
        ..color = trunkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.056
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(w * 0.50, soilTopY + 3), Offset(w * 0.50, topY + h * 0.08), trunkPaint);

      final Paint branchPaint = Paint()
        ..color = trunkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.50, h * 0.56),
        Offset(w * 0.34, h * 0.45),
        branchPaint,
      );
      canvas.drawLine(
        Offset(w * 0.50, h * 0.52),
        Offset(w * 0.66, h * 0.42),
        branchPaint,
      );

      _drawLeaf(canvas, Offset(w * 0.34, h * 0.45), w * 0.19 * t, -math.pi * 0.85, foliageLight);
      _drawLeaf(canvas, Offset(w * 0.36, h * 0.47), w * 0.14 * t, -math.pi * 0.45, foliageDark);
      _drawLeaf(canvas, Offset(w * 0.66, h * 0.42), w * 0.19 * t, -math.pi * 0.15, foliageLight);
      _drawLeaf(canvas, Offset(w * 0.64, h * 0.44), w * 0.14 * t, -math.pi * 0.55, foliageDark);
      _drawLeaf(canvas, Offset(w * 0.50, topY + h * 0.08), w * 0.21 * t, -math.pi * 0.5, foliageDark);

      // Küçük pembe/altın tomurcuklar
      if (petalsFilled >= 3) {
        canvas.drawCircle(Offset(w * 0.50, topY + h * 0.02), w * 0.045 * t, Paint()..color = blossomColor);
        canvas.drawCircle(Offset(w * 0.34, h * 0.41), w * 0.032 * t, Paint()..color = goldColor);
      }
      return;
    }

    // ÇİÇEK AÇAN AĞAÇ: Güçlü gövde, dallar, dolgun petrol-zümrüt taç ve 5 Selçuklu çiçeği
    final double t = progress.clamp(0.2, 1.0);
    final Path trunk = Path()
      ..moveTo(w * 0.44, soilTopY + 4)
      ..quadraticBezierTo(w * 0.47, h * 0.62, w * 0.47, h * 0.48)
      ..lineTo(w * 0.53, h * 0.48)
      ..quadraticBezierTo(w * 0.53, h * 0.62, w * 0.56, soilTopY + 4)
      ..close();
    canvas.drawPath(trunk, Paint()..color = trunkColor);

    // Katmanlı ağaç tacı
    final List<(Offset, double, Color)> puffs = <(Offset, double, Color)>[
      (Offset(w * 0.35, h * 0.43), w * 0.17 * t, foliageDark),
      (Offset(w * 0.65, h * 0.43), w * 0.17 * t, foliageDark),
      (Offset(w * 0.42, h * 0.30), w * 0.18 * t, foliageLight),
      (Offset(w * 0.58, h * 0.30), w * 0.18 * t, foliageLight),
      (Offset(w * 0.50, h * 0.38), w * 0.22 * t, foliageDark.withValues(alpha: 0.92)),
      (Offset(w * 0.50, h * 0.26), w * 0.16 * t, foliageLight),
    ];
    for (final (Offset c, double r, Color col) in puffs) {
      canvas.drawCircle(c, r, Paint()..color = col);
    }

    // Açmış çiçekler (Mat Pirinç kalpli 5 taçlı çiçekler)
    final List<Offset> flowers = <Offset>[
      Offset(w * 0.50, h * 0.25),
      Offset(w * 0.34, h * 0.39),
      Offset(w * 0.66, h * 0.39),
      Offset(w * 0.42, h * 0.46),
      Offset(w * 0.58, h * 0.46),
    ];
    for (final Offset fc in flowers) {
      _drawBlossom(canvas, fc, w * 0.058 * t);
    }
  }

  void _drawWaterDrop(Canvas canvas, Offset center, double r) {
    final Path drop = Path()
      ..moveTo(center.dx, center.dy - r * 1.4)
      ..quadraticBezierTo(
        center.dx + r * 1.1,
        center.dy + r * 0.1,
        center.dx,
        center.dy + r,
      )
      ..quadraticBezierTo(
        center.dx - r * 1.1,
        center.dy + r * 0.1,
        center.dx,
        center.dy - r * 1.4,
      )
      ..close();
    canvas.drawPath(
      drop,
      Paint()..color = foliageDark.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(center.dx - r * 0.22, center.dy + r * 0.15),
      r * 0.22,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
  }

  void _drawLeaf(
    Canvas canvas,
    Offset base,
    double length,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final Path leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.5, -length * 0.42, length, 0)
      ..quadraticBezierTo(length * 0.5, length * 0.42, 0, 0)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color);
    canvas.drawLine(
      Offset.zero,
      Offset(length * 0.82, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.30)
        ..strokeWidth = 0.8,
    );
    canvas.restore();
  }

  void _drawBlossom(Canvas canvas, Offset center, double r) {
    final Paint petalPaint = Paint()..color = blossomColor;
    for (int i = 0; i < 5; i++) {
      final double a = (i * 2 * math.pi) / 5 - math.pi / 2;
      final Offset p = Offset(
        center.dx + math.cos(a) * r * 0.68,
        center.dy + math.sin(a) * r * 0.68,
      );
      canvas.drawCircle(p, r * 0.52, petalPaint);
    }
    canvas.drawCircle(center, r * 0.44, Paint()..color = goldColor);
  }

  @override
  bool shouldRepaint(covariant _BotanicalGardenTreePainter oldDelegate) {
    return oldDelegate.stage != stage ||
        oldDelegate.progress != progress ||
        oldDelegate.petalsFilled != petalsFilled ||
        oldDelegate.isDark != isDark;
  }
}
