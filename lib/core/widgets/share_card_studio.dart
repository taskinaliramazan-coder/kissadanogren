import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../sharing/share_service.dart';
import '../sharing/widget_card_capture.dart';
import '../theme/app_theme.dart';
import '../theme/app_visual_kit.dart';
import '../theme/appearance_provider.dart';
import 'app_svg_icons.dart';
import 'app_ui_components.dart';
import 'brand_logo.dart';
import 'pattern_painters.dart';

/// Tek dokunuşlu paylaşım alt menüsü ve tasarım kartı stüdyosu için ortak veri paketi.
@immutable
class QuickSharePayload {
  const QuickSharePayload({
    required this.categoryLabel,
    required this.title,
    required this.body,
    required this.sourceRef,
    this.arabicText,
    this.customShareText,
    this.subject,
  });

  final String categoryLabel;
  final String title;
  final String body;
  final String sourceRef;
  final String? arabicText;
  final String? customShareText;
  final String? subject;

  String formattedText(String appName) {
    if (customShareText != null && customShareText!.trim().isNotEmpty) {
      return customShareText!.trim();
    }
    final StringBuffer buf = StringBuffer();
    if (title.trim().isNotEmpty) {
      buf.writeln(title.trim());
      buf.writeln();
    }
    if (arabicText != null && arabicText!.trim().isNotEmpty) {
      buf.writeln(arabicText!.trim());
      buf.writeln();
    }
    buf.writeln(body.trim());
    if (sourceRef.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(sourceRef.trim());
    }
    buf.write('— $appName');
    return buf.toString();
  }
}

/// Ayet, hadis, dua, kıssa, takvim yaprağı ve Cuma mesajı kartlarında tutarlı,
/// tek dokunuşla kopyalama / metin paylaşımı / tasarım PNG kartı menüsünü açan paylaş ikonu.
class QuickShareIconButton extends ConsumerWidget {
  const QuickShareIconButton({
    super.key,
    required this.payload,
    this.size = 36,
    this.iconSize = 18,
    this.compact = false,
    this.onGradient = false,
  });

  final QuickSharePayload payload;
  final double size;
  final double iconSize;
  final bool compact;
  final bool onGradient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color fg = onGradient
        ? AppColors.cardSurface
        : (isDark ? AppColors.sageHighlight : AppColors.slateBluePrimary);
    final Color bg = onGradient
        ? Colors.white.withValues(alpha: 0.16)
        : (isDark
            ? AppColors.darkSoftSurface
            : AppColors.lightSoftSurface.withValues(alpha: 0.92));

    return Tooltip(
      message: l10n.t('shareAction'),
      child: AppTactileScale(
        onTap: () => showQuickShareSheet(context, ref, payload: payload),
        borderRadius: compact ? 10 : 12,
        pressedScale: 0.92,
        child: onGradient
            ? Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(compact ? 10 : 12),
                ),
                alignment: Alignment.center,
                child: AppSvgIcon(
                  AppSvgIconName.share,
                  size: iconSize,
                  onGradient: true,
                ),
              )
            : AppIconBadge(
                foreground: fg,
                background: bg,
                size: size,
                borderRadius: compact ? 10 : 12,
                child: AppSvgIcon(
                  AppSvgIconName.share,
                  size: iconSize,
                ),
              ),
      ),
    );
  }
}

/// Metin kopyalama, metin paylaşımı ve Tasarım Kartı (PNG) seçeneklerini sunan
/// hızlı, 4 dilli paylaşım alt sayfası.
Future<void> showQuickShareSheet(
  BuildContext context,
  WidgetRef ref, {
  required QuickSharePayload payload,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (BuildContext sheetCtx) {
      return _QuickShareSheetContent(
        parentContext: context,
        payload: payload,
      );
    },
  );
}

class _QuickShareSheetContent extends ConsumerWidget {
  const _QuickShareSheetContent({
    required this.parentContext,
    required this.payload,
  });

  final BuildContext parentContext;
  final QuickSharePayload payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final String shareText = payload.formattedText(l10n.t('appName'));

