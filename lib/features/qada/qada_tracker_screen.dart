import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_theme.dart';

enum QadaPrayerType {
  fajr('fajr', 'Sabah'),
  dhuhr('dhuhr', 'Öğle'),
  asr('asr', 'İkindi'),
  maghrib('maghrib', 'Akşam'),
  isha('isha', 'Yatsı'),
  witr('witr', 'Vitir'),
  fasting('fasting', 'Kaza Orucu');

  const QadaPrayerType(this.keyName, this.label);
  final String keyName;
  final String label;
}

@immutable
class QadaTrackerState {
  const QadaTrackerState({
    this.counts = const <QadaPrayerType, int>{
      QadaPrayerType.fajr: 0,
      QadaPrayerType.dhuhr: 0,
      QadaPrayerType.asr: 0,
      QadaPrayerType.maghrib: 0,
      QadaPrayerType.isha: 0,
      QadaPrayerType.witr: 0,
      QadaPrayerType.fasting: 0,
    },
    this.isLoaded = false,
  });

  final Map<QadaPrayerType, int> counts;
  final bool isLoaded;

  int countFor(QadaPrayerType type) => counts[type] ?? 0;

  int get totalRemaining =>
      counts.values.fold<int>(0, (int sum, int v) => sum + v);

  QadaTrackerState copyWith({
    Map<QadaPrayerType, int>? counts,
    bool? isLoaded,
  }) {
    return QadaTrackerState(
      counts: counts ?? this.counts,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

/// Kaza namazı sayılarını yalnızca cihazda (Drift UserPreferences) saklayan kontrolcü.
class QadaTrackerController extends Notifier<QadaTrackerState> {
  static const String _prefKey = 'qada_prayer_counts_v1';

  @override
  QadaTrackerState build() {
    Future<void>.microtask(_hydrate);
    return const QadaTrackerState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? raw = await db.getPreference(_prefKey);
      if (!ref.mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final Map<QadaPrayerType, int> parsed = <QadaPrayerType, int>{
            for (final QadaPrayerType type in QadaPrayerType.values)
              type: ((decoded[type.keyName] as num?)?.toInt() ?? 0).clamp(
                0,
                999999,
              ),
          };
          state = QadaTrackerState(counts: parsed, isLoaded: true);
          return;
        }
      }
    } catch (_) {
      // Kısıtlı ortamda bellek içi varsayılanlarla devam edilir.
    }
    if (ref.mounted) {
      state = state.copyWith(isLoaded: true);
    }
  }

  Future<void> _persist(Map<QadaPrayerType, int> nextCounts) async {
    state = state.copyWith(counts: nextCounts, isLoaded: true);
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final Map<String, int> payload = <String, int>{
        for (final QadaPrayerType type in QadaPrayerType.values)
          type.keyName: nextCounts[type] ?? 0,
      };
      await db.upsertPreference(_prefKey, jsonEncode(payload));
    } catch (_) {
      // Test ortamında sessizce geçer.
    }
  }

  Future<void> adjust(QadaPrayerType type, int delta) {
    final Map<QadaPrayerType, int> next =
        Map<QadaPrayerType, int>.from(state.counts);
    next[type] = ((next[type] ?? 0) + delta).clamp(0, 999999);
    return _persist(next);
  }

  /// Verilen yıl, ay ve gün toplamı kadar tüm vakitlere kaza ekler.
  Future<void> addByDuration({
    required int years,
    required int months,
    required int days,
    bool includeWitr = true,
  }) {
    final int totalDays = (years * 365) + (months * 30) + days;
    if (totalDays <= 0) return Future<void>.value();
    final Map<QadaPrayerType, int> next =
        Map<QadaPrayerType, int>.from(state.counts);
    for (final QadaPrayerType type in QadaPrayerType.values) {
      if (type == QadaPrayerType.fasting) continue;
      if (type == QadaPrayerType.witr && !includeWitr) continue;
      next[type] = ((next[type] ?? 0) + totalDays).clamp(0, 999999);
    }
    return _persist(next);
  }

  Future<void> resetAll() {
    final Map<QadaPrayerType, int> empty = <QadaPrayerType, int>{
      for (final QadaPrayerType type in QadaPrayerType.values) type: 0,
    };
    return _persist(empty);
  }
}

final qadaTrackerProvider =
    NotifierProvider<QadaTrackerController, QadaTrackerState>(
  QadaTrackerController.new,
);

