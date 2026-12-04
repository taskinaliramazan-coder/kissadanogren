import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Saklanan dijital takvim yaprağı modeli (Drift `user_preferences` içinde kalıcı).
@immutable
class SavedCalendarLeaf {
  const SavedCalendarLeaf({
    required this.dateKey,
    required this.gregorianLabel,
    required this.hijriLabel,
    required this.quoteTitle,
    required this.quoteBody,
    required this.quoteSource,
    required this.kissaTitle,
    required this.kissaBody,
    required this.ayetBody,
    required this.savedAtIso,
  });

  final String dateKey;
  final String gregorianLabel;
  final String hijriLabel;
  final String quoteTitle;
  final String quoteBody;
  final String quoteSource;
  final String kissaTitle;
  final String kissaBody;
  final String ayetBody;
  final String savedAtIso;

  Map<String, Object?> toJson() => <String, Object?>{
        'dateKey': dateKey,
        'gregorianLabel': gregorianLabel,
        'hijriLabel': hijriLabel,
        'quoteTitle': quoteTitle,
        'quoteBody': quoteBody,
        'quoteSource': quoteSource,
        'kissaTitle': kissaTitle,
        'kissaBody': kissaBody,
        'ayetBody': ayetBody,
        'savedAtIso': savedAtIso,
      };

  factory SavedCalendarLeaf.fromJson(Map<String, dynamic> json) {
    return SavedCalendarLeaf(
      dateKey: (json['dateKey'] ?? '').toString(),
      gregorianLabel: (json['gregorianLabel'] ?? '').toString(),
      hijriLabel: (json['hijriLabel'] ?? '').toString(),
      quoteTitle: (json['quoteTitle'] ?? '').toString(),
      quoteBody: (json['quoteBody'] ?? '').toString(),
      quoteSource: (json['quoteSource'] ?? '').toString(),
      kissaTitle: (json['kissaTitle'] ?? '').toString(),
      kissaBody: (json['kissaBody'] ?? '').toString(),
      ayetBody: (json['ayetBody'] ?? '').toString(),
      savedAtIso: (json['savedAtIso'] ?? '').toString(),
    );
  }
}

@immutable
class SavedCalendarLeavesState {
  const SavedCalendarLeavesState({
    this.leaves = const <SavedCalendarLeaf>[],
    this.isLoaded = false,
  });

  final List<SavedCalendarLeaf> leaves;
  final bool isLoaded;

  bool containsDate(String dateKey) =>
      leaves.any((SavedCalendarLeaf leaf) => leaf.dateKey == dateKey);
}

/// "Saklanan Yapraklar" defterini Drift veritabanında kalıcı yöneten kontrolcü.
class SavedCalendarLeavesController extends Notifier<SavedCalendarLeavesState> {
  static const String prefKey = 'saved_calendar_leaves_v1';

  @override
  SavedCalendarLeavesState build() {
    Future<void>.microtask(_hydrate);
    return const SavedCalendarLeavesState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(prefKey);
      if (!ref.mounted) return;
      if (raw == null || raw.trim().isEmpty) {
        state = const SavedCalendarLeavesState(isLoaded: true);
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        state = const SavedCalendarLeavesState(isLoaded: true);
        return;
      }
      final List<SavedCalendarLeaf> parsed = decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedCalendarLeaf.fromJson)
          .where((SavedCalendarLeaf l) => l.dateKey.isNotEmpty)
          .toList();
      state = SavedCalendarLeavesState(leaves: parsed, isLoaded: true);
    } catch (_) {
      if (ref.mounted) {
        state = const SavedCalendarLeavesState(isLoaded: true);
      }
    }
  }

  Future<bool> toggleLeaf(SavedCalendarLeaf leaf) async {
    final bool exists = state.containsDate(leaf.dateKey);
    final List<SavedCalendarLeaf> next = exists
        ? state.leaves
            .where((SavedCalendarLeaf l) => l.dateKey != leaf.dateKey)
            .toList()
        : <SavedCalendarLeaf>[leaf, ...state.leaves];
    state = SavedCalendarLeavesState(leaves: next, isLoaded: true);
    await _persist(next);
    return !exists;
  }

  Future<void> removeLeaf(String dateKey) async {
    final List<SavedCalendarLeaf> next = state.leaves
        .where((SavedCalendarLeaf l) => l.dateKey != dateKey)
        .toList();
    state = SavedCalendarLeavesState(leaves: next, isLoaded: true);
    await _persist(next);
  }

  Future<void> _persist(List<SavedCalendarLeaf> leaves) async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.upsertPreference(
        prefKey,
        jsonEncode(leaves.map((SavedCalendarLeaf l) => l.toJson()).toList()),
      );
    } catch (_) {
      // Bellek içi durum korunur.
    }
  }
}

final savedCalendarLeavesProvider =
    NotifierProvider<SavedCalendarLeavesController, SavedCalendarLeavesState>(
  SavedCalendarLeavesController.new,
);
