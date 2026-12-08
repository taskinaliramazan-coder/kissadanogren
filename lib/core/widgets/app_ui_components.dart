import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../theme/app_theme.dart';

/// Tüm uygulama için standart 2 saniyelik, takılmayan `floating` SnackBar yardımcısı.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isSuccess = false,
  bool isError = false,
  Duration duration = const Duration(seconds: 2),
}) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  Color? bg;
  if (isSuccess) {
    bg = AppColors.success;
  } else if (isError) {
    bg = isDark ? AppColors.darkError : AppColors.error;
  }
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: (isError && isDark)
                ? AppColors.nightGround
                : AppColors.cardSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        duration: duration,
      ),
    );
}

/// Sayfa geçişlerinde aktif SnackBar'ları otomatik temizleyen `NavigatorObserver`.
class SnackBarClearingNavigatorObserver extends NavigatorObserver {
  SnackBarClearingNavigatorObserver(this.messengerKey);

  final GlobalKey<ScaffoldMessengerState> messengerKey;

  void _clear() {
    messengerKey.currentState?.clearSnackBars();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _clear();
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _clear();
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _clear();
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _clear();
    super.didRemove(route, previousRoute);
  }
}

/// Dokunulduğunda hafif ölçeklenme (`AnimatedScale`) ve `HapticFeedback.lightImpact()`
/// üreten dokunsal etkileşim sarmalayıcısı.
class AppTactileScale extends StatefulWidget {
  const AppTactileScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.968,
    this.borderRadius = AppTheme.cardRadius,
    this.enableHaptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final double borderRadius;
  final bool enableHaptic;

  @override
  State<AppTactileScale> createState() => _AppTactileScaleState();
}

class _AppTactileScaleState extends State<AppTactileScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    if (widget.enableHaptic) {
      HapticFeedback.lightImpact();
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1.0,
      duration: const Duration(milliseconds: 115),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _handleTap,
          onHighlightChanged: _setPressed,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 0px kenarlıklı, buzlu cam etkili (`BackdropFilter`) yüzey kapsayıcısı.
class AppFrostedSurface extends StatelessWidget {
  const AppFrostedSurface({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.padding = EdgeInsets.zero,
    this.blurSigma = 16,
    this.color,
    this.shadows,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double blurSigma;
  final Color? color;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final Color fill = color ??
        tokens.surface.withValues(
          alpha: brightness == Brightness.dark ? 0.84 : 0.88,
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows ?? AppShadows.softCard(brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Menü ve araç kutucukları için çerçevesiz (0px), yumuşak yüzey tonlu ikon rozeti.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.child,
    required this.foreground,
    required this.background,
    this.size = 44,
    this.borderRadius = 14,
  });

  final Widget child;
  final Color foreground;
  final Color background;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            background,
            Color.lerp(
                  background,
                  foreground,
                  isDark ? 0.14 : 0.08,
                ) ??
                background,
          ],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// 0px Çerçeve Kuralı standart kart bileşeni:
/// - 1px parlak kenarlık yok; kart ayrımı yüzey tonu (`cardSurfaceA` / `cardSurfaceB`),
///   ince üst ışık yansıması, yumuşak gölge ve isteğe bağlı düşük opaklıklı köşe motifiyle sağlanır.
/// - Dokunulabilir kartlarda otomatik `AnimatedScale` + `HapticFeedback.lightImpact()`.
class AppStandardCard extends StatelessWidget {
  const AppStandardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = AppTheme.cardRadius,
    this.onTap,
    this.tinted = false,
    this.surfaceVariant = 0,
    this.showCornerMotif = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool tinted;

  /// `0` -> `cardSurfaceA`, `1` -> `cardSurfaceB` (%3–5 komşu kart ton ayrımı).
  final int surfaceVariant;

  /// Kart köşesine gömülü `0.035–0.05` opaklıklı geometrik motif dokusu.
  final bool showCornerMotif;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final Color baseBg = backgroundColor ??
        (tinted
            ? tokens.cardSurfaceB
            : tokens.cardSurfaceForIndex(surfaceVariant));

    final Widget innerContent = Stack(
      children: [
        // İnce üst kenar ışık yansıması (çerçevesiz katman hissi)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 1.4,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Colors.transparent,
                    Colors.white.withValues(alpha: isDark ? 0.08 : 0.65),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showCornerMotif)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SubtleCardCornerMotifPainter(
                  color: isDark ? tokens.textPrimary : tokens.accentStart,
                  opacity: isDark ? 0.045 : 0.042,
                ),
              ),
            ),
          ),
        Padding(padding: padding, child: child),
      ],
    );

    final Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: AppShadows.softCard(brightness),
      ),
      child: Material(
        color: baseBg,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: innerContent,
      ),
    );

    if (onTap == null) return surface;
    return AppTactileScale(
      onTap: onTap,
      borderRadius: borderRadius,
      child: surface,
    );
  }
}

