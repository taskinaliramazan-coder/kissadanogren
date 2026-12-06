import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ornate_headers.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../home_vakit/goodness_garden_provider.dart';

@immutable
class KissaQuizItem {
  const KissaQuizItem({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String question;
  final List<String> options;
  final int correctIndex;

  factory KissaQuizItem.fromJson(Map<String, dynamic> json) {
    return KissaQuizItem(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class KissaStory {
  const KissaStory({
    required this.id,
    required this.category,
    required this.classification,
    required this.topics,
    required this.moods,
    required this.readMinutes,
    required this.title,
    required this.body,
    required this.sourceRef,
    this.audioAsset,
    this.audioUrl,
    this.videoUrl,
    this.hisseler = const <String>[],
    this.quiz = const <KissaQuizItem>[],
  });

  final String id;
  final String category;
  final String classification; // 'Sahih Kaynak' | 'Hikmet ve Temsil'
  final List<String> topics;
  final List<String> moods;
  final int readMinutes;
  final String title;
  final String body;
  final String sourceRef;
  final String? audioAsset;
  final String? audioUrl;
  final String? videoUrl;
  final List<String> hisseler;
  final List<KissaQuizItem> quiz;

  bool get isLiteraryParable =>
      classification.toLowerCase().contains('hikmet');

  factory KissaStory.fromJson(Map<String, dynamic> json, String langCode) {
    return KissaStory(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'bir_dakikalik').toString(),
      classification: (json['classification'] ?? 'Sahih Kaynak').toString(),
      topics: (json['topics'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      moods: (json['moods'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      readMinutes: (json['read_minutes'] as num?)?.toInt() ?? 2,
      title: RemoteSyncService.pickLocalized(json['title'], langCode),
      body: RemoteSyncService.pickLocalized(json['body'], langCode),
      sourceRef: (json['source_ref'] ?? '').toString(),
      audioAsset: json['audio_asset']?.toString(),
      audioUrl: json['audio_url']?.toString(),
      videoUrl: json['video_url']?.toString(),
      hisseler: (json['hisseler'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      quiz: (json['quiz'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(KissaQuizItem.fromJson)
          .toList(),
    );
  }
}

@immutable
class MoodGuideEntry {
  const MoodGuideEntry({
    required this.id,
    required this.label,
    required this.verseArabic,
    required this.verseTr,
    required this.verseRef,
    required this.duaTr,
    required this.kissaId,
  });

  final String id;
  final String label;
  final String verseArabic;
  final String verseTr;
  final String verseRef;
  final String duaTr;
  final String kissaId;

  factory MoodGuideEntry.fromJson(Map<String, dynamic> json, String langCode) {
    return MoodGuideEntry(
      id: (json['id'] ?? '').toString(),
      label: RemoteSyncService.pickLocalized(json['label'], langCode),
      verseArabic: (json['verse_arabic'] ?? '').toString(),
      verseTr: (json['verse_tr'] ?? '').toString(),
      verseRef: (json['verse_ref'] ?? '').toString(),
      duaTr: (json['dua_tr'] ?? '').toString(),
      kissaId: (json['kissa_id'] ?? 'kissa_01').toString(),
    );
  }
}

/// Öğrenilen kıssa rozetleri ve kişisel Tefekkür Notları kalıcılığı (Drift UserPreferences).
@immutable
class KissaProgressState {
  const KissaProgressState({
    this.learnedIds = const <String>{},
    this.reflectionNotes = const <String, String>{},
  });

  final Set<String> learnedIds;
  final Map<String, String> reflectionNotes;
}

class KissaProgressController extends Notifier<KissaProgressState> {
  static const String learnedKey = 'kissa_learned_v1';
  static const String notesKey = 'kissa_notes_v1';

  @override
  KissaProgressState build() {
    Future<void>.microtask(_hydrate);
    return const KissaProgressState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? learnedRaw = await db.getPreference(learnedKey);
      final String? notesRaw = await db.getPreference(notesKey);
      if (!ref.mounted) return;
      final Set<String> learned = <String>{};
      if (learnedRaw != null && learnedRaw.isNotEmpty) {
        final Object? d = jsonDecode(learnedRaw);
        if (d is List) learned.addAll(d.map((Object? e) => e.toString()));
      }
      final Map<String, String> notes = <String, String>{};
      if (notesRaw != null && notesRaw.isNotEmpty) {
        final Object? d = jsonDecode(notesRaw);
        if (d is Map) {
          d.forEach((Object? k, Object? v) {
            if (k != null && v != null) notes[k.toString()] = v.toString();
          });
        }
      }
      state = KissaProgressState(learnedIds: learned, reflectionNotes: notes);
    } catch (_) {}
  }

  Future<void> markLearned(String storyId) async {
    final bool isNew = !state.learnedIds.contains(storyId);
    final Set<String> next = Set<String>.from(state.learnedIds)..add(storyId);
    state = KissaProgressState(
      learnedIds: next,
      reflectionNotes: state.reflectionNotes,
    );
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(learnedKey, jsonEncode(next.toList()));
    } catch (_) {}
    if (isNew) {
      try {
        await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
              drops: 1,
              reason: 'Kıssa Okuma',
              uniqueKey: 'kissa_$storyId',
            );
      } catch (_) {}
    }
  }

  Future<void> saveReflectionNote(String storyId, String note) async {
    final Map<String, String> next =
        Map<String, String>.from(state.reflectionNotes);
    if (note.trim().isEmpty) {
      next.remove(storyId);
    } else {
      next[storyId] = note.trim();
    }
    state = KissaProgressState(
      learnedIds: state.learnedIds,
      reflectionNotes: next,
    );
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(notesKey, jsonEncode(next));
    } catch (_) {}
  }
}

final kissaProgressProvider =
    NotifierProvider<KissaProgressController, KissaProgressState>(
  KissaProgressController.new,
);

/// Bölüm 5.2 — Kıssadan Öğren Kütüphanesi (Uygulama İçi Amiral Modül):
/// 6 Kategori, 6 Konu Etiketi ve "Şu An Nasıl Hissediyorsun?" Hâl Rehberi.
class KissaLibraryScreen extends ConsumerStatefulWidget {
  const KissaLibraryScreen({super.key});

  @override
  ConsumerState<KissaLibraryScreen> createState() => _KissaLibraryScreenState();
}

class _KissaLibraryScreenState extends ConsumerState<KissaLibraryScreen> {
  String _selectedCategory = 'all';
  String _selectedTopic = 'all';
  List<({String id, String label})> _categories =
      const <({String id, String label})>[];
  List<String> _topics = const <String>[];
  List<KissaStory> _stories = const <KissaStory>[];
  List<MoodGuideEntry> _moods = const <MoodGuideEntry>[];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final String lang = ref.read(appLanguageProvider).code;
      final RemoteSyncService sync = ref.read(remoteSyncServiceProvider);
      final List<Map<String, dynamic>> modules = await Future.wait<Map<String, dynamic>>([
        sync.loadModuleJson(RemoteModuleKey.kissalar),
        sync.loadModuleJson(RemoteModuleKey.dailyFeed),
      ]);
      final Map<String, dynamic> kData = modules[0];
      final Map<String, dynamic> dData = modules[1];
      if (!mounted) return;

      final List<({String id, String label})> cats =
          (kData['categories'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(
                (Map<String, dynamic> m) => (
                  id: (m['id'] ?? '').toString(),
                  label: RemoteSyncService.pickLocalized(m['label'], lang),
                ),
              )
              .toList();

      final List<String> topics =
          (kData['topics'] as List<dynamic>? ?? const <dynamic>[])
              .map((Object? e) => e.toString())
              .toList();

      final List<KissaStory> stories =
          (kData['stories'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> m) => KissaStory.fromJson(m, lang))
              .toList();

      final List<MoodGuideEntry> moods =
          (dData['mood_guide'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> m) => MoodGuideEntry.fromJson(m, lang))
              .toList();

      setState(() {
        _categories = cats;
        _topics = topics;
        _stories = stories;
        _moods = moods;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _openMoodSheet(MoodGuideEntry mood) {
    final KissaStory? matched = _stories
        .where((KissaStory s) => s.id == mood.kissaId)
        .firstOrNull;
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SemseBrassHeader(
                title: 'Hâl Rehberi • ${mood.label}',
                subtitle: 'Kalbine şifa olacak sahih ayet, dua ve kıssa',
              ),
              const SizedBox(height: 14),
              TezhipFrameBox(
                child: Column(
                  children: [
                    Text(
                      mood.verseArabic,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppTheme.arabicFontFamily,
                        fontSize: 22,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      mood.verseTr,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: AppTheme.displayFontFamily,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(mood.verseRef, style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('Kısa Dua', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(mood.duaTr, style: theme.textTheme.bodyMedium),
              if (matched != null) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: ValueKey<String>('mood_open_kissa_${matched.id}'),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => KissaReaderScreen(story: matched),
                      ),
                    );
                  },
                  icon: const Icon(Icons.auto_stories_rounded, size: 18),
                  label: Text('Kıssayı Oku: ${matched.title}'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final KissaProgressState progress = ref.watch(kissaProgressProvider);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    final List<KissaStory> filtered = _stories.where((KissaStory s) {
      if (_selectedCategory != 'all' && s.category != _selectedCategory) {
        return false;
      }
      if (_selectedTopic != 'all' && !s.topics.contains(_selectedTopic)) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      key: const ValueKey<String>('kissa_library_screen'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // 1) "Şu An Nasıl Hissediyorsun?" Hâl Rehberi
        if (_moods.isNotEmpty) ...[
          Text(
            'Şu An Nasıl Hissediyorsun?',
            style: theme.textTheme.titleSmall?.copyWith(
              fontFamily: AppTheme.displayFontFamily,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final MoodGuideEntry mood in _moods)
                ActionChip(
                  key: ValueKey<String>('mood_chip_${mood.id}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(mood.label),
                  onPressed: () => _openMoodSheet(mood),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],

        // 2) 6 Kategori Filtresi
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                label: const Text('Tümü'),
                selected: _selectedCategory == 'all',
                onSelected: (_) => setState(() => _selectedCategory = 'all'),
              ),
              const SizedBox(width: 6),
              for (final ({String id, String label}) cat in _categories) ...[
                ChoiceChip(
                  key: ValueKey<String>('kissa_cat_${cat.id}'),
                  label: Text(cat.label),
                  selected: _selectedCategory == cat.id,
                  onSelected: (_) => setState(() => _selectedCategory = cat.id),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),

        // 3) Konu Etiketleri (Sabır, Tevekkül, Adalet, Vefa, Merhamet, İlim)
        if (_topics.isNotEmpty) ...[
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Tüm Konular'),
                  selected: _selectedTopic == 'all',
                  onSelected: (_) => setState(() => _selectedTopic = 'all'),
                ),
                const SizedBox(width: 6),
                for (final String topic in _topics) ...[
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(topic),
                    selected: _selectedTopic == topic,
                    onSelected: (_) => setState(() => _selectedTopic = topic),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (!_loaded)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Kıssalar hazırlanıyor...'),
            ),
          )
        else if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Bu filtreye uygun kıssa bulunamadı. Tüm kategorileri seçebilirsiniz.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (final KissaStory story in filtered) ...[
            Card(
              child: InkWell(
                key: ValueKey<String>('kissa_card_${story.id}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KissaReaderScreen(story: story),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: story.isLiteraryParable
                                  ? copper.withValues(alpha: 0.14)
                                  : scheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              story.classification,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: story.isLiteraryParable
                                    ? copper
                                    : scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${story.readMinutes} dk',
                            style: theme.textTheme.labelSmall,
                          ),
                          const Spacer(),
                          if (progress.learnedIds.contains(story.id))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.matteBrass
                                    .withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Öğrenildi',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        story.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFamily: AppTheme.displayFontFamily,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        story.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        story.sourceRef,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

enum _ReaderThemeMode {
  warmCream('Krem', AppColors.aharPaper, AppColors.inkText),
  sepia('Sepya', AppColors.sepiaPaper, AppColors.inkText),
  night('Gece', AppColors.nightGround, AppColors.darkInkText);

  const _ReaderThemeMode(this.label, this.bg, this.fg);
  final String label;
  final Color bg;
  final Color fg;
}

/// Kitap Konforunda Kıssa Okuma, Sesli Anlatım, 3 Hisse, 2 Mini Test ve Tefekkür Notu.
class KissaReaderScreen extends ConsumerStatefulWidget {
  const KissaReaderScreen({super.key, required this.story});

  final KissaStory story;

  @override
  ConsumerState<KissaReaderScreen> createState() => _KissaReaderScreenState();
}

class _KissaReaderScreenState extends ConsumerState<KissaReaderScreen> {
  _ReaderThemeMode _readerTheme = _ReaderThemeMode.warmCream;
  double _fontSize = 17;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final String existing =
        ref.read(kissaProgressProvider).reflectionNotes[widget.story.id] ?? '';
    _noteController = TextEditingController(text: existing);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openSeparatedQuiz() async {
    final bool? passed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _KissaSeparatedQuizScreen(story: widget.story),
      ),
    );
    if (passed == true && mounted) {
      await ref
          .read(kissaProgressProvider.notifier)
          .markLearned(widget.story.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AudioPlayerState audio = ref.watch(audioPlayerControllerProvider);
    final KissaProgressState progress = ref.watch(kissaProgressProvider);
    final bool isPlaying = audio.isPlaying(widget.story.id);
    final bool isLearned = progress.learnedIds.contains(widget.story.id);
    final bool isFav = ref
        .watch(favoritesControllerProvider)
        .contains(widget.story.id, FavoriteItemType.kissa);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _readerTheme.bg,
      appBar: AppBar(
        backgroundColor: _readerTheme.bg,
        foregroundColor: _readerTheme.fg,
        title: Text(
          widget.story.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(color: _readerTheme.fg),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isFav ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
            ),
            onPressed: () =>
                ref.read(favoritesControllerProvider.notifier).toggleFavorite(
                      itemId: widget.story.id,
                      itemType: FavoriteItemType.kissa,
                      title: widget.story.title,
                      body: widget.story.body,
                      sourceRef: widget.story.sourceRef,
                    ),
          ),
          IconButton(
            icon: const Icon(Icons.image_outlined),
            onPressed: () => ShareCardStudioSheet.open(
              context,
              categoryLabel: widget.story.classification,
              title: widget.story.title,
              body: widget.story.hisseler.isNotEmpty
                  ? widget.story.hisseler.first
                  : widget.story.body,
              sourceRef: widget.story.sourceRef,
            ),
          ),
        ],
      ),
      body: ListView(
        key: const ValueKey<String>('kissa_reader_list'),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          // Okuma modu (Krem / Sepya / Gece) + A-/A+
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final _ReaderThemeMode m in _ReaderThemeMode.values)
                ChoiceChip(
                  key: ValueKey<String>('reader_mode_${m.name}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(m.label),
                  selected: _readerTheme == m,
                  onSelected: (_) => setState(() => _readerTheme = m),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.text_decrease_rounded, color: _readerTheme.fg),
                onPressed: () =>
                    setState(() => _fontSize = (_fontSize - 1).clamp(15, 24)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.text_increase_rounded, color: _readerTheme.fg),
                onPressed: () =>
                    setState(() => _fontSize = (_fontSize + 1).clamp(15, 24)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Yalnızca gerçek stüdyo HTTPS ses kaydı varsa oynatıcı göster (yapay ses kullanılmaz)
          if (widget.story.audioUrl != null &&
              widget.story.audioUrl!.startsWith('https://')) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.seljukTeal,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey<String>('kissa_audio_play_button'),
                        onPressed: () => ref
                            .read(audioPlayerControllerProvider.notifier)
                            .togglePlay(
                              contentId: widget.story.id,
                              audioUrl: widget.story.audioUrl,
                              fallbackText: '',
                              title: widget.story.title,
                              subtitle: widget.story.sourceRef,
                              sourceTag: 'kissa',
                            ),
                        icon: Icon(
                          isPlaying
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_filled_rounded,
                          color: AppColors.matteBrassDark,
                          size: 32,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPlaying
                                  ? 'Sesli Kıssa Oynatılıyor'
                                  : 'Sesli Kıssayı Dinle',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.ivoryCard,
                              ),
                            ),
                            Text(
                              'Tahmini okuma: ${widget.story.readMinutes} dk • Hız: ${audio.speed}x',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color:
                                    AppColors.ivoryCard.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final double s in const <double>[
                        0.75,
                        1.0,
                        1.25,
                        1.5,
                      ])
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text('${s}x'),
                          onPressed: () => ref
                              .read(audioPlayerControllerProvider.notifier)
                              .setSpeed(s),
                        ),
                      for (final int min in const <int>[15, 30])
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            audio.sleepMinutes == min
                                ? '$min dk ✓'
                                : 'Uyku $min dk',
                          ),
                          onPressed: () => ref
                              .read(audioPlayerControllerProvider.notifier)
                              .setSleepTimer(
                                audio.sleepMinutes == min ? null : min,
                              ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Sınıflandırma & Kaynak etiketi
          Text(
            '${widget.story.classification} • ${widget.story.sourceRef}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.dawnCopper,
            ),
          ),
          const SizedBox(height: 10),

          // Kıssa Metni (Lora)
          Text(
            widget.story.body,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontSize: _fontSize,
              height: 1.72,
              color: _readerTheme.fg,
            ),
          ),
          const SizedBox(height: 20),

          // Bu Kıssadan 3 Hisse
          if (widget.story.hisseler.isNotEmpty) ...[
            TezhipFrameBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bu Kıssadan 3 Hisse',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (int i = 0; i < widget.story.hisseler.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${i + 1}. ${widget.story.hisseler[i]}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Ayrı Ekranda Açılan 2 Soruluk Pekiştirme Testi (Kıssa metni gizli!)
          if (widget.story.quiz.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.accentKissa.tint(theme.brightness),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.quiz_rounded,
                            color: AppColors.accentKissa
                                .foreground(theme.brightness),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kıssa Pekiştirme Testi',
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                '${widget.story.quiz.length} soru · Metin kapalı ayrı ekranda çözülür',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        if (isLearned)
                          const Chip(
                            key: ValueKey<String>('kissa_learned_badge'),
                            visualDensity: VisualDensity.compact,
                            label: Text('Öğrenildi'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey<String>('kissa_open_quiz_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accentKissa
                            .foreground(theme.brightness),
                      ),
                      onPressed: _openSeparatedQuiz,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(
                        isLearned
                            ? 'Testi Tekrar Çöz'
                            : 'Okudum · Pekiştirme Testine Geç',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Kişisel Tefekkür Notu
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Tefekkür Notum', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey<String>('kissa_reflection_field'),
                    controller: _noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Bu kıssadan kalbinde kalan notu yaz...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      key: const ValueKey<String>('kissa_save_note_button'),
                      onPressed: () async {
                        await ref
                            .read(kissaProgressProvider.notifier)
                            .saveReflectionNote(
                              widget.story.id,
                              _noteController.text,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(duration: Duration(seconds: 2), 
                              content: Text('Tefekkür notunuz kaydedildi'),
                            ),
                          );
                      },
                      child: const Text('Notu Kaydet'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (widget.story.videoUrl != null &&
              widget.story.videoUrl!.startsWith('https://')) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await launchUrl(
                    Uri.parse(widget.story.videoUrl!),
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {}
              },
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: const Text('Kıssadan Öğren Video Anlatımını İzle'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kıssa metninden tamamen ayrılmış odaklı Pekiştirme Testi ekranı.
class _KissaSeparatedQuizScreen extends StatefulWidget {
  const _KissaSeparatedQuizScreen({required this.story});

  final KissaStory story;

  @override
  State<_KissaSeparatedQuizScreen> createState() =>
      _KissaSeparatedQuizScreenState();
}

class _KissaSeparatedQuizScreenState extends State<_KissaSeparatedQuizScreen> {
  final Map<int, int> _selected = <int, int>{};

  bool get _allCorrect {
    for (int i = 0; i < widget.story.quiz.length; i++) {
      if (_selected[i] != widget.story.quiz[i].correctIndex) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color kissaFg = AppColors.accentKissa.foreground(brightness);
    final Color kissaTint = AppColors.accentKissa.tint(brightness);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.story.title} · Test')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: kissaTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Kıssa metni gizlendi · ${widget.story.quiz.length} soruyu doğru yanıtlayarak "Öğrenildi" rozetini kazan.',
              style: theme.textTheme.labelMedium?.copyWith(
                color: kissaFg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (int qi = 0; qi < widget.story.quiz.length; qi++) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${qi + 1}) ${widget.story.quiz[qi].question}',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    for (int oi = 0;
                        oi < widget.story.quiz[qi].options.length;
                        oi++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: OutlinedButton(
                          key: ValueKey<String>('kissa_quiz_${qi}_$oi'),
                          onPressed: () {
                            setState(() => _selected[qi] = oi);
                            if (oi == widget.story.quiz[qi].correctIndex) {
                              PlatformContentAudioService.playSuccessChimeSound();
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 44),
                            alignment: Alignment.centerLeft,
                            backgroundColor: _selected[qi] == oi
                                ? (oi == widget.story.quiz[qi].correctIndex
                                    ? AppColors.accentQuran
                                        .foreground(brightness)
                                        .withValues(alpha: 0.16)
                                    : AppColors.dawnCopper
                                        .withValues(alpha: 0.16))
                                : null,
                          ),
                          child: Text(widget.story.quiz[qi].options[oi]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          FilledButton.icon(
            key: const ValueKey<String>('kissa_quiz_finish_button'),
            style: FilledButton.styleFrom(backgroundColor: kissaFg),
            onPressed:
                _allCorrect ? () => Navigator.of(context).pop(true) : null,
            icon: const Icon(Icons.verified_rounded, size: 18),
            label: Text(
              _allCorrect
                  ? 'Tebrikler · Öğrenildi Rozetini Al'
                  : 'Tüm soruları doğru yanıtla',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.auto_stories_rounded, size: 18),
            label: const Text('Kıssaya Dön'),
          ),
        ],
      ),
    );
  }
}
