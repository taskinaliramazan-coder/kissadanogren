import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/time/clock_provider.dart';
import '../prayer_times/prayer_times_models.dart' show formatDateKey;

/// Yeşeren Sadaka & İyilik Çiçeği 4 büyüme aşaması.
enum FlowerGrowthStage {
  seed('Tohum', 0),
  sprout('Filiz', 1),
  bud('Tomurcuk', 2),
  bloom('Açan Çiçek', 3);

  const FlowerGrowthStage(this.label, this.stepIndex);
  final String label;
  final int stepIndex;

  static FlowerGrowthStage fromTotalDeeds(int totalDeeds) {
    if (totalDeeds <= 0) return FlowerGrowthStage.seed;
    final int mod = totalDeeds % 4;
    if (mod == 1) return FlowerGrowthStage.sprout;
    if (mod == 2) return FlowerGrowthStage.bud;
    if (mod == 3) return FlowerGrowthStage.bud;
    return FlowerGrowthStage.bloom;
  }
}

/// Günlük hızlı iyilik niyet önerileri (tek dokunuşla çiçeğe yaprak ekler).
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
    this.fridaySalawatCount = 0,
    this.fridaySalawatDate = '',
    this.isLoaded = false,
  });

  final List<String> completedDates;
  final Map<String, String> notesByDate;
  final int fridaySalawatCount;
  final String fridaySalawatDate;
  final bool isLoaded;

  int get totalDeeds => completedDates.length;
  int get bloomedFlowersCount => totalDeeds ~/ 4;
  int get petalsInCurrentCycle => totalDeeds == 0
      ? 0
      : (totalDeeds % 4 == 0 ? 4 : totalDeeds % 4);
  FlowerGrowthStage get currentStage =>
      FlowerGrowthStage.fromTotalDeeds(totalDeeds);

  bool isCompletedOn(String dateKey) => completedDates.contains(dateKey);

  GoodnessGardenState copyWith({
    List<String>? completedDates,
    Map<String, String>? notesByDate,
    int? fridaySalawatCount,
    String? fridaySalawatDate,
    bool? isLoaded,
  }) {
    return GoodnessGardenState(
      completedDates: completedDates ?? this.completedDates,
      notesByDate: notesByDate ?? this.notesByDate,
      fridaySalawatCount: fridaySalawatCount ?? this.fridaySalawatCount,
      fridaySalawatDate: fridaySalawatDate ?? this.fridaySalawatDate,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class GoodnessGardenController extends Notifier<GoodnessGardenState> {
  static const String prefKey = 'goodness_garden_v1';

  @override
  GoodnessGardenState build() {
    Future<void>.microtask(_hydrate);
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
          state = GoodnessGardenState(
            completedDates: dates,
            notesByDate: notes,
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
          'friday_salawat': next.fridaySalawatCount,
          'friday_salawat_date': next.fridaySalawatDate,
        }),
      );
    } catch (_) {}
  }

  Future<void> markTodayDone({String? note}) async {
    final String todayKey = formatDateKey(ref.read(clockProvider)());
    final List<String> nextDates = List<String>.from(state.completedDates);
    if (!nextDates.contains(todayKey)) {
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

/// İnovatif Botanik & Selçuklu Tezhipli İyilik Çiçeği çizicisi:
/// Katmanlı ışık halesi, kavisli botanik gövde, damarlı yapraklar,
/// çift katmanlı lale-lotus taç yaprakları ve 8 köşeli altın polen kalbi.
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
    final double targetBloom = switch (stage) {
      FlowerGrowthStage.seed => 0.15,
      FlowerGrowthStage.sprout => 0.45,
      FlowerGrowthStage.bud => 0.72,
      FlowerGrowthStage.bloom => 1.0,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: targetBloom),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (BuildContext context, double bloomProgress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _BotanicalGoodnessFlowerPainter(
              stage: stage,
              bloomProgress: bloomProgress.clamp(0.0, 1.0),
              petalsFilled: petalsFilled,
              stemColor: AppColors.accentQibla.foreground(brightness),
              leafLight: isDark
                  ? const Color(0xFF4B8E68)
                  : const Color(0xFF5D9E77),
              outerPetal: AppColors.accentBlossom.foreground(brightness),
              innerPetal: isDark
                  ? AppColors.dawnCopperDark
                  : const Color(0xFFE07A5F),
              goldColor: isDark ? AppColors.matteBrassDark : AppColors.matteBrass,
              auraColor: AppColors.accentBlossom.tint(brightness),
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

class _BotanicalGoodnessFlowerPainter extends CustomPainter {
  const _BotanicalGoodnessFlowerPainter({
    required this.stage,
    required this.bloomProgress,
    required this.petalsFilled,
    required this.stemColor,
    required this.leafLight,
    required this.outerPetal,
    required this.innerPetal,
    required this.goldColor,
    required this.auraColor,
    required this.isDark,
  });

  final FlowerGrowthStage stage;
  final double bloomProgress;
  final int petalsFilled;
  final Color stemColor;
  final Color leafLight;
  final Color outerPetal;
  final Color innerPetal;
  final Color goldColor;
  final Color auraColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset haloCenter = Offset(w * 0.5, h * 0.44);

    // 1) Yumuşak atmosferik ışık halesi ve dairesel botanik madalyon
    final Paint haloPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          goldColor.withValues(alpha: isDark ? 0.24 : 0.28),
          auraColor.withValues(alpha: isDark ? 0.25 : 0.72),
          auraColor.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.58, 1.0],
      ).createShader(Rect.fromCircle(center: haloCenter, radius: w * 0.48));
    canvas.drawCircle(haloCenter, w * 0.48, haloPaint);

    // İnce altın halka ve 4 aşama çentikleri
    canvas.drawCircle(
      haloCenter,
      w * 0.44,
      Paint()
        ..color = goldColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 2) Organik toprak tepesi
    final Path mound = Path()
      ..moveTo(w * 0.20, h * 0.86)
      ..quadraticBezierTo(w * 0.50, h * 0.74, w * 0.80, h * 0.86)
      ..close();
    canvas.drawPath(
      mound,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            goldColor.withValues(alpha: 0.48),
            stemColor.withValues(alpha: 0.30),
          ],
        ).createShader(Rect.fromLTWH(w * 0.20, h * 0.74, w * 0.60, h * 0.14)),
    );

    // 3) Tohum aşaması: ışık saçan altın tohum + filiz ışınları
    if (stage == FlowerGrowthStage.seed) {
      final Offset seedPos = Offset(w * 0.50, h * 0.72);
      // Işınlar
      final Paint rayPaint = Paint()
        ..color = goldColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 5; i++) {
        final double a = -math.pi * 0.82 + i * (math.pi * 0.64 / 4);
        canvas.drawLine(
          Offset(seedPos.dx + math.cos(a) * w * 0.15,
              seedPos.dy + math.sin(a) * h * 0.15),
          Offset(seedPos.dx + math.cos(a) * w * 0.25,
              seedPos.dy + math.sin(a) * h * 0.25),
          rayPaint,
        );
      }
      final Path seedPath = Path()
        ..moveTo(seedPos.dx, seedPos.dy - h * 0.12)
        ..quadraticBezierTo(
            seedPos.dx + w * 0.13, seedPos.dy, seedPos.dx, seedPos.dy + h * 0.10)
        ..quadraticBezierTo(
            seedPos.dx - w * 0.13, seedPos.dy, seedPos.dx, seedPos.dy - h * 0.12);
      canvas.drawPath(
        seedPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.matteBrassDark, innerPetal],
          ).createShader(
              Rect.fromCircle(center: seedPos, radius: w * 0.14)),
      );
      return;
    }

    // 4) Zarif S-kavisli botanik gövde
    final double stemTopY = switch (stage) {
      FlowerGrowthStage.sprout => h * 0.50,
      FlowerGrowthStage.bud => h * 0.37,
      FlowerGrowthStage.bloom => h * 0.42,
      FlowerGrowthStage.seed => h * 0.72,
    };
    final Path stem = Path()
      ..moveTo(w * 0.50, h * 0.82)
      ..quadraticBezierTo(w * 0.46, h * 0.64, w * 0.50, stemTopY);
    canvas.drawPath(
      stem,
      Paint()
        ..color = stemColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // 5) Katmanlı damarlı yapraklar
    _drawLeaf(
      canvas,
      origin: Offset(w * 0.49, h * 0.68),
      tip: Offset(w * 0.23, h * 0.53),
      ctrl1: Offset(w * 0.31, h * 0.68),
      ctrl2: Offset(w * 0.38, h * 0.52),
    );
    _drawLeaf(
      canvas,
      origin: Offset(w * 0.50, h * 0.63),
      tip: Offset(w * 0.77, h * 0.49),
      ctrl1: Offset(w * 0.68, h * 0.63),
      ctrl2: Offset(w * 0.61, h * 0.48),
    );

    if (stage == FlowerGrowthStage.sprout) {
      // Filiz üstünde parlak çiğ damlaları
      canvas.drawCircle(
        Offset(w * 0.50, stemTopY - 2),
        w * 0.055,
        Paint()..color = goldColor,
      );
      canvas.drawCircle(
        Offset(w * 0.50 - 2, stemTopY - 4),
        w * 0.02,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
      return;
    }

    // 6) Tomurcuk: Selçuklu lale goncası (gül-mercan + altın parıltı)
    if (stage == FlowerGrowthStage.bud) {
      final Offset c = Offset(w * 0.50, stemTopY - h * 0.03);
      _drawSculptedPetal(canvas, c, 0, w * 0.14, h * 0.24, outerPetal, innerPetal);
      _drawSculptedPetal(canvas, c, -0.34, w * 0.10, h * 0.20, innerPetal, goldColor);
      _drawSculptedPetal(canvas, c, 0.34, w * 0.10, h * 0.20, innerPetal, goldColor);
      // Çanak yaprakları
      canvas.drawArc(
        Rect.fromCenter(center: Offset(c.dx, c.dy + h * 0.06), width: w * 0.22, height: h * 0.14),
        0.15,
        math.pi - 0.30,
        false,
        Paint()
          ..color = stemColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      return;
    }

    // 7) Tam Açan Selçuklu Lotus-Lale Çiçeği (8 dış + 6 iç katmanlı taç yaprak + 8 köşeli altın kalp)
    final Offset flowerCenter = Offset(w * 0.50, h * 0.36);
    final double scale = 0.78 + 0.22 * bloomProgress;

    // Dış 8 taç yaprak
    for (int i = 0; i < 8; i++) {
      final double angle = (i * math.pi / 4) - math.pi / 2;
      _drawSculptedPetal(
        canvas,
        flowerCenter,
        angle,
        w * 0.115 * scale,
        w * 0.26 * scale,
        outerPetal,
        innerPetal,
      );
    }

    // İç 6 parlak taç yaprak
    for (int i = 0; i < 6; i++) {
      final double angle = (i * math.pi / 3) - math.pi / 6;
      _drawSculptedPetal(
        canvas,
        flowerCenter,
        angle,
        w * 0.082 * scale,
        w * 0.18 * scale,
        innerPetal,
        goldColor,
      );
    }

    // Altın polen kalbi ve küçük ışık zerrecikleri
    canvas.drawCircle(
      flowerCenter,
      w * 0.095 * scale,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[Colors.white, goldColor, innerPetal],
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(
            Rect.fromCircle(center: flowerCenter, radius: w * 0.10 * scale)),
    );
    // Çiçek etrafında yüzen 4 minik nur zerresi
    final Paint motePaint = Paint()..color = goldColor.withValues(alpha: 0.78);
    canvas.drawCircle(Offset(w * 0.18, h * 0.25), 2.1, motePaint);
    canvas.drawCircle(Offset(w * 0.82, h * 0.23), 2.4, motePaint);
    canvas.drawCircle(Offset(w * 0.79, h * 0.42), 1.8, motePaint);
    canvas.drawCircle(Offset(w * 0.21, h * 0.43), 1.7, motePaint);
  }

  void _drawLeaf(
    Canvas canvas, {
    required Offset origin,
    required Offset tip,
    required Offset ctrl1,
    required Offset ctrl2,
  }) {
    final Path leaf = Path()
      ..moveTo(origin.dx, origin.dy)
      ..quadraticBezierTo(ctrl1.dx, ctrl1.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(ctrl2.dx, ctrl2.dy, origin.dx, origin.dy)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[stemColor, leafLight],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ).createShader(leaf.getBounds()),
    );
    // Orta damar çizgisi
    canvas.drawLine(
      origin,
      Offset((origin.dx + tip.dx) * 0.52, (origin.dy + tip.dy) * 0.52),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..strokeWidth = 0.9,
    );
  }

  void _drawSculptedPetal(
    Canvas canvas,
    Offset center,
    double angle,
    double halfWidth,
    double length,
    Color baseColor,
    Color tipColor,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final Path petal = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        -halfWidth,
        -length * 0.35,
        -halfWidth * 0.75,
        -length * 0.80,
        0,
        -length,
      )
      ..cubicTo(
        halfWidth * 0.75,
        -length * 0.80,
        halfWidth,
        -length * 0.35,
        0,
        0,
      )
      ..close();
    canvas.drawPath(
      petal,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[baseColor, tipColor],
        ).createShader(Rect.fromLTWH(-halfWidth, -length, halfWidth * 2, length)),
    );
    canvas.drawPath(
      petal,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BotanicalGoodnessFlowerPainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.bloomProgress != bloomProgress ||
      oldDelegate.petalsFilled != petalsFilled ||
      oldDelegate.isDark != isDark;
}
