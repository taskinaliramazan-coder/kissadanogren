import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Favori öğe kategorileri (Drift `favorites.item_type` ile uyumlu).
enum FavoriteItemType {
  ayet(storageKey: 'ayet', label: 'Ayet', icon: Icons.auto_stories_rounded),
  hadis(storageKey: 'hadis', label: 'Hadis', icon: Icons.menu_book_rounded),
  dua(storageKey: 'dua', label: 'Dua', icon: Icons.volunteer_activism_outlined),
  kissa(storageKey: 'kissa', label: 'Kıssa', icon: Icons.history_edu_rounded),
  siyer(storageKey: 'siyer', label: 'Siyer', icon: Icons.timeline_rounded),
  sahabe(storageKey: 'sahabe', label: 'Sahabe', icon: Icons.groups_outlined),
  kavram(storageKey: 'kavram', label: 'Kavram', icon: Icons.lightbulb_outline_rounded),
  ilmihal(storageKey: 'ilmihal', label: 'İlmihal', icon: Icons.balance_outlined),
  kitap(storageKey: 'kitap', label: 'Klasik Kitap', icon: Icons.library_books_outlined),
  akademi(storageKey: 'akademi', label: 'Akademi', icon: Icons.school_outlined),
  soz(storageKey: 'soz', label: 'Söz', icon: Icons.format_quote_rounded),
  mesaj(
    storageKey: 'mesaj',
    label: 'Mesaj',
    icon: Icons.mark_chat_read_outlined,
  );

  const FavoriteItemType({
    required this.storageKey,
    required this.label,
    required this.icon,
  });

  final String storageKey;
  final String label;
  final IconData icon;

  static FavoriteItemType fromStorageKey(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'ayet' => FavoriteItemType.ayet,
      'hadis' => FavoriteItemType.hadis,
      'dua' => FavoriteItemType.dua,
      'kissa' => FavoriteItemType.kissa,
      'siyer' => FavoriteItemType.siyer,
      'sahabe' => FavoriteItemType.sahabe,
      'kavram' => FavoriteItemType.kavram,
      'ilmihal' => FavoriteItemType.ilmihal,
      'kitap' => FavoriteItemType.kitap,
      'akademi' => FavoriteItemType.akademi,
      'soz' => FavoriteItemType.soz,
      'mesaj' => FavoriteItemType.mesaj,
      _ => FavoriteItemType.soz,
    };
  }
}

/// Favori arşivi kayıt modeli.
@immutable
class FavoriteItem {
  const FavoriteItem({
    required this.itemId,
    required this.itemType,
    required this.title,
    required this.body,
    this.sourceRef,
    required this.createdAt,
  });

  final String itemId;
  final FavoriteItemType itemType;
  final String title;
  final String body;
  final String? sourceRef;
  final DateTime createdAt;

  String get compositeKey => '${itemType.storageKey}::$itemId';

  String get formattedShareText {
    final StringBuffer buffer = StringBuffer();
    if (itemType != FavoriteItemType.mesaj) {
      buffer.writeln(title);
      buffer.writeln();
    }
    buffer.write(body);
    if (sourceRef != null && sourceRef!.trim().isNotEmpty) {
      buffer.write('\n\nKaynak: $sourceRef');
    }
    if (itemType != FavoriteItemType.mesaj) {
      buffer.write('\n— Kıssadan Öğren');
    }
    return buffer.toString();
  }

  factory FavoriteItem.fromEntry(FavoriteEntry entry) {
    return FavoriteItem(
      itemId: entry.itemId,
      itemType: FavoriteItemType.fromStorageKey(entry.itemType),
      title: entry.title,
      body: entry.body,
      sourceRef: entry.sourceRef,
      createdAt: entry.createdAt,
    );
  }
}

/// Favorilerim arşivi durumu.
@immutable
class FavoritesState {
  const FavoritesState({
    this.items = const <FavoriteItem>[],
    this.selectedFilter,
    this.isLoading = false,
  });

  final List<FavoriteItem> items;
  final FavoriteItemType? selectedFilter;
  final bool isLoading;

  bool contains(String itemId, FavoriteItemType type) {
    return items.any(
      (FavoriteItem item) => item.itemId == itemId && item.itemType == type,
    );
  }

  List<FavoriteItem> get filteredItems {
    if (selectedFilter == null) return items;
    return items
        .where((FavoriteItem item) => item.itemType == selectedFilter)
        .toList();
  }

  FavoritesState copyWith({
    List<FavoriteItem>? items,
    FavoriteItemType? selectedFilter,
    bool clearFilter = false,
    bool? isLoading,
  }) {
    return FavoritesState(
      items: items ?? this.items,
      selectedFilter:
          clearFilter ? null : (selectedFilter ?? this.selectedFilter),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Drift `favorites` tablosuyla tam senkronize çevrimdışı favori arşivi kontrolcüsü.
class FavoritesController extends Notifier<FavoritesState> {
  @override
  FavoritesState build() {
    Future<void>.microtask(_hydrate);
    return const FavoritesState(isLoading: true);
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final List<FavoriteEntry> rows = await db.getAllFavorites();
      if (!ref.mounted) return;
      state = state.copyWith(
        items: rows.map(FavoriteItem.fromEntry).toList(),
        isLoading: false,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false);
    }
  }

  void selectFilter(FavoriteItemType? filter) {
    if (filter == null) {
      state = state.copyWith(clearFilter: true);
    } else {
      state = state.copyWith(selectedFilter: filter);
    }
  }

  /// Öğeyi favorilere ekler veya varsa kaldırır; yeni favori durumunu döndürür.
  Future<bool> toggleFavorite({
    required String itemId,
    required FavoriteItemType itemType,
    required String title,
    required String body,
    String? sourceRef,
  }) async {
    final bool alreadySaved = state.contains(itemId, itemType);
    if (alreadySaved) {
      await removeFavorite(itemId: itemId, itemType: itemType);
      return false;
    }

    final DateTime now = DateTime.now();
    final FavoriteItem newItem = FavoriteItem(
      itemId: itemId,
      itemType: itemType,
      title: title,
      body: body,
      sourceRef: sourceRef,
      createdAt: now,
    );

    final List<FavoriteItem> nextItems = <FavoriteItem>[
      newItem,
      ...state.items.where(
        (FavoriteItem e) => !(e.itemId == itemId && e.itemType == itemType),
      ),
    ];
    state = state.copyWith(items: nextItems, isLoading: false);

    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertFavorite(
        FavoritesCompanion.insert(
          itemId: itemId,
          itemType: itemType.storageKey,
          title: title,
          body: body,
          sourceRef: Value(sourceRef),
          createdAt: Value(now),
        ),
      );
    } catch (_) {
      // Kısıtlı test ortamında bellek içi durum korunur.
    }
    return true;
  }

  Future<void> removeFavorite({
    required String itemId,
    required FavoriteItemType itemType,
  }) async {
    final List<FavoriteItem> nextItems = state.items
        .where(
          (FavoriteItem e) => !(e.itemId == itemId && e.itemType == itemType),
        )
        .toList();
    state = state.copyWith(items: nextItems, isLoading: false);

    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.deleteFavorite(itemId, itemType.storageKey);
    } catch (_) {
      // Kısıtlı test ortamında sessizce devam edilir.
    }
  }
}

final favoritesControllerProvider =
    NotifierProvider<FavoritesController, FavoritesState>(
  FavoritesController.new,
);