/// Kaza Namazları Hesaplayıcısı ve Takip Ekranı.
class QadaTrackerScreen extends ConsumerStatefulWidget {
  const QadaTrackerScreen({super.key});

  @override
  ConsumerState<QadaTrackerScreen> createState() => _QadaTrackerScreenState();
}

class _QadaTrackerScreenState extends ConsumerState<QadaTrackerScreen> {
  final TextEditingController _yearsCtrl = TextEditingController(text: '0');
  final TextEditingController _monthsCtrl = TextEditingController(text: '0');
  final TextEditingController _daysCtrl = TextEditingController(text: '0');
  bool _includeWitr = true;

  @override
  void dispose() {
    _yearsCtrl.dispose();
    _monthsCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCalculation() async {
    final int years = int.tryParse(_yearsCtrl.text.trim()) ?? 0;
    final int months = int.tryParse(_monthsCtrl.text.trim()) ?? 0;
    final int days = int.tryParse(_daysCtrl.text.trim()) ?? 0;
    final int totalDays = (years * 365) + (months * 30) + days;
    if (totalDays <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Hesaplama için en az 1 gün, ay veya yıl girin.'),
          ),
        );
      return;
    }
    await ref.read(qadaTrackerProvider.notifier).addByDuration(
          years: years,
          months: months,
          days: days,
          includeWitr: _includeWitr,
        );
    _yearsCtrl.text = '0';
    _monthsCtrl.text = '0';
    _daysCtrl.text = '0';
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$totalDays günlük kaza namazı vakitlere eklendi.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final QadaTrackerState state = ref.watch(qadaTrackerProvider);
    final QadaTrackerController controller =
        ref.read(qadaTrackerProvider.notifier);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kaza Namazları'),
        actions: [
          if (state.totalRemaining > 0)
            IconButton(
              tooltip: 'Sayaçları Sıfırla',
              onPressed: controller.resetAll,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          // Özet Kartı
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? AppColors.darkCard
                  : AppColors.deepSage,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: theme.brightness == Brightness.dark
                    ? AppColors.darkBorder
                    : AppColors.sage,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Toplam Kalan Kaza',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.sandCream.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${state.totalRemaining} Vakit',
                        key: const ValueKey<String>('qada_total_text'),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: AppColors.lightCream,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tüm kayıtlar yalnızca cihazınızda saklanır.',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.sandCream.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.event_repeat_rounded,
                  size: 38,
                  color: AppColors.mintGreen,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Süreye Göre Kaza Hesaplayıcısı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kaza Hesaplayıcı',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Yıl, ay veya gün girerek kılınmamış vakitleri topluca ekleyebilirsiniz.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('qada_years_field'),
                          controller: _yearsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Yıl',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('qada_months_field'),
                          controller: _monthsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Ay',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('qada_days_field'),
                          controller: _daysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Gün',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _includeWitr,
                    onChanged: (bool? v) =>
                        setState(() => _includeWitr = v ?? true),
                    title: Text(
                      'Vitir namazını dâhil et',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey<String>('qada_calculate_button'),
                      onPressed: _applyCalculation,
                      icon: const Icon(Icons.calculate_outlined, size: 19),
                      label: const Text('Hesapla ve Ekle'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Vakit Bazlı Takip Kartları
          Card(
            child: Column(
              children: [
                for (int i = 0; i < QadaPrayerType.values.length; i++) ...[
                  Builder(
                    builder: (BuildContext context) {
                      final QadaPrayerType type = QadaPrayerType.values[i];
                      final int count = state.countFor(type);
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                type.label,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            IconButton.outlined(
                              key: ValueKey<String>('qada_dec_${type.keyName}'),
                              tooltip: '1 Kaza Kıldım',
                              onPressed: count > 0
                                  ? () => controller.adjust(type, -1)
                                  : null,
                              icon: const Icon(Icons.remove_rounded, size: 18),
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '$count',
                                key: ValueKey<String>(
                                  'qada_count_${type.keyName}',
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: scheme.primary,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              key: ValueKey<String>('qada_inc_${type.keyName}'),
                              tooltip: '1 Kaza Ekle',
                              onPressed: () => controller.adjust(type, 1),
                              icon: const Icon(Icons.add_rounded, size: 18),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (i < QadaPrayerType.values.length - 1)
                    const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
