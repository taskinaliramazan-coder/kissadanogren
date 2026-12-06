import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/ad_config.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/ad_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ornate_headers.dart';
import '../../core/widgets/pattern_painters.dart';
import 'cocuk_oyunlari/kids_corner_screen.dart';
import 'dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'elifba/elifba_screen.dart';
import 'ludo/ludo_game_screen.dart';
import 'namaz_ogren/namaz_ogren_screen.dart';
import 'quiz_tabu/quiz_tabu_hub_screen.dart';
import 'tarih_oyunu/history_journey_screen.dart';

/// 7 Modüllü, Her Kartı Özgün Renk Kimlikli Oyun & Öğrenme Merkezi.
class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key});

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  int _section = 0; // 0: Öğrenme Akademisi, 1: Zekâ & Aile Oyunları

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color gamesFg = AppColors.accentGames.foreground(brightness);

    return Column(
      key: const ValueKey<String>('games_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('games_hub_segmented'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: gamesFg,
                selectedForegroundColor: brightness == Brightness.dark
                    ? AppColors.nightGround
                    : AppColors.ivoryCard,
              ),
              segments: <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.t('academyTab'), maxLines: 1),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.t('familyGamesTab'), maxLines: 1),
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              if (_section == 0) ...[
                const SemseBrassHeader(
                  title: 'Öğrenme Akademisi',
                  subtitle: 'Önce bilgi kartları, sonra ayrı pekiştirme testleri',
                ),
                const SizedBox(height: 12),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_elifba'),
                  icon: Icons.menu_book_rounded,
                  accent: AppColors.accentAlarm,
                  title: "Elif-Ba & Kur'an'a Geçiş",
                  subtitle:
                      '28 harfte gerçek insan telaffuzu, yazılışlar, harekeler ve dinle-seç pratiği',
                  badge: 'Gerçek Ses',
                  onTap: () => _open(context, const ElifbaScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_dinimi'),
                  icon: Icons.school_rounded,
                  accent: AppColors.accentDays,
                  title: 'Dinimi Öğreniyorum',
                  subtitle:
                      'Adım adım ilmihal bilgi kartları, ardından ayrı pekiştirme testi',
                  badge: 'Kart + Test',
                  onTap: () => _open(context, const DinimiOgreniyorumScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_kids'),
                  icon: Icons.child_care_rounded,
                  accent: AppColors.accentBlossom,
                  title: 'Minik Kâşifler (Çocuk Oyunları)',
                  subtitle:
                      'Sesli harf hafıza, abdest sıralama yapbozu ve testli kıssa masalları',
                  badge: '%100 Reklamsız',
                  onTap: () => _open(context, const KidsCornerScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_namaz'),
                  icon: Icons.mosque_rounded,
                  accent: AppColors.accentQuran,
                  title: 'Namaz Öğren',
                  subtitle:
                      'Abdest, erkek/kadın duruş rehberi, kâri tilavetli sureler ve 2 mini oyun',
                  badge: '4 Bölüm',
                  onTap: () => _open(context, const NamazOgrenScreen()),
                ),
              ] else ...[
                const SemseBrassHeader(
                  title: 'Zekâ & Aile Oyunları',
                  subtitle: 'Çevrimdışı masa, tarih ve bilgi oyunları',
                ),
                const SizedBox(height: 12),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_ludo'),
                  icon: Icons.casino_rounded,
                  accent: AppColors.accentKissa,
                  title: 'Bilgili Kızma Birader',
                  subtitle:
                      '1 Oyuncu + 3 Bot veya aynı cihazda 2–4 kişi · 8 Hikmet Karesi',
                  badge: 'Aile Oyunu',
                  onTap: () => _open(context, const LudoGameScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_history'),
                  icon: Icons.history_edu_rounded,
                  accent: AppColors.accentGames,
                  title: 'Dini Tarih Yolculuğu',
                  subtitle:
                      'Peygamberler, Asr-ı Saadet, bilim insanları, medeniyet ve kronoloji',
                  badge: '4 Kademe',
                  onTap: () => _open(context, const HistoryJourneyScreen()),
                ),
                _ModuleCard(
                  key: const ValueKey<String>('game_card_quiz_tabu'),
                  icon: Icons.quiz_rounded,
                  accent: AppColors.accentVakit,
                  title: 'Kıssa & Bilgi Yarışması / Tabu',
                  subtitle:
                      'Günlük serili sahih bilgi yarışması ve 105 kartlı İslami Tabu',
                  badge: '105 Kart',
                  onTap: () => _open(context, const QuizTabuHubScreen()),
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
      padding: const EdgeInsets.only(bottom: 9),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: TezhipFrameBox(
          accentColor: fg,
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: fg.withValues(alpha: 0.25)),
                ),
                child: Icon(icon, color: fg, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: AppTheme.displayFontFamily,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            badge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 20, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
