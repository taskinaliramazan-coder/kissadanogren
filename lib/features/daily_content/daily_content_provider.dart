import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_provider.dart';
import '../../core/security/secure_prefs.dart';
import '../../core/time/clock_provider.dart';
import 'content_models.dart';
import 'daily_content_repository.dart';
import 'semantic_search_engine.dart';

/// Testlerde özel `AssetBundle` enjekte edilebilmesi için sağlayıcı.
final contentAssetBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

/// Statik JSON uzak kaynağı (testlerde `null` veya mock HTTPS URI ile override edilebilir).
final remoteContentUriProvider = Provider<Uri?>(
  (ref) => DailyContentRepository.defaultRemoteContentUri,
);

final dailyContentRepositoryProvider = Provider<DailyContentRepository>((ref) {
  final Uri? remoteUri = ref.watch(remoteContentUriProvider);
  return DailyContentRepository(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
    assetBundle: ref.watch(contentAssetBundleProvider),
    remoteContentUri: remoteUri,
    enableRemoteFetch: remoteUri != null,
    clock: ref.watch(clockProvider),
  );
});

/// Günlük içerikler ve hazır mesajlar durum modeli.
@immutable
class DailyContentState {
  const DailyContentState({
    this.bundle,
    this.semanticIndex = SemanticContentIndex.empty,
    this.selectedDateKey,
    this.selectedTypeFilter,
    this.searchQuery = '',
    this.isLoading = false,
    this.errorMessage,
  });

  final DailyContentBundle? bundle;
  final SemanticContentIndex semanticIndex;
  final String? selectedDateKey;
  final DailyContentType? selectedTypeFilter;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  String? get activeDateKey => selectedDateKey ?? bundle?.todayDateKey;

  bool get isSearching => searchQuery.trim().isNotEmpty;

  /// Önbellekteki tüm günlerin birleştirilmiş içerik listesi.
  List<DailyContentItem> get allCachedDailyItems {
    final DailyContentBundle? b = bundle;
    if (b == null) return const <DailyContentItem>[];
    final List<DailyContentItem> all = <DailyContentItem>[];
    for (final String dateKey in b.cachedDateKeys) {
      all.addAll(b.itemsForDate(dateKey));
    }
    return all;
  }

  /// Arama çubuğu doluyken tüm arşiv üzerinde çevrimdışı anlamsal + kelime araması sonuçları.
  List<SemanticSearchResult> get searchResults {
    if (!isSearching) return const <SemanticSearchResult>[];
    return semanticIndex.search(
      query: searchQuery,
      items: allCachedDailyItems,
      typeFilter: selectedTypeFilter,
    );
  }

  List<DailyContentItem> get activeDateItems {
    final DailyContentBundle? b = bundle;
    final String? dateKey = activeDateKey;
    if (b == null || dateKey == null) return const <DailyContentItem>[];
    return b.itemsForDate(dateKey);
  }

  List<DailyContentItem> get visibleDailyItems {
    final List<DailyContentItem> items = activeDateItems;
    if (selectedTypeFilter == null) return items;
    return items
        .where((DailyContentItem item) => item.type == selectedTypeFilter)
        .toList();
  }

  DailyContentState copyWith({
    DailyContentBundle? bundle,
    SemanticContentIndex? semanticIndex,
    String? selectedDateKey,
    DailyContentType? selectedTypeFilter,
    bool clearTypeFilter = false,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DailyContentState(
      bundle: bundle ?? this.bundle,
      semanticIndex: semanticIndex ?? this.semanticIndex,
      selectedDateKey: selectedDateKey ?? this.selectedDateKey,
      selectedTypeFilter: clearTypeFilter
          ? null
          : (selectedTypeFilter ?? this.selectedTypeFilter),
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Günlük içerikler (14 günlük önbellek + statik JSON + yedek + çevrimdışı anlamsal arama) kontrolcüsü.
class DailyContentController extends Notifier<DailyContentState> {
  int _generation = 0;

  @override
  DailyContentState build() {
    final int gen = ++_generation;
    Future<void>.microtask(() => _load(generation: gen));
    return const DailyContentState(isLoading: true);
  }

  Future<void> _load({
    required int generation,
    bool forceRefresh = false,
  }) async {
    if (!ref.mounted || generation != _generation) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final DailyContentRepository repo =
          ref.read(dailyContentRepositoryProvider);
      final AssetBundle assetBundle = ref.read(contentAssetBundleProvider);
      final DailyContentBundle bundle =
          await repo.loadContent(forceRefresh: forceRefresh);
      final SemanticContentIndex index =
          await SemanticContentIndex.loadFromAssetBundle(assetBundle);
      if (!ref.mounted || generation != _generation) return;
      final String dateToKeep =
          (state.selectedDateKey != null &&
                  bundle.cachedDateKeys.contains(state.selectedDateKey))
              ? state.selectedDateKey!
              : bundle.todayDateKey;
      state = state.copyWith(
        bundle: bundle,
        semanticIndex: index,
        selectedDateKey: dateToKeep,
        isLoading: false,
        clearError: true,
      );
    } catch (_) {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Günlük içerikler yüklenirken bir sorun oluştu. Lütfen tekrar deneyin.',
      );
    }
  }

  Future<void> refresh() {
    final int gen = ++_generation;
    return _load(generation: gen, forceRefresh: true);
  }

  void selectDate(String dateKey) {
    state = state.copyWith(selectedDateKey: dateKey);
  }

  void selectTypeFilter(DailyContentType? filter) {
    if (filter == null) {
      state = state.copyWith(clearTypeFilter: true);
    } else {
      state = state.copyWith(selectedTypeFilter: filter);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearSearch() {
    state = state.copyWith(searchQuery: '');
  }
}

final dailyContentControllerProvider =
    NotifierProvider<DailyContentController, DailyContentState>(
  DailyContentController.new,
);
