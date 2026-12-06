import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';

@immutable
class DuaItem {
  const DuaItem({
    required this.id,
    required this.title,
    required this.category,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
    required this.sourceRef,
  });

  final String id;
  final String title;
  final String category;
  final String arabic;
  final String transliteration;
  final String meaning;
  final String sourceRef;

  String get shareText =>
      '$title\n\n$arabic\n\nOkunuşu: $transliteration\n\nMeali: $meaning\n\nKaynak: $sourceRef\n— Kıssadan Öğren';
}

const List<DuaItem> kDailyDuas = <DuaItem>[
  DuaItem(
    id: 'dua_rabbena',
    title: 'Rabbenâ Duası',
    category: 'Kur’an Duası',
    arabic:
        'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    transliteration:
        'Rabbenâ âtinâ fi’d-dünyâ haseneten ve fi’l-âhireti haseneten ve kınâ azâbe’n-nâr.',
    meaning:
        'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
    sourceRef: 'Bakara Suresi, 201 (Diyanet Meali)',
  ),
  DuaItem(
    id: 'dua_insirah',
    title: 'Gönül Ferahlığı ve Kolaylık Duası',
    category: 'Kur’an Duası',
    arabic: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    transliteration: 'Rabbişrah lî sadrî ve yessir lî emrî.',
    meaning: 'Rabbim! Göğsüme genişlik ver ve işimi bana kolaylaştır.',
    sourceRef: 'Tâhâ Suresi, 25-26 (Diyanet Meali)',
  ),
  DuaItem(
    id: 'dua_sabah_aksam',
    title: 'Sabah ve Akşam Teslimiyet Duası',
    category: 'Sabah – Akşam',
    arabic:
        'اللَّهُمَّ بِكَ أَصْبَحْنَا وَبِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ',
    transliteration:
        'Allâhümme bike asbahnâ ve bike emseynâ ve bike nahyâ ve bike nemûtü ve ileyke’n-nüşûr.',
    meaning:
        'Allah’ım! Senin izninle sabaha erdik, Senin izninle akşama kavuştuk; Seninle yaşar, Seninle ölürüz ve dönüş yalnız Sanadır.',
    sourceRef: 'Tirmizî, Deavât, 13; Ebû Dâvûd, Edeb, 101',
  ),
  DuaItem(
    id: 'dua_sifa',
    title: 'Şifa Duası',
    category: 'Şifa',
    arabic:
        'اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَأْسَ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا',
    transliteration:
        'Allâhümme Rabbe’n-nâs ezhibi’l-be’se, işfi ente’ş-şâfî, lâ şifâe illâ şifâüke, şifâen lâ yuğâdiru sekamâ.',
    meaning:
        'Ey insanların Rabbi olan Allah’ım! Sıkıntıyı gider, şifa ver; şifa veren ancak Sensin. Senin şifandan başka şifa yoktur; geride hiçbir hastalık bırakmayan bir şifa nasip eyle.',
    sourceRef: 'Sahîh-i Buhârî, Merdâ, 20; Sahîh-i Müslim, Selâm, 46',
  ),
  DuaItem(
    id: 'dua_sikinti',
    title: 'Sıkıntı ve Üzüntü Anında Dua',
    category: 'Tevekkül',
    arabic: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    transliteration:
        'Lâ ilâhe illâ ente sübhâneke innî küntü mine’z-zâlimîn.',
    meaning:
        'Senden başka ilâh yoktur; Seni her türlü eksiklikten tenzih ederim. Gerçekten ben nefsime zulmedenlerden oldum.',
    sourceRef: 'Enbiyâ Suresi, 87 (Hz. Yûnus’un Duası)',
  ),
  DuaItem(
    id: 'dua_anne_baba',
    title: 'Anne ve Baba İçin Dua',
    category: 'Aile',
    arabic: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    transliteration: 'Rabbi’rhamhümâ kemâ rabbeyânî sağîrâ.',
    meaning:
        'Rabbim! Küçüklüğümde beni yetiştirip büyüttükleri gibi Sen de onlara merhamet eyle.',
    sourceRef: 'İsrâ Suresi, 24 (Diyanet Meali)',
  ),
  DuaItem(
    id: 'dua_yemek',
    title: 'Yemek Sonrası Şükür Duası',
    category: 'Gündelik',
    arabic:
        'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
    transliteration:
        'Elhamdülillâhillezî at’amenâ ve sekânâ ve cealenâ müslimîn.',
    meaning:
        'Bizi yediren, içiren ve bizi Müslümanlardan kılan Allah’a hamdolsun.',
    sourceRef: 'Ebû Dâvûd, Et’ime, 52; Tirmizî, Deavât, 56',
  ),
  DuaItem(
    id: 'dua_evden_cikis',
    title: 'Evden Çıkarken Okunacak Dua',
    category: 'Yolculuk',
    arabic:
        'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    transliteration:
        'Bismillâhi tevekkeltü alallâh, lâ havle velâ kuvvete illâ billâh.',
    meaning:
        'Allah’ın adıyla çıkar, Allah’a tevekkül ederim. Güç ve kuvvet ancak Allah’tandır.',
    sourceRef: 'Ebû Dâvûd, Edeb, 102; Tirmizî, Deavât, 34',
  ),
];

