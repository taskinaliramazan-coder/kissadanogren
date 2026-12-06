import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

/// Zarif vektör Yeşeren Sadaka & İyilik Çiçeği çizicisi:
/// Tohum → Filiz → Tomurcuk → Açan Çiçek.
class GoodnessFlowerWidget extends StatelessWidget {
  const GoodnessFlowerWidget({
    super.key,
    required this.stage,
    this.size = 64,
  });

  final FlowerGrowthStage stage;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoodnessFlowerPainter(
          stage: stage,
          stemColor: isDark ? AppColors.darkAccent : AppColors.seljukTeal,
          petalColor: isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper,
          brassColor: isDark ? AppColors.matteBrassDark : AppColors.matteBrass,
        ),
      ),
    );
  }
}

class _GoodnessFlowerPainter extends CustomPainter {
  const _GoodnessFlowerPainter({
    required this.stage,
    required this.stemColor,
    required this.petalColor,
    required this.brassColor,
  });

  final FlowerGrowthStage stage;
  final Color stemColor;
  final Color petalColor;
  final Color brassColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint soilPaint = Paint()
      ..color = brassColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final Paint stemPaint = Paint()
      ..color = stemColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final Paint fillStem = Paint()..color = stemColor.withValues(alpha: 0.25);
    final Paint petalPaint = Paint()..color = petalColor;
    final Paint brassFill = Paint()..color = brassColor;

    // Toprak yay çizgisi
    canvas.drawLine(
      Offset(w * 0.22, h * 0.84),
      Offset(w * 0.78, h * 0.84),
      soilPaint,
    );

    if (stage == FlowerGrowthStage.seed) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.74),
          width: w * 0.22,
          height: h * 0.14,
        ),
        brassFill,
      );
      return;
    }

    // Gövde
    final double stemTop = switch (stage) {
      FlowerGrowthStage.sprout => h * 0.52,
      FlowerGrowthStage.bud => h * 0.36,
      FlowerGrowthStage.bloom => h * 0.34,
      FlowerGrowthStage.seed => h * 0.74,
    };
    canvas.drawLine(Offset(w * 0.5, h * 0.84), Offset(w * 0.5, stemTop), stemPaint);

    // İki zarif yaprak
    final Path leftLeaf = Path()
      ..moveTo(w * 0.5, h * 0.68)
      ..quadraticBezierTo(w * 0.26, h * 0.60, w * 0.30, h * 0.48)
      ..quadraticBezierTo(w * 0.44, h * 0.54, w * 0.5, h * 0.68);
    final Path rightLeaf = Path()
      ..moveTo(w * 0.5, h * 0.64)
      ..quadraticBezierTo(w * 0.74, h * 0.56, w * 0.70, h * 0.44)
      ..quadraticBezierTo(w * 0.56, h * 0.50, w * 0.5, h * 0.64);
    canvas.drawPath(leftLeaf, fillStem);
    canvas.drawPath(leftLeaf, stemPaint);
    canvas.drawPath(rightLeaf, fillStem);
    canvas.drawPath(rightLeaf, stemPaint);

    if (stage == FlowerGrowthStage.bud) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.5, stemTop - 4),
          width: w * 0.20,
          height: h * 0.22,
        ),
        petalPaint,
      );
      return;
    }

    if (stage == FlowerGrowthStage.bloom) {
      final Offset center = Offset(w * 0.5, stemTop - 2);
      for (int i = 0; i < 6; i++) {
        final double angle = i * (math.pi / 3);
        final Offset p = Offset(
          center.dx + math.cos(angle) * w * 0.14,
          center.dy + math.sin(angle) * h * 0.14,
        );
        canvas.drawCircle(p, w * 0.095, petalPaint);
      }
      canvas.drawCircle(center, w * 0.08, brassFill);
    }
  }

  @override
  bool shouldRepaint(covariant _GoodnessFlowerPainter oldDelegate) =>
      oldDelegate.stage != stage;
}
