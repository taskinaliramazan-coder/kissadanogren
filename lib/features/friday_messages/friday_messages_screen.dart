import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/sharing/share_service.dart';
import '../../core/sharing/widget_card_capture.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import 'friday_messages_data.dart';

export 'friday_messages_data.dart';

/// 5 farklı modern tipografi modu (Cuma & Özel Gün kartlarında çeşitli, şık duruş — 0 serif ihlali).
enum FridayTypographyStyle {
  editorial(
    id: 'editorial',
    label: 'Zarif',
    bodyFont: 'Bricolage Grotesque',
    bodyWeight: FontWeight.w500,
    bodySize: 20.0,
    bodyHeight: 1.48,
    letterSpacing: -0.2,
    useHandwritingSignature: true,
    signatureSize: 28.0,
  ),
  modern(
    id: 'modern',
    label: 'Modern',
    bodyFont: 'Plus Jakarta Sans',
    bodyWeight: FontWeight.w600,
    bodySize: 19.0,
    bodyHeight: 1.50,
    letterSpacing: -0.15,
    useHandwritingSignature: false,
    signatureSize: 13.5,
  ),
  soft(
    id: 'soft',
    label: 'Yumuşak',
    bodyFont: 'Comfortaa',
    bodyWeight: FontWeight.w500,
    bodySize: 18.0,
    bodyHeight: 1.56,
    letterSpacing: 0.15,
    useHandwritingSignature: true,
    signatureSize: 29.0,
  ),
  geometric(
    id: 'geometric',
    label: 'Sade',
    bodyFont: 'Sora',
    bodyWeight: FontWeight.w400,
    bodySize: 18.5,
    bodyHeight: 1.54,
    letterSpacing: 0.1,
    useHandwritingSignature: false,
    signatureSize: 13.0,
  ),
  bold(
    id: 'bold',
    label: 'Vurgulu',
    bodyFont: 'Montserrat',
    bodyWeight: FontWeight.w700,
    bodySize: 18.5,
    bodyHeight: 1.46,
    letterSpacing: -0.1,
    useHandwritingSignature: true,
    signatureSize: 30.0,
  );

  const FridayTypographyStyle({
    required this.id,
    required this.label,
    required this.bodyFont,
    required this.bodyWeight,
    required this.bodySize,
    required this.bodyHeight,
    required this.letterSpacing,
    required this.useHandwritingSignature,
    required this.signatureSize,
  });

  final String id;
  final String label;
  final String bodyFont;
  final FontWeight bodyWeight;
  final double bodySize;
  final double bodyHeight;
  final double letterSpacing;
  final bool useHandwritingSignature;
  final double signatureSize;
}

String _normalizeTrCompare(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll(RegExp(r'[.!?,;:…\s]+'), ' ')
      .trim();
}

/// Kart üzerinde "Hayırlı Cumalar" gibi tebrik imzasının iki kez yazılmasını
/// kesin olarak engelleyen metin/imza dengeleyici.
/// - Mesaj zaten imza cümlesiyle bitiyorsa (ve geride tam bir mesaj kalıyorsa),
///   sondaki tekrarı gövdeden kaldırır ve tek bir uyumlu imza satırı olarak sunar.
/// - Mesajın içinde imza ifadesi zaten geçiyorsa alt imzayı tamamen gizler.
({String displayBody, String? displaySignature}) resolveFridayCardCopy(
  String rawBody,
  String rawSignature,
) {
  final String body = rawBody.trim();
  final String sig = rawSignature.trim();
  if (sig.isEmpty) {
    return (displayBody: body, displaySignature: null);
  }
  final String normSig = _normalizeTrCompare(sig);
  final String normBody = _normalizeTrCompare(body);
  if (normSig.isEmpty) {
    return (displayBody: body, displaySignature: null);
  }

  // Gövde zaten bu tebrikle bitiyorsa sondaki tekrar cümlesini gövdeden ayır.
  final RegExp trailingRx = RegExp(
    r'[\s,–—·-]*' + RegExp.escape(sig) + r'[.!\s…]*$',
    caseSensitive: false,
    unicode: true,
  );
  if (trailingRx.hasMatch(body)) {
    final String stripped = body.replaceFirst(trailingRx, '').trim();
    if (stripped.length >= 16 &&
        !_normalizeTrCompare(stripped).contains(normSig)) {
      return (displayBody: stripped, displaySignature: sig);
    }
    return (displayBody: body, displaySignature: null);
  }

  // Türkçe varyantlar ("Cumanız mübarek olsun", "Hayırlı cumalar dilerim" vb.)
  if (normBody.contains(normSig) ||
      (normSig.contains('hayırlı cumalar') &&
          (normBody.contains('hayırlı cumalar') ||
              normBody.contains('cumanız mübarek') ||
              normBody.contains('hayırlı cuma')))) {
    return (displayBody: body, displaySignature: null);
  }

  return (displayBody: body, displaySignature: sig);
}

