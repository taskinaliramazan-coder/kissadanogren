import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/narration_audio_service.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';

const String _kKlasikProgressPrefKey = 'klasik_kitaplar_progress_v1';
const String _kKlasikFontSizePrefKey = 'klasik_kitaplar_font_size_v1';

/// İlim Kütüphanesi 7. Modül — Telifsiz Klasik Kitaplar rafı ve ferah okuyucu.
///
/// - 6 kamu malı İslâm klasiğini yazar, dönem, bölüm sayısı ve canlı okuma ilerlemesiyle sunar.
/// - Drift üzerinden kitap bazında son okunan bölümü otomatik kaydeder.
class KlasikKitaplarScreen extends ConsumerStatefulWidget {
  const KlasikKitaplarScreen({super.key});

  @override
  ConsumerState<KlasikKitaplarScreen> createState() =>
      _KlasikKitaplarScreenState();
}

class _KlasikKitaplarScreenState extends ConsumerState<KlasikKitaplarScreen> {
  List<ClassicalBook> _books = const <ClassicalBook>[];
  Map<String, int> _lastChapterByBook = <String, int>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    final String lang = ref.read(appLanguageProvider).code;
    final List<ClassicalBook> books = await ref
        .read(contentRepositoryProvider)
        .loadClassicalBooks(langCode: lang);
    final Map<String, int> progress = <String, int>{};
    try {
      final String? raw = await ref
          .read(appDatabaseProvider)
          .getPreference(_kKlasikProgressPrefKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          for (final MapEntry<String, dynamic> e in decoded.entries) {
            final int? idx = (e.value as num?)?.toInt();
            if (idx != null && idx >= 0) progress[e.key] = idx;
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _books = books;
      _lastChapterByBook = progress;
      _loading = false;
    });
  }

