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

/// Faz 1 standart kart bileşeni:
/// - `BorderRadius.circular(18)`
/// - `padding`: varsayılan `EdgeInsets.all(16)` (veya `18`)
/// - Light: `1px` `#DCE5E4` border + hafif gölge (`blurRadius: 16`, `offset: (0, 6)`, opaklık `0.05`)
/// - Dark: `1px` `#1F3550` border
class AppStandardCard extends StatelessWidget {
  const AppStandardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = AppTheme.cardRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color bg =
        backgroundColor ?? (isDark ? AppColors.nightCard : AppColors.cardSurface);
    final Color border =
        borderColor ?? (isDark ? AppColors.darkLine : AppColors.lightLine);

    final Widget content = Padding(padding: padding, child: child);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border, width: 1),
        boxShadow: AppShadows.softCard(brightness),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(borderRadius),
                child: content,
              )
            : content,
      ),
    );
  }
}

/// Faz 1 standart bölüm başlığı (RTL uyumlu, taşmasız).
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

/// Faz 1 standart seçilebilir chip (`BorderRadius.circular(24)`, padding `14x8`).
/// Aktifte `#1B6B68` + beyaz metin (Dark'ta `#2A8C87`), pasifte Soft Surface.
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
    final Color activeBg =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;
    final Color activeFg =
        isDark ? AppColors.darkInkText : AppColors.cardSurface;
    final Color idleBg =
        isDark ? AppColors.darkSoftSurface : AppColors.lightSoftSurface;
    final Color idleFg =
        isDark ? AppColors.darkInkText : AppColors.inkText;
    final Color idleBorder = isDark ? AppColors.darkLine : AppColors.lightLine;

    return Material(
      color: selected ? activeBg : idleBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
        side: BorderSide(
          color: selected ? activeBg : idleBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 16,
                  color: selected ? activeFg : idleFg,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected ? activeFg : idleFg,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

/// Faz 1 standart Bottom Sheet kabuğu (`top radius 24`, üstte `36x4` drag handle).
/// Not: `showModalBottomSheet(..., showDragHandle: false)` ile kullanıldığında çift tutamaç oluşmaz.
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
                    color: isDark ? AppColors.darkLine : AppColors.lightLine,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Boş beyaz/gri ekran yerine standart yükleniyor durumu.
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
