import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'esmaul_husna_data.dart';
import 'tasbih_controller.dart';

/// 4 Tesbih Taşı Dokusu (renk dairesi seçicili).
enum BeadTextureStyle {
  seljukTeal('Çini Petrolü', Color(0xFF163C40), Color(0xFF337A80)),
  amberCopper('Kehribar Bakır', Color(0xFFA84D2F), Color(0xFFE0815F)),
  oltuBlack('Oltu Siyahı', Color(0xFF1B2022), Color(0xFF475459)),
  naturalWood('Doğal Ahşap', Color(0xFF6B4C32), Color(0xFFA87B54));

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
    required this.credit,
    required this.audioAsset,
    required this.target,
  });

  final String title;
  final String arabic;
  final String reading;
  final String credit;
  final String audioAsset;
  final int target;
}

/// 100% gerçek insan kayıtlı namaz sonrası Sesli Tesbihat adımları (sıfır yapay ses).
const List<_TesbihatStep> _kVoiceTesbihatSteps = <_TesbihatStep>[
  _TesbihatStep(
    title: 'Âyetü’l-Kürsî (1)',
    arabic:
        'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
    reading:
        'Allâhü lâ ilâhe illâ hüvel hayyül kayyûm... (Bakara Suresi, 2:255)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/ayetel_kursi.mp3',
    target: 1,
  ),
  _TesbihatStep(
    title: 'Sübhanallah (33)',
    arabic: 'سُبْحَانَ اللَّهِ عَمَّا يَصِفُونَ',
    reading: 'Sübhanallah — Allah bütün eksikliklerden münezzehtir. (Sâffât, 159)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/subhanallah.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Elhamdülillah (33)',
    arabic: 'الْحَمْدُ لِلَّهِ',
    reading: 'Elhamdülillah — Bütün hamd ve övgüler Allah’a mahsustur.',
    credit: 'Gerçek Arapça İnsan Kaydı • Wikimedia (CC BY-SA)',
    audioAsset: 'assets/audio/tesbihat/elhamdulillah.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Allahu Ekber (33)',
    arabic: 'اللَّهُ أَكْبَرُ',
    reading: 'Allahu Ekber — Allah en büyüktür.',
    credit: 'Gerçek Arapça İnsan Kaydı • Wikimedia (CC0)',
    audioAsset: 'assets/audio/tesbihat/allahu_ekber.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Tevhid & Şehadet (1)',
    arabic: 'أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ',
    reading:
        'Allah’tan başka ilah yoktur, Hz. Muhammed (s.a.v.) O’nun elçisidir.',
    credit: 'Gerçek Arapça İnsan Kaydı • Wikimedia (CC BY-SA)',
    audioAsset: 'assets/audio/tesbihat/tevhid.mp3',
    target: 1,
  ),
  _TesbihatStep(
    title: 'Sübhâne Rabbike (Kapanış)',
    arabic:
        'سُبْحَانَ رَبِّكَ رَبِّ الْعِزَّةِ عَمَّا يَصِفُونَ ۝ وَسَلَامٌ عَلَى الْمُرْسَلِينَ ۝ وَالْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    reading: 'Sübhâne rabbike rabbil izzeti ammâ yesifûn... (Sâffât, 180-182)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/subhane_rabbike.mp3',
    target: 1,
  ),
];

