import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../core/widgets/pattern_painters.dart';

/// Namazın 8 adımlı rükun modeli (5 şeffaf 3D poza eşlenir).
@immutable
class NamazRukunStep {
  const NamazRukunStep({
    required this.id,
    required this.order,
    required this.poseIndex,
    required this.titleKey,
    required this.shortKey,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
    required this.hanefiMale,
    required this.hanefiFemale,
    required this.shafiiDiff,
    required this.sourceRef,
    required this.audioKeywords,
  });

  final String id;
  final int order;
  final int poseIndex; // 1..5 -> assets/images/namaz/{erkek|kadin}/pose_X.webp
  final String titleKey;
  final String shortKey;
  final String arabic;
  final String transliteration;
  final String meaning;
  final String hanefiMale;
  final String hanefiFemale;
  final String shafiiDiff;
  final String sourceRef;
  final List<String> audioKeywords;

  String poseAssetPath({required bool isFemale}) {
    final String folder = isFemale ? 'kadin' : 'erkek';
    return 'assets/images/namaz/$folder/pose_$poseIndex.webp';
  }
}

/// 8 Namaz Rükun adımı — Diyanet İlmihali esaslı Hanefî anlatım + Şâfiî farkı.
const List<NamazRukunStep> kNamazRukunSteps = <NamazRukunStep>[
  NamazRukunStep(
    id: 'iftitah',
    order: 1,
    poseIndex: 1,
    titleKey: 'namazStep1Title',
    shortKey: 'namazStep1Short',
    arabic: 'اللّٰهُ أَكْبَرُ',
    transliteration: 'Allâhu Ekber',
    meaning: 'Allah en büyüktür.',
    hanefiMale:
        'Kıbleye yönelip kalben niyet edilir. İki el kulak hizasına kaldırılır, başparmaklar kulak yumuşağına değdirilerek "Allâhu Ekber" denir.',
    hanefiFemale:
        'Kıbleye yönelip kalben niyet edilir. Avuç içleri kıbleye dönük şekilde eller omuz hizasına kaldırılarak "Allâhu Ekber" denir.',
    shafiiDiff:
        'Şâfiî mezhebinde niyetin iftitah tekbiriyle eşzamanlı (mukârin) olması farzdır; erkek ve kadın elleri omuz hizasına kaldırır.',
    sourceRef: 'Diyanet İslam İlmihali, C. 1 · Sahîh-i Müslim, Salât 21',
    audioKeywords: <String>['iftitah', 'tekbir'],
  ),
  NamazRukunStep(
    id: 'kiyam',
    order: 2,
    poseIndex: 2,
    titleKey: 'namazStep2Title',
    shortKey: 'namazStep2Short',
    arabic:
        'سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ وَلَا إِلٰهَ غَيْرُكَ ۝ الْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ',
    transliteration:
        'Sübhânekellâhümme ve bihamdik... Eûzü billâhi mineşşeytânirracîm. Bismillâhirrahmânirrahîm. Elhamdü lillâhi rabbil âlemîn... (+ zamm-ı sûre)',
    meaning:
        'Sübhâneke, Eûzü-Besmele ve Fâtiha sûresi ile birlikte en az kısa bir sûre (veya üç kısa âyet) ayakta okunur.',
    hanefiMale:
        'Sağ el sol elin bileğini kavrayacak şekilde göbek altında bağlanır; bakışlar secde yerine çevrilir.',
    hanefiFemale:
        'Sağ el sol elin sırtına konularak eller göğüs üzerinde bağlanır; ayaklar birbirine yakın tutulur.',
    shafiiDiff:
        'Şâfiî mezhebinde Fâtiha her rekâtta farzdır, Besmele Fâtiha’dan bir âyet sayılır ve eller göbek ile göğüs arasında bağlanır.',
    sourceRef: 'Bakara 2:238 · Sahîh-i Buhârî, Ezân 95 · Diyanet İlmihali',
    audioKeywords: <String>['kiyam', 'subhaneke'],
  ),
  NamazRukunStep(
    id: 'ruku',
    order: 3,
    poseIndex: 3,
    titleKey: 'namazStep3Title',
    shortKey: 'namazStep3Short',
    arabic: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
    transliteration: 'Sübhâne Rabbiye’l-Azîm (3 defa)',
    meaning: 'Yüce Rabbim her türlü eksiklikten münezzehtir.',
    hanefiMale:
        '"Allâhu Ekber" diyerek sırt ve baş düz olacak şekilde eğilinir; parmaklar açıkça diz kapaklarını kavrar, bakışlar ayak uçlarındadır.',
    hanefiFemale:
        '"Allâhu Ekber" diyerek sırt hafif meyilli, dizler az kırık eğilinir; parmaklar bitişik olarak dizlerin üzerine konur.',
    shafiiDiff:
        'Şâfiî mezhebinde rükûya giderken elleri omuz hizasına kaldırmak sünnettir; rükûda bir süre hareketsiz kalmak (tuma’nîne) farzdır.',
    sourceRef: 'Hac 22:77 · Sahîh-i Müslim, Müsâfirîn 203 · Diyanet İlmihali',
    audioKeywords: <String>['ruku', 'ruhu'],
  ),
  NamazRukunStep(
    id: 'kavme',
    order: 4,
    poseIndex: 2,
    titleKey: 'namazStep4Title',
    shortKey: 'namazStep4Short',
    arabic: 'سَمِعَ اللّٰهُ لِمَنْ حَمِدَهُ ۝ رَبَّنَا وَلَكَ الْحَمْدُ',
    transliteration: 'Semiallâhu limen hamideh · Rabbenâ ve leke’l-hamd',
    meaning:
        'Allah, kendisine hamd edeni işitir. Rabbimiz, hamd yalnızca sana mahsustur.',
    hanefiMale:
        'Rükûdan doğrulurken "Semiallâhu limen hamideh" denir; tam dik durulunca "Rabbenâ ve leke’l-hamd" okunur (imama uyan yalnız tahmîdi okur).',
    hanefiFemale:
        'Rükûdan sakin bir şekilde doğrulup tam dik durulur; tesmî ve tahmîd okunduktan sonra tekbirle secdeye inilir.',
    shafiiDiff:
        'Şâfiî mezhebinde rükûdan doğrulurken (i’tidâl) eller tekrar omuz hizasına kaldırılır ve tam doğrulmak farz rükündür.',
    sourceRef: 'Sahîh-i Buhârî, Ezân 122 · Diyanet İslam İlmihali, C. 1',
    audioKeywords: <String>['kavme', 'tesmi', 'itidal'],
  ),
  NamazRukunStep(
    id: 'secde',
    order: 5,
    poseIndex: 4,
    titleKey: 'namazStep5Title',
    shortKey: 'namazStep5Short',
    arabic: 'سُبْحَانَ رَبِّيَ الْأَعْلٰى',
    transliteration: 'Sübhâne Rabbiye’l-A’lâ (3 defa)',
    meaning: 'En yüce olan Rabbim her türlü eksiklikten münezzehtir.',
    hanefiMale:
        'Önce dizler, sonra eller, ardından burun ve alın yere konur. Dirsekler yerden ve yanlardan açık, ayak parmak uçları kıbleye dönüktür.',
    hanefiFemale:
        'Toplu bir duruşla kollar yanlara yakın ve yere bitişik tutulur; alın ve burun yumuşakça seccadeye konur.',
    shafiiDiff:
        'Şâfiî mezhebinde yedi âzânın (alın, iki el, iki diz, iki ayak parmakları) yere değmesi ve alnın açık olarak temas etmesi farzdır.',
    sourceRef: 'Sahîh-i Buhârî, Ezân 133 · Sahîh-i Müslim, Salât 227',
    audioKeywords: <String>['secde', 'sujud'],
  ),
  NamazRukunStep(
    id: 'celse',
    order: 6,
    poseIndex: 5,
    titleKey: 'namazStep6Title',
    shortKey: 'namazStep6Short',
    arabic: 'رَبِّ اغْفِرْ لِي وَارْحَمْنِي',
    transliteration: 'Rabbiğfirlî verhamnî',
    meaning: 'Rabbim, beni bağışla ve bana merhamet et.',
    hanefiMale:
        'Birinci secdeden "Allâhu Ekber" ile kalkılır; sol ayak yere yayılıp üzerine oturulur, kısa bir sükûnetten sonra ikinci secdeye inilir.',
    hanefiFemale:
        'İki secde arasında ayaklar sağ tarafa çıkarılarak sakin ve toplu şekilde kısa bir süre oturulur, ardından ikinci secde yapılır.',
    shafiiDiff:
        'Şâfiî mezhebinde iki secde arasındaki bu oturuş (celse) ve tuma’nîne farzdır; "Rabbiğfirlî verhamnî..." duası sünnettir.',
    sourceRef: 'Ebû Dâvûd, Salât 145 · Tirmizî, Salât 97 · Diyanet İlmihali',
    audioKeywords: <String>['celse'],
  ),
  NamazRukunStep(
    id: 'kade',
    order: 7,
    poseIndex: 5,
    titleKey: 'namazStep7Title',
    shortKey: 'namazStep7Short',
    arabic:
        'التَّحِيَّاتُ لِلّٰهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ ۝ السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللّٰهِ وَبَرَكَاتُهُ',
    transliteration:
        'Ettehiyyâtü lillâhi vessalevâtü vettayyibât... (Son oturuşta: Allâhümme salli, Allâhümme bârik, Rabbenâ âtinâ ve Rabbenâğfirlî)',
    meaning:
        'Dil, beden ve mal ile yapılan tüm ibadetler Allah’a mahsustur. Son oturuşta Tahiyyat, Salli-Bârik ve Rabbenâ duaları okunur.',
    hanefiMale:
        'Sol ayak yere yayılıp üzerine oturulur, sağ ayak parmakları kıbleye dönük dik tutulur. Eller uyluklar üzerinde dizlere doğru uzatılır.',
    hanefiFemale:
        'Ayaklar sağ tarafa yatık çıkarılarak (teverrük) oturulur; eller dizlerin üzerine parmaklar bitişik olarak konur.',
    shafiiDiff:
        'Şâfiî mezhebinde son oturuşta Teşehhüd ve Peygamberimize (s.a.v.) salavât okumak farzdır; son oturuşta teverrük erkekler için de sünnettir.',
    sourceRef: 'Sahîh-i Buhârî, Ezân 148 · Diyanet İslam İlmihali, C. 1',
    audioKeywords: <String>['kade', 'tahiyyat', 'ettehiyyatu'],
  ),
  NamazRukunStep(
    id: 'selam',
    order: 8,
    poseIndex: 5,
    titleKey: 'namazStep8Title',
    shortKey: 'namazStep8Short',
    arabic: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللّٰهِ',
    transliteration: 'Esselâmü aleyküm ve rahmetullâh',
    meaning: 'Allah’ın selamı ve rahmeti üzerinize olsun.',
    hanefiMale:
        'Baş önce sağ omuza çevrilerek "Esselâmü aleyküm ve rahmetullâh", ardından sol omuza çevrilerek aynı selam verilir ve namaz tamamlanır.',
    hanefiFemale:
        'Önce sağ, sonra sol omuza bakılarak yumuşak bir sesle selam verilir; eller dizler üzerinde sakin tutulur.',
    shafiiDiff:
        'Şâfiî mezhebinde sağ tarafa verilen birinci selam namazın farz rüknüdür, sola verilen ikinci selam sünnettir.',
    sourceRef: 'Sahîh-i Müslim, Salât 239 · Diyanet İslam İlmihali, C. 1',
    audioKeywords: <String>['selam', 'salam'],
  ),
];

