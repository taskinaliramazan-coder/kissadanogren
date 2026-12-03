import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';

@immutable
class ReligiousDayItem {
  const ReligiousDayItem({
    required this.title,
    required this.date,
    required this.hijriLabel,
    required this.note,
  });

  final String title;
  final DateTime date;
  final String hijriLabel;
  final String note;
}

/// Diyanet İşleri Başkanlığı 2026–2027 Dini Günler ve Geceler Takvimi.
final List<ReligiousDayItem> kDiyanetReligiousDays = <ReligiousDayItem>[
  ReligiousDayItem(
    title: 'Miraç Kandili',
    date: DateTime(2026, 1, 15),
    hijriLabel: '26 Receb 1447',
    note: 'İsrâ ve Miraç gecesi',
  ),
  ReligiousDayItem(
    title: 'Berat Kandili',
    date: DateTime(2026, 2, 2),
    hijriLabel: '14 Şaban 1447',
    note: 'Mağfiret ve rahmet gecesi',
  ),
  ReligiousDayItem(
    title: 'Ramazan Başlangıcı',
    date: DateTime(2026, 2, 19),
    hijriLabel: '1 Ramazan 1447',
    note: 'On bir ayın sultanı, ilk oruç',
  ),
  ReligiousDayItem(
    title: 'Kadir Gecesi',
    date: DateTime(2026, 3, 16),
    hijriLabel: '26 Ramazan 1447',
    note: 'Bin aydan hayırlı gece',
  ),
  ReligiousDayItem(
    title: 'Ramazan Bayramı (1. Gün)',
    date: DateTime(2026, 3, 20),
    hijriLabel: '1 Şevval 1447',
    note: '3 gün sürer (20–22 Mart 2026)',
  ),
  ReligiousDayItem(
    title: 'Kurban Bayramı (1. Gün)',
    date: DateTime(2026, 5, 27),
    hijriLabel: '10 Zilhicce 1447',
    note: '4 gün sürer (27–30 Mayıs 2026)',
  ),
  ReligiousDayItem(
    title: 'Mevlid Kandili',
    date: DateTime(2026, 8, 24),
    hijriLabel: '11 Rebiülevvel 1448',
    note: 'Peygamber Efendimiz’in (s.a.v.) veladet gecesi',
  ),
  ReligiousDayItem(
    title: 'Üç Ayların Başlangıcı ve Regaib Kandili',
    date: DateTime(2026, 12, 10),
    hijriLabel: '1 Receb 1448',
    note: 'Receb, Şaban ve Ramazan mevsiminin kapısı',
  ),
  ReligiousDayItem(
    title: 'Miraç Kandili',
    date: DateTime(2027, 1, 4),
    hijriLabel: '26 Receb 1448',
    note: 'İsrâ ve Miraç gecesi',
  ),
  ReligiousDayItem(
    title: 'Berat Kandili',
    date: DateTime(2027, 1, 22),
    hijriLabel: '14 Şaban 1448',
    note: 'Mağfiret ve rahmet gecesi',
  ),
  ReligiousDayItem(
    title: 'Ramazan Başlangıcı',
    date: DateTime(2027, 2, 8),
    hijriLabel: '1 Ramazan 1448',
    note: 'İlk oruç günü',
  ),
  ReligiousDayItem(
    title: 'Kadir Gecesi',
    date: DateTime(2027, 3, 5),
    hijriLabel: '26 Ramazan 1448',
    note: 'Bin aydan hayırlı gece',
  ),
  ReligiousDayItem(
    title: 'Ramazan Bayramı (1. Gün)',
    date: DateTime(2027, 3, 9),
    hijriLabel: '1 Şevval 1448',
    note: '3 gün sürer (9–11 Mart 2027)',
  ),
  ReligiousDayItem(
    title: 'Kurban Bayramı (1. Gün)',
    date: DateTime(2027, 5, 16),
    hijriLabel: '10 Zilhicce 1448',
    note: '4 gün sürer (16–19 Mayıs 2027)',
  ),
  ReligiousDayItem(
    title: 'Mevlid Kandili',
    date: DateTime(2027, 8, 13),
    hijriLabel: '11 Rebiülevvel 1449',
    note: 'Peygamber Efendimiz’in (s.a.v.) veladet gecesi',
  ),
  ReligiousDayItem(
    title: 'Üç Ayların Başlangıcı',
    date: DateTime(2027, 11, 29),
    hijriLabel: '1 Receb 1449',
    note: 'Mübarek üç ayların başlangıcı',
  ),
  ReligiousDayItem(
    title: 'Regaib Kandili',
    date: DateTime(2027, 12, 2),
    hijriLabel: '4 Receb 1449',
    note: 'Receb ayının ilk cuma gecesi',
  ),
  ReligiousDayItem(
    title: 'Miraç Kandili',
    date: DateTime(2027, 12, 24),
    hijriLabel: '26 Receb 1449',
    note: 'İsrâ ve Miraç gecesi',
  ),
];

String _formatTrDate(DateTime date) {
  const List<String> months = <String>[
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// Diyanet takvimine göre Dini Gün ve Geceler ekranı.
class ReligiousDaysScreen extends ConsumerWidget {
  const ReligiousDaysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<ReligiousDayItem> upcoming = kDiyanetReligiousDays
        .where((ReligiousDayItem item) => !item.date.isBefore(today))
        .toList();
    final ReligiousDayItem? nextEvent =
        upcoming.isNotEmpty ? upcoming.first : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Dini Gün ve Geceler')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          if (nextEvent != null) ...[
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.nights_stay_outlined,
                        color: AppColors.mintGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Yaklaşan Mübarek Gün',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.mintGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    nextEvent.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppColors.lightCream,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_formatTrDate(nextEvent.date)} • ${nextEvent.hijriLabel}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.sandCream.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mintGreen.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      nextEvent.date.difference(today).inDays == 0
                          ? 'Bugün'
                          : '${nextEvent.date.difference(today).inDays} gün kaldı',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.lightCream,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          Text(
            'Diyanet Takvimi (2026 – 2027)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (int i = 0; i < kDiyanetReligiousDays.length; i++) ...[
                  Builder(
                    builder: (BuildContext context) {
                      final ReligiousDayItem item = kDiyanetReligiousDays[i];
                      final int diffDays = item.date.difference(today).inDays;
                      final bool isPast = diffDays < 0;
                      final bool isNext = item == nextEvent;
                      return Container(
                        color: isNext
                            ? AppColors.mintGreen.withValues(alpha: 0.14)
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: isPast
                                          ? scheme.onSurfaceVariant
                                          : scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_formatTrDate(item.date)} • ${item.hijriLabel}',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.note,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isNext
                                    ? scheme.primary
                                    : scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                diffDays < 0
                                    ? 'Geçti'
                                    : (diffDays == 0
                                        ? 'Bugün'
                                        : '$diffDays gün'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isNext
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (i < kDiyanetReligiousDays.length - 1)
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
