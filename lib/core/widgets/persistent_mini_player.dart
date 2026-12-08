import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/quran/kuran_audio_controller.dart';
import '../audio/audio_player_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_visual_kit.dart';

/// Kalıcı Mini Ses Oynatıcı (Şartname Bölüm 7):
/// Kur'an, Sesli Kıssa veya Tesbihat dinlerken başka sekmeye geçildiğinde alt sekme
/// çubuğunun hemen üstünde ince bir şerit olarak kalır; ses kesilmez.
class PersistentMiniPlayer extends ConsumerWidget {
  const PersistentMiniPlayer({super.key, this.onTapOpen});

  final VoidCallback? onTapOpen;

  static const List<double> _speeds = <double>[0.75, 1.0, 1.25, 1.5];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AudioPlayerState audio = ref.watch(audioPlayerControllerProvider);
    final KuranAudioState qAudio = ref.watch(kuranAudioControllerProvider);
    final bool useQuran = qAudio.hasActiveSession;
    if (!useQuran && !audio.hasActiveSession) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color bg = isDark ? AppColors.seljukTealDark : AppColors.seljukTeal;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    final String titleText = useQuran
        ? '${qAudio.surahName} · ${qAudio.currentAyah?.numberInSurah ?? 1}. Ayet'
        : (audio.title.isEmpty ? 'Sesli Anlatım' : audio.title);
    final String subtitleText = useQuran
        ? qAudio.reciter.displayName
        : (audio.sleepMinutes != null
            ? '${audio.subtitle} • Uyku: ${audio.sleepMinutes} dk'
            : audio.subtitle);
    final double speed = useQuran ? qAudio.speed : audio.speed;
    final bool isPaused =
        useQuran ? (qAudio.isPaused || !qAudio.isPlaying) : audio.isPaused;
    final bool isQuranIcon = useQuran || audio.sourceTag == 'quran';

    return Material(
      key: const ValueKey<String>('persistent_mini_player'),
      color: bg,
      child: InkWell(
        onTap: onTapOpen,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: brass.withValues(alpha: 0.7), width: 0.9),
            ),
          ),
          child: Row(
            children: [
              PremiumIcon(
                isQuranIcon
                    ? PremiumIconId.kuran
                    : PremiumIconId.sesliTilavet,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.ivoryCard,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.ivoryCard.withValues(alpha: 0.8),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                key: const ValueKey<String>('mini_player_speed_button'),
                onTap: () {
                  final int idx = _speeds.indexOf(speed);
                  final double next = _speeds[(idx + 1) % _speeds.length];
                  if (useQuran) {
                    ref.read(kuranAudioControllerProvider.notifier).setSpeed(next);
                  } else {
                    ref.read(audioPlayerControllerProvider.notifier).setSpeed(next);
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.ivoryCard.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${speed}x',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: brass,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('mini_player_play_pause'),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isPaused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                  color: AppColors.ivoryCard,
                  size: 22,
                ),
                onPressed: () {
                  if (useQuran) {
                    ref
                        .read(kuranAudioControllerProvider.notifier)
                        .togglePauseResume();
                  } else {
                    ref
                        .read(audioPlayerControllerProvider.notifier)
                        .togglePauseResume();
                  }
                },
              ),
              IconButton(
                key: const ValueKey<String>('mini_player_stop'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.ivoryCard,
                  size: 19,
                ),
                onPressed: () {
                  if (useQuran) {
                    ref.read(kuranAudioControllerProvider.notifier).stop();
                  } else {
                    ref.read(audioPlayerControllerProvider.notifier).stop();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
