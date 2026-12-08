import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart' show normalizeTurkishQuery;
import '../../core/theme/app_theme.dart';
import '../quran/quran_repository.dart';
import '../quran/surah_reader_screen.dart';

@immutable
class SurahInfo {
  const SurahInfo(
    this.number,
    this.turkishName,
    this.arabicName,
    this.verseCount,
    this.revelationType,
  );

  final int number;
  final String turkishName;
  final String arabicName;
  final int verseCount;
  final String revelationType; // Mekkî | Medenî
}

/// Kur'an-ı Kerim'in 114 suresinin tam dizini (Mushaf sırasına göre).
const List<SurahInfo> kAllSurahs = <SurahInfo>[
  SurahInfo(1, 'Fâtiha', 'الفاتحة', 7, 'Mekkî'),
  SurahInfo(2, 'Bakara', 'البقرة', 286, 'Medenî'),
  SurahInfo(3, 'Âl-i İmrân', 'آل عمران', 200, 'Medenî'),
  SurahInfo(4, 'Nisâ', 'النساء', 176, 'Medenî'),
  SurahInfo(5, 'Mâide', 'المائدة', 120, 'Medenî'),
  SurahInfo(6, 'En’âm', 'الأنعام', 165, 'Mekkî'),
  SurahInfo(7, 'A’râf', 'الأعراف', 206, 'Mekkî'),
  SurahInfo(8, 'Enfâl', 'الأنفال', 75, 'Medenî'),
  SurahInfo(9, 'Tevbe', 'التوبة', 129, 'Medenî'),
  SurahInfo(10, 'Yûnus', 'يونس', 109, 'Mekkî'),
  SurahInfo(11, 'Hûd', 'هود', 123, 'Mekkî'),
  SurahInfo(12, 'Yûsuf', 'يوسف', 111, 'Mekkî'),
  SurahInfo(13, 'Ra’d', 'الرعد', 43, 'Medenî'),
  SurahInfo(14, 'İbrâhîm', 'إبراهيم', 52, 'Mekkî'),
  SurahInfo(15, 'Hicr', 'الحجر', 99, 'Mekkî'),
  SurahInfo(16, 'Nahl', 'النحل', 128, 'Mekkî'),
  SurahInfo(17, 'İsrâ', 'الإسراء', 111, 'Mekkî'),
  SurahInfo(18, 'Kehf', 'الكهف', 110, 'Mekkî'),
  SurahInfo(19, 'Meryem', 'مريم', 98, 'Mekkî'),
  SurahInfo(20, 'Tâhâ', 'طه', 135, 'Mekkî'),
  SurahInfo(21, 'Enbiyâ', 'الأنبياء', 112, 'Mekkî'),
  SurahInfo(22, 'Hac', 'الحج', 78, 'Medenî'),
  SurahInfo(23, 'Mü’minûn', 'المؤمنون', 118, 'Mekkî'),
  SurahInfo(24, 'Nûr', 'النور', 64, 'Medenî'),
  SurahInfo(25, 'Furkân', 'الفرقان', 77, 'Mekkî'),
  SurahInfo(26, 'Şuarâ', 'الشعراء', 227, 'Mekkî'),
  SurahInfo(27, 'Neml', 'النمل', 93, 'Mekkî'),
  SurahInfo(28, 'Kasas', 'القصص', 88, 'Mekkî'),
  SurahInfo(29, 'Ankebût', 'العنكبوت', 69, 'Mekkî'),
  SurahInfo(30, 'Rûm', 'الروم', 60, 'Mekkî'),
  SurahInfo(31, 'Lokmân', 'لقمان', 34, 'Mekkî'),
  SurahInfo(32, 'Secde', 'السجدة', 30, 'Mekkî'),
  SurahInfo(33, 'Ahzâb', 'الأحزاب', 73, 'Medenî'),
  SurahInfo(34, 'Sebe’', 'سبأ', 54, 'Mekkî'),
  SurahInfo(35, 'Fâtır', 'فاطر', 45, 'Mekkî'),
  SurahInfo(36, 'Yâsîn', 'يس', 83, 'Mekkî'),
  SurahInfo(37, 'Sâffât', 'الصافات', 182, 'Mekkî'),
  SurahInfo(38, 'Sâd', 'ص', 88, 'Mekkî'),
  SurahInfo(39, 'Zümer', 'الزمر', 75, 'Mekkî'),
  SurahInfo(40, 'Mü’min', 'غافر', 85, 'Mekkî'),
  SurahInfo(41, 'Fussilet', 'فصلت', 54, 'Mekkî'),
  SurahInfo(42, 'Şûrâ', 'الشورى', 53, 'Mekkî'),
  SurahInfo(43, 'Zuhruf', 'الزخرف', 89, 'Mekkî'),
  SurahInfo(44, 'Duhân', 'الدخان', 59, 'Mekkî'),
  SurahInfo(45, 'Câsiye', 'الجاثية', 37, 'Mekkî'),
  SurahInfo(46, 'Ahkâf', 'الأحقاف', 35, 'Mekkî'),
  SurahInfo(47, 'Muhammed', 'محمد', 38, 'Medenî'),
  SurahInfo(48, 'Fetih', 'الفتح', 29, 'Medenî'),
  SurahInfo(49, 'Hucurât', 'الحجرات', 18, 'Medenî'),
  SurahInfo(50, 'Kâf', 'ق', 45, 'Mekkî'),
  SurahInfo(51, 'Zâriyât', 'الذاريات', 60, 'Mekkî'),
  SurahInfo(52, 'Tûr', 'الطور', 49, 'Mekkî'),
  SurahInfo(53, 'Necm', 'النجم', 62, 'Mekkî'),
  SurahInfo(54, 'Kamer', 'القمر', 55, 'Mekkî'),
  SurahInfo(55, 'Rahmân', 'الرحمن', 78, 'Medenî'),
  SurahInfo(56, 'Vâkıa', 'الواقعة', 96, 'Mekkî'),
  SurahInfo(57, 'Hadîd', 'الحديد', 29, 'Medenî'),
  SurahInfo(58, 'Mücâdele', 'المجادلة', 22, 'Medenî'),
  SurahInfo(59, 'Haşr', 'الحشر', 24, 'Medenî'),
  SurahInfo(60, 'Mümtehine', 'الممتحنة', 13, 'Medenî'),
  SurahInfo(61, 'Saf', 'الصف', 14, 'Medenî'),
  SurahInfo(62, 'Cuma', 'الجمعة', 11, 'Medenî'),
  SurahInfo(63, 'Münâfikûn', 'المنافقون', 11, 'Medenî'),
  SurahInfo(64, 'Teğâbün', 'التغابن', 18, 'Medenî'),
  SurahInfo(65, 'Talâk', 'الطلاق', 12, 'Medenî'),
  SurahInfo(66, 'Tahrîm', 'التحريم', 12, 'Medenî'),
  SurahInfo(67, 'Mülk', 'الملك', 30, 'Mekkî'),
  SurahInfo(68, 'Kalem', 'القلم', 52, 'Mekkî'),
  SurahInfo(69, 'Hâkka', 'الحاقة', 52, 'Mekkî'),
  SurahInfo(70, 'Meâric', 'المعارج', 44, 'Mekkî'),
  SurahInfo(71, 'Nûh', 'نوح', 28, 'Mekkî'),
  SurahInfo(72, 'Cin', 'الجن', 28, 'Mekkî'),
  SurahInfo(73, 'Müzzemmil', 'المزمل', 20, 'Mekkî'),
  SurahInfo(74, 'Müddessir', 'المدثر', 56, 'Mekkî'),
  SurahInfo(75, 'Kıyâmet', 'القيامة', 40, 'Mekkî'),
  SurahInfo(76, 'İnsân', 'الإنسان', 31, 'Medenî'),
  SurahInfo(77, 'Mürselât', 'المرسلات', 50, 'Mekkî'),
  SurahInfo(78, 'Nebe’', 'النبأ', 40, 'Mekkî'),
  SurahInfo(79, 'Nâziât', 'النازعات', 46, 'Mekkî'),
  SurahInfo(80, 'Abese', 'عبس', 42, 'Mekkî'),
  SurahInfo(81, 'Tekvîr', 'التكوير', 29, 'Mekkî'),
  SurahInfo(82, 'İnfitâr', 'الانفطار', 19, 'Mekkî'),
  SurahInfo(83, 'Mutaffifîn', 'المطففين', 36, 'Mekkî'),
  SurahInfo(84, 'İnşikâk', 'الانشقاق', 25, 'Mekkî'),
  SurahInfo(85, 'Burûc', 'البروج', 22, 'Mekkî'),
  SurahInfo(86, 'Târık', 'الطارق', 17, 'Mekkî'),
  SurahInfo(87, 'A’lâ', 'الأعلى', 19, 'Mekkî'),
  SurahInfo(88, 'Ğâşiye', 'الغاشية', 26, 'Mekkî'),
  SurahInfo(89, 'Fecr', 'الفجر', 30, 'Mekkî'),
  SurahInfo(90, 'Beled', 'البلد', 20, 'Mekkî'),
  SurahInfo(91, 'Şems', 'الشمس', 15, 'Mekkî'),
  SurahInfo(92, 'Leyl', 'الليل', 21, 'Mekkî'),
  SurahInfo(93, 'Duhâ', 'الضحى', 11, 'Mekkî'),
  SurahInfo(94, 'İnşirâh', 'الشرح', 8, 'Mekkî'),
  SurahInfo(95, 'Tîn', 'التين', 8, 'Mekkî'),
  SurahInfo(96, 'Alak', 'العلق', 19, 'Mekkî'),
  SurahInfo(97, 'Kadir', 'القدر', 5, 'Mekkî'),
  SurahInfo(98, 'Beyyine', 'البينة', 8, 'Medenî'),
  SurahInfo(99, 'Zilzâl', 'الزلزلة', 8, 'Medenî'),
  SurahInfo(100, 'Âdiyât', 'العاديات', 11, 'Mekkî'),
  SurahInfo(101, 'Kâria', 'القارعة', 11, 'Mekkî'),
  SurahInfo(102, 'Tekâsür', 'التكاثر', 8, 'Mekkî'),
  SurahInfo(103, 'Asr', 'العصر', 3, 'Mekkî'),
  SurahInfo(104, 'Hümeze', 'الهمزة', 9, 'Mekkî'),
  SurahInfo(105, 'Fîl', 'الفيل', 5, 'Mekkî'),
  SurahInfo(106, 'Kureyş', 'قريش', 4, 'Mekkî'),
  SurahInfo(107, 'Mâûn', 'الماعون', 7, 'Mekkî'),
  SurahInfo(108, 'Kevser', 'الكوثر', 3, 'Mekkî'),
  SurahInfo(109, 'Kâfirûn', 'الكافرون', 6, 'Mekkî'),
  SurahInfo(110, 'Nasr', 'النصر', 3, 'Medenî'),
  SurahInfo(111, 'Tebbet', 'المسد', 5, 'Mekkî'),
  SurahInfo(112, 'İhlâs', 'الإخلاص', 4, 'Mekkî'),
  SurahInfo(113, 'Felak', 'الفلق', 5, 'Mekkî'),
  SurahInfo(114, 'Nâs', 'الناس', 6, 'Mekkî'),
];