/// 10 özgün Cuma & Özel Gün Kartı Şablonu — 9'lu yazısız `.webp` paylaşım arka planı
/// stüdyosu (`assets/share_backgrounds/`) ve 5 farklı tipografi stili ile uyumlu.
enum FridayCardTemplate {
  sageNightGradient(
    id: 'sage_night',
    background: ShareBackgroundId.cumaMihrab,
    colors: <Color>[Color(0xFF477870), Color(0xFF33586C), Color(0xFF233A4D)],
    textColor: Color(0xFFFAFBFA),
    isLightPaper: false,
    pattern: AppBackgroundPattern.geometric,
    typography: FridayTypographyStyle.editorial,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF8CD1C4),
  ),
  mihrabArch(
    id: 'mihrab_arch',
    background: ShareBackgroundId.cumaHatMihrab,
    colors: <Color>[Color(0xFF244140), Color(0xFF1B303C), Color(0xFF132029)],
    textColor: Color(0xFFF3F6F5),
    isLightPaper: false,
    pattern: AppBackgroundPattern.mihrabArch,
    typography: FridayTypographyStyle.soft,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF6BB7AA),
  ),
  calligraphyMist(
    id: 'calligraphy_mist',
    background: ShareBackgroundId.mukarnasDark,
    colors: <Color>[Color(0xFF355C54), Color(0xFF274750), Color(0xFF1B323C)],
    textColor: Color(0xFFFAFBFA),
    isLightPaper: false,
    pattern: AppBackgroundPattern.calligraphy,
    typography: FridayTypographyStyle.geometric,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF91D4C6),
  ),
  seljukStarStone(
    id: 'seljuk_star',
    background: ShareBackgroundId.ayetHadisDark,
    colors: <Color>[Color(0xFF36594C), Color(0xFF28433B), Color(0xFF1D312E)],
    textColor: Color(0xFFF6F8F5),
    isLightPaper: false,
    pattern: AppBackgroundPattern.iznikTile,
    typography: FridayTypographyStyle.modern,
    hasMihrabFrame: false,
    hasMinimalRule: true,
    hasCornerOrnament: false,
    glowColor: Color(0xFF87C4AE),
  ),
  minimalTypographicDay(
    id: 'minimal_day',
    background: ShareBackgroundId.tefekkurLight,
    colors: <Color>[Color(0xFFFAF9F6), Color(0xFFF2F4F1), Color(0xFFE9EEEB)],
    textColor: Color(0xFF1E2A2E),
    isLightPaper: true,
    pattern: AppBackgroundPattern.softLight,
    typography: FridayTypographyStyle.editorial,
    hasMihrabFrame: false,
    hasMinimalRule: true,
    hasCornerOrnament: false,
    glowColor: Color(0xFF4F948A),
  ),
  dawnLightPaper(
    id: 'dawn_paper',
    background: ShareBackgroundId.bayramLight,
    colors: <Color>[Color(0xFFEAF2F0), Color(0xFFF6F8F7), Color(0xFFE7EEF4)],
    textColor: Color(0xFF1D2B30),
    isLightPaper: true,
    pattern: AppBackgroundPattern.geometric,
    typography: FridayTypographyStyle.soft,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF4F948A),
  ),
  sapphireCrescentNight(
    id: 'sapphire_night',
    background: ShareBackgroundId.ramazanHilal,
    colors: <Color>[Color(0xFF213754), Color(0xFF1A2C43), Color(0xFF111D2E)],
    textColor: Color(0xFFF1F4F8),
    isLightPaper: false,
    pattern: AppBackgroundPattern.andalusian,
    typography: FridayTypographyStyle.bold,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF7CA8D6),
  ),
  qudsSandSlate(
    id: 'quds_sand',
    background: ShareBackgroundId.cumaMihrab,
    colors: <Color>[Color(0xFF437E75), Color(0xFF355C7A), Color(0xFF1E3242)],
    textColor: Color(0xFFFCFBF8),
    isLightPaper: false,
    pattern: AppBackgroundPattern.calligraphy,
    typography: FridayTypographyStyle.geometric,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF8CD1C4),
  ),
  emeraldLanternGlow(
    id: 'emerald_lantern',
    background: ShareBackgroundId.kandilDark,
    colors: <Color>[Color(0xFF1A433D), Color(0xFF16363A), Color(0xFF0F222A)],
    textColor: Color(0xFFF6FAF8),
    isLightPaper: false,
    pattern: AppBackgroundPattern.iznikTile,
    typography: FridayTypographyStyle.bold,
    hasMihrabFrame: false,
    hasMinimalRule: false,
    hasCornerOrnament: false,
    glowColor: Color(0xFF83D5C5),
  ),
  ivoryAndalusianDay(
    id: 'ivory_andalusian',
    background: ShareBackgroundId.sukurDuaLight,
    colors: <Color>[Color(0xFFFBF8F2), Color(0xFFF3EFE7), Color(0xFFEAE5DB)],
    textColor: Color(0xFF262B2D),
    isLightPaper: true,
    pattern: AppBackgroundPattern.andalusian,
    typography: FridayTypographyStyle.modern,
    hasMihrabFrame: false,
    hasMinimalRule: true,
    hasCornerOrnament: false,
    glowColor: Color(0xFF4F948A),
  );

  const FridayCardTemplate({
    required this.id,
    required this.background,
    required this.colors,
    required this.textColor,
    required this.isLightPaper,
    required this.pattern,
    required this.typography,
    required this.hasMihrabFrame,
    required this.hasMinimalRule,
    required this.hasCornerOrnament,
    required this.glowColor,
  });

  final String id;
  final ShareBackgroundId background;
  final List<Color> colors;
  final Color textColor;
  final bool isLightPaper;
  final AppBackgroundPattern pattern;
  final FridayTypographyStyle typography;
  final bool hasMihrabFrame;
  final bool hasMinimalRule;
  final bool hasCornerOrnament;
  final Color glowColor;
}