class _SubtleCardCornerMotifPainter extends CustomPainter {
  const _SubtleCardCornerMotifPainter({
    required this.color,
    required this.opacity,
  });

  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color.withValues(alpha: opacity.clamp(0.03, 0.06))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final Offset c = Offset(size.width - 10, size.height - 10);
    const double r = 28;
    canvas.drawCircle(c, r, stroke);
    canvas.drawCircle(c, r * 0.56, stroke);
    final Path p1 = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(p1, stroke);
    final double d = r * 0.707;
    final Path p2 = Path()
      ..moveTo(c.dx - d, c.dy - d)
      ..lineTo(c.dx + d, c.dy - d)
      ..lineTo(c.dx + d, c.dy + d)
      ..lineTo(c.dx - d, c.dy + d)
      ..close();
    canvas.drawPath(p2, stroke);
  }

  @override
  bool shouldRepaint(covariant _SubtleCardCornerMotifPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}

/// 0px kenarlıklı, yumuşak köşeli, yüzey tonlu, ikon rozetli ve dokunsal araç kutucuğu.
class AppTactileTile extends StatelessWidget {
  const AppTactileTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.accent,
    required this.onTap,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.borderRadius = 18,
  });

  final Widget icon;
  final String title;
  final String? subtitle;
  final ModuleAccent accent;
  final VoidCallback onTap;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color fg = accent.foreground(brightness);
    final Color tint = accent.tint(brightness);
    final Color cardBg = isDark ? AppColors.nightCard : AppColors.cardSurface;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: Row(
          children: [
            AppIconBadge(
              foreground: fg,
              background: tint,
              size: 42,
              borderRadius: 13,
              child: icon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: isDark ? AppColors.darkInkText : AppColors.inkText,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.lightMutedText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: fg.withValues(alpha: 0.85),
                ),
          ],
        ),
      ),
    );
  }
}

/// Standart bölüm başlığı (RTL uyumlu, taşmasız).
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Çerçevesiz seçilebilir hap (`BorderRadius.circular(24)`).
/// Aktif durumda sakin adaçayı -> sisli mavi gradienti (`#4F948A -> #3E698C`) kullanır.
class AppPillChip extends StatelessWidget {
  const AppPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leadingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color idleBg =
        isDark ? AppColors.darkSoftSurface : AppColors.cardSurface;
    final Color idleFg = isDark ? AppColors.darkInkText : AppColors.inkText;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: AppTheme.chipRadius,
      pressedScale: 0.955,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: AppColors.primaryGradient,
                )
              : null,
          color: selected ? null : idleBg,
          borderRadius: BorderRadius.circular(AppTheme.chipRadius),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.sagePrimary
                        .withValues(alpha: isDark ? 0.28 : 0.20),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : AppShadows.softCard(theme.brightness),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                size: 16,
                color: selected
                    ? AppColors.cardSurface
                    : (isDark
                        ? AppColors.sageHighlight
                        : AppColors.sagePrimary),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.cardSurface : idleFg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Standart Bottom Sheet kabuğu (`top radius 24`, üstte `36x4` drag handle).
class AppBottomSheetShell extends StatelessWidget {
  const AppBottomSheetShell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 20),
    this.showHandle = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.nightCard : AppColors.cardSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.sheetRadius),
          ),
        ),
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHandle) ...[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkMutedText.withValues(alpha: 0.38)
                        : AppColors.lightMutedText.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

/// Standart yükleniyor durumu.
class AppLoadingState extends StatelessWidget {
  const AppLoadingState({
    super.key,
    this.message,
    this.compact = false,
  });

  final String? message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppL10n l10n = AppL10n.fromContext(context);
    final String text = message ?? l10n.t('loading');

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Standart hata / boş durum kartı + "Tekrar Dene" aksiyonu.
class AppErrorRetryState extends StatelessWidget {
  const AppErrorRetryState({
    super.key,
    this.message,
    required this.onRetry,
    this.retryLabel,
  });

  final String? message;
  final VoidCallback onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppL10n l10n = AppL10n.fromContext(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color errColor = isDark ? AppColors.darkError : AppColors.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AppStandardCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: errColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.refresh_rounded,
                  color: errColor,
                  size: 24,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message ?? l10n.t('errorGeneric'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  retryLabel ?? l10n.t('retry'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
