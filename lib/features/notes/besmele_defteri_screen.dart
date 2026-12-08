import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';

/// Her yeni notun üstünde otomatik yer alan Besmele başlığı.
const String kBesmeleArabic = 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ';
const String kBesmeleReading = 'Bismillâhirrahmânirrahîm';

enum BesmeleNoteCategory {
  all('all', 'notesCatAll', Icons.notes_rounded),
  tefekkur('tefekkur', 'notesCatTefekkur', Icons.self_improvement_rounded),
  hutbe('hutbe', 'notesCatHutbe', Icons.mosque_outlined),
  kissa('kissa', 'notesCatKissa', Icons.auto_stories_outlined),
  dualar('dualar', 'notesCatDua', Icons.volunteer_activism_outlined);

  const BesmeleNoteCategory(this.code, this.l10nKey, this.icon);
  final String code;
  final String l10nKey;
  final IconData icon;

  static BesmeleNoteCategory fromCode(String raw) {
    for (final BesmeleNoteCategory c in values) {
      if (c.code == raw) return c;
    }
    return BesmeleNoteCategory.tefekkur;
  }
}

@immutable
class BesmeleNote {
  const BesmeleNote({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.updatedAtIso,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String body;
  final BesmeleNoteCategory category;
  final String updatedAtIso;
  final bool isPinned;

  BesmeleNote copyWith({
    String? title,
    String? body,
    BesmeleNoteCategory? category,
    String? updatedAtIso,
    bool? isPinned,
  }) {
    return BesmeleNote(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'body': body,
        'category': category.code,
        'updated_at': updatedAtIso,
        'pinned': isPinned,
      };

  factory BesmeleNote.fromJson(Map<String, dynamic> json) {
    return BesmeleNote(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      category: BesmeleNoteCategory.fromCode(
        (json['category'] ?? 'tefekkur').toString(),
      ),
      updatedAtIso: (json['updated_at'] ?? '').toString(),
      isPinned: json['pinned'] == true,
    );
  }
}

class BesmeleNotesController extends Notifier<List<BesmeleNote>> {
  static const String prefKey = 'besmele_defteri_notes_v1';

  Future<void>? _hydration;

  @override
  List<BesmeleNote> build() {
    _hydration = _hydrate();
    return const <BesmeleNote>[];
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(prefKey);
      if (!ref.mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List<dynamic>) {
          final List<BesmeleNote> list = decoded
              .whereType<Map<String, dynamic>>()
              .map(BesmeleNote.fromJson)
              .where((BesmeleNote n) => n.id.isNotEmpty)
              .toList();
          state = _sorted(list);
        }
      }
    } catch (_) {}
  }

  List<BesmeleNote> _sorted(List<BesmeleNote> input) {
    final List<BesmeleNote> copy = List<BesmeleNote>.from(input);
    copy.sort((BesmeleNote a, BesmeleNote b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAtIso.compareTo(a.updatedAtIso);
    });
    return copy;
  }

  Future<void> _persist(List<BesmeleNote> next) async {
    final List<BesmeleNote> ordered = _sorted(next);
    state = ordered;
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference(
        prefKey,
        jsonEncode(ordered.map((BesmeleNote n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<BesmeleNote> saveNote({
    String? existingId,
    required String title,
    required String body,
    required BesmeleNoteCategory category,
    bool isPinned = false,
  }) async {
    await _hydration;
    final String nowIso = DateTime.now().toUtc().toIso8601String();
    final BesmeleNoteCategory cleanCat = category == BesmeleNoteCategory.all
        ? BesmeleNoteCategory.tefekkur
        : category;
    final String cleanTitle = title.trim();
    final String cleanBody = body.trim();
    if (existingId != null) {
      final List<BesmeleNote> updated = state.map((BesmeleNote n) {
        if (n.id != existingId) return n;
        return n.copyWith(
          title: cleanTitle,
          body: cleanBody,
          category: cleanCat,
          updatedAtIso: nowIso,
          isPinned: isPinned,
        );
      }).toList();
      await _persist(updated);
      return updated.firstWhere(
        (BesmeleNote n) => n.id == existingId,
        orElse: () => BesmeleNote(
          id: existingId,
          title: cleanTitle,
          body: cleanBody,
          category: cleanCat,
          updatedAtIso: nowIso,
          isPinned: isPinned,
        ),
      );
    }
    final BesmeleNote created = BesmeleNote(
      id: 'bn_${DateTime.now().microsecondsSinceEpoch}',
      title: cleanTitle,
      body: cleanBody,
      category: cleanCat,
      updatedAtIso: nowIso,
      isPinned: isPinned,
    );
    await _persist(<BesmeleNote>[created, ...state]);
    return created;
  }

  Future<void> togglePin(String id) async {
    await _hydration;
    final List<BesmeleNote> next = state
        .map((BesmeleNote n) => n.id == id ? n.copyWith(isPinned: !n.isPinned) : n)
        .toList();
    await _persist(next);
  }

  Future<void> deleteNote(String id) async {
    await _hydration;
    await _persist(state.where((BesmeleNote n) => n.id != id).toList());
  }
}

final besmeleNotesProvider =
    NotifierProvider<BesmeleNotesController, List<BesmeleNote>>(
  BesmeleNotesController.new,
);

/// Çevrimdışı Besmele Defteri (`Notlarım`).
/// Her yeni notta otomatik Arapça Besmele başlığı açılır; kategori filtresi,
/// arama, başa sabitleme ve tek dokunuşla kart/metin paylaşımı sunar.
class BesmeleDefteriScreen extends ConsumerStatefulWidget {
  const BesmeleDefteriScreen({super.key});

  /// Kişisel manevi defter ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

  @override
  ConsumerState<BesmeleDefteriScreen> createState() =>
      _BesmeleDefteriScreenState();
}

class _BesmeleDefteriScreenState extends ConsumerState<BesmeleDefteriScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  BesmeleNoteCategory _selectedCat = BesmeleNoteCategory.all;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _norm(String s) =>
      s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().trim();

  Future<void> _openEditor({BesmeleNote? note}) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BesmeleNoteEditorSheet(
        existing: note,
        initialCategory: _selectedCat == BesmeleNoteCategory.all
            ? BesmeleNoteCategory.tefekkur
            : _selectedCat,
      ),
    );
  }

  String _formatDate(String iso) {
    final DateTime? dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final List<BesmeleNote> allNotes = ref.watch(besmeleNotesProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    final String q = _norm(_query);
    final List<BesmeleNote> filtered = allNotes.where((BesmeleNote n) {
      if (_selectedCat != BesmeleNoteCategory.all &&
          n.category != _selectedCat) {
        return false;
      }
      if (q.isEmpty) return true;
      return _norm(n.title).contains(q) || _norm(n.body).contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('besmeleNotesTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey<String>('besmele_new_note_fab'),
        backgroundColor: AppColors.sagePrimary,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.edit_note_rounded),
        label: Text(l10n.t('notesNewBtn')),
      ),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey<String>('besmele_defteri_screen'),
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageHorizontalPadding,
                10,
                AppTheme.pageHorizontalPadding,
                92,
              ),
              children: [
                // 1) Besmele açılış kartı (0px çerçeve)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: AppColors.primaryGradient,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppShadows.elevatedCard(brightness),
                  ),
                  child: Column(
                    children: [
                      Text(
                        kBesmeleArabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.arabicFontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.t('besmeleNotesSubtitle'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 2) Arama çubuğu
                Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.nightCard
                        : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: TextField(
                    key: const ValueKey<String>('besmele_search_field'),
                    controller: _searchCtrl,
                    onChanged: (String v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l10n.t('notesSearchHint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // 3) Kategori filtreleri (`Tümü`, `Tefekkür`, `Hutbe`, `Kıssa Notu`, `Dualarım`)
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final BesmeleNoteCategory cat
                          in BesmeleNoteCategory.values) ...[
                        AppPillChip(
                          key: ValueKey<String>('notes_cat_${cat.code}'),
                          label: l10n.t(cat.l10nKey),
                          selected: _selectedCat == cat,
                          onTap: () => setState(() => _selectedCat = cat),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                if (filtered.isEmpty)
                  AppStandardCard(
                    padding: const EdgeInsets.all(24),
                    borderRadius: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.sagePrimary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.sagePrimary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.t('notesEmptyTitle'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.t('notesEmptySubtitle'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkMutedText
                                : AppColors.lightMutedText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.sagePrimary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('notesNewBtn')),
                        ),
                      ],
                    ),
                  )
                else
                  for (final BesmeleNote note in filtered) ...[
                    AppStandardCard(
                      key: ValueKey<String>('besmele_note_${note.id}'),
                      padding: const EdgeInsets.all(16),
                      borderRadius: 20,
                      onTap: () => _openEditor(note: note),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            kBesmeleArabic,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTheme.arabicFontFamily,
                              fontSize: 15,
                              color: AppColors.sagePrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.sagePrimary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  l10n.t(note.category.l10nKey),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.sagePrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (note.isPinned) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.push_pin_rounded,
                                  size: 15,
                                  color: AppColors.slateBluePrimary,
                                ),
                              ],
                              const Spacer(),
                              IconButton(
                                key: ValueKey<String>('note_pin_${note.id}'),
                                tooltip: l10n.t('notesPinAction'),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  note.isPinned
                                      ? Icons.push_pin_rounded
                                      : Icons.push_pin_outlined,
                                  size: 18,
                                  color: note.isPinned
                                      ? AppColors.sagePrimary
                                      : (isDark
                                          ? AppColors.darkMutedText
                                          : AppColors.lightMutedText),
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(besmeleNotesProvider.notifier)
                                      .togglePin(note.id);
                                },
                              ),
                              QuickShareIconButton(
                                size: 34,
                                iconSize: 17,
                                payload: QuickSharePayload(
                                  categoryLabel: l10n.t(note.category.l10nKey),
                                  title: note.title.isEmpty
                                      ? l10n.t('besmeleNotesTitle')
                                      : note.title,
                                  arabicText: kBesmeleArabic,
                                  body: note.body,
                                  sourceRef: l10n.t('besmeleNotesTitle'),
                                ),
                              ),
                              IconButton(
                                key: ValueKey<String>('note_del_${note.id}'),
                                tooltip: l10n.t('delete'),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : AppColors.lightMutedText,
                                ),
                                onPressed: () => ref
                                    .read(besmeleNotesProvider.notifier)
                                    .deleteNote(note.id),
                              ),
                            ],
                          ),
                          if (note.title.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              note.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            note.body,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.48,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDate(note.updatedAtIso),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: AppTheme.tabularFigures,
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
    );
  }
}

class _BesmeleNoteEditorSheet extends ConsumerStatefulWidget {
  const _BesmeleNoteEditorSheet({
    this.existing,
    required this.initialCategory,
  });

  final BesmeleNote? existing;
  final BesmeleNoteCategory initialCategory;

  @override
  ConsumerState<_BesmeleNoteEditorSheet> createState() =>
      _BesmeleNoteEditorSheetState();
}

class _BesmeleNoteEditorSheetState
    extends ConsumerState<_BesmeleNoteEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late BesmeleNoteCategory _category;
  late bool _pinned;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.existing?.body ?? '');
    _category = widget.existing?.category ?? widget.initialCategory;
    _pinned = widget.existing?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String body = _bodyCtrl.text.trim();
    final String title = _titleCtrl.text.trim();
    if (body.isEmpty && title.isEmpty) return;
    await ref.read(besmeleNotesProvider.notifier).saveNote(
          existingId: widget.existing?.id,
          title: title,
          body: body.isEmpty ? title : body,
          category: _category,
          isPinned: _pinned,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color fieldBg = isDark
        ? AppColors.darkSoftSurface
        : AppColors.lightSoftSurface;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        18,
        16,
        18,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Otomatik Arapça Besmele Başlığı
          Container(
            key: const ValueKey<String>('besmele_editor_header'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.sagePrimary.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  kBesmeleArabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.arabicFontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.sagePrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  kBesmeleReading,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final BesmeleNoteCategory cat in BesmeleNoteCategory.values
                  .where((BesmeleNoteCategory c) => c != BesmeleNoteCategory.all))
                AppPillChip(
                  label: l10n.t(cat.l10nKey),
                  selected: _category == cat,
                  onTap: () => setState(() => _category = cat),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              key: const ValueKey<String>('besmele_title_input'),
              controller: _titleCtrl,
              decoration: InputDecoration(
                hintText: l10n.t('notesTitleHint'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              key: const ValueKey<String>('besmele_body_input'),
              controller: _bodyCtrl,
              minLines: 4,
              maxLines: 8,
              decoration: InputDecoration(
                hintText: l10n.t('notesBodyHint'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => setState(() => _pinned = !_pinned),
                icon: Icon(
                  _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  size: 18,
                  color: _pinned ? AppColors.sagePrimary : null,
                ),
                label: Text(l10n.t('notesPinAction')),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey<String>('besmele_save_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sagePrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                ),
                onPressed: _save,
                child: Text(l10n.t('save')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