/// `assets/audio/namaz/` klasöründeki gerçek ses dosyalarını adım kimliklerine dinamik eşler.
/// İleride yeni bir ses eklendiğinde kod değişikliği gerekmeden ilgili adımın oynatıcısı açılır.
Map<String, String> resolveNamazStepAudioMap(Iterable<String> assetPaths) {
  final List<String> namazAudios = assetPaths
      .where((String p) {
        final String low = p.toLowerCase();
        return low.startsWith('assets/audio/namaz/') &&
            (low.endsWith('.mp3') ||
                low.endsWith('.ogg') ||
                low.endsWith('.m4a') ||
                low.endsWith('.wav'));
      })
      .toList()
    ..sort();

  final Map<String, String> matched = <String, String>{};
  for (final NamazRukunStep step in kNamazRukunSteps) {
    for (final String path in namazAudios) {
      final String fileName = path.split('/').last.toLowerCase();
      if (step.audioKeywords.any(fileName.contains)) {
        matched[step.id] = path;
        break;
      }
    }
  }
  return matched;
}

/// Bilinen varsayılan manifest yüklenemezse kullanılan güvenli ses haritası (yalnız test/fallback).
Future<Map<String, String>> loadNamazAudioManifest(AssetBundle bundle) async {
  try {
    final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(bundle);
    return resolveNamazStepAudioMap(manifest.listAssets());
  } catch (_) {
    return const <String, String>{};
  }
}

