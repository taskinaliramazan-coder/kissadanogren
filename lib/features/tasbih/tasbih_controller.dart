import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/time/clock_provider.dart';
import '../home_vakit/goodness_garden_provider.dart';
import '../streak/spiritual_streak_provider.dart';
import 'tasbih_feedback_service.dart';
import 'tasbih_models.dart';

/// Dijital Zikirmatik durum modeli.
@immutable
class TasbihState {
  const TasbihState({
    this.sessions = const <TasbihSession>[],
    this.activeSession,
    this.isLoading = false,
    this.targetJustCompleted = false,
    this.isPersistentStorageAvailable = true,
  });

  final List<TasbihSession> sessions;
  final TasbihSession? activeSession;
  final bool isLoading;
  final bool targetJustCompleted;
  final bool isPersistentStorageAvailable;

  TasbihFeedbackMode get feedbackMode =>
      TasbihFeedbackMode.fromStorage(activeSession?.feedbackMode);

  double get progress {
    final TasbihSession? active = activeSession;
    if (active == null || active.targetCount <= 0) return 0;
    return (active.currentCount / active.targetCount).clamp(0.0, 1.0);
  }

  int get completedCycles {
    final TasbihSession? active = activeSession;
    if (active == null || active.targetCount <= 0) return 0;
    return active.totalCount ~/ active.targetCount;
  }

  TasbihState copyWith({
    List<TasbihSession>? sessions,
    TasbihSession? activeSession,
    bool? isLoading,
    bool? targetJustCompleted,
    bool? isPersistentStorageAvailable,
  }) {
    return TasbihState(
      sessions: sessions ?? this.sessions,
      activeSession: activeSession ?? this.activeSession,
      isLoading: isLoading ?? this.isLoading,
      targetJustCompleted: targetJustCompleted ?? this.targetJustCompleted,
      isPersistentStorageAvailable:
          isPersistentStorageAvailable ?? this.isPersistentStorageAvailable,
    );
  }
}

/// Her dokunuşta Drift `tasbih_sessions` tablosuna kalıcı kayıt yapan Zikirmatik kontrolcüsü.
class TasbihController extends Notifier<TasbihState> {
  @override
  TasbihState build() {
    Future<void>.microtask(_loadInitialSessions);
    return const TasbihState(isLoading: true);
  }

