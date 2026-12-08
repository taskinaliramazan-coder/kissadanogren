import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/ad_config.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/ad_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../taboo/taboo_game_screen.dart';
import 'cocuk_oyunlari/kids_corner_screen.dart';
import 'ludo/ludo_game_screen.dart';
import 'quiz_tabu/quiz_tabu_hub_screen.dart';
import 'tarih_oyunu/history_journey_screen.dart';

/// `Oyunlar` Sekmesi — Tekrarsız ve Çift Başlıksız 5 İlim Oyunu Bento Merkezi:
/// 1. **Menzil & Hikmet** (Öne çıkan kapak kartı)
/// 2. **Kelâm & Kavram**
/// 3. **Tarih-i İslâm Atlası**
/// 4. **İlim Meclisi**
/// 5. **Minik Çınarlar**
///
/// Not: `Elif-Ba` ve `Dinimi Öğreniyorum` yalnızca `Keşfet` sekmesindedir;
/// `Abdest & Namaz Rehberi` yalnızca `İbadet` sekmesindedir.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return ListView(
      key: const ValueKey<String>('games_hub_screen'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        6,
        AppTheme.pageHorizontalPadding,
        112,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            l10n.t('gamesSubtitle'),
            style: theme.textTheme.bodySmall?.copyWith(
              color:
                  isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
              height: 1.4,
            ),
          ),
        ),

        // 1) Öne Çıkan Hero Kapak Kartı: Menzil & Hikmet
        _VibrantGameHeroCard(
          key: const ValueKey<String>('game_card_ludo'),
          svgIcon: AppSvgIconName.gameMenzil,
          title: l10n.t('gameLudoTitle'),
          subtitle: l10n.t('gameLudoSubtitle'),
          badge: l10n.t('gameLudoBadge'),
          onTap: () => _open(context, const LudoGameScreen()),
        ),
        const SizedBox(height: AppTheme.cardGap),

        // 2–5) Canlı Kapaklı Bento Kartları
        _VibrantGameCoverCard(
          key: const ValueKey<String>('game_card_taboo'),
          svgIcon: AppSvgIconName.gameKelam,
          surfaceAsset: AppVisualKit.cardTabuFront,
          title: l10n.t('gameTabooTitle'),
          subtitle: l10n.t('gameTabooSubtitle'),
          badge: l10n.t('gameTabooBadge'),
          tintStart: isDark
              ? const Color(0xFF1A2D34)
              : const Color(0xFFE7F2EF),
          tintEnd: isDark
              ? const Color(0xFF152028)
              : const Color(0xFFF6FAF8),
          accentColor: isDark ? AppColors.sageHighlight : AppColors.sagePrimary,
          onTap: () => _open(context, const TabooGameScreen()),
        ),
        const SizedBox(height: AppTheme.cardGap),

        _VibrantGameCoverCard(
          key: const ValueKey<String>('game_card_history'),
          svgIcon: AppSvgIconName.gameAtlas,
          surfaceAsset:
              isDark ? AppVisualKit.cardAtlasDark : AppVisualKit.cardAtlasLight,
          title: l10n.t('gameHistoryTitle'),
          subtitle: l10n.t('gameHistorySubtitle'),
          badge: l10n.t('gameHistoryBadge'),
          tintStart: isDark
              ? const Color(0xFF1A2837)
              : const Color(0xFFE8EEF5),
          tintEnd: isDark
              ? const Color(0xFF141D25)
              : const Color(0xFFF6F9FC),
          accentColor: isDark
              ? const Color(0xFF8BB7D9)
              : AppColors.slateBluePrimary,
          onTap: () => _open(context, const HistoryJourneyScreen()),
        ),
        const SizedBox(height: AppTheme.cardGap),

        _VibrantGameCoverCard(
          key: const ValueKey<String>('game_card_quiz'),
          svgIcon: AppSvgIconName.gameMeclis,
          surfaceAsset: AppVisualKit.cardMeclisQuestion,
          title: l10n.t('gameQuizTitle'),
          subtitle: l10n.t('gameQuizSubtitle'),
          badge: l10n.t('gameQuizBadge'),
          tintStart: isDark
              ? const Color(0xFF1C2D2B)
              : const Color(0xFFEBF3F0),
          tintEnd: isDark
              ? const Color(0xFF151F24)
              : const Color(0xFFF8FBF9),
          accentColor:
              isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol,
          onTap: () => _open(context, const QuizTabuHubScreen()),
        ),
        const SizedBox(height: AppTheme.cardGap),

        _VibrantGameCoverCard(
          key: const ValueKey<String>('game_card_kids'),
          svgIcon: AppSvgIconName.gameCinar,
          surfaceAsset: AppVisualKit.cardMinikFront,
          title: l10n.t('gameKidsTitle'),
          subtitle: l10n.t('gameKidsSubtitle'),
          badge: l10n.t('gameKidsBadge'),
          tintStart: isDark
              ? const Color(0xFF1F2D27)
              : const Color(0xFFEDF5EC),
          tintEnd: isDark
              ? const Color(0xFF152023)
              : const Color(0xFFF8FBF7),
          accentColor: isDark
              ? const Color(0xFF8CCFB8)
              : const Color(0xFF3E7F6D),
          onTap: () => _open(context, const KidsCornerScreen()),
        ),

        const SizedBox(height: 8),
        const SafeBannerAdSlot(zone: AdPolicyZone.gamesHubFooter),
      ],
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
}

class _VibrantGameHeroCard extends StatelessWidget {
  const _VibrantGameHeroCard({
    super.key,
    required this.svgIcon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final AppSvgIconName svgIcon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;

    return AppTactileScale(
      borderRadius: 24,
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: AppColors.primaryGradient,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppShadows.elevatedCard(brightness),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CornerGirihPainter(
                      color: Colors.white,
                      opacity: 0.12,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    AppSvgIcon(
                      svgIcon,
                      size: 56,
                      onGradient: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.cardSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cardSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              height: 1.35,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.cardSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VibrantGameCoverCard extends StatelessWidget {
  const _VibrantGameCoverCard({
    super.key,
    required this.svgIcon,
    required this.surfaceAsset,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tintStart,
    required this.tintEnd,
    required this.accentColor,
    required this.onTap,
  });

  final AppSvgIconName svgIcon;
  final String surfaceAsset;
  final String title;
  final String subtitle;
  final String badge;
  final Color tintStart;
  final Color tintEnd;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return AppTactileScale(
      borderRadius: 22,
      pressedScale: 0.98,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: <Color>[tintStart, tintEnd],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: isDark ? 0.24 : 0.16,
                    child: Image.asset(
                      surfaceAsset,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CornerGirihPainter(
                      color: accentColor,
                      opacity: isDark ? 0.08 : 0.06,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AppSvgIcon(
                      svgIcon,
                      size: 54,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.18 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  badge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              height: 1.35,
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: accentColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