/// Takma ad: şartnamedeki `NamazRukunlariScreen` adı doğrudan bu ekrana işaret eder.
typedef NamazRukunlariScreen = NamazOgrenScreen;

/// 3D Erkek/Kadın figürlü, dinamik ses eşlemeli Namazın Rükunları & Abdest Rehberi.
class NamazOgrenScreen extends ConsumerStatefulWidget {
  const NamazOgrenScreen({super.key, this.initialTab = 0});

  /// İbadet & eğitim ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

  final int initialTab;

  @override
  ConsumerState<NamazOgrenScreen> createState() => _NamazOgrenScreenState();
}

class _ZammiSurahItem {
  const _ZammiSurahItem({
    required this.id,
    required this.title,
    required this.surahNo,
    required this.arabic,
    required this.reading,
    required this.body,
    required this.source,
    this.audioAsset,
  });

  final String id;
  final String title;
  final String surahNo;
  final String arabic;
  final String reading;
  final String body;
  final String source;
  final String? audioAsset;

  factory _ZammiSurahItem.fromJson(Map<String, dynamic> m) {
    final String rawAudio = (m['audio_asset'] ?? '').toString().trim();
    return _ZammiSurahItem(
      id: (m['id'] ?? '').toString(),
      title: (m['title'] ?? '').toString(),
      surahNo: (m['surah_no'] ?? '').toString(),
      arabic: (m['arabic'] ?? '').toString(),
      reading: (m['reading'] ?? '').toString(),
      body: (m['body'] ?? '').toString(),
      source: (m['source'] ?? '').toString(),
      audioAsset: rawAudio.isEmpty ? null : rawAudio,
    );
  }
}

class _NamazOgrenScreenState extends ConsumerState<NamazOgrenScreen> {
  // 0: Abdest/Gusül/Teyemmüm, 1: Namazın Rükunları (3D), 2: Vakit & Nafile, 3: Namaz Duaları, 4: Zamm-ı Sûreler
  late int _pillIndex;
  bool _isFemaleGuide = false;
  int _selectedStepIndex = 0;
  bool _showShafiiNote = false;
  Map<String, String> _stepAudioMap = const <String, String>{};
  List<_ZammiSurahItem> _zammiSureler = const <_ZammiSurahItem>[];
  final Set<String> _hiddenMemorizeIds = <String>{};

  static const List<
      ({
        String title,
        String rakat,
        String timeWindow,
        String ruling,
        String description,
        String source,
      })> _nafilePrayers =
      <({
        String title,
        String rakat,
        String timeWindow,
        String ruling,
        String description,
        String source,
      })>[
    (
      title: 'Vitir Namazı',
      rakat: '3 Rekât',
      timeWindow: 'Yatsı namazından imsak vaktine kadar',
      ruling: 'Vâcip (Hanefî) · Müekked Sünnet (Şâfiî)',
      description:
          'Üçüncü rekâtta Fâtiha ve zamm-ı sûreden sonra eller tekrar kaldırılıp tekbir alınır ve Kunut duaları okunarak rükûya gidilir.',
      source: 'Diyanet İslam İlmihali, C. 1 · Ebû Dâvûd, Vitr 1',
    ),
    (
      title: 'Terâvih Namazı',
      rakat: '20 Rekât (2’şer veya 4’er)',
      timeWindow: 'Ramazan ayında yatsı namazından sonra',
      ruling: 'Sünnet-i Müekkede',
      description:
          'Ramazan gecelerine mahsus olup cemaatle kılınması sünnet-i kifâyedir; ikişer veya dörder rekât hâlinde kılınır, ardından Vitir kılınır.',
      source: 'Sahîh-i Buhârî, Salâtü’t-Terâvîh 1 · Diyanet İlmihali',
    ),
    (
      title: 'Bayram Namazları (Ramazan & Kurban)',
      rakat: '2 Rekât (Zevâid Tekbirli)',
      timeWindow: 'Güneş doğup kerahet çıktıktan sonra (yaklaşık 45 dk)',
      ruling: 'Vâcip (Hanefî) · Müekked Sünnet (Şâfiî)',
      description:
          'Cemaatle kılınır; 1. rekâtta Sübhâneke’den sonra 3, 2. rekâtta zamm-ı sûreden sonra rükûdan önce 3 zevâid tekbiri alınır. Namazdan sonra hutbe okunur.',
      source: 'Sahîh-i Buhârî, Îdeyn 1 · Diyanet İslam İlmihali, C. 1',
    ),
    (
      title: 'Cenaze Namazı',
      rakat: '4 Tekbirli (Ayakta, Rükû ve Secdesiz)',
      timeWindow: 'Vefat eden Müslüman defnedilmeden önce',
      ruling: 'Farz-ı Kifâye',
      description:
          '1. tekbirden sonra Sübhâneke (ve celle senâük ilaveli), 2. tekbirden sonra Salli-Bârik, 3. tekbirden sonra cenaze duası okunur, 4. tekbirden sonra selam verilir.',
      source: 'Sahîh-i Müslim, Cenâiz 65 · Diyanet İslam İlmihali, C. 1',
    ),
    (
      title: 'Teheccüd Namazı',
      rakat: '2 – 8 Rekât',
      timeWindow: 'Yatsıdan sonra uyuyup gece yarısından sehere kadar',
      ruling: 'Nâfile (Fazileti Yüksek)',
      description:
          'Gecenin son üçte birinde uyanıp ikişer rekât hâlinde kılınan, Kur’an’da övülen ve duaların icabetine vesile olan mübarek gece namazıdır.',
      source: 'İsrâ 17:79 · Sahîh-i Müslim, Sıyâm 202',
    ),
    (
      title: 'Kuşluk (Duhâ) Namazı',
      rakat: '2 – 8 Rekât',
      timeWindow: 'Güneşin bir mızrak boyu yükselmesinden öğle kerahetine kadar',
      ruling: 'Mendup / Müstehap',
      description:
          'Günün bereketi ve bedenin her ekleminin şükrü niyetiyle kuşluk vaktinde ikişer rekât hâlinde kılınan sünnet namazdır.',
      source: 'Sahîh-i Müslim, Müsâfirîn 84 · Diyanet İlmihali',
    ),
    (
      title: 'Evvâbîn Namazı',
      rakat: '2 – 6 Rekât',
      timeWindow: 'Akşam namazının sünnetinden sonra',
      ruling: 'Müstehap',
      description:
          'Allah’a yönelenlerin namazı anlamında olup akşam ile yatsı arasında ikişer rekât hâlinde kılınması tavsiye edilmiştir.',
      source: 'Tirmizî, Mevâkît 204 · Diyanet İslam İlmihali, C. 1',
    ),
  ];