  Future<void> _loadInitialSessions() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      List<TasbihSession> all = await db.getAllTasbihSessions();
      if (all.isEmpty) {
        final DateTime now = ref.read(clockProvider)();
        for (int i = 0; i < kDefaultTasbihPresets.length; i++) {
          final TasbihPreset preset = kDefaultTasbihPresets[i];
          await db.insertTasbihSession(
            TasbihSessionsCompanion.insert(
              title: preset.title,
              targetCount: Value(preset.targetCount),
              currentCount: const Value(0),
              totalCount: const Value(0),
              feedbackMode: Value(TasbihFeedbackMode.haptic.storageValue),
              isActive: Value(i == 0),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
        all = await db.getAllTasbihSessions();
      }

      TasbihSession? active = await db.getActiveTasbihSession();
      if (active == null && all.isNotEmpty) {
        await db.setActiveTasbihSession(all.first.id);
        all = await db.getAllTasbihSessions();
        active = all.first;
      }

      if (!ref.mounted) return;
      state = TasbihState(
        sessions: all,
        activeSession: active,
        isLoading: false,
        targetJustCompleted: active != null &&
            active.targetCount > 0 &&
            active.currentCount >= active.targetCount,
        isPersistentStorageAvailable: true,
      );
      if (active != null) {
        _syncActiveToWidget(active);
      }
      Future<void>.microtask(absorbPendingWidgetIncrements);
    } catch (_) {
      // Test veya kısıtlı ortamlarda veritabanı erişilemese bile ekran bellek içi yedekle açılır.
      if (!ref.mounted) return;
      final DateTime now = ref.read(clockProvider)();
      final TasbihSession fallback = TasbihSession(
        id: 1,
        title: kDefaultTasbihPresets.first.title,
        targetCount: kDefaultTasbihPresets.first.targetCount,
        currentCount: 0,
        totalCount: 0,
        feedbackMode: TasbihFeedbackMode.haptic.storageValue,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      state = TasbihState(
        sessions: <TasbihSession>[fallback],
        activeSession: fallback,
        isLoading: false,
        isPersistentStorageAvailable: false,
      );
    }
  }

  /// Sayacı +1 artırır, anlık olarak Drift'e kaydeder ve seçili moda göre geri bildirim verir.
  Future<void> increment() async {
    final TasbihSession? current = state.activeSession;
    if (current == null) return;

    final int target = current.targetCount <= 0 ? 33 : current.targetCount;
    final int nextCurrent =
        current.currentCount >= target ? 1 : current.currentCount + 1;
    final int nextTotal = current.totalCount + 1;
    final bool completedNow = nextCurrent == target;
    final DateTime now = ref.read(clockProvider)();

    final TasbihSession updated = current.copyWith(
      currentCount: nextCurrent,
      totalCount: nextTotal,
      updatedAt: now,
    );

    _applyLocalUpdate(updated, targetJustCompleted: completedNow);

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.updateTasbihSessionById(
        current.id,
        TasbihSessionsCompanion(
          currentCount: Value(nextCurrent),
          totalCount: Value(nextTotal),
          updatedAt: Value(now),
        ),
      );
    }

    final TasbihFeedbackService feedback =
        ref.read(tasbihFeedbackServiceProvider);
    final TasbihFeedbackMode mode =
        TasbihFeedbackMode.fromStorage(updated.feedbackMode);
    if (completedNow) {
      await feedback.onTargetCompleted(mode);
    } else {
      await feedback.onStep(mode);
    }

    try {
      await ref
          .read(spiritualStreakProvider.notifier)
          .recordActivity(SpiritualActivity.zikir);
    } catch (_) {
      // Seri kaydı zikir sayacını asla engellemez.
    }
  }

  /// Yanlış dokunuşu geri alır (-1).
  Future<void> decrement() async {
    final TasbihSession? current = state.activeSession;
    if (current == null || current.currentCount <= 0) return;

    final int nextCurrent = current.currentCount - 1;
    final int nextTotal =
        current.totalCount > 0 ? current.totalCount - 1 : 0;
    final DateTime now = ref.read(clockProvider)();

    final TasbihSession updated = current.copyWith(
      currentCount: nextCurrent,
      totalCount: nextTotal,
      updatedAt: now,
    );

    _applyLocalUpdate(updated, targetJustCompleted: false);

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.updateTasbihSessionById(
        current.id,
        TasbihSessionsCompanion(
          currentCount: Value(nextCurrent),
          totalCount: Value(nextTotal),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Mevcut turu (isteğe bağlı olarak toplamı da) sıfırlar.
  Future<void> resetCurrent({bool includeTotal = false}) async {
    final TasbihSession? current = state.activeSession;
    if (current == null) return;

    final int nextTotal = includeTotal ? 0 : current.totalCount;
    final DateTime now = ref.read(clockProvider)();
    final TasbihSession updated = current.copyWith(
      currentCount: 0,
      totalCount: nextTotal,
      updatedAt: now,
    );

    _applyLocalUpdate(updated, targetJustCompleted: false);

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.updateTasbihSessionById(
        current.id,
        TasbihSessionsCompanion(
          currentCount: const Value(0),
          totalCount: Value(nextTotal),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Sesli / Titreşimli / Sessiz çalışma modunu değiştirir ve veritabanına yazar.
  Future<void> setFeedbackMode(TasbihFeedbackMode mode) async {
    final TasbihSession? current = state.activeSession;
    if (current == null) return;

    final DateTime now = ref.read(clockProvider)();
    final TasbihSession updated = current.copyWith(
      feedbackMode: mode.storageValue,
      updatedAt: now,
    );
    _applyLocalUpdate(
      updated,
      targetJustCompleted: state.targetJustCompleted,
    );

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.updateTasbihSessionById(
        current.id,
        TasbihSessionsCompanion(
          feedbackMode: Value(mode.storageValue),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Aktif zikrin hedef sayısını günceller (ör. 33, 99, 100, 1000).
  Future<void> setTargetCount(int targetCount) async {
    final TasbihSession? current = state.activeSession;
    if (current == null) return;

    final int safeTarget = targetCount.clamp(1, 100000);
    final DateTime now = ref.read(clockProvider)();
    final TasbihSession updated = current.copyWith(
      targetCount: safeTarget,
      updatedAt: now,
    );
    _applyLocalUpdate(
      updated,
      targetJustCompleted: updated.currentCount >= safeTarget,
    );

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.updateTasbihSessionById(
        current.id,
        TasbihSessionsCompanion(
          targetCount: Value(safeTarget),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Başka bir zikir oturumuna geçer.
  Future<void> selectSession(int sessionId) async {
    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.setActiveTasbihSession(sessionId);
      final List<TasbihSession> all = await db.getAllTasbihSessions();
      final TasbihSession? active = await db.getActiveTasbihSession();
      if (!ref.mounted) return;
      state = state.copyWith(
        sessions: all,
        activeSession: active,
        targetJustCompleted: active != null &&
            active.targetCount > 0 &&
            active.currentCount >= active.targetCount,
      );
    } else {
      final TasbihSession? match = state.sessions
          .where((TasbihSession s) => s.id == sessionId)
          .firstOrNull;
      if (match != null) {
        state = state.copyWith(activeSession: match, targetJustCompleted: false);
      }
    }
  }

  /// Kullanıcının özel zikir eklemesini sağlar ve doğrudan aktif oturum yapar.
  Future<TasbihSession?> createCustomSession({
    required String title,
    required int targetCount,
    TasbihFeedbackMode? feedbackMode,
  }) async {
    final String cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return null;
    final int safeTarget = targetCount.clamp(1, 100000);
    final TasbihFeedbackMode mode = feedbackMode ?? state.feedbackMode;
    final DateTime now = ref.read(clockProvider)();

    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final int id = await db.insertTasbihSession(
        TasbihSessionsCompanion.insert(
          title: cleanTitle,
          targetCount: Value(safeTarget),
          currentCount: const Value(0),
          totalCount: const Value(0),
          feedbackMode: Value(mode.storageValue),
          isActive: const Value(false),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await db.setActiveTasbihSession(id);
      final List<TasbihSession> all = await db.getAllTasbihSessions();
      final TasbihSession? active = await db.getActiveTasbihSession();
      if (!ref.mounted) return active;
      state = state.copyWith(
        sessions: all,
        activeSession: active,
        targetJustCompleted: false,
      );
      return active;
    }

    final TasbihSession local = TasbihSession(
      id: state.sessions.length + 1,
      title: cleanTitle,
      targetCount: safeTarget,
      currentCount: 0,
      totalCount: 0,
      feedbackMode: mode.storageValue,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
    state = state.copyWith(
      sessions: <TasbihSession>[...state.sessions, local],
      activeSession: local,
      targetJustCompleted: false,
    );
    return local;
  }

  /// Özel zikri siler (en az bir oturum kalması garanti edilir).
  Future<void> deleteSession(int sessionId) async {
    if (state.sessions.length <= 1) return;
    if (state.isPersistentStorageAvailable) {
      final AppDatabase db = ref.read(appDatabaseProvider);
      await db.deleteTasbihSessionById(sessionId);
      final List<TasbihSession> remaining = await db.getAllTasbihSessions();
      if (remaining.isNotEmpty && !remaining.any((TasbihSession s) => s.isActive)) {
        await db.setActiveTasbihSession(remaining.first.id);
      }
      final List<TasbihSession> all = await db.getAllTasbihSessions();
      final TasbihSession? active = await db.getActiveTasbihSession();
      if (!ref.mounted) return;
      state = state.copyWith(
        sessions: all,
        activeSession: active,
        targetJustCompleted: false,
      );
    }
  }

  /// Ana ekran 2×2 Hızlı Tesbih widget'ından yapılan `+1` dokunuşlarını
  /// uygulama açıldığında/öne geldiğinde kalıcı veritabanına aktarır.
  Future<void> absorbPendingWidgetIncrements() async {
    final int delta = await HomeWidgetService.consumePendingTasbihDelta();
    if (delta <= 0 || !ref.mounted) return;
    final TasbihSession? current = state.activeSession;
    if (current == null) return;

    final int target = current.targetCount <= 0 ? 33 : current.targetCount;
    final int rawNext = current.currentCount + delta;
    final int nextCurrent = rawNext > target
        ? ((rawNext - 1) % target) + 1
        : rawNext;
    final int nextTotal = current.totalCount + delta;
    final DateTime now = ref.read(clockProvider)();

    final TasbihSession updated = current.copyWith(
      currentCount: nextCurrent,
      totalCount: nextTotal,
      updatedAt: now,
    );
    _applyLocalUpdate(updated, targetJustCompleted: nextCurrent == target);

    if (state.isPersistentStorageAvailable) {
      try {
        final AppDatabase db = ref.read(appDatabaseProvider);
        await db.updateTasbihSessionById(
          current.id,
          TasbihSessionsCompanion(
            currentCount: Value(nextCurrent),
            totalCount: Value(nextTotal),
            updatedAt: Value(now),
          ),
        );
      } catch (_) {}
    }
  }

  void _syncActiveToWidget(TasbihSession session) {
    try {
      final GoodnessGardenState garden = ref.read(goodnessGardenProvider);
      final String gardenSummary =
          'İyilik Bahçem • ${garden.oliveStage.stageNumber}/7';
      HomeWidgetService.syncTasbihAndGardenWidget(
        tasbihTitle: session.title,
        tasbihCount: session.currentCount,
        tasbihTarget: session.targetCount,
        gardenSummary: gardenSummary,
      );
    } catch (_) {}
  }

  void _applyLocalUpdate(
    TasbihSession updated, {
    required bool targetJustCompleted,
  }) {
    final List<TasbihSession> nextList = state.sessions
        .map((TasbihSession s) => s.id == updated.id ? updated : s)
        .toList();
    state = state.copyWith(
      sessions: nextList,
      activeSession: updated,
      targetJustCompleted: targetJustCompleted,
    );
    _syncActiveToWidget(updated);
  }
}

final tasbihControllerProvider =
    NotifierProvider<TasbihController, TasbihState>(
  TasbihController.new,
);