  Future<void> _openBook(ClassicalBook book) async {
    final int initialChapter = (_lastChapterByBook[book.id] ?? 0)
        .clamp(0, book.chapters.isEmpty ? 0 : book.chapters.length - 1);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => KlasikKitapReaderScreen(
          book: book,
          initialChapterIndex: initialChapter,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);

    return Scaffold(
      key: const ValueKey<String>('klasik_kitaplar_screen'),
      backgroundColor: tokens.bg,
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  10,
                  AppTheme.pageHorizontalPadding,
                  10,
                ),
                child: Row(
                  children: [
                    _KlasikCircleBtn(
                      key: const ValueKey<String>('klasik_back_btn'),
                      icon: Icons.arrow_back_rounded,
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    const AppSvgIcon(AppSvgIconName.libBooks, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('libModKlasikTitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.t('klasikPublicDomainNote'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppTheme.pageHorizontalPadding,
                          6,
                          AppTheme.pageHorizontalPadding,
                          28,
                        ),
                        itemCount: _books.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppTheme.cardGap),
                        itemBuilder: (BuildContext context, int index) {
                          final ClassicalBook b = _books[index];
                          final int? savedIdx = _lastChapterByBook[b.id];
                          final int total = b.chapters.length;
                          final double ratio = (savedIdx == null || total == 0)
                              ? 0.0
                              : ((savedIdx + 1) / total).clamp(0.0, 1.0);
                          final int pct = (ratio * 100).round();
                          final bool completed = pct >= 100 && savedIdx != null;

                          return AppTactileScale(
                            key: ValueKey<String>('klasik_book_${b.id}'),
                            borderRadius: 22,
                            pressedScale: 0.985,
                            onTap: () => _openBook(b),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: AppShadows.softCard(brightness),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          gradient:
                                              tokens.primaryLinearGradient,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${index + 1}',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            color: tokens.onAccent,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _PillTag(
                                                  label: b.category,
                                                  color: tokens.accentStart,
                                                ),
                                                _PillTag(
                                                  label:
                                                      '$total ${l10n.t('libChapterSuffix')}',
                                                  color: tokens.accentEnd,
                                                ),
                                                if (completed)
                                                  _PillTag(
                                                    label: l10n.t(
                                                      'klasikCompletedBadge',
                                                    ),
                                                    color: AppColors.success,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              b.title,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                height: 1.24,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${b.author} · ${b.era}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: tokens.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    b.summary,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: tokens.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  l10n.t('klasikProgressLabel'),
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: tokens.textSecondary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                Text(
                                                  '%$pct',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: tokens.accentStart,
                                                    fontWeight: FontWeight.w800,
                                                    fontFeatures:
                                                        AppTheme.tabularFigures,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                              child: LinearProgressIndicator(
                                                value: ratio,
                                                minHeight: 6,
                                                backgroundColor:
                                                    tokens.surfaceElevated,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(
                                                  tokens.accentStart,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient:
                                              tokens.primaryLinearGradient,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          savedIdx == null
                                              ? l10n.t('klasikStartBtn')
                                              : l10n.t('klasikContinueBtn'),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: tokens.onAccent,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ferah Klasik Kitap Okuyucu: punto ayarı, Drift okuma pozisyonu kaydı,
/// yer imi (`FavoriteItemType.kitap`) ve PNG/metin alıntı paylaşımı.
class KlasikKitapReaderScreen extends ConsumerStatefulWidget {
  const KlasikKitapReaderScreen({
    super.key,
    required this.book,
    this.initialChapterIndex = 0,
  });

  final ClassicalBook book;
  final int initialChapterIndex;

  @override
  ConsumerState<KlasikKitapReaderScreen> createState() =>
      _KlasikKitapReaderScreenState();
}

class _KlasikKitapReaderScreenState
    extends ConsumerState<KlasikKitapReaderScreen> {
  late int _chapterIndex;
  double _fontSize = 16.5;

  @override
  void initState() {
    super.initState();
    _chapterIndex = widget.initialChapterIndex.clamp(
      0,
      widget.book.chapters.isEmpty ? 0 : widget.book.chapters.length - 1,
    );
    Future<void>.microtask(_initPrefsAndSave);
  }

  Future<void> _initPrefsAndSave() async {
    try {
      final String? savedFont = await ref
          .read(appDatabaseProvider)
          .getPreference(_kKlasikFontSizePrefKey);
      final double? parsed =
          savedFont == null ? null : double.tryParse(savedFont);
      if (parsed != null && parsed >= 14 && parsed <= 24 && mounted) {
        setState(() => _fontSize = parsed);
      }
    } catch (_) {}
    await _saveProgress(_chapterIndex);
  }

  Future<void> _saveProgress(int idx) async {
    try {
      final db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(_kKlasikProgressPrefKey);
      final Map<String, dynamic> map = <String, dynamic>{};
      if (raw != null && raw.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) map.addAll(decoded);
      }
      map[widget.book.id] = idx;
      await db.upsertPreference(_kKlasikProgressPrefKey, jsonEncode(map));
    } catch (_) {}
  }

  Future<void> _changeFont(double delta) async {
    final double next = (_fontSize + delta).clamp(14.0, 23.0);
    if (next == _fontSize) return;
    HapticFeedback.selectionClick();
    setState(() => _fontSize = next);
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_kKlasikFontSizePrefKey, next.toStringAsFixed(1));
    } catch (_) {}
  }

  Future<void> _goToChapter(int idx) async {
    if (idx < 0 || idx >= widget.book.chapters.length) return;
    HapticFeedback.selectionClick();
    setState(() => _chapterIndex = idx);
    await _saveProgress(idx);
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final ClassicalChapter chapter = widget.book.chapters[_chapterIndex];
    final int total = widget.book.chapters.length;
    final double progress = ((_chapterIndex + 1) / total).clamp(0.0, 1.0);
    final FavoritesState favs = ref.watch(favoritesControllerProvider);
    final bool isSaved = favs.contains(chapter.id, FavoriteItemType.kitap);

    return Scaffold(
      key: ValueKey<String>('klasik_reader_${widget.book.id}'),
      backgroundColor: tokens.bg,
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Üst bar: Geri · Kitap Adı · A- / A+ · Kaydet · Paylaş
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  10,
                  AppTheme.pageHorizontalPadding,
                  8,
                ),
                child: Row(
                  children: [
                    _KlasikCircleBtn(
                      icon: Icons.arrow_back_rounded,
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${_chapterIndex + 1} / $total · %${(progress * 100).round()}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _KlasikCircleBtn(
                      key: const ValueKey<String>('klasik_font_minus'),
                      icon: Icons.text_decrease_rounded,
                      tooltip: l10n.t('klasikFontDecrease'),
                      onTap: () => _changeFont(-1.5),
                    ),
                    const SizedBox(width: 6),
                    _KlasikCircleBtn(
                      key: const ValueKey<String>('klasik_font_plus'),
                      icon: Icons.text_increase_rounded,
                      tooltip: l10n.t('klasikFontIncrease'),
                      onTap: () => _changeFont(1.5),
                    ),
                    const SizedBox(width: 6),
                    _KlasikCircleBtn(
                      key: ValueKey<String>('klasik_bookmark_${chapter.id}'),
                      icon: isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      iconColor: isSaved ? tokens.accentStart : null,
                      tooltip: isSaved
                          ? l10n.t('libBookmarkedTooltip')
                          : l10n.t('libBookmarkTooltip'),
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        final String fullBody = chapter.arabic.isNotEmpty
                            ? '${chapter.arabic}\n\n${chapter.body}'
                            : chapter.body;
                        final bool added = await ref
                            .read(favoritesControllerProvider.notifier)
                            .toggleFavorite(
                              itemId: chapter.id,
                              itemType: FavoriteItemType.kitap,
                              title: '${widget.book.title} · ${chapter.title}',
                              body: fullBody,
                              sourceRef: chapter.source,
                            );
                        if (!context.mounted) return;
                        showAppSnackBar(
                          context,
                          added
                              ? l10n.t('ilmihalSavedToast')
                              : l10n.t('ilmihalRemovedToast'),
                          isSuccess: added,
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.pageHorizontalPadding,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: tokens.surfaceElevated,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(tokens.accentStart),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Yatay bölüm seçici hapları
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.pageHorizontalPadding,
                  ),
                  itemCount: total,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (BuildContext context, int i) {
                    final ClassicalChapter c = widget.book.chapters[i];
                    final bool active = i == _chapterIndex;
                    return AppTactileScale(
                      key: ValueKey<String>('klasik_ch_chip_${c.id}'),
                      borderRadius: 99,
                      onTap: () => _goToChapter(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient:
                              active ? tokens.primaryLinearGradient : null,
                          color: active ? null : tokens.surface,
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${c.number}. ${c.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: active
                                ? tokens.onAccent
                                : tokens.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              // Ana ferah okuma kartı
              Expanded(
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppTheme.pageHorizontalPadding,
                    4,
                    AppTheme.pageHorizontalPadding,
                    24,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppShadows.softCard(brightness),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _PillTag(
                                label:
                                    '${chapter.number} / $total · ${widget.book.category}',
                                color: tokens.accentStart,
                              ),
                              const Spacer(),
                              QuickShareIconButton(
                                size: 36,
                                iconSize: 17,
                                payload: QuickSharePayload(
                                  categoryLabel: widget.book.title,
                                  title: chapter.title,
                                  body: chapter.arabic.isNotEmpty
                                      ? '${chapter.arabic}\n\n${chapter.body}'
                                      : chapter.body,
                                  sourceRef: chapter.source,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            chapter.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.book.author,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (chapter.arabic.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: tokens.surfaceElevated,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Directionality(
                                textDirection: TextDirection.rtl,
                                child: Text(
                                  chapter.arabic,
                                  textAlign: TextAlign.right,
                                  style: AppTheme.arabicScriptStyle(
                                    fontSize: _fontSize + 4,
                                    height: 1.85,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          NarrationPlayerBar(
                            itemId: chapter.id,
                            category: 'klasik_kitaplar',
                            title: '${widget.book.title} — ${chapter.title}',
                            compact: true,
                            margin: const EdgeInsets.only(bottom: 12),
                          ),
                          Text(
                            chapter.body,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: _fontSize,
                              height: 1.72,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.verified_outlined,
                                    size: 15,
                                    color: tokens.accentStart,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    '${l10n.t('sourceLabelPrefix')}: ${chapter.source}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey<String>('klasik_prev_btn'),
                            onPressed: _chapterIndex > 0
                                ? () => _goToChapter(_chapterIndex - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                            label: Text(
                              l10n.t('klasikPrevChapter'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey<String>('klasik_next_btn'),
                            onPressed: _chapterIndex < total - 1
                                ? () => _goToChapter(_chapterIndex + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                            label: Text(
                              l10n.t('klasikNextChapter'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}

class _KlasikCircleBtn extends StatelessWidget {
  const _KlasikCircleBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: AppTactileScale(
        borderRadius: 99,
        pressedScale: 0.92,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.surface,
            boxShadow: AppShadows.softCard(brightness),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 19,
            color: iconColor ?? tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  const _PillTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