/// Cuma Mesajları Stüdyosu:
/// - 5 kategori (`Dualı`, `Kısa & Öz`, `Ayet & Hadisli`, `Tefekkür`, `Aile & Dost`) × 12 = 60 özgün mesaj
/// - 8 özgün kart şablonu (galeride karma görünüm + tek dokunuş "Şablon Karıştır")
/// - 9:16 Hikâye & 4:5 Gönderi oranlı yüksek çözünürlüklü PNG paylaşım stüdyosu.
class FridayMessagesScreen extends ConsumerStatefulWidget {
  const FridayMessagesScreen({super.key});

  @override
  ConsumerState<FridayMessagesScreen> createState() =>
      _FridayMessagesScreenState();
}

class _FridayMessagesScreenState extends ConsumerState<FridayMessagesScreen> {
  FridayMessageCategory? _selectedCategory;
  late final PageController _pageController;
  int _activeIndex = 0;
  int _templateShuffleOffset = 0;
  FridayTypographyStyle? _typographyOverride;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.86);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<CuratedFridayMessage> get _filteredMessages {
    if (_selectedCategory == null) return kCuratedFridayMessages;
    return kCuratedFridayMessages
        .where((CuratedFridayMessage m) => m.category == _selectedCategory)
        .toList();
  }

  FridayCardTemplate _templateForIndex(int index) {
    final int len = FridayCardTemplate.values.length;
    return FridayCardTemplate.values[(index + _templateShuffleOffset) % len];
  }

  void _selectCategory(FridayMessageCategory? cat) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = cat;
      _activeIndex = 0;
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _shuffleTemplates() {
    HapticFeedback.mediumImpact();
    setState(() {
      _templateShuffleOffset =
          (_templateShuffleOffset + 1) % FridayCardTemplate.values.length;
    });
  }

  QuickSharePayload _buildPayload(
    CuratedFridayMessage item,
    AppLanguage lang,
    AppL10n l10n,
  ) {
    final String catLabel = l10n.t(item.category.l10nKey);
    return QuickSharePayload(
      categoryLabel: '${l10n.t('fridayMessagesTitle')} · $catLabel',
      title: item.titleFor(lang),
      body: item.bodyFor(lang),
      arabicText: item.arabicAccent,
      sourceRef: item.sourceRef ?? l10n.t('fridayMessagesTitle'),
      subject: '${l10n.t('fridayMessagesTitle')} — ${item.titleFor(lang)}',
    );
  }

  Future<void> _copyDirect(
    CuratedFridayMessage item,
    AppLanguage lang,
    AppL10n l10n,
  ) async {
    HapticFeedback.lightImpact();
    final String text =
        _buildPayload(item, lang, l10n).formattedText(l10n.t('appName'));
    await ref.read(contentShareServiceProvider).copyText(text);
    if (!mounted) return;
    showAppSnackBar(context, l10n.t('copied'), isSuccess: true);
  }

  Future<void> _shareDirect(
    CuratedFridayMessage item,
    AppLanguage lang,
    AppL10n l10n,
  ) async {
    HapticFeedback.lightImpact();
    final QuickSharePayload payload = _buildPayload(item, lang, l10n);
    final ShareOutcome outcome =
        await ref.read(contentShareServiceProvider).shareText(
              text: payload.formattedText(l10n.t('appName')),
              subject: payload.subject,
            );
    if (!mounted) return;
    final String msg = switch (outcome) {
      ShareOutcome.shared => l10n.t('shareOpened'),
      ShareOutcome.copiedFallback => l10n.t('shareCopiedFallback'),
      ShareOutcome.failed => l10n.t('shareFailed'),
    };
    showAppSnackBar(
      context,
      msg,
      isSuccess: outcome == ShareOutcome.shared,
      isError: outcome == ShareOutcome.failed,
    );
  }

  void _openPatternPicker(AppL10n l10n) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext bCtx, WidgetRef bRef, _) {
            final AppAppearanceState app = bRef.watch(appAppearanceProvider);
            final ThemeData theme = Theme.of(bCtx);
            return AppBottomSheetShell(
              key: const ValueKey<String>('friday_pattern_sheet'),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.t('aaBgPatternTitle'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final AppBackgroundPattern p
                            in AppBackgroundPattern.values)
                          AppPillChip(
                            key: ValueKey<String>(
                              'friday_pattern_${p.storageKey}',
                            ),
                            label: l10n.t(p.l10nKey),
                            selected: app.backgroundPattern == p,
                            onTap: () {
                              bRef
                                  .read(appAppearanceProvider.notifier)
                                  .setBackgroundPattern(p);
                              Navigator.of(bCtx).pop();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(bCtx).pop();
                        _shuffleTemplates();
                      },
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                      label: Text(l10n.t('fridayShuffleTemplate')),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openExportStudio(
    CuratedFridayMessage item,
    FridayCardTemplate template,
    AppLanguage lang,
    AppL10n l10n,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => _FridayExportStudioSheet(
        item: item,
        initialTemplate: template,
        initialTypography: _typographyOverride,
        lang: lang,
        l10n: l10n,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final List<CuratedFridayMessage> messages = _filteredMessages;
    final int safeIndex =
        messages.isEmpty ? 0 : _activeIndex.clamp(0, messages.length - 1);
    final CuratedFridayMessage activeMessage = messages[safeIndex];
    final FridayCardTemplate activeTemplate = _templateForIndex(safeIndex);

    return Scaffold(
      body: AmbientGeometricBackdrop(
        patternOpacity: isDark ? 0.055 : 0.048,
        child: SafeArea(
          child: Column(
            key: const ValueKey<String>('friday_messages_screen'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1) Üst başlık: Geri · `Cuma Mesajları` · Şablon Karıştır
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  10,
                  AppTheme.pageHorizontalPadding,
                  10,
                ),
                child: Row(
                  children: [
                    AppTactileScale(
                      key: const ValueKey<String>('friday_back_button'),
                      borderRadius: 99,
                      pressedScale: 0.92,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.surface.withValues(alpha: 0.92),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 17,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            l10n.t('fridayStudioTitle'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${safeIndex + 1} / ${messages.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.textSecondary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppTactileScale(
                      key: const ValueKey<String>('friday_shuffle_template_btn'),
                      borderRadius: 99,
                      pressedScale: 0.94,
                      onTap: _shuffleTemplates,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.surface.withValues(alpha: 0.92),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.shuffle_rounded,
                          size: 18,
                          color: tokens.accentStart,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AppTactileScale(
                      key: const ValueKey<String>('friday_pattern_button'),
                      borderRadius: 99,
                      pressedScale: 0.94,
                      onTap: () => _openPatternPicker(l10n),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.surface.withValues(alpha: 0.92),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: const AppSvgIcon(
                          AppSvgIconName.settings,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2) 5 Kategori Hapları
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.pageHorizontalPadding,
                  ),
                  children: [
                    AppPillChip(
                      key: const ValueKey<String>('friday_cat_all'),
                      label: l10n.t('fridayCatAll'),
                      selected: _selectedCategory == null,
                      onTap: () => _selectCategory(null),
                    ),
                    const SizedBox(width: 8),
                    for (final FridayMessageCategory cat
                        in FridayMessageCategory.values) ...[
                      AppPillChip(
                        key: ValueKey<String>('friday_cat_${cat.name}'),
                        label: l10n.t(cat.l10nKey),
                        selected: _selectedCategory == cat,
                        onTap: () => _selectCategory(cat),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3) 8 Karma Şablonlu Kaydırılabilir Tasarım Kartları
              Expanded(
                child: PageView.builder(
                  key: const ValueKey<String>('friday_cards_pageview'),
                  controller: _pageController,
                  itemCount: messages.length,
                  onPageChanged: (int idx) {
                    HapticFeedback.selectionClick();
                    setState(() => _activeIndex = idx);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final CuratedFridayMessage item = messages[index];
                    final bool isCurrent = index == safeIndex;
                    final FridayCardTemplate tmpl = _templateForIndex(index);
                    return AnimatedScale(
                      scale: isCurrent ? 1.0 : 0.93,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: _FridayDesignCard(
                          key: ValueKey<String>('friday_msg_card_${item.id}'),
                          item: item,
                          template: tmpl,
                          typographyOverride: _typographyOverride,
                          lang: lang,
                          l10n: l10n,
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // 4) Şablon hızlı nokta seçicisi (8 şablon)
              Center(
                child: Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int t = 0; t < FridayCardTemplate.values.length; t++)
                      GestureDetector(
                        key: ValueKey<String>(
                          'friday_template_dot_${FridayCardTemplate.values[t].id}',
                        ),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            final int len = FridayCardTemplate.values.length;
                            _templateShuffleOffset =
                                ((t - safeIndex) % len + len) % len;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: activeTemplate.index == t ? 24 : 14,
                          height: 14,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: FridayCardTemplate.values[t].colors
                                  .take(2)
                                  .toList(),
                            ),
                            borderRadius: BorderRadius.circular(99),
                            border: activeTemplate.index == t
                                ? Border.all(
                                    color: tokens.textPrimary,
                                    width: 1.6,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 4b) Tipografi stili hızlı seçicisi (5 modern farklı yazı karakteri)
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.pageHorizontalPadding,
                  ),
                  children: [
                    for (final FridayTypographyStyle style
                        in FridayTypographyStyle.values) ...[
                      Builder(
                        builder: (_) {
                          final FridayTypographyStyle effective =
                              _typographyOverride ?? activeTemplate.typography;
                          final bool selected = effective == style;
                          return GestureDetector(
                            key: ValueKey<String>('friday_typo_${style.id}'),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _typographyOverride = style);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: selected
                                    ? const LinearGradient(
                                        colors: AppColors.primaryGradient,
                                      )
                                    : null,
                                color: selected
                                    ? null
                                    : (isDark
                                        ? AppColors.darkSoftSurface
                                        : AppColors.cardSurface
                                            .withValues(alpha: 0.90)),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                style.label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFamily: style.bodyFont,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? Colors.white
                                      : tokens.textPrimary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 7),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 5) 3 Net Hap Aksiyon: `Kopyala`, `Paylaş`, `PNG Kaydet` (9:16 & 4:5 Stüdyo)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  0,
                  AppTheme.pageHorizontalPadding,
                  18,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _FridayActionPill(
                        key: const ValueKey<String>('friday_action_copy'),
                        label: l10n.t('copy'),
                        primary: false,
                        isDark: isDark,
                        onTap: () => _copyDirect(activeMessage, lang, l10n),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FridayActionPill(
                        key: const ValueKey<String>('friday_action_share'),
                        label: l10n.t('shareAction'),
                        primary: false,
                        isDark: isDark,
                        onTap: () => _shareDirect(activeMessage, lang, l10n),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _FridayActionPill(
                        key: const ValueKey<String>('friday_action_png'),
                        label: l10n.t('fridaySavePng'),
                        primary: true,
                        isDark: isDark,
                        leadingIcon: const AppSvgIcon(
                          AppSvgIconName.share,
                          size: 16,
                          onGradient: true,
                        ),
                        onTap: () => _openExportStudio(
                          activeMessage,
                          activeTemplate,
                          lang,
                          l10n,
                        ),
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

class _FridayDesignCard extends StatelessWidget {
  const _FridayDesignCard({
    super.key,
    required this.item,
    required this.template,
    this.typographyOverride,
    required this.lang,
    required this.l10n,
  });

  final CuratedFridayMessage item;
  final FridayCardTemplate template;
  final FridayTypographyStyle? typographyOverride;
  final AppLanguage lang;
  final AppL10n l10n;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final FridayTypographyStyle typo = typographyOverride ?? template.typography;
    final String bodyFontFamily =
        lang.isRtl ? AppTheme.arabicUiFontFamily : typo.bodyFont;
    final String brandFontFamily =
        lang.isRtl ? AppTheme.arabicUiFontFamily : AppTheme.bodyFontFamily;
    final Color fg = template.textColor;
    final Color motifColor =
        template.isLightPaper ? AppColors.sagePrimary : Colors.white;
    final ({String displayBody, String? displaySignature}) resolvedCopy =
        resolveFridayCardCopy(
      item.bodyFor(lang),
      l10n.t(item.category.signatureL10nKey),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: template.colors,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.elevatedCard(theme.brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // 0) Yumuşak ve düşük opaklıklı atmosferik arka plan görseli (metni asla bastırmaz)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: template.isLightPaper ? 0.34 : 0.42,
                  child: Image.asset(
                    template.background.assetPath,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            // Okunabilirlik için yumuşak atmosferik merkez tülü
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: template.isLightPaper
                          ? <Color>[
                              template.colors.first.withValues(alpha: 0.34),
                              template.colors[1].withValues(alpha: 0.56),
                              template.colors.last.withValues(alpha: 0.42),
                            ]
                          : <Color>[
                              template.colors.first.withValues(alpha: 0.24),
                              template.colors[1].withValues(alpha: 0.48),
                              template.colors.last.withValues(alpha: 0.54),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            // 1) Katmanlı ışık parıltısı (üst merkez yumuşak kandil halesi)
            Positioned(
              top: -42,
              left: 0,
              right: 0,
              height: 180,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.35),
                      radius: 0.85,
                      colors: <Color>[
                        template.glowColor.withValues(
                          alpha: template.isLightPaper ? 0.12 : 0.20,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 2) Şablona özel çok hafif doku (0.024 opaklık — yalnızca kenarlarda nefes alır)
            Positioned.fill(
              child: IgnorePointer(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect bounds) => RadialGradient(
                    center: Alignment.center,
                    radius: 0.88,
                    colors: <Color>[
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.52),
                      Colors.white.withValues(alpha: 0.90),
                    ],
                    stops: const <double>[0.0, 0.55, 1.0],
                  ).createShader(bounds),
                  child: buildAmbientPatternOverlay(
                    pattern: template.pattern,
                    lineColor: motifColor,
                    accentColor: motifColor,
                    opacity: 0.024,
                    showArcs: false,
                    cellSize: 92,
                    isDarkOverride: !template.isLightPaper,
                  ),
                ),
              ),
            ),

            // 3) Köşe tezyinatı (ince L-süsleme)
            if (template.hasCornerOrnament)
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: CustomPaint(
                      painter: _CardCornerOrnamentPainter(
                        color: motifColor.withValues(
                          alpha: template.isLightPaper ? 0.22 : 0.18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // 4) Mihrap kemeri şablonu için zarif iç kemer silueti
            if (template.hasMihrabFrame)
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CustomPaint(
                      painter: _CardMihrabOutlinePainter(
                        color: motifColor.withValues(
                          alpha: template.isLightPaper ? 0.20 : 0.18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // 5) Sade kart kompozisyonu: ÜSTTE KATEGORİ BAŞLIĞI YOK,
            //    metin + uyumlu konumlu tek imza birlikte ortada, altta ince marka işareti
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 26, 28, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (template.hasMinimalRule)
                    Center(
                      child: Container(
                        width: 34,
                        height: 2,
                        decoration: BoxDecoration(
                          color: motifColor.withValues(
                            alpha: template.isLightPaper ? 0.36 : 0.28,
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.arabicAccent != null) ...[
                              Text(
                                item.arabicAccent!,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: AppTheme.arabicScriptStyle(
                                  fontSize: 21,
                                  height: 1.72,
                                  color: fg.withValues(alpha: 0.90),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            Text(
                              resolvedCopy.displayBody,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontFamily: bodyFontFamily,
                                fontSize: typo.bodySize,
                                fontWeight: typo.bodyWeight,
                                letterSpacing:
                                    lang.isRtl ? 0 : typo.letterSpacing,
                                height: lang.isRtl ? 1.68 : typo.bodyHeight,
                                color: fg,
                              ),
                            ),
                            if (item.sourceRef != null &&
                                item.sourceRef!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                item.sourceRef!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFamily: brandFontFamily,
                                  color: fg.withValues(alpha: 0.72),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (resolvedCopy.displaySignature != null) ...[
                              const SizedBox(height: 18),
                              Container(
                                width: 28,
                                height: 1.4,
                                decoration: BoxDecoration(
                                  color: fg.withValues(alpha: 0.34),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                resolvedCopy.displaySignature!,
                                key: ValueKey<String>(
                                  'friday_card_signature_${item.id}',
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: lang.isRtl
                                      ? AppTheme.arabicFontFamily
                                      : (typo.useHandwritingSignature
                                          ? 'Caveat'
                                          : 'Montserrat'),
                                  fontSize: lang.isRtl
                                      ? 20
                                      : typo.signatureSize,
                                  fontWeight: typo.useHandwritingSignature
                                      ? FontWeight.w600
                                      : FontWeight.w700,
                                  letterSpacing:
                                      (!lang.isRtl &&
                                              !typo.useHandwritingSignature)
                                          ? 1.8
                                          : 0.0,
                                  height: 1.18,
                                  color: fg.withValues(alpha: 0.94),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      BrandLogo(
                        size: 17,
                        forceOnDark: !template.isLightPaper,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.t('appName'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFamily: brandFontFamily,
                            fontWeight: FontWeight.w600,
                            letterSpacing: lang.isRtl ? 0 : 0.3,
                            color: fg.withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardCornerOrnamentPainter extends CustomPainter {
  const _CardCornerOrnamentPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const double len = 18;
    // Top-left
    canvas.drawLine(const Offset(0, len), Offset.zero, p);
    canvas.drawLine(Offset.zero, const Offset(len, 0), p);
    // Top-right
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width, 0), p);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), p);
    // Bottom-left
    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height), p);
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), p);
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - len, size.height),
      Offset(size.width, size.height),
      p,
    );
    canvas.drawLine(
      Offset(size.width, size.height - len),
      Offset(size.width, size.height),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _CardCornerOrnamentPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CardMihrabOutlinePainter extends CustomPainter {
  const _CardMihrabOutlinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final double cx = size.width / 2;
    final double shoulderY = size.height * 0.22;
    final Path arch = Path()
      ..moveTo(8, size.height - 8)
      ..lineTo(8, shoulderY)
      ..cubicTo(
        8,
        size.height * 0.10,
        cx - size.width * 0.14,
        size.height * 0.04,
        cx,
        4,
      )
      ..cubicTo(
        cx + size.width * 0.14,
        size.height * 0.04,
        size.width - 8,
        size.height * 0.10,
        size.width - 8,
        shoulderY,
      )
      ..lineTo(size.width - 8, size.height - 8)
      ..close();
    canvas.drawPath(arch, p);
  }

  @override
  bool shouldRepaint(covariant _CardMihrabOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 9:16 Hikâye & 4:5 Gönderi oranlı Cuma Kartı PNG Paylaşım Stüdyosu.
class _FridayExportStudioSheet extends ConsumerStatefulWidget {
  const _FridayExportStudioSheet({
    required this.item,
    required this.initialTemplate,
    this.initialTypography,
    required this.lang,
    required this.l10n,
  });

  final CuratedFridayMessage item;
  final FridayCardTemplate initialTemplate;
  final FridayTypographyStyle? initialTypography;
  final AppLanguage lang;
  final AppL10n l10n;

  @override
  ConsumerState<_FridayExportStudioSheet> createState() =>
      _FridayExportStudioSheetState();
}

class _FridayExportStudioSheetState
    extends ConsumerState<_FridayExportStudioSheet> {
  final GlobalKey _captureKey = GlobalKey();
  late FridayCardTemplate _template = widget.initialTemplate;
  late FridayTypographyStyle? _typographyOverride = widget.initialTypography;
  bool _isStory9x16 = false;
  bool _busy = false;

  Future<void> _exportPng() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final Uint8List? bytes = await WidgetCardCapture.capturePng(
        _captureKey,
        pixelRatio: 3.0,
      );
      if (bytes == null) {
        if (mounted) {
          showAppSnackBar(
            context,
            widget.l10n.t('shareFailed'),
            isError: true,
          );
        }
        return;
      }
      final String ratioTag = _isStory9x16 ? '9x16' : '4x5';
      final ShareOutcome outcome =
          await ref.read(contentShareServiceProvider).shareImage(
                bytes: bytes,
                fileName: 'kissadan_cuma_${widget.item.id}_$ratioTag.png',
                text: widget.item.bodyFor(widget.lang),
                subject: widget.l10n.t('fridayMessagesTitle'),
              );
      if (!mounted) return;
      final String msg = switch (outcome) {
        ShareOutcome.shared => widget.l10n.t('shareOpened'),
        ShareOutcome.copiedFallback => widget.l10n.t('shareCopiedFallback'),
        ShareOutcome.failed => widget.l10n.t('shareFailed'),
      };
      showAppSnackBar(
        context,
        msg,
        isSuccess: outcome == ShareOutcome.shared,
        isError: outcome == ShareOutcome.failed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final double ratio = _isStory9x16 ? (9 / 16) : (4 / 5);

    return AppBottomSheetShell(
      key: const ValueKey<String>('friday_export_studio_sheet'),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.l10n.t('fridayExportTitle'),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: widget.l10n.t('close'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 9:16 Hikâye | 4:5 Gönderi Oran Seçici
            Row(
              children: [
                Expanded(
                  child: AppPillChip(
                    key: const ValueKey<String>('friday_ratio_9x16'),
                    label: widget.l10n.t('fridayRatioStory'),
                    leadingIcon: Icons.smartphone_rounded,
                    selected: _isStory9x16,
                    onTap: () => setState(() => _isStory9x16 = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppPillChip(
                    key: const ValueKey<String>('friday_ratio_4x5'),
                    label: widget.l10n.t('fridayRatioPost'),
                    leadingIcon: Icons.crop_portrait_rounded,
                    selected: !_isStory9x16,
                    onTap: () => setState(() => _isStory9x16 = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Canlı yüksek çözünürlüklü PNG önizleme
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: _isStory9x16 ? 330 : 290,
                  maxWidth: 280,
                ),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: RepaintBoundary(
                    key: _captureKey,
                    child: _FridayDesignCard(
                      item: widget.item,
                      template: _template,
                      typographyOverride: _typographyOverride,
                      lang: widget.lang,
                      l10n: widget.l10n,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 8 Şablon seçici şeridi
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final FridayCardTemplate t in FridayCardTemplate.values)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _template = t);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: _template == t ? 32 : 24,
                      height: 24,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: t.colors.take(2).toList(),
                        ),
                        borderRadius: BorderRadius.circular(99),
                        border: _template == t
                            ? Border.all(
                                color: tokens.textPrimary,
                                width: 2,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // 5 Tipografi stili seçicisi
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final FridayTypographyStyle st
                    in FridayTypographyStyle.values)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _typographyOverride = st);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: (_typographyOverride ?? _template.typography) ==
                                st
                            ? const LinearGradient(
                                colors: AppColors.primaryGradient,
                              )
                            : null,
                        color: (_typographyOverride ?? _template.typography) ==
                                st
                            ? null
                            : tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        st.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: st.bodyFont,
                          fontWeight:
                              (_typographyOverride ?? _template.typography) ==
                                      st
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                          color:
                              (_typographyOverride ?? _template.typography) ==
                                      st
                                  ? Colors.white
                                  : tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final String txt =
                        '${widget.item.bodyFor(widget.lang)}\n— ${widget.l10n.t('appName')}';
                    await ref.read(contentShareServiceProvider).copyText(txt);
                    if (context.mounted) {
                      showAppSnackBar(
                        context,
                        widget.l10n.t('copied'),
                        isSuccess: true,
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: Text(widget.l10n.t('copy')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey<String>('friday_export_png_confirm'),
                    onPressed: _busy ? null : _exportPng,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(widget.l10n.t('fridaySavePng')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FridayActionPill extends StatelessWidget {
  const _FridayActionPill({
    super.key,
    required this.label,
    required this.primary,
    required this.isDark,
    required this.onTap,
    this.leadingIcon,
  });

  final String label;
  final bool primary;
  final bool isDark;
  final VoidCallback onTap;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    return AppTactileScale(
      onTap: onTap,
      borderRadius: 99,
      pressedScale: 0.95,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          gradient: primary ? tokens.primaryLinearGradient : null,
          color: primary ? null : tokens.surface,
          borderRadius: BorderRadius.circular(99),
          boxShadow: AppShadows.softCard(theme.brightness),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                leadingIcon!,
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: primary ? tokens.onAccent : tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