const List<DuaItem> kAdhanItems = <DuaItem>[
  DuaItem(
    id: 'ezan_asli',
    title: 'Ezan-ı Muhammedî',
    category: 'Ezan',
    arabic:
        'اللَّهُ أَكْبَرُ (٤) • أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ (٢) • أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ (٢) • حَيَّ عَلَى الصَّلَاةِ (٢) • حَيَّ عَلَى الْفَلَاحِ (٢) • اللَّهُ أَكْبَرُ (٢) • لَا إِلَهَ إِلَّا اللَّهُ (١)',
    transliteration:
        'Allâhü ekber (4)\nEşhedü en lâ ilâhe illallâh (2)\nEşhedü enne Muhammeden Resûlullâh (2)\nHayye ale’s-salâh (2)\nHayye ale’l-felâh (2)\nAllâhü ekber (2)\nLâ ilâhe illallâh (1)',
    meaning:
        'Allah en büyüktür. Allah’tan başka ilâh olmadığına şahitlik ederim. Hz. Muhammed’in Allah’ın elçisi olduğuna şahitlik ederim. Haydi namaza, haydi kurtuluşa! Allah en büyüktür. Allah’tan başka ilâh yoktur.',
    sourceRef: 'Sahîh-i Buhârî, Ezân, 1; Sahîh-i Müslim, Salât, 1',
  ),
  DuaItem(
    id: 'ezan_sabah',
    title: 'Sabah Ezanında Eklenen Cümle (Tesvîb)',
    category: 'Sabah Ezanı',
    arabic: 'الصَّلَاةُ خَيْرٌ مِنَ النَّوْمِ (٢)',
    transliteration: 'Es-salâtü hayrun mine’n-nevm (2)',
    meaning:
        'Namaz uykudan hayırlıdır. (Sabah ezanında "Hayye ale’l-felâh" cümlesinden sonra iki kez okunur.)',
    sourceRef: 'Ebû Dâvûd, Salât, 28; Nesâî, Ezân, 8',
  ),
  DuaItem(
    id: 'kamet',
    title: 'Kamet (Farz Namaza Başlarken)',
    category: 'Kamet',
    arabic: 'قَدْ قَامَتِ الصَّلَاةُ (٢)',
    transliteration:
        'Ezan lafızlarına ek olarak "Hayye ale’l-felâh"tan sonra iki kez: Kad kâmeti’s-salâh.',
    meaning: 'Namaz başlamıştır (namaza durulmuştur).',
    sourceRef: 'Sahîh-i Buhârî, Ezân, 1; Ebû Dâvûd, Salât, 28',
  ),
  DuaItem(
    id: 'ezan_duasi',
    title: 'Ezan Duası (Ezan Bitiminde)',
    category: 'Ezan Duası',
    arabic:
        'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ وَالصَّلَاةِ الْقَائِمَةِ آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ',
    transliteration:
        'Allâhümme Rabbe hâzihi’d-da’veti’t-tâmmeh ve’s-salâti’l-kâimeh, âti Muhammedeni’l-vesîlete ve’l-fadîleh, ve’b’ashü makâmen mahmûdenillezî va’adteh.',
    meaning:
        'Ey bu eksiksiz davetin ve kılınacak namazın Rabbi olan Allah’ım! Hz. Muhammed’e vesîleyi ve fazileti ver; onu kendisine vadettiğin Makâm-ı Mahmûd’a ulaştır.',
    sourceRef: 'Sahîh-i Buhârî, Ezân, 8',
  ),
];

/// Ana ekrandan erişilen Dualar ve Ezanlar ekranı.
class DuasAndAdhanScreen extends ConsumerStatefulWidget {
  const DuasAndAdhanScreen({super.key});

  @override
  ConsumerState<DuasAndAdhanScreen> createState() => _DuasAndAdhanScreenState();
}

class _DuasAndAdhanScreenState extends ConsumerState<DuasAndAdhanScreen> {
  int _tabIndex = 0;

  Future<void> _copyItem(DuaItem item) async {
    await ref.read(contentShareServiceProvider).copyText(item.shareText);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(duration: Duration(seconds: 2), content: Text('Dua panoya kopyalandı')));
  }

  Future<void> _shareItem(DuaItem item) async {
    await ref.read(contentShareServiceProvider).shareText(
          text: item.shareText,
          subject: item.title,
        );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<DuaItem> activeList =
        _tabIndex == 0 ? kDailyDuas : kAdhanItems;

    return Scaffold(
      appBar: AppBar(title: const Text('Dualar ve Ezanlar')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                key: const ValueKey<String>('duas_adhan_segmented'),
                showSelectedIcon: false,
                segments: const <ButtonSegment<int>>[
                  ButtonSegment<int>(
                    value: 0,
                    label: Text('Günlük Dualar'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text('Ezan ve Kamet'),
                  ),
                ],
                selected: <int>{_tabIndex},
                onSelectionChanged: (Set<int> selected) {
                  setState(() => _tabIndex = selected.first);
                },
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              itemCount: activeList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final DuaItem item = activeList[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.category,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh.withValues(
                              alpha: 0.55,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.arabic,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: AppTheme.arabicFontFamily,
                              fontSize: 21,
                              height: 1.8,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          item.transliteration,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.meaning,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.sourceRef,
                                style: theme.textTheme.labelMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Kopyala',
                              onPressed: () => _copyItem(item),
                              icon: const Icon(Icons.copy_rounded, size: 19),
                            ),
                            IconButton(
                              tooltip: 'Paylaş',
                              onPressed: () => _shareItem(item),
                              icon: const Icon(Icons.share_outlined, size: 19),
                            ),
                          ],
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
