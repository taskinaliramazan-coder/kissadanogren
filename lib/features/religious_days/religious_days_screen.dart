import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/share_card_studio.dart';

@immutable
class ReligiousDayItem {
  const ReligiousDayItem({
    required this.title,
    required this.date,
    required this.hijriLabel,
    required this.note,
    this.greeting = '',
  });

  final String title;
  final DateTime date;
  final String hijriLabel;
  final String note;
  final String greeting;

  String get effectiveGreeting => greeting.isNotEmpty
      ? greeting
      : '$title mübarek olsun. Kalbinize huzur, hanenize bereket dileriz.';
}

/// Diyanet İşleri Başkanlığı 2026–2030+ çok yıllık Dini Günler ve Geceler yerleşik yedeği.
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
    title: 'Regaib Kandili',
    date: DateTime(2027, 12, 2),
    hijriLabel: '4 Receb 1449',
    note: 'Receb ayının ilk cuma gecesi',
  ),
  ReligiousDayItem(
    title: 'Ramazan Başlangıcı',
    date: DateTime(2028, 1, 28),
    hijriLabel: '1 Ramazan 1449',
    note: 'İlk oruç günü',
  ),
  ReligiousDayItem(
    title: 'Ramazan Bayramı (1. Gün)',
    date: DateTime(2028, 2, 26),
    hijriLabel: '1 Şevval 1449',
    note: '3 gün sürer (26–28 Şubat 2028)',
  ),
  ReligiousDayItem(
    title: 'Kurban Bayramı (1. Gün)',
    date: DateTime(2028, 5, 5),
    hijriLabel: '10 Zilhicce 1449',
    note: '4 gün sürer (5–8 Mayıs 2028)',
  ),
  ReligiousDayItem(
    title: 'Ramazan Başlangıcı',
    date: DateTime(2029, 1, 16),
    hijriLabel: '1 Ramazan 1450',
    note: 'İlk oruç günü',
  ),
  ReligiousDayItem(
    title: 'Kurban Bayramı (1. Gün)',
    date: DateTime(2029, 4, 24),
    hijriLabel: '10 Zilhicce 1450',
    note: '4 gün sürer (24–27 Nisan 2029)',
  ),
  ReligiousDayItem(
    title: 'Ramazan Başlangıcı',
    date: DateTime(2030, 1, 5),
    hijriLabel: '1 Ramazan 1451',
    note: 'İlk oruç günü',
  ),
  ReligiousDayItem(
    title: 'Kurban Bayramı (1. Gün)',
    date: DateTime(2030, 4, 13),
    hijriLabel: '10 Zilhicce 1451',
    note: '4 gün sürer (13–16 Nisan 2030)',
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

/// Bölüm 5.5 — 2026–2030+ Çok Yıllık Dini Günler, Canlı Geri Sayım, Hatırlatma & Tebrik Kartı Stüdyosu.
class ReligiousDaysScreen extends ConsumerStatefulWidget {
  const ReligiousDaysScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<ReligiousDaysScreen> createState() =>
      _ReligiousDaysScreenState();
}

class _ReligiousDaysScreenState extends ConsumerState<ReligiousDaysScreen> {
  List<ReligiousDayItem> _days = kDiyanetReligiousDays;
  final Set<String> _remindedTitles = <String>{};

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadFromRemoteModule);
  }

  Future<void> _loadFromRemoteModule() async {
    try {
      final Map<String, dynamic> raw = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.religiousDays);
      final Object? list = raw['days'];
      if (list is List && list.isNotEmpty) {
        final List<ReligiousDayItem> parsed = <ReligiousDayItem>[];
        for (final Object? entry in list) {
          if (entry is! Map<String, dynamic>) continue;
          final DateTime? dt = DateTime.tryParse((entry['date'] ?? '').toString());
          if (dt == null) continue;
          parsed.add(
            ReligiousDayItem(
              title: (entry['title'] ?? '').toString(),
              date: dt,
              hijriLabel: (entry['hijri'] ?? '').toString(),
              note: (entry['note'] ?? '').toString(),
              greeting: (entry['greeting'] ?? '').toString(),
            ),
          );
        }
        if (parsed.isNotEmpty && mounted) {
          setState(() => _days = parsed);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.watch(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<ReligiousDayItem> upcoming = _days
        .where((ReligiousDayItem item) => !item.date.isBefore(today))
        .toList();
    final ReligiousDayItem? nextEvent =
        upcoming.isNotEmpty ? upcoming.first : null;

    final Widget body = ListView(
      key: const ValueKey<String>('religious_days_list'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        if (nextEvent != null) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? AppColors.nightCard
                  : AppColors.seljukTeal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.matteBrass, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.nights_stay_outlined,
                      color: AppColors.matteBrassDark,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Yaklaşan Mübarek Gün',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.matteBrassDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dawnCopper.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        nextEvent.date.difference(today).inDays == 0
                            ? 'Bugün'
                            : '${nextEvent.date.difference(today).inDays} gün kaldı',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.ivoryCard,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  nextEvent.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.ivoryCard,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatTrDate(nextEvent.date)} • ${nextEvent.hijriLabel}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.aharPaper.withValues(alpha: 0.88),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton.tonalIcon(
                      key: const ValueKey<String>('religious_next_greeting_btn'),
                      onPressed: () => ShareCardStudioSheet.open(
                        context,
                        categoryLabel: nextEvent.hijriLabel,
                        title: nextEvent.title,
                        body: nextEvent.effectiveGreeting,
                        sourceRef: _formatTrDate(nextEvent.date),
                      ),
                      icon: const Icon(Icons.image_outlined, size: 17),
                      label: const Text('Tebrik Kartı'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        final String k = '${nextEvent.date}_${nextEvent.title}';
                        setState(() {
                          if (!_remindedTitles.remove(k)) {
                            _remindedTitles.add(k);
                          }
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ivoryCard,
                        side: const BorderSide(color: AppColors.matteBrassDark),
                      ),
                      icon: Icon(
                        _remindedTitles.contains(
                          '${nextEvent.date}_${nextEvent.title}',
                        )
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        size: 17,
                      ),
                      label: Text(
                        _remindedTitles.contains(
                          '${nextEvent.date}_${nextEvent.title}',
                        )
                            ? 'Hatırlatma Açık'
                            : 'Hatırlat',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'Diyanet Takvimi (2026 – 2030+)',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (int i = 0; i < _days.length; i++) ...[
                Builder(
                  builder: (_) {
                    final ReligiousDayItem item = _days[i];
                    final int diffDays = item.date.difference(today).inDays;
                    final bool isPast = diffDays < 0;
                    final bool isNext = item == nextEvent;
                    return Container(
                      color: isNext
                          ? scheme.primary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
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
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tebrik Kartı',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.image_outlined, size: 19),
                            onPressed: () => ShareCardStudioSheet.open(
                              context,
                              categoryLabel: item.hijriLabel,
                              title: item.title,
                              body: item.effectiveGreeting,
                              sourceRef: _formatTrDate(item.date),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isNext
                                  ? scheme.primary
                                  : scheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              diffDays < 0
                                  ? 'Geçti'
                                  : (diffDays == 0 ? 'Bugün' : '$diffDays gün'),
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
                if (i < _days.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Dini Gün ve Geceler')),
      body: body,
    );
  }
}
