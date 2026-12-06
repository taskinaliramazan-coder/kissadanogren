import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../sharing/share_service.dart';
import '../sharing/widget_card_capture.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';
import 'pattern_painters.dart';

/// Ortak PNG Paylaşım Stüdyosu kurumsal temaları (Şartname Bölüm 7).
enum ShareCardThemeStyle {
  seljukTeal('Çini Petrolü'),
  aharPaper('Aharlı Kâğıt'),
  teheccudBrass('Teheccüd');

  const ShareCardThemeStyle(this.label);
  final String label;
}

/// Paylaşım oranı: 9:16 Hikâye veya 1:1 Kare.
enum ShareCardAspect {
  story9x16('9:16 Hikâye', 9 / 16),
  square1x1('1:1 Kare', 1.0);

  const ShareCardAspect(this.label, this.ratio);
  final String label;
  final double ratio;
}

/// Kıssa hisseleri, ayet, hadis, dua, takvim yaprağı ve özel gün tebrikleri için
/// ortak PNG Alıntı & Tebrik Kartı Stüdyosu (`RepaintBoundary` + yerel paylaşım).
class ShareCardStudioSheet extends ConsumerStatefulWidget {
  const ShareCardStudioSheet({
    super.key,
    required this.categoryLabel,
    required this.title,
    required this.body,
    required this.sourceRef,
    this.arabicText,
  });

  final String categoryLabel;
  final String title;
  final String body;
  final String sourceRef;
  final String? arabicText;

  static Future<void> open(
    BuildContext context, {
    required String categoryLabel,
    required String title,
    required String body,
    required String sourceRef,
    String? arabicText,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ShareCardStudioSheet(
        categoryLabel: categoryLabel,
        title: title,
        body: body,
        sourceRef: sourceRef,
        arabicText: arabicText,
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
  ShareCardAspect _aspect = ShareCardAspect.square1x1;
  bool _isSharing = false;

  Future<void> _sharePng() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final Uint8List? bytes =
          await WidgetCardCapture.capturePng(_boundaryKey, pixelRatio: 2.5);
      if (bytes != null && bytes.isNotEmpty) {
        await ref.read(contentShareServiceProvider).shareImage(
              bytes: bytes,
              fileName: 'kissadan_ogren_kart.png',
              text:
                  '${widget.title}\n\n${widget.body}\n\n${widget.sourceRef}\n— Kıssadan Öğren',
              subject: widget.title,
            );
      } else {
        await ref.read(contentShareServiceProvider).shareText(
              text:
                  '${widget.title}\n\n${widget.body}\n\n${widget.sourceRef}\n— Kıssadan Öğren',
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
    final ThemeData theme = Theme.of(context);
    final ({Color bg, Color fg, Color muted, Color accent, Color border}) colors =
        switch (_style) {
      ShareCardThemeStyle.seljukTeal => (
          bg: AppColors.seljukTeal,
          fg: AppColors.ivoryCard,
          muted: const Color(0xFFD9E7E8),
          accent: AppColors.matteBrassDark,
          border: AppColors.matteBrass,
        ),
      ShareCardThemeStyle.aharPaper => (
          bg: AppColors.aharPaper,
          fg: AppColors.inkText,
          muted: AppColors.lightMutedText,
          accent: AppColors.dawnCopper,
          border: AppColors.matteBrass,
        ),
      ShareCardThemeStyle.teheccudBrass => (
          bg: AppColors.nightGround,
          fg: AppColors.darkInkText,
          muted: AppColors.darkMutedText,
          accent: AppColors.matteBrassDark,
          border: AppColors.matteBrassDark,
        ),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Paylaşım Kartı Stüdyosu',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 3 Kurumsal Tema Seçici
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final ShareCardThemeStyle s
                      in ShareCardThemeStyle.values)
                    ChoiceChip(
                      key: ValueKey<String>('share_theme_${s.name}'),
                      label: Text(s.label),
                      selected: _style == s,
                      onSelected: (_) => setState(() => _style = s),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // 9:16 Hikâye & 1:1 Kare Oran Seçici
              SegmentedButton<ShareCardAspect>(
                key: const ValueKey<String>('share_aspect_segmented'),
                showSelectedIcon: false,
                segments: const <ButtonSegment<ShareCardAspect>>[
                  ButtonSegment<ShareCardAspect>(
                    value: ShareCardAspect.square1x1,
                    label: Text('1:1 Kare'),
                  ),
                  ButtonSegment<ShareCardAspect>(
                    value: ShareCardAspect.story9x16,
                    label: Text('9:16 Hikâye'),
                  ),
                ],
                selected: <ShareCardAspect>{_aspect},
                onSelectionChanged: (Set<ShareCardAspect> v) =>
                    setState(() => _aspect = v.first),
              ),
              const SizedBox(height: 14),
              // Önizleme ve RepaintBoundary PNG yakalama alanı
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _aspect == ShareCardAspect.story9x16 ? 250 : 320,
                  ),
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: AspectRatio(
                      aspectRatio: _aspect.ratio,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.bg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: colors.border, width: 1.2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: CornerGirihPainter(
                                    color: colors.accent,
                                    opacity: 0.09,
                                    showBottomLeft: true,
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: colors.border
                                            .withValues(alpha: 0.45),
                                        width: 0.8,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      widget.categoryLabel,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        color: colors.accent,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Flexible(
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
                                                textDirection:
                                                    TextDirection.rtl,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppTheme.arabicFontFamily,
                                                  fontSize: 21,
                                                  height: 1.6,
                                                  color: colors.fg,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                            ],
                                            Text(
                                              widget.title,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontFamily:
                                                    AppTheme.displayFontFamily,
                                                color: colors.accent,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              widget.body,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontFamily:
                                                    AppTheme.displayFontFamily,
                                                color: colors.fg,
                                                height: 1.5,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              widget.sourceRef,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const BrandLogo(size: 16),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Kıssadan Öğren',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colors.muted,
                                            letterSpacing: 0.4,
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
              FilledButton.icon(
                key: const ValueKey<String>('share_studio_png_button'),
                onPressed: _isSharing ? null : _sharePng,
                icon: _isSharing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_rounded, size: 18),
                label: const Text('PNG Olarak Paylaş'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