/// 3 Üst Haplı, Nizami Seçicili ve Gerçek Sesli Tesbih Merkezi.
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
    final int next = (ref.read(tasbihControllerProvider).activeSession?.currentCount ?? 0) + 1;
    if (_beadClickSound) {
      if (next % 33 == 0) {
        PlatformContentAudioService.playSuccessChimeSound();
      } else {
        PlatformContentAudioService.playBeadClickSound();
      }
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
        SnackBar(duration: const Duration(seconds: 2), content: Text('${esma.turkish} Zikir Taşlarına aktarıldı')),
      );
  }

  void _openDhikrSelectorSheet(TasbihState state) {
    final TextEditingController customCtrl = TextEditingController();
    int customTarget = 33;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        final ThemeData theme = Theme.of(ctx);
        final Brightness brightness = theme.brightness;
        final Color goldFg = AppColors.accentTasbih.foreground(brightness);
        final Color goldTint = AppColors.accentTasbih.tint(brightness);

        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Zikir Seç veya Ekle',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: state.sessions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, int i) {
                        final TasbihSession s = state.sessions[i];
                        final bool selected = state.activeSession?.id == s.id;
                        return Material(
                          color: selected
                              ? goldTint
                              : theme.colorScheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? goldFg
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.grain_rounded,
                              color: goldFg,
                            ),
                            title: Text(s.title, style: theme.textTheme.titleSmall),
                            subtitle: Text(
                              '${s.currentCount} / ${s.targetCount} • Toplam ${s.totalCount}',
                              style: theme.textTheme.labelSmall,
                            ),
                            onTap: () {
                              ref
                                  .read(tasbihControllerProvider.notifier)
                                  .selectSession(s.id);
                              Navigator.of(ctx).pop();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customCtrl,
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'Yeni zikir adı (ör. Estağfirullah)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: customTarget,
                        underline: const SizedBox.shrink(),
                        items: const <int>[33, 66, 99, 100]
                            .map((int v) =>
                                DropdownMenuItem(value: v, child: Text('$v')))
                            .toList(),
                        onChanged: (int? v) {
                          if (v != null) setSheetState(() => customTarget = v);
                        },
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: goldFg,
                          minimumSize: const Size(48, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () async {
                          final String t = customCtrl.text.trim();
                          if (t.isEmpty) return;
                          await ref
                              .read(tasbihControllerProvider.notifier)
                              .createCustomSession(
                                title: t,
                                targetCount: customTarget,
                              );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        child: const Text('Ekle'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final TasbihState tasbih = ref.watch(tasbihControllerProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color goldFg = AppColors.accentTasbih.foreground(brightness);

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
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: goldFg,
                selectedForegroundColor: brightness == Brightness.dark
                    ? AppColors.nightGround
                    : AppColors.ivoryCard,
              ),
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
    final Brightness brightness = theme.brightness;
    final Color goldFg = AppColors.accentTasbih.foreground(brightness);
    final Color goldTint = AppColors.accentTasbih.tint(brightness);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        // 1) Nizami Aktif Zikir Seçici Kartı (Tek Dokunuşla Düzenli Liste)
        InkWell(
          key: const ValueKey<String>('tasbih_open_selector'),
          onTap: () => _openDhikrSelectorSheet(state),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: goldTint.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: goldFg.withValues(alpha: 0.30)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.grain_rounded, color: goldFg, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aktif Zikir',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: goldFg,
                        ),
                      ),
                      Text(
                        active?.title ?? 'Sübhanallah',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFamily: AppTheme.displayFontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: goldFg.withValues(alpha: 0.28)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Değiştir',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: goldFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 16, color: goldFg),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2) Kayan Fiziksel Tesbih Taşları Paneli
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
        const SizedBox(height: 12),

        // 3) Nizami Tek Panel Kontrol Şeridi (Taş Dokusu · Hedef 33/66/99 · Tık Sesi)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outline),
          ),
          child: Column(
            children: [
              // Satır A: 4 Taş Dokusu Renk Boncukları + Tık Sesi (360px 1.30x taşmasız)
              Row(
                children: [
                  Text('Taş:', style: theme.textTheme.labelMedium),
                  const SizedBox(width: 6),
                  for (final BeadTextureStyle style in BeadTextureStyle.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Tooltip(
                        message: style.label,
                        child: GestureDetector(
                          key: ValueKey<String>('bead_texture_${style.name}'),
                          onTap: () => setState(() => _texture = style),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: _texture == style ? 27 : 22,
                            height: _texture == style ? 27 : 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.35, -0.35),
                                colors: <Color>[
                                  style.highlightColor,
                                  style.baseColor,
                                ],
                              ),
                              border: Border.all(
                                color: _texture == style
                                    ? AppColors.matteBrass
                                    : scheme.outline,
                                width: _texture == style ? 2.4 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  Flexible(
                    flex: 0,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _beadClickSound = !_beadClickSound),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _beadClickSound
                              ? goldTint
                              : scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _beadClickSound
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              size: 15,
                              color: _beadClickSound
                                  ? goldFg
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Ses',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _beadClickSound
                                    ? goldFg
                                    : scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              // Satır B: Nizami 33 / 66 / 99 Hedef Seçici
              Row(
                children: [
                  Text('Hedef:', style: theme.textTheme.labelMedium),
                  const SizedBox(width: 10),
                  for (final int target in const <int>[33, 66, 99]) ...[
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          if (active != null) {
                            ctrl.createCustomSession(
                              title: active.title,
                              targetCount: target,
                            );
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: (active?.targetCount ?? 33) == target
                                ? goldFg
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$target',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: (active?.targetCount ?? 33) == target
                                  ? (brightness == Brightness.dark
                                      ? AppColors.nightGround
                                      : AppColors.ivoryCard)
                                  : scheme.onSurface,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (target != 99) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Dokunun veya kaydırın • ${_texture.label} • 33/66/99 durakta altın imame parlar.',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  /// Gerçek telifsiz insan sesli Sesli Tesbihat (üst oynatıcı + alt sabit kayan taşlar).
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
    final Brightness brightness = theme.brightness;
    final Color goldFg = AppColors.accentTasbih.foreground(brightness);
    final Color goldTint = AppColors.accentTasbih.tint(brightness);

    return Padding(
      key: const ValueKey<String>('voice_tesbihat_split_view'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        children: [
          // Adım noktaları (1..6)
          Row(
            children: [
              for (int i = 0; i < _kVoiceTesbihatSteps.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tesbihatIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _tesbihatIndex
                            ? goldFg
                            : goldFg.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
                if (i < _kVoiceTesbihatSteps.length - 1)
                  const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // ÜST YARI: Gerçek İnsan Sesli Tesbihat oynatıcı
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
                                audioAsset: currentStep.audioAsset,
                                fallbackText: '',
                                title: currentStep.title,
                                subtitle: currentStep.credit,
                                sourceTag: 'tesbihat',
                              ),
                          icon: Icon(
                            isPlaying
                                ? Icons.stop_circle_rounded
                                : Icons.play_circle_filled_rounded,
                            size: 36,
                            color: goldFg,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_tesbihatIndex + 1}/${_kVoiceTesbihatSteps.length} • ${currentStep.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                currentStep.credit,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: goldFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _tesbihatIndex = (_tesbihatIndex -
                                    1 +
                                    _kVoiceTesbihatSteps.length) %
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
                    const Divider(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: goldTint.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                currentStep.arabic,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontFamily: AppTheme.arabicFontFamily,
                                  fontSize: 23,
                                  height: 1.65,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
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
    final Brightness brightness = theme.brightness;
    final Color goldFg = AppColors.accentTasbih.foreground(brightness);
    final Color goldTint = AppColors.accentTasbih.tint(brightness);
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
                    radius: 17,
                    backgroundColor: goldTint,
                    child: Text(
                      '${esma.number}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: goldFg,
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
                          fontSize: 21,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(esma.meaning, style: theme.textTheme.bodySmall),
                  trailing: IconButton(
                    key: ValueKey<String>('esma_transfer_${esma.number}'),
                    tooltip: 'Zikir Taşlarına Aktar',
                    icon: Icon(Icons.arrow_forward_rounded, color: goldFg),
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
    final bool isMilestone = currentCount > 0 &&
        (currentCount % 33 == 0 || currentCount == targetCount);
    final double ratio =
        targetCount > 0 ? (currentCount % targetCount == 0 && currentCount > 0 ? 1.0 : (currentCount % targetCount) / targetCount) : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMilestone
              ? AppColors.matteBrass
              : scheme.outline,
          width: isMilestone ? 1.6 : 1,
        ),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 26 : 34,
                      color: isMilestone ? AppColors.matteBrass : scheme.primary,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Sıfırla',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    onPressed: onReset,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 4,
                  color: isMilestone ? AppColors.matteBrass : texture.highlightColor,
                  backgroundColor: scheme.surfaceContainerHigh,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: compact ? 88 : 132,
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

    final Path stringPath = Path()
      ..moveTo(12, h * 0.72)
      ..quadraticBezierTo(w * 0.5, h * 0.14, w - 12, h * 0.72);
    final Paint stringPaint = Paint()
      ..color = brassColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawPath(stringPath, stringPaint);

    const int beadCount = 7;
    for (int i = 0; i < beadCount; i++) {
      final double baseT = (i + 0.5) / beadCount;
      final double shift = (slideProgress * (1.0 / beadCount));
      final double t = (baseT + shift * 0.65).clamp(0.06, 0.94);

      final double u = 1.0 - t;
      final double x = u * u * 12 + 2 * u * t * (w * 0.5) + t * t * (w - 12);
      final double y =
          u * u * (h * 0.72) + 2 * u * t * (h * 0.14) + t * t * (h * 0.72);

      final bool isDurakTasi = (i == 3 && isMilestone) ||
          ((count + i) % 33 == 0 && (count + i) > 0);
      final double radius = isDurakTasi ? 17.5 : (i == 3 ? 16.0 : 13.0);

      // Yumuşak taş gölgesi
      canvas.drawCircle(
        Offset(x, y + 3),
        radius * 0.95,
        Paint()..color = Colors.black.withValues(alpha: 0.12),
      );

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
          ..color = brassColor.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.95,
      );
      canvas.drawCircle(
        Offset(x - radius * 0.28, y - radius * 0.28),
        math.max(2.2, radius * 0.19),
        Paint()..color = Colors.white.withValues(alpha: 0.42),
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
