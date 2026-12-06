import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';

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
    } catch (_) {}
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
    } catch (_) {}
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

/// Tam sayfa `Kaza Namazı Takibi` ekranı (`Scaffold`):
/// - Kompakt üst özet (İznik Lapis -> Ege Petrolü gradyan)
/// - İlk ekranda 6 vakit sayacı doğrudan görünür (Sabah · Öğle · İkindi · Akşam · Yatsı · Vitir)
/// - Kaza Orucu ve Toplu Kaza Hesaplayıcı hemen altında düzenli kartlarda yer alır.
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

  Future<void> _applyCalculation(AppL10n l10n) async {
    final int years = int.tryParse(_yearsCtrl.text.trim()) ?? 0;
    final int months = int.tryParse(_monthsCtrl.text.trim()) ?? 0;
    final int days = int.tryParse(_daysCtrl.text.trim()) ?? 0;
    final int totalDays = (years * 365) + (months * 30) + days;
    if (totalDays <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(duration: const Duration(seconds: 2), content: Text(l10n.t('qadaInvalidInput'))),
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
        SnackBar(duration: const Duration(seconds: 2), content: Text(l10n.qadaAddedMessage(totalDays))),
      );
  }

  @override
  Widget build(BuildContext context) {
    final QadaTrackerState state = ref.watch(qadaTrackerProvider);
    final QadaTrackerController controller =
        ref.read(qadaTrackerProvider.notifier);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    const List<QadaPrayerType> sixPrayers = <QadaPrayerType>[
      QadaPrayerType.fajr,
      QadaPrayerType.dhuhr,
      QadaPrayerType.asr,
      QadaPrayerType.maghrib,
      QadaPrayerType.isha,
      QadaPrayerType.witr,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.t('worshipQadaTitle'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (state.totalRemaining > 0)
            IconButton(
              tooltip: l10n.t('qadaResetTooltip'),
              onPressed: controller.resetAll,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            10,
            AppTheme.pageHorizontalPadding,
            24,
          ),
          children: [
            // Kompakt Üst Özet
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: isDark
                      ? const <Color>[Color(0xFF132236), Color(0xFF1A434B)]
                      : const <Color>[
                          AppColors.lapisPrimary,
                          AppColors.aegeanPetrol,
                        ],
                ),
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(
                  color: (isDark
                          ? AppColors.matteBrassDark
                          : AppColors.matteBrass)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('qadaTotalLabel'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.84),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.t('qadaLocalNote'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${state.totalRemaining} ${l10n.t('qadaUnitLabel')}',
                      key: const ValueKey<String>('qada_total_text'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.cardGap),

            // 6 Vakit Kaza Sayacı (ilk ekranda doğrudan görünür)
            AppStandardCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (int i = 0; i < sixPrayers.length; i++) ...[
                    _QadaCounterRow(
                      type: sixPrayers[i],
                      label: l10n.qadaTypeLabel(sixPrayers[i].keyName),
                      count: state.countFor(sixPrayers[i]),
                      decTooltip: l10n.t('qadaDecTooltip'),
                      incTooltip: l10n.t('qadaIncTooltip'),
                      accentColor: scheme.primary,
                      onDecrement: () => controller.adjust(sixPrayers[i], -1),
                      onIncrement: () => controller.adjust(sixPrayers[i], 1),
                    ),
                    if (i < sixPrayers.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppTheme.cardGap),

            // Kaza Orucu satırı
            AppStandardCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _QadaCounterRow(
                type: QadaPrayerType.fasting,
                label: l10n.qadaTypeLabel(QadaPrayerType.fasting.keyName),
                count: state.countFor(QadaPrayerType.fasting),
                decTooltip: l10n.t('qadaDecTooltip'),
                incTooltip: l10n.t('qadaIncTooltip'),
                accentColor: isDark
                    ? AppColors.matteBrassDark
                    : AppColors.champagneGoldDeep,
                onDecrement: () =>
                    controller.adjust(QadaPrayerType.fasting, -1),
                onIncrement: () => controller.adjust(QadaPrayerType.fasting, 1),
              ),
            ),
            const SizedBox(height: AppTheme.sectionGap),

            // Toplu Kaza Hesaplayıcı
            AppStandardCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('qadaCalculatorTitle'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.t('qadaCalculatorHint'),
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
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.t('qadaYears'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('qada_months_field'),
                          controller: _monthsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.t('qadaMonths'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('qada_days_field'),
                          controller: _daysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.t('qadaDays'),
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
                      l10n.t('qadaIncludeWitr'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey<String>('qada_calculate_button'),
                      onPressed: () => _applyCalculation(l10n),
                      icon: const Icon(Icons.calculate_outlined, size: 19),
                      label: Text(
                        l10n.t('qadaCalculateBtn'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QadaCounterRow extends StatelessWidget {
  const _QadaCounterRow({
    required this.type,
    required this.label,
    required this.count,
    required this.decTooltip,
    required this.incTooltip,
    required this.accentColor,
    required this.onDecrement,
    required this.onIncrement,
  });

  final QadaPrayerType type;
  final String label;
  final int count;
  final String decTooltip;
  final String incTooltip;
  final Color accentColor;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
          IconButton.outlined(
            key: ValueKey<String>('qada_dec_${type.keyName}'),
            tooltip: decTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: count > 0 ? onDecrement : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          SizedBox(
            width: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$count',
                key: ValueKey<String>('qada_count_${type.keyName}'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accentColor,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
          IconButton.outlined(
            key: ValueKey<String>('qada_inc_${type.keyName}'),
            tooltip: incTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: onIncrement,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