    return AppBottomSheetShell(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('shareSheetTitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.t('close'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Kısa içerik önizlemesi (0px çerçeve)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (payload.title.trim().isNotEmpty) ...[
                    Text(
                      payload.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    payload.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppTactileTile(
              key: const ValueKey<String>('quick_share_copy'),
              icon: Icon(
                Icons.copy_rounded,
                size: 20,
                color: AppColors.accentVakit.foreground(brightness),
              ),
              title: l10n.t('shareCopyTextTitle'),
              subtitle: l10n.t('shareCopyTextSub'),
              accent: AppColors.accentVakit,
              onTap: () async {
                await ref.read(contentShareServiceProvider).copyText(shareText);
                if (context.mounted) Navigator.of(context).pop();
                if (parentContext.mounted) {
                  showAppSnackBar(
                    parentContext,
                    l10n.t('copied'),
                    isSuccess: true,
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            AppTactileTile(
              key: const ValueKey<String>('quick_share_text'),
              icon: Icon(
                Icons.send_rounded,
                size: 20,
                color: AppColors.accentQuran.foreground(brightness),
              ),
              title: l10n.t('shareAsTextTitle'),
              subtitle: l10n.t('shareAsTextSub'),
              accent: AppColors.accentQuran,
              onTap: () async {
                final ShareOutcome outcome = await ref
                    .read(contentShareServiceProvider)
                    .shareText(
                      text: shareText,
                      subject: payload.subject ?? payload.title,
                    );
                if (context.mounted) Navigator.of(context).pop();
                if (parentContext.mounted) {
                  final String msg = switch (outcome) {
                    ShareOutcome.shared => l10n.t('shareOpened'),
                    ShareOutcome.copiedFallback =>
                      l10n.t('shareCopiedFallback'),
                    ShareOutcome.failed => l10n.t('shareFailed'),
                  };
                  showAppSnackBar(
                    parentContext,
                    msg,
                    isSuccess: outcome == ShareOutcome.shared,
                    isError: outcome == ShareOutcome.failed,
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            AppTactileTile(
              key: const ValueKey<String>('quick_share_png'),
              icon: const AppSvgIcon(
                AppSvgIconName.share,
                size: 20,
              ),
              title: l10n.t('shareAsCardTitle'),
              subtitle: l10n.t('shareAsCardSub'),
              accent: AppColors.accentKissa,
              onTap: () {
                Navigator.of(context).pop();
                if (parentContext.mounted) {
                  ShareCardStudioSheet.open(
                    parentContext,
                    categoryLabel: payload.categoryLabel,
                    title: payload.title,
                    body: payload.body,
                    sourceRef: payload.sourceRef,
                    arabicText: payload.arabicText,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Ortak PNG Paylaşım Stüdyosu sakin mat kurumsal temaları.
enum ShareCardThemeStyle {
  seljukTeal('shareThemeSageSlate'),
  aharPaper('shareThemeWarmPaper'),
  teheccudBrass('shareThemeDeepNight');

  const ShareCardThemeStyle(this.l10nKey);
  final String l10nKey;
}

/// Paylaşım oranı: 4:5 Gönderi veya 9:16 Hikâye.
enum ShareCardAspect {
  portrait4x5('shareAspectPortrait4x5', 4 / 5),
  story9x16('shareAspectStory', 9 / 16);

  const ShareCardAspect(this.l10nKey, this.ratio);
  final String l10nKey;
  final double ratio;
}

/// Kıssa hisseleri, ayet, hadis, dua, takvim yaprağı ve Cuma mesajları için
/// ortak 4 dilli PNG Tasarım Kartı Stüdyosu (`RepaintBoundary` + revize rahle logo).
class ShareCardStudioSheet extends ConsumerStatefulWidget {
  const ShareCardStudioSheet({
    super.key,
    required this.categoryLabel,
    required this.title,
    required this.body,
    required this.sourceRef,
    this.arabicText,
    this.initialAspect = ShareCardAspect.portrait4x5,
  });

  final String categoryLabel;
  final String title;
  final String body;
  final String sourceRef;
  final String? arabicText;
  final ShareCardAspect initialAspect;

  static Future<void> open(
    BuildContext context, {
    required String categoryLabel,
    required String title,
    required String body,
    required String sourceRef,
    String? arabicText,
    ShareCardAspect initialAspect = ShareCardAspect.portrait4x5,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => ShareCardStudioSheet(
        categoryLabel: categoryLabel,
        title: title,
        body: body,
        sourceRef: sourceRef,
        arabicText: arabicText,
        initialAspect: initialAspect,
      ),
    );
  }

  @override
  ConsumerState<ShareCardStudioSheet> createState() =>
      _ShareCardStudioSheetState();
}

class _ShareCardStudioSheetState extends ConsumerState<ShareCardStudioSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  ShareCardThemeStyle _style = ShareCardThemeStyle.seljukTeal;
  late ShareCardAspect _aspect;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _aspect = widget.initialAspect;
  }

  Future<void> _sharePng(AppL10n l10n) async {
    if (_isSharing) return;
    HapticFeedback.lightImpact();
    setState(() => _isSharing = true);
    final String appName = l10n.t('appName');
    final String text =
        '${widget.title}\n\n${widget.body}\n\n${widget.sourceRef}\n— $appName';
    try {
      final Uint8List? bytes =
          await WidgetCardCapture.capturePng(_boundaryKey, pixelRatio: 3.0);
      if (bytes != null && bytes.isNotEmpty) {
        await ref.read(contentShareServiceProvider).shareImage(
              bytes: bytes,
              fileName: 'kissadan_ogren_kart.png',
              text: text,
              subject: widget.title,
            );
      } else {
        await ref.read(contentShareServiceProvider).shareText(
              text: text,
              subject: widget.title,
            );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final AppBackgroundPattern pattern = ref.watch(
      appAppearanceProvider.select((AppAppearanceState s) => s.backgroundPattern),
    );
    final bool isArabic = lang.isRtl;
    final String cardFont =
        isArabic ? AppTheme.arabicUiFontFamily : AppTheme.bodyFontFamily;
    final ThemeData theme = Theme.of(context);
    final bool isDarkUi = theme.brightness == Brightness.dark;

    final ({
      List<Color> gradient,
      String bgAsset,
      Color fg,
      Color muted,
      Color accent,
      bool isLightCard,
    }) palette = switch (_style) {
      ShareCardThemeStyle.seljukTeal => (
          gradient: const <Color>[
            Color(0xFF60988E),
            Color(0xFF456D84),
            Color(0xFF3A526B),
          ],
          bgAsset: ShareBackgroundId.cumaMihrab.assetPath,
          fg: AppColors.cardSurface,
          muted: AppColors.mistWhite.withValues(alpha: 0.84),
          accent: AppColors.mistWhite,
          isLightCard: false,
        ),
      ShareCardThemeStyle.aharPaper => (
          gradient: const <Color>[
            Color(0xFFF6F8F6),
            Color(0xFFE7F0ED),
            Color(0xFFE4ECF4),
          ],
          bgAsset: ShareBackgroundId.sukurDuaLight.assetPath,
          fg: AppColors.inkText,
          muted: AppColors.lightMutedText,
          accent: AppColors.sagePrimary,
          isLightCard: true,
        ),
      ShareCardThemeStyle.teheccudBrass => (
          gradient: const <Color>[
            Color(0xFF16272A),
            Color(0xFF13202A),
            Color(0xFF0E151B),
          ],
          bgAsset: ShareBackgroundId.ayetHadisDark.assetPath,
          fg: AppColors.darkInkText,
          muted: AppColors.darkMutedText,
          accent: AppColors.sageHighlight,
          isLightCard: false,
        ),
    };

    return AppBottomSheetShell(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('shareCardTitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.t('close'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final ShareCardThemeStyle s in ShareCardThemeStyle.values)
                  AppPillChip(
                    key: ValueKey<String>('share_theme_${s.name}'),
                    label: l10n.t(s.l10nKey),
                    selected: _style == s,
                    onTap: () => setState(() => _style = s),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // 4:5 Gönderi | 9:16 Hikâye oran seçici
            Container(
              key: const ValueKey<String>('share_aspect_segmented'),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDarkUi
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  for (final ShareCardAspect aspect in ShareCardAspect.values)
                    Expanded(
                      child: AppTactileScale(
                        key: ValueKey<String>('share_aspect_${aspect.name}'),
                        borderRadius: 20,
                        onTap: () => setState(() => _aspect = aspect),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: _aspect == aspect
                                ? const LinearGradient(
                                    colors: AppColors.primaryGradient,
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                l10n.t(aspect.l10nKey),
                                maxLines: 1,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: _aspect == aspect
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: _aspect == aspect
                                      ? AppColors.cardSurface
                                      : (isDarkUi
                                          ? AppColors.darkMutedText
                                          : AppColors.lightMutedText),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _aspect == ShareCardAspect.story9x16 ? 236 : 292,
                ),
                child: RepaintBoundary(
                  key: _boundaryKey,
                  child: AspectRatio(
                    aspectRatio: _aspect.ratio,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: palette.gradient,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppShadows.elevatedCard(theme.brightness),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Opacity(
                                  opacity: palette.isLightCard ? 0.34 : 0.42,
                                  child: Image.asset(
                                    palette.bgAsset,
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.medium,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        palette.gradient.first
                                            .withValues(alpha: 0.28),
                                        palette.gradient.last
                                            .withValues(alpha: 0.50),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Seçili arka plan dokusu (düşük, göz yormayan opaklık)
                            if (pattern == AppBackgroundPattern.geometric)
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: AmbientIslamicPatternPainter(
                                    lineColor: palette.accent,
                                    accentColor: palette.fg,
                                    opacity: palette.isLightCard ? 0.038 : 0.042,
                                    cellSize: 88,
                                    showArcs: false,
                                  ),
                                ),
                              )
                            else if (pattern == AppBackgroundPattern.calligraphy)
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: AmbientCalligraphyPainter(
                                    strokeColor: palette.accent,
                                    accentColor: palette.fg,
                                    opacity: palette.isLightCard ? 0.038 : 0.042,
                                  ),
                                ),
                              )
                            else
                              Positioned(
                                top: -60,
                                left: -40,
                                child: Container(
                                  width: 220,
                                  height: 220,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: <Color>[
                                        palette.accent.withValues(alpha: 0.18),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(26, 28, 26, 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: SingleChildScrollView(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.arabicText != null &&
                                                widget.arabicText!
                                                    .trim()
                                                    .isNotEmpty) ...[
                                              Text(
                                                widget.arabicText!,
                                                textAlign: TextAlign.center,
                                                textDirection: TextDirection.rtl,
                                                style: AppTheme.arabicScriptStyle(
                                                  fontSize: 21,
                                                  height: 1.8,
                                                  color: palette.fg,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                            ],
                                            Text(
                                              widget.body,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontFamily: isArabic
                                                    ? cardFont
                                                    : 'Bricolage Grotesque',
                                                fontSize: 18.5,
                                                fontWeight: FontWeight.w500,
                                                color: palette.fg,
                                                height: isArabic ? 1.65 : 1.50,
                                              ),
                                            ),
                                            if (widget.sourceRef
                                                    .trim()
                                                    .isNotEmpty &&
                                                widget.sourceRef.trim() !=
                                                    widget.categoryLabel
                                                        .trim()) ...[
                                              const SizedBox(height: 14),
                                              Container(
                                                width: 28,
                                                height: 1.4,
                                                decoration: BoxDecoration(
                                                  color: palette.fg
                                                      .withValues(alpha: 0.30),
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              Text(
                                                widget.sourceRef,
                                                textAlign: TextAlign.center,
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  fontFamily: cardFont,
                                                  color: palette.muted,
                                                  fontWeight: FontWeight.w600,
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
                                        forceOnDark: !palette.isLightCard,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.t('appName'),
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          fontFamily: cardFont,
                                          fontWeight: FontWeight.w600,
                                          color: palette.muted,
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
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppTactileScale(
              key: const ValueKey<String>('share_studio_png_button'),
              borderRadius: 16,
              onTap: _isSharing ? null : () => _sharePng(l10n),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isSharing)
                      const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const AppSvgIcon(
                        AppSvgIconName.share,
                        size: 18,
                        onGradient: true,
                      ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.t('shareStudioPngBtn'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.cardSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
