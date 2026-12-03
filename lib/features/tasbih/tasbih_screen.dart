import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'tasbih_controller.dart';
import 'tasbih_models.dart';

/// Sesli / Titreşimli / Sessiz çalışma modlu, anlık Drift kalıcılıklı Dijital Zikirmatik ekranı.
class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key, this.embedded = false});

  final bool embedded;

  Future<void> _openCreateDialog(BuildContext context, WidgetRef ref) async {
    final (String, int)? result = await showDialog<(String, int)>(
      context: context,
      builder: (BuildContext dialogContext) {
        return const _CreateCustomTasbihDialog();
      },
    );

    if (result != null) {
      await ref.read(tasbihControllerProvider.notifier).createCustomSession(
            title: result.$1,
            targetCount: result.$2,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TasbihState state = ref.watch(tasbihControllerProvider);
    final TasbihController controller =
        ref.read(tasbihControllerProvider.notifier);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TasbihSession? active = state.activeSession;

    final Widget content = state.isLoading && active == null
        ? Center(
            child: Text(
              'Zikirmatik hazırlanıyor...',
              style: theme.textTheme.bodyMedium,
            ),
          )
        : active == null
            ? const Center(child: Text('Zikir oturumu bulunamadı.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  // Zikir seçici şeridi + yeni zikir butonu
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.sessions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (BuildContext context, int index) {
                              final TasbihSession session =
                                  state.sessions[index];
                              final bool selected = session.id == active.id;
                              return ChoiceChip(
                                key: ValueKey<String>(
                                  'tasbih_chip_${session.id}',
                                ),
                                label: Text(session.title),
                                selected: selected,
                                onSelected: (_) =>
                                    controller.selectSession(session.id),
                              );
                            },
                          ),
                        ),
                      ),
                      if (embedded) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          key: const ValueKey<String>(
                            'tasbih_add_custom_button',
                          ),
                          tooltip: 'Özel Zikir Ekle',
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          onPressed: () => _openCreateDialog(context, ref),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),

                    // Çalışma Modu (Sesli / Titreşimli / Sessiz)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Geri Bildirim Modu',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<TasbihFeedbackMode>(
                                key: const ValueKey<String>(
                                  'tasbih_feedback_mode_segmented',
                                ),
                                showSelectedIcon: false,
                                segments: const <ButtonSegment<
                                    TasbihFeedbackMode>>[
                                  ButtonSegment<TasbihFeedbackMode>(
                                    value: TasbihFeedbackMode.sound,
                                    label: Text(
                                      'Sesli',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    icon: Icon(
                                      Icons.volume_up_outlined,
                                      size: 17,
                                    ),
                                  ),
                                  ButtonSegment<TasbihFeedbackMode>(
                                    value: TasbihFeedbackMode.haptic,
                                    label: Text(
                                      'Titreşimli',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    icon: Icon(
                                      Icons.vibration_rounded,
                                      size: 17,
                                    ),
                                  ),
                                  ButtonSegment<TasbihFeedbackMode>(
                                    value: TasbihFeedbackMode.silent,
                                    label: Text(
                                      'Sessiz',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    icon: Icon(
                                      Icons.volume_off_outlined,
                                      size: 17,
                                    ),
                                  ),
                                ],
                                selected: <TasbihFeedbackMode>{
                                  state.feedbackMode,
                                },
                                onSelectionChanged:
                                    (Set<TasbihFeedbackMode> selected) {
                                  controller.setFeedbackMode(selected.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Ana dokunmatik sayaç halkası
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            Text(
                              active.title,
                              key: const ValueKey<String>('tasbih_active_title'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              state.targetJustCompleted
                                  ? 'Hedef tamamlandı! Devam etmek için dokunun.'
                                  : 'Hedef: ${active.targetCount} • Toplam: ${active.totalCount}',
                              key: const ValueKey<String>('tasbih_status_text'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: state.targetJustCompleted
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                                fontWeight: state.targetJustCompleted
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Semantics(
                              button: true,
                              label:
                                  '${active.title} sayacı, mevcut ${active.currentCount}, hedef ${active.targetCount}. Artırmak için dokunun.',
                              child: InkWell(
                                key: const ValueKey<String>(
                                  'tasbih_increment_button',
                                ),
                                onTap: controller.increment,
                                customBorder: const CircleBorder(),
                                child: SizedBox(
                                  width: 232,
                                  height: 232,
                                  child: CustomPaint(
                                    painter: _TasbihRingPainter(
                                      progress: state.progress,
                                      trackColor: scheme.surfaceContainerHigh,
                                      progressColor: scheme.primary,
                                      borderColor: scheme.outline,
                                      completed: state.targetJustCompleted,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${active.currentCount}',
                                            key: const ValueKey<String>(
                                              'tasbih_current_count',
                                            ),
                                            style: theme.textTheme.displaySmall
                                                ?.copyWith(
                                              fontSize: 54,
                                              fontFeatures: const <FontFeature>[
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '/ ${active.targetCount}',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontFeatures: const <FontFeature>[
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Dokun',
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: scheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'tasbih_decrement_button',
                                  ),
                                  onPressed: active.currentCount > 0
                                      ? controller.decrement
                                      : null,
                                  icon: const Icon(Icons.remove_rounded),
                                  label: const Text('Geri Al'),
                                ),
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'tasbih_reset_button',
                                  ),
                                  onPressed: active.currentCount > 0 ||
                                          active.totalCount > 0
                                      ? () => controller.resetCurrent()
                                      : null,
                                  icon: const Icon(Icons.restart_alt_rounded),
                                  label: const Text('Sıfırla'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Hızlı hedef & istatistik kartı
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Hızlı Hedef Seçimi',
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  'Tamamlanan Tur: ${state.completedCycles}',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final int target in kTasbihQuickTargets)
                                  ChoiceChip(
                                    key: ValueKey<String>(
                                      'tasbih_target_$target',
                                    ),
                                    label: Text('$target'),
                                    selected: active.targetCount == target,
                                    onSelected: (_) =>
                                        controller.setTargetCount(target),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );

    if (embedded) return content;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dijital Zikirmatik'),
        actions: [
          IconButton(
            key: const ValueKey<String>('tasbih_add_custom_button'),
            tooltip: 'Özel Zikir Ekle',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _openCreateDialog(context, ref),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: content,
    );
  }
}

class _TasbihRingPainter extends CustomPainter {
  const _TasbihRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.borderColor,
    required this.completed,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color borderColor;
  final bool completed;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 12;

    // Hafif iç dolgu
    final Paint fillPaint = Paint()
      ..color = completed
          ? AppColors.mintGreen.withValues(alpha: 0.24)
          : trackColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - 8, fillPaint);

    // Dış halka yolu
    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    // İlerleme yayı
    if (progress > 0) {
      final Paint arcPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }

    // İnce dış çerçeve
    final Paint outlinePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius + 9, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _TasbihRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.completed != completed ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _CreateCustomTasbihDialog extends StatefulWidget {
  const _CreateCustomTasbihDialog();

  @override
  State<_CreateCustomTasbihDialog> createState() =>
      _CreateCustomTasbihDialogState();
}

class _CreateCustomTasbihDialogState extends State<_CreateCustomTasbihDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _targetCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _targetCtrl = TextEditingController(text: '33');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Özel Zikir Ekle'),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey<String>('tasbih_custom_title_field'),
                controller: _titleCtrl,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Zikir Adı',
                  hintText: 'ör. Salavat-ı Şerife',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey<String>('tasbih_custom_target_field'),
                controller: _targetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Hedef Sayısı',
                  hintText: '33, 99, 100...',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const ValueKey<String>('tasbih_custom_save_button'),
          onPressed: () {
            final String title = _titleCtrl.text.trim();
            final int target = int.tryParse(_targetCtrl.text.trim()) ?? 33;
            if (title.isEmpty) return;
            Navigator.of(context).pop((title, target));
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
