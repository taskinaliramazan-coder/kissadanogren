import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'esmaul_husna_data.dart';
import 'tasbih_controller.dart';

/// 4 Tesbih Taşı Dokusu (Şartname Bölüm 5.6).
enum BeadTextureStyle {
  seljukTeal('Çini Petrolü', Color(0xFF163C40), Color(0xFF2E6A70)),
  amberCopper('Kehribar Bakır', Color(0xFFA84D2F), Color(0xFFD97855)),
  oltuBlack('Oltu Siyahı', Color(0xFF1B2022), Color(0xFF3E4A4E)),
  naturalWood('Doğal Ahşap', Color(0xFF6B4C32), Color(0xFF9C724E));

  const BeadTextureStyle(this.label, this.baseColor, this.highlightColor);
  final String label;
  final Color baseColor;
  final Color highlightColor;
}

class _TesbihatStep {
  const _TesbihatStep({
    required this.title,
    required this.arabic,
    required this.reading,
    required this.target,
  });

  final String title;
  final String arabic;
  final String reading;
  final int target;
}

const List<_TesbihatStep> _kVoiceTesbihatSteps = <_TesbihatStep>[
  _TesbihatStep(
    title: 'Sübhanallah (33)',
    arabic: 'سُبْحَانَ اللَّهِ',
    reading: 'Sübhanallah — Allah bütün eksikliklerden münezzehtir.',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Elhamdülillah (33)',
    arabic: 'الْحَمْدُ لِلَّهِ',
    reading: 'Elhamdülillah — Bütün hamd ve övgüler Allah’a mahsustur.',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Allahu Ekber (33)',
    arabic: 'اللَّهُ أَكْبَرُ',
    reading: 'Allahu Ekber — Allah en büyüktür.',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Tevhid Duası (1)',
    arabic:
        'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
    reading:
        'Lâ ilâhe illallâhu vahdehû lâ şerîke leh, lehül mülkü ve lehül hamdü ve hüve alâ külli şey’in kadîr.',
    target: 1,
  ),
];

/// Bölüm 5.6 — 3 Üst Haplı Tesbih Merkezi:
/// 0) Dokunsal Kayan Zikir Taşları (4 taş dokusu, 33/66/99 durak taşı, tık sesi)
/// 1) Sesli Tesbihat (üst yarı ses oynatıcı + aktif satır, alt yarı eşzamanlı kayan taşlar)
/// 2) 99 Esmaül Hüsna (tek dokunuşla Zikir Taşlarına aktarım)
class TasbihHubScreen extends ConsumerStatefulWidget {
  const TasbihHubScreen({super.key});

  @override
  ConsumerState<TasbihHubScreen> createState() => _TasbihHubScreenState();
}