/// Takma ad: şartnamedeki `KuranScreen` doğrudan bu ekrana işaret eder.
typedef KuranScreen = SurahListScreen;

/// Dış yönlendirmesiz 114 Kur'an Suresi listesi, Kaldığım Yerden Devam Et ve 30 Cüz Hatim Takibi.
class SurahListScreen extends ConsumerStatefulWidget {
  const SurahListScreen({super.key});

  /// Kur'an-ı Kerim ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

  /// Arapça Mushaf metni kaynak atfı (CC BY 3.0).
  static const String quranTextAttribution = 'Tanzil Uthmani (tanzil.net)';

  @override
  ConsumerState<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends ConsumerState<SurahListScreen> {
  String _query = '';
  String _filter = 'all'; // all | Mekkî | Medenî

  static String _foldTurkishSearch(String raw) {
    final String folded = raw
        .replaceAll('â', 'a')
        .replaceAll('Â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('Î', 'i')
        .replaceAll('û', 'u')
        .replaceAll('Û', 'u')
        .replaceAll('’', '')
        .replaceAll('\'', '');
    return normalizeTurkishQuery(folded);
  }

  List<SurahInfo> get _filtered {
    final String q = _foldTurkishSearch(_query);
    return kAllSurahs.where((SurahInfo s) {
      if (_filter != 'all' && s.revelationType != _filter) return false;
      if (q.isEmpty) return true;
      return _foldTurkishSearch(s.turkishName).contains(q) ||
          s.number.toString() == q ||
          s.arabicName.contains(_query.trim());
    }).toList();
  }

  void _openSurahInApp(SurahInfo surah) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(surah: surah),
      ),
    );
  }

  void _openHatimSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _Hatim30JuzSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final QuranProgressState progress = ref.watch(quranProgressProvider);
    final List<SurahInfo> items = _filtered;
    final SurahInfo? lastSurah = progress.lastSurahNumber != null
        ? kAllSurahs
            .where((SurahInfo s) => s.number == progress.lastSurahNumber)
            .firstOrNull
        : null;

    return Column(
      key: const ValueKey<String>('surah_list_screen'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Column(
            children: [
              // Kaldığım Yerden Devam Et + 30 Cüz Hatim Takibi satırı
              Row(
                children: [
                  if (lastSurah != null)
                    Expanded(
                      child: InkWell(
                        key: const ValueKey<String>('quran_resume_strip'),
                        onTap: () => _openSurahInApp(lastSurah),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: scheme.outline),
                          ),
                          child: Text(
                            'Devam: ${lastSurah.turkishName} (${progress.lastAyahNumber ?? 1})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (lastSurah != null) const SizedBox(width: 8),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('quran_hatim_button'),
                    onPressed: _openHatimSheet,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.checklist_rounded, size: 17),
                    label: Text('Hatim (${progress.completedJuz.length}/30)'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey<String>('surah_search_field'),
                onChanged: (String v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Sure ara (ör. Yâsîn, Mülk, 36)...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (String key, String label)
                        in const <(String, String)>[
                      ('all', 'Tümü (114)'),
                      ('Mekkî', 'Mekkî'),
                      ('Medenî', 'Medenî'),
                    ])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(label),
                        selected: _filter == key,
                        onSelected: (_) => setState(() => _filter = key),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            key: const ValueKey<String>('surah_list_view'),
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final SurahInfo surah = items[index];
              return Card(
                child: ListTile(
                  key: ValueKey<String>('surah_item_${surah.number}'),
                  onTap: () => _openSurahInApp(surah),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.mintGreen.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${surah.number}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  title: Text(
                    surah.turkishName,
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    '${surah.revelationType} • ${surah.verseCount} ayet',
                    style: theme.textTheme.labelMedium,
                  ),
                  trailing: Text(
                    surah.arabicName,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.arabicFontFamily,
                      fontSize: 21,
                      color: scheme.primary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            'Mushaf metni: ${SurahListScreen.quranTextAttribution}',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// 30 Cüz Hatim Takibi çekmecesi (Drift UserPreferences kalıcılıklı).
class _Hatim30JuzSheet extends ConsumerWidget {
  const _Hatim30JuzSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final QuranProgressState progress = ref.watch(quranProgressProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int done = progress.completedJuz.length;

    return SizedBox(
      height: 520,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('30 Cüz Hatim Takibi',
                          style: theme.textTheme.titleMedium),
                      Text(
                        '$done / 30 cüz tamamlandı',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.dawnCopper,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          LinearProgressIndicator(
            value: done / 30.0,
            color: AppColors.dawnCopper,
            backgroundColor: scheme.surfaceContainerHigh,
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.1,
              ),
              itemCount: 30,
              itemBuilder: (_, int i) {
                final int juz = i + 1;
                final bool checked = progress.completedJuz.contains(juz);
                return InkWell(
                  key: ValueKey<String>('hatim_juz_$juz'),
                  onTap: () =>
                      ref.read(quranProgressProvider.notifier).toggleJuz(juz),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: checked
                          ? scheme.primary
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: checked ? AppColors.matteBrass : scheme.outline,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$juz',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color:
                                checked ? scheme.onPrimary : scheme.onSurface,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Text(
                          'Cüz',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            color: checked
                                ? AppColors.matteBrassDark
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
