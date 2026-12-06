import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/ad_config.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/ad_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../taboo/taboo_game_screen.dart';
import 'cocuk_oyunlari/kids_corner_screen.dart';
import 'dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'elifba/elifba_screen.dart';
import 'ludo/ludo_game_screen.dart';
import 'namaz_ogren/namaz_ogren_screen.dart';
import 'quiz_tabu/quiz_tabu_hub_screen.dart';
import 'tarih_oyunu/history_journey_screen.dart';

/// Faz 1 — `Öğren & Oyna` Sekmesi: `[ Akademi | Oyunlar ]`.
/// - Akademi: Elif-Ba, tekrarsız birleştirilmiş Abdest & Namaz Rehberi, Dinimi Öğreniyorum.
/// - Oyunlar: Bilgili Kızma Birader, Dini Tarih Yolculuğu, Kıssa Tabu, Bilgi Yarışması,
///   Minik Kaşifler (her biri bağımsız tam ekran rota).
class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key});

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  int _section = 0; // 0: Akademi, 1: Oyunlar

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));

    return Column(
      key: const ValueKey<String>('games_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            8,
            AppTheme.pageHorizontalPadding,
            8,
          ),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('games_hub_segmented'),
              showSelectedIcon: false,
              segments: <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('academyTab'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('familyGamesTab'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              selected: <int>{_section},
              onSelectionChanged: (Set<int> s) {
                ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                setState(() => _section = s.first);
              },
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTheme.pageHorizontalPadding,
              8,
              AppTheme.pageHorizontalPadding,
              24,
            ),
            children: [
              if (_section == 0) ...[
                AppSectionHeader(
                  title: l10n.t('academyHeading'),
                  subtitle: l10n.t('academySubtitle'),
                ),
                const SizedBox(height: AppTheme.cardGap),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_elifba'),
                  icon: Icons.menu_book_outlined,
                  accent: AppColors.accentAlarm,
                  title: l10n.t('moduleElifbaTitle'),
                  subtitle: l10n.t('moduleElifbaSubtitle'),
                  badge: l10n.t('moduleElifbaBadge'),
                  onTap: () => _open(context, const ElifbaScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_namaz'),
                  icon: Icons.mosque_outlined,
                  accent: AppColors.accentQuran,
                  title: l10n.t('moduleAbdestNamazTitle'),
                  subtitle: l10n.t('moduleAbdestNamazSubtitle'),
                  badge: l10n.t('moduleAbdestNamazBadge'),
                  onTap: () => _open(context, const NamazOgrenScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_dinimi'),
                  icon: Icons.school_outlined,
                  accent: AppColors.accentDays,
                  title: l10n.t('moduleDinimiTitle'),
                  subtitle: l10n.t('moduleDinimiSubtitle'),
                  badge: l10n.t('moduleDinimiBadge'),
                  onTap: () => _open(context, const DinimiOgreniyorumScreen()),
                ),
              ] else ...[
                AppSectionHeader(
                  title: l10n.t('gamesHeading'),
                  subtitle: l10n.t('gamesSubtitle'),
                ),
                const SizedBox(height: AppTheme.cardGap),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_ludo'),
                  icon: Icons.casino_outlined,
                  accent: AppColors.accentKissa,
                  title: l10n.t('gameLudoTitle'),
                  subtitle: l10n.t('gameLudoSubtitle'),
                  badge: l10n.t('gameLudoBadge'),
                  onTap: () => _open(context, const LudoGameScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_history'),
                  icon: Icons.history_edu_outlined,
                  accent: AppColors.accentGames,
                  title: l10n.t('gameHistoryTitle'),
                  subtitle: l10n.t('gameHistorySubtitle'),
                  badge: l10n.t('gameHistoryBadge'),
                  onTap: () => _open(context, const HistoryJourneyScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_taboo'),
                  icon: Icons.groups_2_outlined,
                  accent: AppColors.accentAlarm,
                  title: l10n.t('gameTabooTitle'),
                  subtitle: l10n.t('gameTabooSubtitle'),
                  badge: l10n.t('gameTabooBadge'),
                  onTap: () => _open(context, const TabooGameScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_quiz'),
                  icon: Icons.quiz_outlined,
                  accent: AppColors.accentVakit,
                  title: l10n.t('gameQuizTitle'),
                  subtitle: l10n.t('gameQuizSubtitle'),
                  badge: l10n.t('gameQuizBadge'),
                  onTap: () => _open(
                    context,
                    const QuizTabuHubScreen(),
                  ),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_kids'),
                  icon: Icons.extension_outlined,
                  accent: AppColors.accentBlossom,
                  title: l10n.t('gameKidsTitle'),
                  subtitle: l10n.t('gameKidsSubtitle'),
                  badge: l10n.t('gameKidsBadge'),
                  onTap: () => _open(context, const KidsCornerScreen()),
                ),
              ],
              const SizedBox(height: 8),
              const SafeBannerAdSlot(zone: AdPolicyZone.gamesHubFooter),
            ],
          ),
        ),
      ],
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final ModuleAccent accent;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color fg = accent.foreground(brightness);
    final Color tint = accent.tint(brightness);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.cardGap),
      child: AppStandardCard(
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: fg.withValues(alpha: 0.22)),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: fg, size: 24),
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
                        style: theme.textTheme.titleMedium,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius:
                              BorderRadius.circular(AppTheme.chipRadius),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 20, color: fg),
          ],
        ),
      ),
    );
  }
}