  static const List<
      ({
        String title,
        String arabic,
        String reading,
        String meal,
        String source,
        String? audioAsset,
      })> _prayerDuas =
      <({
        String title,
        String arabic,
        String reading,
        String meal,
        String source,
        String? audioAsset,
      })>[
    (
      title: 'Sübhâneke',
      arabic:
          'سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ (وَجَلَّ ثَنَاؤُكَ) وَلَا إِلٰهَ غَيْرُكَ',
      reading:
          'Sübhânekellâhümme ve bi-hamdik ve tebârakesmük ve teâlâ ceddük (ve celle senâük — yalnız cenaze namazında) ve lâ ilâhe ğayruk.',
      meal:
          'Allah’ım! Seni eksik sıfatlardan tenzih eder, hamdinle överim. Senin adın mübarektir, şanın yücedir. Senden başka ilah yoktur.',
      source: 'Ebû Dâvûd, Salât 121 · Tirmizî, Salât 67',
      audioAsset: null,
    ),
    (
      title: 'Ettehiyyâtü (Tahiyyât)',
      arabic:
          'اَلتَّحِيَّاتُ لِلّٰهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ ۝ اَلسَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللّٰهِ وَبَرَكَاتُهُ ۝ اَلسَّلَامُ عَلَيْنَا وَعَلٰى عِبَادِ اللّٰهِ الصَّالِحِينَ ۝ أَشْهَدُ أَنْ لَا إِلٰهَ إِلَّا اللّٰهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
      reading:
          'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühennebiyyü ve rahmetullâhi ve berekâtüh. Esselâmü aleynâ ve alâ ibâdillâhissâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
      meal:
          'Dil, beden ve mal ile yapılan bütün ibadetler Allah’a mahsustur. Ey Peygamber! Allah’ın selamı, rahmeti ve bereketi senin üzerine olsun. Selam bize ve Allah’ın salih kullarının üzerine olsun. Şahitlik ederim ki Allah’tan başka ilah yoktur ve yine şahitlik ederim ki Muhammed O’nun kulu ve elçisidir.',
      source: 'Sahîh-i Buhârî, Ezân 148 · Müslim, Salât 55',
      audioAsset: null,
    ),
    (
      title: 'Allâhümme Salli',
      arabic:
          'اَللّٰهُمَّ صَلِّ عَلٰى مُحَمَّدٍ وَعَلٰى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلٰى إِبْرَاهِيمَ وَعَلٰى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      reading:
          'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed, kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm, inneke hamîdün mecîd.',
      meal:
          'Allah’ım! Hz. İbrâhim’e ve âline rahmet ettiğin gibi, Hz. Muhammed’e ve âline de rahmet eyle. Şüphesiz Sen övgüye lâyık ve şanı yüce olansın.',
      source: 'Sahîh-i Buhârî, Enbiyâ 10 · Müslim, Salât 66',
      audioAsset: null,
    ),
    (
      title: 'Allâhümme Bârik',
      arabic:
          'اَللّٰهُمَّ بَارِكْ عَلٰى مُحَمَّدٍ وَعَلٰى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلٰى إِبْرَاهِيمَ وَعَلٰى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
      reading:
          'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed, kemâ bârekte alâ İbrâhîme ve alâ âli İbrâhîm, inneke hamîdün mecîd.',
      meal:
          'Allah’ım! Hz. İbrâhim’e ve âline bereket ihsan ettiğin gibi, Hz. Muhammed’e ve âline de bereket ihsan eyle. Şüphesiz Sen övgüye lâyık ve şanı yüce olansın.',
      source: 'Sahîh-i Buhârî, Enbiyâ 10 · Müslim, Salât 66',
      audioAsset: null,
    ),
    (
      title: 'Rabbenâ Âtinâ & Rabbenâğfirlî',
      arabic:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ ۝ رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
      reading:
          'Rabbenâ âtinâ fiddünyâ haseneten ve fil-âhirati haseneten ve kınâ azâbennâr. Rabbenâğfirlî ve li-vâlideyye ve lil-mü’minîne yevme yekûmü’l-hisâb.',
      meal:
          'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru. Rabbimiz! Hesap görülecek günde beni, ana-babamı ve bütün müminleri bağışla.',
      source: 'Bakara 2:201 · İbrâhîm 14:41 (Diyanet Meali)',
      audioAsset: 'assets/audio/surahs/rabbena.mp3',
    ),
    (
      title: 'Kunut Duaları (1 ve 2)',
      arabic:
          'اَللّٰهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ وَنَسْتَهْدِيكَ وَنُؤْمِنُ بِكَ وَنَتُوبُ إِلَيْكَ وَنَتَوَكَّلُ عَلَيْكَ وَنُثْنِي عَلَيْكَ الْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ وَنَخْلَعُ وَنَتْرُكُ مَنْ يَفْجُرُكَ ۝ اَللّٰهُمَّ إِيَّاكَ نَعْبُدُ وَلَكَ نُصَلِّي وَنَسْجُدُ وَإِلَيْكَ نَسْعٰى وَنَحْفِدُ نَرْجُو رَحْمَتَكَ وَنَخْشٰى عَذَابَكَ إِنَّ عَذَابَكَ بِالْكُفَّارِ مُلْحِقٌ',
      reading:
          'Allâhümme innâ nesteînüke ve nestağfirüke ve nestehdîk. Ve nü’minü bike ve netûbü ileyk. Ve netevekkelü aleyke ve nüsnî aleykel-hayra küllehû neşkürüke ve lâ nekfürük. Ve nahleu ve netrükü men yefcürük. — Allâhümme iyyâke na’büdü ve leke nüsallî ve nescüdü ve ileyke nes’â ve nahfid. Nercû rahmeteke ve nahşâ azâbeke inne azâbeke bil-küffâri mülhık.',
      meal:
          'Allah’ım! Senden yardım, bağışlanma ve hidayet dileriz. Sana inanır, Sana tevbe eder ve Sana güveniriz. Bütün hayırlarla Seni över, Sana şükrederiz; nankörlük etmeyiz. — Allah’ım! Yalnız Sana ibadet eder, yalnız Senin için namaz kılar ve secde ederiz. Rahmetini umar, azabından korkarız.',
      source: 'Diyanet İslam İlmihali, C. 1 · Beyhakî, es-Sünenü’l-Kübrâ 2/210',
      audioAsset: null,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pillIndex = widget.initialTab.clamp(0, 4);
    Future<void>.microtask(() async {
      await _discoverAudioAssets();
      await _loadZammiSureler();
    });
  }

  Future<void> _loadZammiSureler() async {
    try {
      final ByteData bd = await rootBundle.load(
        'assets/data/library/zammi_sureler.json',
      );
      final String raw = utf8.decode(
        bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
        allowMalformed: true,
      );
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final List<dynamic> list = decoded['items'] as List<dynamic>? ?? <dynamic>[];
      final List<_ZammiSurahItem> parsed = list
          .whereType<Map<String, dynamic>>()
          .map(_ZammiSurahItem.fromJson)
          .toList();
      if (mounted) {
        setState(() => _zammiSureler = parsed);
      }
    } catch (_) {}
  }

  Future<void> _discoverAudioAssets() async {
    final AssetBundle bundle =
        mounted ? DefaultAssetBundle.of(context) : rootBundle;
    final Map<String, String> found = await loadNamazAudioManifest(bundle);
    if (!mounted) return;
    setState(() => _stepAudioMap = found);
  }

  void _selectStep(int index) {
    final int clamped = index.clamp(0, kNamazRukunSteps.length - 1);
    if (clamped == _selectedStepIndex) return;
    HapticFeedback.selectionClick();
    ref.read(audioPlayerControllerProvider.notifier).stop();
    setState(() {
      _selectedStepIndex = clamped;
      _showShafiiNote = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final AudioPlayerState audioState = ref.watch(audioPlayerControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('moduleAbdestNamazTitle'))),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey<String>('namaz_ogren_screen'),
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageHorizontalPadding,
                10,
                AppTheme.pageHorizontalPadding,
                28,
              ),
              children: [
                // 5 Net Kategorize Alt Başlık (0px çerçeve — yatay kaydırmalı)
                SizedBox(
                  height: 40,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (int i, String label) in <(int, String)>[
                          (0, l10n.t('namazTabWudu')),
                          (1, l10n.t('namazTabPillars')),
                          (2, l10n.t('namazTabNafile')),
                          (3, l10n.t('namazTabDuas')),
                          (4, l10n.t('namazTabZammi')),
                        ]) ...[
                          AppPillChip(
                            key: ValueKey<String>('namaz_pill_$i'),
                            label: label,
                            selected: _pillIndex == i,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _pillIndex = i);
                            },
                          ),
                          const SizedBox(width: 7),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                if (_pillIndex == 0)
                  ..._buildWuduTab(theme, l10n)
                else if (_pillIndex == 1)
                  ..._buildPillars3DTab(
                    context,
                    theme,
                    brightness,
                    isDark,
                    l10n,
                    audioState,
                  )
                else if (_pillIndex == 2)
                  ..._buildVakitNafileTab(theme, isDark)
                else if (_pillIndex == 3)
                  ..._buildDuasTab(theme, scheme, audioState, l10n)
                else
                  ..._buildZammiSurelerTab(theme, scheme, isDark, audioState, l10n),
              ],
            ),
          ),
        ),
    );
  }

  List<Widget> _buildWuduTab(ThemeData theme, AppL10n l10n) {
    const List<({int step, IconData icon, String title, String desc, bool isFarz})>
        abdestSteps =
        <({int step, IconData icon, String title, String desc, bool isFarz})>[
      (
        step: 1,
        icon: Icons.favorite_outline_rounded,
        title: 'Niyet ve Besmele',
        desc: 'Kalben abdest almaya niyet edilip "Bismillâhirrahmânirrahîm" denir.',
        isFarz: false,
      ),
      (
        step: 2,
        icon: Icons.clean_hands_outlined,
        title: 'Elleri Bileklere Kadar Yıkamak',
        desc: 'Parmak araları hilâllenerek eller üç defa bileklere kadar yıkanır.',
        isFarz: false,
      ),
      (
        step: 3,
        icon: Icons.water_drop_outlined,
        title: 'Ağıza ve Burna Su Vermek',
        desc: 'Sağ elle ağıza üç defa su verip çalkalanır; burna üç defa su çekilip sol elle temizlenir.',
        isFarz: false,
      ),
      (
        step: 4,
        icon: Icons.face_retouching_natural_rounded,
        title: 'Yüzü Yıkamak (Farz)',
        desc: 'Alın saç bitiminden çene altına ve iki kulak yumuşağı arasına kadar yüz üç defa yıkanır.',
        isFarz: true,
      ),
      (
        step: 5,
        icon: Icons.back_hand_outlined,
        title: 'Kolları Dirseklerle Yıkamak (Farz)',
        desc: 'Önce sağ, sonra sol kol dirseklerle beraber kuru yer kalmayacak şekilde üçer defa yıkanır.',
        isFarz: true,
      ),
      (
        step: 6,
        icon: Icons.spa_outlined,
        title: 'Başı, Kulakları ve Enseyi Meshetmek (Farz)',
        desc: 'Islak elle başın en az dörtte biri (sünnet: tamamı), kulaklar ve ense meshedilir.',
        isFarz: true,
      ),
      (
        step: 7,
        icon: Icons.directions_walk_rounded,
        title: 'Ayakları Topuklarla Yıkamak (Farz)',
        desc: 'Önce sağ, sonra sol ayak parmak araları hilâllenerek topuklarla beraber üçer defa yıkanır.',
        isFarz: true,
      ),
    ];

    return <Widget>[
      AppStandardCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        showCornerMotif: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Abdestin Adım Adım Yapılışı',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Mâide Suresi 6. âyet · Diyanet İslam İlmihali esasları',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final s in abdestSteps) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: s.isFarz
                            ? AppColors.sagePrimary.withValues(alpha: 0.16)
                            : AppColors.slateBluePrimary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        s.icon,
                        size: 18,
                        color: s.isFarz
                            ? AppColors.sagePrimary
                            : AppColors.slateBluePrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.step}. ${s.title}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: s.isFarz ? AppColors.sagePrimary : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(s.desc, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      AppStandardCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        surfaceVariant: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Guslün 3 Farzı (Boy Abdesti)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.sagePrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text('1. Ağıza bol su verip boğaza kadar çalkalamak (Mazmaza).'),
            const SizedBox(height: 4),
            const Text('2. Burna genze kadar su çekip temizlemek (İstinşak).'),
            const SizedBox(height: 4),
            const Text(
              '3. Bütün bedeni iğne ucu kadar kuru yer kalmadan yıkamak.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      AppStandardCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Teyemmümün 2 Farzı (Nisâ 4:43 · Mâide 5:6)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.sagePrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text('1. Teyemmüm için kalben niyet etmek.'),
            const SizedBox(height: 4),
            const Text(
              '2. İki eli temiz toprağa (veya toprak cinsine) vurup önce yüzü, ikinci vuruşta dirseklerle kolları meshetmek.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppTactileScale(
        borderRadius: 20,
        onTap: () => setState(() => _pillIndex = 1),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: AppColors.primaryGradient),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(Icons.accessibility_new_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.t('namazOpen3DGuideCta'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildPillars3DTab(
    BuildContext context,
    ThemeData theme,
    Brightness brightness,
    bool isDark,
    AppL10n l10n,
    AudioPlayerState audioState,
  ) {
    final NamazRukunStep step = kNamazRukunSteps[_selectedStepIndex];
    final String? stepAudioAsset = _stepAudioMap[step.id];
    final String contentId = 'namaz_rukun_${step.id}';
    final bool isPlaying = audioState.isPlaying(contentId);
    final String posePath = step.poseAssetPath(isFemale: _isFemaleGuide);

    return <Widget>[
      // Başlık & Erkek / Kadın Duruş Anahtarı
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('namazPillarsHeading'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isFemaleGuide
                      ? l10n.t('namazFemaleSubtitle')
                      : l10n.t('namazMaleSubtitle'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),

      // Mat cam `Erkek | Kadın` seçicisi (0px çerçeve)
      Container(
        key: const ValueKey<String>('namaz_gender_toggle'),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.nightCard : AppColors.lightSoftSurface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: Row(
          children: [
            _GenderSegmentButton(
              key: const ValueKey<String>('namaz_gender_male'),
              label: l10n.t('namazGenderMale'),
              selected: !_isFemaleGuide,
              onTap: () => setState(() => _isFemaleGuide = false),
            ),
            _GenderSegmentButton(
              key: const ValueKey<String>('namaz_gender_female'),
              label: l10n.t('namazGenderFemale'),
              selected: _isFemaleGuide,
              onTap: () => setState(() => _isFemaleGuide = true),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // 8 Adım Yatay Seçici
      SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: kNamazRukunSteps.length,
          separatorBuilder: (_, _) => const SizedBox(width: 7),
          itemBuilder: (_, int i) {
            final NamazRukunStep s = kNamazRukunSteps[i];
            final bool hasAudio = _stepAudioMap.containsKey(s.id);
            final bool active = i == _selectedStepIndex;
            return GestureDetector(
              key: ValueKey<String>('namaz_step_chip_${s.id}'),
              onTap: () => _selectStep(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(colors: AppColors.primaryGradient)
                      : null,
                  color: active
                      ? null
                      : (isDark
                          ? AppColors.nightCard
                          : AppColors.cardSurface),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: active ? AppShadows.softCard(brightness) : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${s.order}. ${l10n.t(s.shortKey)}',
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                        color: active
                            ? Colors.white
                            : (isDark
                                ? AppColors.mistWhite
                                : AppColors.inkText),
                      ),
                    ),
                    if (hasAudio) ...[
                      const SizedBox(width: 5),
                      Icon(
                        Icons.volume_up_rounded,
                        size: 13,
                        color: active
                            ? Colors.white.withValues(alpha: 0.9)
                            : AppColors.sagePrimary,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),

      // 3D Şeffaf Figür Sahnesi (`AnimatedSwitcher` + taban gölgesi)
      AppStandardCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        borderRadius: 24,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.sagePrimary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${step.order} / ${kNamazRukunSteps.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.sagePrimary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.t(step.titleKey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('namaz_shafii_info_btn'),
                  tooltip: l10n.t('namazShafiiLabel'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    _showShafiiNote
                        ? Icons.info_rounded
                        : Icons.info_outline_rounded,
                    size: 20,
                    color: AppColors.slateBluePrimary,
                  ),
                  onPressed: () =>
                      setState(() => _showShafiiNote = !_showShafiiNote),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // 3D Şeffaf Poz Alanı
            SizedBox(
              height: 224,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // Yumuşak zemin parıltısı / seccade gölgesi
                  Positioned(
                    bottom: 8,
                    child: Container(
                      width: 190,
                      height: 26,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: RadialGradient(
                          colors: <Color>[
                            AppColors.sagePrimary.withValues(
                              alpha: isDark ? 0.24 : 0.16,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder:
                        (Widget child, Animation<double> anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.96, end: 1.0)
                              .animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      posePath,
                      key: ValueKey<String>(posePath),
                      height: 214,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 214,
                        child: Center(
                          child: Icon(
                            Icons.accessibility_new_rounded,
                            size: 64,
                            color: AppColors.sagePrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Dinamik Ses Oynatıcı Çubuğu — YALNIZCA gerçek ses dosyası bulunan adımlarda!
            if (stepAudioAsset != null) ...[
              const SizedBox(height: 10),
              _NamazAudioBar(
                key: ValueKey<String>('namaz_audio_bar_${step.id}'),
                isPlaying: isPlaying,
                playLabel: l10n.t('namazListenBtn'),
                stopLabel: l10n.t('namazStopBtn'),
                subtitle: l10n.t(step.titleKey),
                onToggle: () {
                  HapticFeedback.lightImpact();
                  ref.read(audioPlayerControllerProvider.notifier).togglePlay(
                        contentId: contentId,
                        audioAsset: stepAudioAsset,
                        fallbackText: '',
                        title: l10n.t(step.titleKey),
                        subtitle: l10n.t('namazPillarsHeading'),
                        sourceTag: 'namaz',
                      );
                },
              ),
            ],

            const SizedBox(height: 12),

            // Arapça metin, okunuş ve Türkçe meal kartı (0px çerçeve)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    step.arabic,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.arabicFontFamily,
                      fontSize: 22,
                      height: 1.7,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.mistWhite : AppColors.inkText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.transliteration,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.sagePrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.meaning,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Hanefî esaslı duruş açıklaması
            Text(
              _isFemaleGuide ? step.hanefiFemale : step.hanefiMale,
              textAlign: TextAlign.start,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.48),
            ),

            // Sade tek satırlık Şâfiî farkı açılır notu
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: _showShafiiNote
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _showShafiiNote = true),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 14,
                          color: AppColors.slateBluePrimary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            l10n.t('namazShafiiTapHint'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.slateBluePrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              secondChild: Container(
                key: const ValueKey<String>('namaz_shafii_note_box'),
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.slateBluePrimary.withValues(
                    alpha: isDark ? 0.22 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  step.shafiiDiff,
                  style: theme.textTheme.labelSmall?.copyWith(height: 1.42),
                ),
              ),
            ),

            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${l10n.t('sourceLabel')}: ${step.sourceRef}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isDark
                      ? AppColors.darkMutedText
                      : AppColors.lightMutedText,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Önceki / Sonraki adım kontrolleri
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    key: const ValueKey<String>('namaz_prev_step_btn'),
                    onPressed: _selectedStepIndex > 0
                        ? () => _selectStep(_selectedStepIndex - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    label: Text(
                      l10n.t('prev'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey<String>('namaz_next_step_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.sagePrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _selectedStepIndex < kNamazRukunSteps.length - 1
                        ? () => _selectStep(_selectedStepIndex + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    label: Text(
                      l10n.t('next'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      const SizedBox(height: 12),

      // 5 Vakit Namaz Rekât Cetveli
      AppStandardCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '5 Vakit Namaz Rekât Cetveli',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text('• Sabah: 2 Sünnet + 2 Farz = 4 Rekât'),
            const Text('• Öğle: 4 İlk Sünnet + 4 Farz + 2 Son Sünnet = 10 Rekât'),
            const Text('• İkindi: 4 Sünnet + 4 Farz = 8 Rekât'),
            const Text('• Akşam: 3 Farz + 2 Sünnet = 5 Rekât'),
            const Text(
              '• Yatsı: 4 İlk Sünnet + 4 Farz + 2 Son Sünnet + 3 Vitir = 13 Rekât',
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildVakitNafileTab(ThemeData theme, bool isDark) {
    const List<({String name, String breakdown, String total})> dailyRows =
        <({String name, String breakdown, String total})>[
      (name: 'Sabah', breakdown: '2 Sünnet + 2 Farz', total: '4 Rekât'),
      (
        name: 'Öğle',
        breakdown: '4 İlk Sünnet + 4 Farz + 2 Son Sünnet',
        total: '10 Rekât',
      ),
      (name: 'İkindi', breakdown: '4 Sünnet + 4 Farz', total: '8 Rekât'),
      (name: 'Akşam', breakdown: '3 Farz + 2 Sünnet', total: '5 Rekât'),
      (
        name: 'Yatsı',
        breakdown: '4 İlk Sünnet + 4 Farz + 2 Son Sünnet + 3 Vitir',
        total: '13 Rekât',
      ),
      (
        name: 'Cuma',
        breakdown: '4 İlk Sünnet + 2 Farz + 4 Son Sünnet',
        total: '10 Rekât',
      ),
    ];

    return <Widget>[
      AppStandardCard(
        key: const ValueKey<String>('namaz_vakit_table_card'),
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        showCornerMotif: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '5 Vakit ve Cuma Namazı Rekât Cetveli',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            for (int i = 0; i < dailyRows.length; i++) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: i.isEven
                      ? AppColors.sagePrimary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 62,
                      child: Text(
                        dailyRows[i].name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.sagePrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        dailyRows[i].breakdown,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dailyRows[i].total,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      for (int i = 0; i < _nafilePrayers.length; i++) ...[
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          surfaceVariant: i % 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _nafilePrayers[i].title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sagePrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _nafilePrayers[i].rakat,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.sagePrimary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${_nafilePrayers[i].ruling} · ${_nafilePrayers[i].timeWindow}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.slateBluePrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _nafilePrayers[i].description,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
              ),
              const SizedBox(height: 6),
              Text(
                'Kaynak: ${_nafilePrayers[i].source}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: isDark
                      ? AppColors.darkMutedText
                      : AppColors.lightMutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  List<Widget> _buildDuasTab(
    ThemeData theme,
    ColorScheme scheme,
    AudioPlayerState audioState,
    AppL10n l10n,
  ) {
    final bool isDark = theme.brightness == Brightness.dark;
    return <Widget>[
      for (int i = 0; i < _prayerDuas.length; i++) ...[
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          surfaceVariant: i % 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _prayerDuas[i].title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_prayerDuas[i].audioAsset != null)
                    IconButton(
                      tooltip: l10n.t('namazListenBtn'),
                      icon: Icon(
                        audioState.isPlaying('namaz_dua_${_prayerDuas[i].title}')
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_fill_rounded,
                        color: AppColors.sagePrimary,
                        size: 30,
                      ),
                      onPressed: () => ref
                          .read(audioPlayerControllerProvider.notifier)
                          .togglePlay(
                            contentId: 'namaz_dua_${_prayerDuas[i].title}',
                            audioAsset: _prayerDuas[i].audioAsset,
                            fallbackText: '',
                            title: _prayerDuas[i].title,
                            subtitle: 'Namaz Duaları',
                            sourceTag: 'namaz',
                          ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSoftSurface
                      : AppColors.lightSoftSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _prayerDuas[i].arabic,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppTheme.arabicFontFamily,
                    fontSize: 21,
                    height: 1.78,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _prayerDuas[i].reading,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _prayerDuas[i].meal,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
              ),
              const SizedBox(height: 6),
              Text(
                '${l10n.t('sourceLabel')}: ${_prayerDuas[i].source}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: isDark
                      ? AppColors.darkMutedText
                      : AppColors.lightMutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  List<Widget> _buildZammiSurelerTab(
    ThemeData theme,
    ColorScheme scheme,
    bool isDark,
    AudioPlayerState audioState,
    AppL10n l10n,
  ) {
    if (_zammiSureler.isEmpty) {
      return const <Widget>[
        Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(color: AppColors.sagePrimary),
          ),
        ),
      ];
    }

    return <Widget>[
      for (int i = 0; i < _zammiSureler.length; i++) ...[
        Builder(
          builder: (_) {
            final _ZammiSurahItem item = _zammiSureler[i];
            final bool hidden = _hiddenMemorizeIds.contains(item.id);
            final String contentId = 'zammi_surah_${item.id}';
            final bool playing = audioState.isPlaying(contentId);
            return AppStandardCard(
              key: ValueKey<String>('zammi_card_${item.id}'),
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              surfaceVariant: i % 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              item.surahNo,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.sagePrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.audioAsset != null)
                        IconButton(
                          key: ValueKey<String>('zammi_audio_${item.id}'),
                          tooltip: l10n.t('namazListenBtn'),
                          icon: Icon(
                            playing
                                ? Icons.stop_circle_rounded
                                : Icons.play_circle_fill_rounded,
                            color: AppColors.sagePrimary,
                            size: 30,
                          ),
                          onPressed: () => ref
                              .read(audioPlayerControllerProvider.notifier)
                              .togglePlay(
                                contentId: contentId,
                                audioAsset: item.audioAsset,
                                fallbackText: '',
                                title: item.title,
                                subtitle: item.surahNo,
                                sourceTag: 'zammi_sureler',
                              ),
                        ),
                      AppPillChip(
                        key: ValueKey<String>('zammi_memorize_${item.id}'),
                        label: hidden
                            ? l10n.t('namazMemorizeShow')
                            : l10n.t('namazMemorizeHide'),
                        leadingIcon: hidden
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_outlined,
                        selected: hidden,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (hidden) {
                              _hiddenMemorizeIds.remove(item.id);
                            } else {
                              _hiddenMemorizeIds.add(item.id);
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.lightSoftSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      item.arabic,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppTheme.arabicFontFamily,
                        fontSize: 22,
                        height: 1.82,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  if (!hidden) ...[
                    const SizedBox(height: 10),
                    Text(
                      item.reading,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.48,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.body,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.48),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '${l10n.t('sourceLabel')}: ${item.source}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: isDark
                          ? AppColors.darkMutedText
                          : AppColors.lightMutedText,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 10),
      ],
    ];
  }
}

class _GenderSegmentButton extends StatelessWidget {
  const _GenderSegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(colors: AppColors.primaryGradient)
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: selected
                  ? Colors.white
                  : (isDark ? AppColors.darkMutedText : AppColors.lightMutedText),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gerçek ses dosyası bulunan adımlar için sade dalga animasyonlu oynatıcı çubuğu.
/// Dururken sonsuz ticker çalıştırmaz (pil ve test dostu).
class _NamazAudioBar extends StatefulWidget {
  const _NamazAudioBar({
    super.key,
    required this.isPlaying,
    required this.playLabel,
    required this.stopLabel,
    required this.subtitle,
    required this.onToggle,
  });

  final bool isPlaying;
  final String playLabel;
  final String stopLabel;
  final String subtitle;
  final VoidCallback onToggle;

  @override
  State<_NamazAudioBar> createState() => _NamazAudioBarState();
}

class _NamazAudioBarState extends State<_NamazAudioBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) _waveCtrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _NamazAudioBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_waveCtrl.isAnimating) {
      _waveCtrl.repeat();
    } else if (!widget.isPlaying && _waveCtrl.isAnimating) {
      _waveCtrl.stop();
      _waveCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppTactileScale(
      borderRadius: 16,
      onTap: widget.onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.primaryGradient),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              widget.isPlaying
                  ? Icons.stop_circle_rounded
                  : Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 28,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.isPlaying ? widget.stopLabel : widget.playLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 6; i++) ...[
                      Container(
                        width: 3,
                        height: widget.isPlaying
                            ? 7 +
                                12 *
                                    (0.5 +
                                        0.5 *
                                            math.sin(
                                              _waveCtrl.value * 2 * math.pi +
                                                  i * 0.9,
                                            ))
                            : (i.isEven ? 7.0 : 12.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      if (i < 5) const SizedBox(width: 3),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