class _TasbihHubScreenState extends ConsumerState<TasbihHubScreen>
    with SingleTickerProviderStateMixin {
  int _section = 0; // 0: Zikir Taşları, 1: Sesli Tesbihat, 2: 99 Esma
  BeadTextureStyle _texture = BeadTextureStyle.seljukTeal;
  bool _beadClickSound = true;
  int _tesbihatIndex = 0;
  String _esmaQuery = '';
  late final AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _slideBead() async {
    _slideController.forward(from: 0);
    if (_beadClickSound) {
      PlatformContentAudioService.playBeadClickSound();
    } else {
      HapticFeedback.lightImpact();
    }
    await ref.read(tasbihControllerProvider.notifier).increment();
  }

  Future<void> _transferEsmaToBeads(EsmaItem esma) async {
    final TasbihController ctrl = ref.read(tasbihControllerProvider.notifier);
    await ctrl.createCustomSession(title: esma.turkish, targetCount: 99);
    if (!mounted) return;
    setState(() => _section = 0);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${esma.turkish} Zikir Taşlarına aktarıldı')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final TasbihState tasbih = ref.watch(tasbihControllerProvider);
    final ThemeData theme = Theme.of(context);

    return Column(
      key: const ValueKey<String>('tasbih_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('tasbih_hub_segmented'),
              showSelectedIcon: false,
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Zikir Taşları', maxLines: 1),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Sesli Tesbihat', maxLines: 1),
                  ),
                ),
                ButtonSegment<int>(
                  value: 2,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('99 Esma', maxLines: 1),
                  ),
                ),
              ],
              selected: <int>{_section},
              onSelectionChanged: (Set<int> s) =>
                  setState(() => _section = s.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_section) {
            0 => _buildBeadsTab(context, theme, tasbih),
            1 => _buildVoiceTesbihatTab(context, theme, tasbih),
            _ => _buildEsmaTab(context, theme),
          },
        ),
      ],
    );
  }

  Widget _buildBeadsTab(
    BuildContext context,
    ThemeData theme,
    TasbihState state,
  ) {
    final TasbihSession? active = state.activeSession;
    final TasbihController ctrl = ref.read(tasbihControllerProvider.notifier);
    final ColorScheme scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        // Zikir oturumu seçici
        if (state.sessions.isNotEmpty)
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.sessions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, int i) {
                final TasbihSession s = state.sessions[i];
                return ChoiceChip(
                  label: Text(s.title),
                  selected: active?.id == s.id,
                  onSelected: (_) => ctrl.selectSession(s.id),
                );
              },
            ),
          ),
        const SizedBox(height: 10),

        // 4 Taş Dokusu + Tık Sesi anahtarı
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final BeadTextureStyle style in BeadTextureStyle.values)
              ChoiceChip(
                key: ValueKey<String>('bead_texture_${style.name}'),
                visualDensity: VisualDensity.compact,
                label: Text(style.label),
                selected: _texture == style,
                onSelected: (_) => setState(() => _texture = style),
              ),
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: const Text('Tık Sesi'),
              selected: _beadClickSound,
              onSelected: (bool v) => setState(() => _beadClickSound = v),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Kayan Fiziksel Tesbih Taşları Kartı
        _SlidingBeadsPanel(
          key: const ValueKey<String>('sliding_beads_panel'),
          title: active?.title ?? 'Sübhanallah',
          currentCount: active?.currentCount ?? 0,
          targetCount: active?.targetCount ?? 33,
          totalCount: active?.totalCount ?? 0,
          texture: _texture,
          slideAnimation: _slideController,
          onTapOrSwipe: _slideBead,
          onReset: () => ctrl.resetCurrent(),
        ),
        const SizedBox(height: 10),

        // Hızlı 33 / 66 / 99 hedef seçici
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final int target in const <int>[33, 66, 99]) ...[
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: Text('$target'),
                selected: (active?.targetCount ?? 33) == target,
                onSelected: (_) {
                  if (active != null) {
                    ctrl.createCustomSession(
                      title: active.title,
                      targetCount: target,
                    );
                  }
                },
              ),
              if (target != 99) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Taşlara dokunun veya sola/aşağı kaydırın; her 33/66/99 durakta Mat Pirinç imame parlar.',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  /// Bölüm 5.6: Üst yarıda ses oynatıcı ve aktif satır, alt yarıda aynı kayan tesbih taşları sabit.
  Widget _buildVoiceTesbihatTab(
    BuildContext context,
    ThemeData theme,
    TasbihState state,
  ) {
    final AudioPlayerState audio = ref.watch(audioPlayerControllerProvider);
    final _TesbihatStep currentStep = _kVoiceTesbihatSteps[_tesbihatIndex];
    final String contentId = 'voice_tesbihat_$_tesbihatIndex';
    final bool isPlaying = audio.isPlaying(contentId);
    final TasbihSession? active = state.activeSession;

    return Padding(
      key: const ValueKey<String>('voice_tesbihat_split_view'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        children: [
          // ÜST YARI: Sesli Tesbihat oynatıcı + aktif satır
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          key: const ValueKey<String>(
                              'voice_tesbihat_play_button'),
                          onPressed: () => ref
                              .read(audioPlayerControllerProvider.notifier)
                              .togglePlay(
                                contentId: contentId,
                                fallbackText: currentStep.reading,
                                title: currentStep.title,
                                subtitle: 'Sesli Tesbihat',
                                sourceTag: 'tesbihat',
                              ),
                          icon: Icon(
                            isPlaying
                                ? Icons.stop_circle_outlined
                                : Icons.play_circle_filled_rounded,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            currentStep.title,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _tesbihatIndex =
                                (_tesbihatIndex - 1 + _kVoiceTesbihatSteps.length) %
                                    _kVoiceTesbihatSteps.length;
                          }),
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _tesbihatIndex =
                                (_tesbihatIndex + 1) % _kVoiceTesbihatSteps.length;
                          }),
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      ],
                    ),
                    const Divider(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Text(
                              currentStep.arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: AppTheme.arabicFontFamily,
                                fontSize: 24,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              currentStep.reading,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // ALT YARI: Eşzamanlı sabit kayan tesbih taşları
          _SlidingBeadsPanel(
            key: const ValueKey<String>('voice_tesbihat_sliding_beads'),
            title: currentStep.title,
            currentCount: active?.currentCount ?? 0,
            targetCount: currentStep.target,
            totalCount: active?.totalCount ?? 0,
            texture: _texture,
            slideAnimation: _slideController,
            compact: true,
            onTapOrSwipe: _slideBead,
            onReset: () =>
                ref.read(tasbihControllerProvider.notifier).resetCurrent(),
          ),
        ],
      ),
    );
  }

  Widget _buildEsmaTab(BuildContext context, ThemeData theme) {
    final String q = _esmaQuery.trim().toLowerCase();
    final List<EsmaItem> items = q.isEmpty
        ? kEsmaulHusna99
        : kEsmaulHusna99
            .where(
              (EsmaItem e) =>
                  e.turkish.toLowerCase().contains(q) ||
                  e.meaning.toLowerCase().contains(q) ||
                  e.number.toString() == q,
            )
            .toList();

    return Column(
      key: const ValueKey<String>('esma_list_tab'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (String v) => setState(() => _esmaQuery = v),
            decoration: const InputDecoration(
              isDense: true,
              hintText: '99 Esma içinde ara (ör. Rahmân, Vedûd)...',
              prefixIcon: Icon(Icons.search_rounded, size: 19),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, int i) {
              final EsmaItem esma = items[i];
              return Card(
                child: ListTile(
                  key: ValueKey<String>('esma_item_${esma.number}'),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.12),
                    child: Text(
                      '${esma.number}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(esma.turkish,
                            style: theme.textTheme.titleSmall),
                      ),
                      Text(
                        esma.arabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.arabicFontFamily,
                          fontSize: 20,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(esma.meaning, style: theme.textTheme.bodySmall),
                  trailing: IconButton(
                    key: ValueKey<String>('esma_transfer_${esma.number}'),
                    tooltip: 'Zikir Taşlarına Aktar',
                    icon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: () => _transferEsmaToBeads(esma),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SlidingBeadsPanel extends StatelessWidget {
  const _SlidingBeadsPanel({
    super.key,
    required this.title,
    required this.currentCount,
    required this.targetCount,
    required this.totalCount,
    required this.texture,
    required this.slideAnimation,
    required this.onTapOrSwipe,
    required this.onReset,
    this.compact = false,
  });

  final String title;
  final int currentCount;
  final int targetCount;
  final int totalCount;
  final BeadTextureStyle texture;
  final Animation<double> slideAnimation;
  final VoidCallback onTapOrSwipe;
  final VoidCallback onReset;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isMilestone =
        currentCount > 0 && (currentCount % 33 == 0 || currentCount == targetCount);

    return Card(
      child: GestureDetector(
        onTap: onTapOrSwipe,
        onHorizontalDragEnd: (_) => onTapOrSwipe(),
        onVerticalDragEnd: (_) => onTapOrSwipe(),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                          ),
                        ),
                        Text(
                          'Hedef $targetCount • Toplam $totalCount',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$currentCount',
                    key: const ValueKey<String>('beads_current_count'),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontWeight: FontWeight.w700,
                      color: isMilestone ? AppColors.matteBrass : scheme.primary,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Sıfırla',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    onPressed: onReset,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: compact ? 92 : 126,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: slideAnimation,
                  builder: (_, _) => CustomPaint(
                    painter: _CurvedBeadsPainter(
                      slideProgress: Curves.easeOutCubic.transform(
                        slideAnimation.value,
                      ),
                      beadBase: texture.baseColor,
                      beadHighlight: texture.highlightColor,
                      brassColor: AppColors.matteBrass,
                      isMilestone: isMilestone,
                      count: currentCount,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurvedBeadsPainter extends CustomPainter {
  const _CurvedBeadsPainter({
    required this.slideProgress,
    required this.beadBase,
    required this.beadHighlight,
    required this.brassColor,
    required this.isMilestone,
    required this.count,
  });

  final double slideProgress;
  final Color beadBase;
  final Color beadHighlight;
  final Color brassColor;
  final bool isMilestone;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Eğrisel tesbih ipi
    final Path stringPath = Path()
      ..moveTo(12, h * 0.72)
      ..quadraticBezierTo(w * 0.5, h * 0.14, w - 12, h * 0.72);
    final Paint stringPaint = Paint()
      ..color = brassColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(stringPath, stringPaint);

    // 7 fiziksel tesbih taşı eğri üzerinde kayar
    const int beadCount = 7;
    for (int i = 0; i < beadCount; i++) {
      final double baseT = (i + 0.5) / beadCount;
      final double shift = (slideProgress * (1.0 / beadCount));
      final double t = (baseT + shift * 0.65).clamp(0.06, 0.94);

      // İkinci derece Bezier koordinatı
      final double u = 1.0 - t;
      final double x = u * u * 12 + 2 * u * t * (w * 0.5) + t * t * (w - 12);
      final double y =
          u * u * (h * 0.72) + 2 * u * t * (h * 0.14) + t * t * (h * 0.72);

      final bool isDurakTasi = (i == 3 && isMilestone) ||
          ((count + i) % 33 == 0 && (count + i) > 0);
      final double radius = isDurakTasi ? 16.5 : (i == 3 ? 15.0 : 12.5);

      final Paint beadPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: isDurakTasi
              ? <Color>[AppColors.matteBrassDark, brassColor]
              : <Color>[beadHighlight, beadBase],
        ).createShader(Rect.fromCircle(center: Offset(x, y), radius: radius));

      canvas.drawCircle(Offset(x, y), radius, beadPaint);
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..color = brassColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
      // Işık yansıma noktası
      canvas.drawCircle(
        Offset(x - radius * 0.28, y - radius * 0.28),
        math.max(2.0, radius * 0.18),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedBeadsPainter oldDelegate) {
    return oldDelegate.slideProgress != slideProgress ||
        oldDelegate.beadBase != beadBase ||
        oldDelegate.count != count ||
        oldDelegate.isMilestone != isMilestone;
  }
}
