import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/safe_3d_asset.dart';
import 'esmaul_husna_data.dart';
import 'tasbih_controller.dart';

/// 4 Seçilebilir Tesbih Ses Profili (yerel sentezlenmiş telifsiz WAV).
enum TesbihSoundProfile {
  woodKuka(
    storageKey: 'wood_kuka',
    l10nKey: 'tasbihSoundWood',
    assetPath: 'assets/audio/tesbih/kuka_ahsap.wav',
    icon: Icons.park_outlined,
  ),
  amber(
    storageKey: 'amber',
    l10nKey: 'tasbihSoundAmber',
    assetPath: 'assets/audio/tesbih/kehribar.wav',
    icon: Icons.grain_rounded,
  ),
  softTick(
    storageKey: 'soft_tick',
    l10nKey: 'tasbihSoundSoft',
    assetPath: 'assets/audio/tesbih/yumusak_tik.wav',
    icon: Icons.touch_app_outlined,
  ),
  silent(
    storageKey: 'silent',
    l10nKey: 'tasbihSoundSilent',
    assetPath: null,
    icon: Icons.volume_off_rounded,
  );

  const TesbihSoundProfile({
    required this.storageKey,
    required this.l10nKey,
    required this.assetPath,
    required this.icon,
  });

  final String storageKey;
  final String l10nKey;
  final String? assetPath;
  final IconData icon;

  static const String targetChimeAsset = 'assets/audio/tesbih/hedef_tinisi.wav';

  static TesbihSoundProfile fromStorageKey(String? raw) {
    return switch (raw) {
      'amber' => TesbihSoundProfile.amber,
      'soft_tick' => TesbihSoundProfile.softTick,
      'silent' => TesbihSoundProfile.silent,
      _ => TesbihSoundProfile.woodKuka,
    };
  }
}

/// 4 Stüdyo 3D Tesbih Taşı Dokusu (AppTheme uyumlu — Blender 3D WebP + vektör yedekli).
enum BeadTextureStyle {
  matteJade('Adaçayı Yeşimi', Color(0xFF2D5D57), Color(0xFF69AEA3)),
  slateBlue('Gece Mavisi', Color(0xFF27455E), Color(0xFF5D8BB0)),
  oltuBlack('Oltu Siyahı', Color(0xFF1A2227), Color(0xFF4B5B63)),
  naturalCedar('Doğal Sedir', Color(0xFF534032), Color(0xFF8C6E57));

  const BeadTextureStyle(this.label, this.baseColor, this.highlightColor);
  final String label;
  final Color baseColor;
  final Color highlightColor;

  String get assetPath => Safe3DAsset.tasbihBeadForIndex(index);
}

/// 7 Ana Tesbihat & Zikir Kategorisi.
enum TasbihCategory {
  namazTesbihati('tasbihCatNamaz', Icons.mosque_outlined),
  sabahAksamEvrad('tasbihCatEvrad', Icons.wb_twilight_rounded),
  salavat('tasbihCatSalavat', Icons.star_border_rounded),
  istigfar('tasbihCatIstigfar', Icons.water_drop_outlined),
  esma('tasbihCatEsma', Icons.grid_view_rounded),
  halDualari('tasbihCatHal', Icons.volunteer_activism_outlined),
  ozelZikirlerim('tasbihCatCustom', Icons.bookmark_border_rounded);

  const TasbihCategory(this.l10nKey, this.icon);
  final String l10nKey;
  final IconData icon;
}

/// 5 Vakit Namaz Tesbihatı vakit seçimi.
const List<String> kNamazTesbihatVakitleri = <String>[
  'Sabah',
  'Öğle',
  'İkindi',
  'Akşam',
  'Yatsı',
];

@immutable
class DhikrPreset {
  const DhikrPreset({
    required this.id,
    required this.title,
    required this.arabic,
    required this.reading,
    required this.meaning,
    required this.source,
    required this.target,
    this.subTag,
    this.audioAsset,
  });

  final String id;
  final String title;
  final String arabic;
  final String reading;
  final String meaning;
  final String source;
  final int target;
  final String? subTag;
  final String? audioAsset;
}

/// Kısa Tesbihat (Namaz sonrası klasik akış: 33 · 33 · 33 · 1).
const List<DhikrPreset> kShortTesbihatSequence = <DhikrPreset>[
  DhikrPreset(
    id: 'short_subhanallah',
    title: 'Sübhânallah',
    arabic: 'سُبْحَانَ اللّٰهِ',
    reading: 'Sübhânallah',
    meaning: 'Allah bütün eksikliklerden münezzehtir.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/subhanallah.mp3',
  ),
  DhikrPreset(
    id: 'short_elhamdulillah',
    title: 'Elhamdülillah',
    arabic: 'الْحَمْدُ لِلّٰهِ',
    reading: 'Elhamdülillah',
    meaning: 'Bütün hamd ve övgüler Allah’a mahsustur.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/elhamdulillah.mp3',
  ),
  DhikrPreset(
    id: 'short_allahu_ekber',
    title: 'Allâhu Ekber',
    arabic: 'اللّٰهُ أَكْبَرُ',
    reading: 'Allâhu Ekber',
    meaning: 'Allah en büyüktür.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/allahu_ekber.mp3',
  ),
  DhikrPreset(
    id: 'short_tevhid',
    title: 'Tevhid',
    arabic:
        'لَا إِلٰهَ إِلَّا اللّٰهُ وَحْدَهُ لَا شَرِيكَ لَهُ ۖ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلٰى كُلِّ شَيْءٍ قَدِيرٌ',
    reading:
        'Lâ ilâhe illallâhu vahdehû lâ şerîke leh, lehü’l-mülkü ve lehü’l-hamdü ve hüve alâ külli şey’in kadîr.',
    meaning:
        'Allah’tan başka ilah yoktur, yalnız O vardır, ortağı yoktur. Mülk O’nundur, hamd O’nadır; O her şeye kadirdir.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 1,
    audioAsset: 'assets/audio/tesbihat/tevhid.mp3',
  ),
];

/// Uzun Namaz Tesbihatı fasılları (sahih kaynaklı).
const List<DhikrPreset> kLongTesbihatPresets = <DhikrPreset>[
  DhikrPreset(
    id: 'long_ayetel_kursi',
    title: 'Âyetü’l-Kürsî',
    arabic:
        'اللّٰهُ لَا إِلٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
    reading: 'Allâhu lâ ilâhe illâ hüvel hayyül kayyûm...',
    meaning: 'Allah, kendisinden başka ilah olmayandır; diridir, kayyûmdur.',
    source: 'Bakara Suresi, 2:255 · Nesâî, Amelü’l-yevm 100',
    target: 1,
    audioAsset: 'assets/audio/tesbihat/ayetel_kursi.mp3',
  ),
  DhikrPreset(
    id: 'long_istigfar_selam',
    title: 'Namaz Sonu İstiğfar & Selâm',
    arabic:
        'أَسْتَغْفِرُ اللّٰهَ ۝ اللّٰهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
    reading:
        'Estağfirullâh (3 defa). Allâhümme entesselâmü ve minkesselâm, tebârekte yâ ze’l-celâli ve’l-ikrâm.',
    meaning:
        'Allah’tan bağışlanma dilerim. Allah’ım, Sen Selâm’sın, esenlik Sendendir. Ey celâl ve ikram sahibi, Sen ne yücesin.',
    source: 'Sahîh-i Müslim, Mesâcid 135',
    target: 3,
  ),
  DhikrPreset(
    id: 'long_subhanallah',
    title: 'Sübhânallah (33)',
    arabic: 'سُبْحَانَ اللّٰهِ',
    reading: 'Sübhânallah',
    meaning: 'Allah bütün eksikliklerden münezzehtir.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/subhanallah.mp3',
  ),
  DhikrPreset(
    id: 'long_elhamdulillah',
    title: 'Elhamdülillah (33)',
    arabic: 'الْحَمْدُ لِلّٰهِ',
    reading: 'Elhamdülillah',
    meaning: 'Bütün hamd ve övgüler Allah’a mahsustur.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/elhamdulillah.mp3',
  ),
  DhikrPreset(
    id: 'long_allahu_ekber',
    title: 'Allâhu Ekber (33)',
    arabic: 'اللّٰهُ أَكْبَرُ',
    reading: 'Allâhu Ekber',
    meaning: 'Allah en büyüktür.',
    source: 'Sahîh-i Müslim, Mesâcid 146',
    target: 33,
    audioAsset: 'assets/audio/tesbihat/allahu_ekber.mp3',
  ),
  DhikrPreset(
    id: 'long_sabah_aksam',
    title: 'Sübhânallâhi ve Bihamdihî',
    arabic:
        'سُبْحَانَ اللّٰهِ وَبِحَمْدِهِ ۝ سُبْحَانَ اللّٰهِ الْعَظِيمِ',
    reading: 'Sübhânallâhi ve bihamdihî, sübhânallâhi’l-azîm',
    meaning: 'Allah’ı hamdi ile tesbih ederim; yüce Allah münezzehtir.',
    source: 'Sahîh-i Buhârî, Deavât 65 · Müslim, Zikir 29',
    target: 100,
  ),
];

/// Sabah & Akşam Evrâdı (100% sahih hadis kaynaklı).
const List<DhikrPreset> kEvradPresets = <DhikrPreset>[
  DhikrPreset(
    id: 'evrad_subhanallahi_ve_bihamdihi',
    title: 'Sübhânallâhi ve Bihamdihî',
    arabic: 'سُبْحَانَ اللّٰهِ وَبِحَمْدِهِ',
    reading: 'Sübhânallâhi ve bihamdihî',
    meaning: 'Allah’ı hamdi ile tesbih ederim.',
    source: 'Sahîh-i Müslim, Zikir 29',
    target: 100,
  ),
  DhikrPreset(
    id: 'evrad_bismillahillezi',
    title: 'Korunma Tesbihi (3)',
    arabic:
        'بِسْمِ اللّٰهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
    reading:
        'Bismillâhillezî lâ yedurru mea’smihî şey’ün fi’l-ardı ve lâ fi’s-semâi ve hüve’s-semîu’l-alîm.',
    meaning:
        'İsmiyle yerde ve gökte hiçbir şeyin zarar veremeyeceği Allah’ın adıyla; O her şeyi işiten ve bilendir.',
    source: 'Ebû Dâvûd, Edeb 101 · Tirmizî, Deavât 13',
    target: 3,
  ),
  DhikrPreset(
    id: 'evrad_raditu',
    title: 'Rızâ Zikri (3)',
    arabic:
        'رَضِيتُ بِاللّٰهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ ﷺ نَبِيًّا',
    reading: 'Radîtü billâhi rabben ve bi’l-İslâmi dînen ve bi-Muhammedin nebiyyâ.',
    meaning:
        'Rab olarak Allah’tan, din olarak İslam’dan ve peygamber olarak Hz. Muhammed’den (s.a.v.) razı oldum.',
    source: 'Ebû Dâvûd, Edeb 101 · Tirmizî, Deavât 13',
    target: 3,
  ),
  DhikrPreset(
    id: 'evrad_hasbiyallah',
    title: 'Tevekkül Zikri (7)',
    arabic:
        'حَسْبِيَ اللّٰهُ لَا إِلٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
    reading:
        'Hasbiyallâhu lâ ilâhe illâ hû, aleyhi tevekkeltü ve hüve rabbü’l-arşi’l-azîm.',
    meaning:
        'Allah bana yeter, O’ndan başka ilah yoktur. Yalnız O’na tevekkül ettim; O büyük Arş’ın Rabbidir.',
    source: 'Tevbe 9:129 · Ebû Dâvûd, Edeb 101',
    target: 7,
  ),
];

/// Salavât-ı Şerîfeler (Sahih hadis kaynaklı).
const List<DhikrPreset> kSalavatPresets = <DhikrPreset>[
  DhikrPreset(
    id: 'salavat_kisa',
    title: 'Salavât-ı Şerîfe',
    arabic: 'اللّٰهُمَّ صَلِّ عَلٰى مُحَمَّدٍ وَعَلٰى آلِ مُحَمَّدٍ',
    reading: 'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed.',
    meaning: 'Allah’ım! Muhammed’e ve Muhammed’in âline salât ve rahmet eyle.',
    source: 'Ahzâb 33:56 · Sahîh-i Müslim, Salât 70',
    target: 33,
  ),
  DhikrPreset(
    id: 'salavat_ibrahimiye',
    title: 'Salât-ı İbrâhîmiyye',
    arabic:
        'اللّٰهُمَّ صَلِّ عَلٰى مُحَمَّدٍ وَعَلٰى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلٰى إِبْرَاهِيمَ وَعَلٰى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
    reading:
        'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed, kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm, inneke hamîdün mecîd.',
    meaning:
        'Allah’ım! İbrâhim’e ve ailesine rahmet ettiğin gibi Muhammed’e ve ailesine de rahmet eyle; şüphesiz Sen övgüye lâyık ve yücesin.',
    source: 'Sahîh-i Buhârî, Enbiyâ 10 · Müslim, Salât 66',
    target: 10,
  ),
  DhikrPreset(
    id: 'salavat_selam',
    title: 'Salât ve Selâm',
    arabic: 'اللّٰهُمَّ صَلِّ وَسَلِّمْ عَلٰى نَبِيِّنَا مُحَمَّدٍ',
    reading: 'Allâhümme salli ve sellim alâ nebiyyinâ Muhammed.',
    meaning: 'Allah’ım! Peygamberimiz Muhammed’e salât ve selâm eyle.',
    source: 'Sahîh-i Müslim, Salât 70 · Tirmizî, Vitr 21',
    target: 99,
  ),
];

/// İstiğfar & Tevbe Zikirleri.
const List<DhikrPreset> kIstigfarPresets = <DhikrPreset>[
  DhikrPreset(
    id: 'istigfar_seyyid',
    title: 'Seyyidü’l-İstiğfâr',
    arabic:
        'اللّٰهُمَّ أَنْتَ رَبِّي لَا إِلٰهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ وَأَنَا عَلٰى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ',
    reading:
        'Allâhümme ente rabbî lâ ilâhe illâ ente halaktenî ve ene abdüke ve ene alâ ahdike ve va’dike me’steta’tü...',
    meaning:
        'Allah’ım! Sen benim Rabbimsin, Senden başka ilah yoktur. Beni Sen yarattın, ben Senin kulunum; gücüm yettiğince sana verdiğim söz üzereyim...',
    source: 'Sahîh-i Buhârî, Deavât 2',
    target: 3,
  ),
  DhikrPreset(
    id: 'istigfar_azim',
    title: 'Estağfirullâhe’l-Azîm',
    arabic: 'أَسْتَغْفِرُ اللّٰهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    reading: 'Estağfirullâhe’l-azîm ve etûbü ileyh.',
    meaning: 'Yüce Allah’tan bağışlanma diler ve O’na tevbe ederim.',
    source: 'Nûh 71:10-12 · Sahîh-i Buhârî, Deavât 3',
    target: 99,
  ),
  DhikrPreset(
    id: 'istigfar_rabbigfirli',
    title: 'Tevbe & Mağfiret Duası',
    arabic: 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ',
    reading: 'Rabbiğfirlî ve tüb aleyye inneke ente’t-tevvâbü’r-rahîm.',
    meaning:
        'Rabbim! Beni bağışla ve tevbemi kabul et; şüphesiz Sen tevbeleri çokça kabul eden ve çok merhametlisin.',
    source: 'Ebû Dâvûd, Vitr 26 · Tirmizî, Deavât 38',
    target: 33,
  ),
  DhikrPreset(
    id: 'istigfar_yunus',
    title: 'Hz. Yûnus’un (a.s.) Duası',
    arabic: 'لَا إِلٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    reading: 'Lâ ilâhe illâ ente sübhâneke innî küntü mine’z-zâlimîn.',
    meaning:
        'Senden başka hiçbir ilah yoktur. Seni tüm eksikliklerden tenzih ederim; gerçekten ben nefsine zulmedenlerden oldum.',
    source: 'Enbiyâ 21:87 · Tirmizî, Deavât 81',
    target: 33,
  ),
];

/// Hâl Duaları (`Şifa`, `Rızık & Bereket`, `Sıkıntı & Ferahlık`, `Şükür`, `Korunma`).
const List<DhikrPreset> kHalDualariPresets = <DhikrPreset>[
  DhikrPreset(
    id: 'hal_sifa',
    subTag: 'Şifa',
    title: 'Şifa Duası',
    arabic:
        'اللّٰهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَأْسَ اِشْفِ أَنْتَ الشَّافِي لَا شِفَاءَ إِلَّا شِفَاؤُكَ',
    reading:
        'Allâhümme rabbe’n-nâsi ezhibi’l-be’se işfi ente’ş-şâfî lâ şifâe illâ şifâük.',
    meaning:
        'Ey insanların Rabbi olan Allah’ım! Sıkıntıyı gider, şifa ver. Şifa veren ancak Sensin; Senin şifandan başka şifa yoktur.',
    source: 'Sahîh-i Buhârî, Merdâ 20 · Müslim, Selâm 46',
    target: 7,
  ),
  DhikrPreset(
    id: 'hal_rizik',
    subTag: 'Rızık & Bereket',
    title: 'Helal Rızık & Bereket',
    arabic:
        'اللّٰهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ',
    reading:
        'Allâhümme’kfinî bi-halâlike an harâmike ve eğninî bi-fadlike ammen sivâk.',
    meaning:
        'Allah’ım! Helâl rızkınla beni haramdan koru ve fazl u kereminle Senden başkasına muhtaç etme.',
    source: 'Tirmizî, Deavât 110',
    target: 33,
  ),
  DhikrPreset(
    id: 'hal_sikinti',
    subTag: 'Sıkıntı & Ferahlık',
    title: 'Sıkıntı & Ferahlık',
    arabic: 'حَسْبُنَا اللّٰهُ وَنِعْمَ الْوَكِيلُ',
    reading: 'Hasbünallâhu ve ni’me’l-vekîl.',
    meaning: 'Allah bize yeter; O ne güzel vekildir.',
    source: 'Âl-i İmrân 3:173 · Sahîh-i Buhârî, Tefsîr 3/13',
    target: 33,
  ),
  DhikrPreset(
    id: 'hal_sukur',
    subTag: 'Şükür',
    title: 'Şükür & Güzel Kulluk',
    arabic: 'اللّٰهُمَّ أَعِنِّي عَلٰى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    reading: 'Allâhümme einnî alâ zikrike ve şükrike ve hüsni ibâdetik.',
    meaning:
        'Allah’ım! Seni zikretmek, Sana şükretmek ve Sana en güzel şekilde ibadet etmek konusunda bana yardım et.',
    source: 'Ebû Dâvûd, Vitr 26 · Nesâî, Sehiv 60',
    target: 33,
  ),
  DhikrPreset(
    id: 'hal_korunma',
    subTag: 'Korunma',
    title: 'Şerlerden Korunma',
    arabic: 'أَعُوذُ بِكَلِمَاتِ اللّٰهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
    reading: 'Eûzü bi-kelimâtillâhi’t-tâmmâti min şerri mâ halak.',
    meaning: 'Yarattıklarının şerrinden Allah’ın eksiksiz kelimelerine sığınırım.',
    source: 'Sahîh-i Müslim, Zikir 54',
    target: 3,
  ),
];

class _TesbihatStep {
  const _TesbihatStep({
    required this.title,
    required this.arabic,
    required this.reading,
    required this.credit,
    required this.audioAsset,
    required this.target,
  });

  final String title;
  final String arabic;
  final String reading;
  final String credit;
  final String audioAsset;
  final int target;
}

const List<_TesbihatStep> _kVoiceTesbihatSteps = <_TesbihatStep>[
  _TesbihatStep(
    title: 'Âyetü’l-Kürsî (1)',
    arabic:
        'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
    reading:
        'Allâhü lâ ilâhe illâ hüvel hayyül kayyûm... (Bakara Suresi, 2:255)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/ayetel_kursi.mp3',
    target: 1,
  ),
  _TesbihatStep(
    title: 'Sübhanallah (33)',
    arabic: 'سُبْحَانَ اللَّهِ عَمَّا يَصِفُونَ',
    reading: 'Sübhanallah — Allah bütün eksikliklerden münezzehtir. (Sâffât, 159)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/subhanallah.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Elhamdülillah (33)',
    arabic: 'الْحَمْدُ لِلَّهِ',
    reading: 'Elhamdülillah — Bütün hamd ve övgüler Allah’a mahsustur.',
    credit: 'Klasik Tilavet • Wikimedia (CC BY-SA)',
    audioAsset: 'assets/audio/tesbihat/elhamdulillah.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Allahu Ekber (33)',
    arabic: 'اللَّهُ أَكْبَرُ',
    reading: 'Allahu Ekber — Allah en büyüktür.',
    credit: 'Klasik Tilavet • Wikimedia (CC0)',
    audioAsset: 'assets/audio/tesbihat/allahu_ekber.mp3',
    target: 33,
  ),
  _TesbihatStep(
    title: 'Tevhid & Şehadet (1)',
    arabic:
        'أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ',
    reading:
        'Allah’tan başka ilah yoktur, Hz. Muhammed (s.a.v.) O’nun elçisidir.',
    credit: 'Klasik Tilavet • Wikimedia (CC BY-SA)',
    audioAsset: 'assets/audio/tesbihat/tevhid.mp3',
    target: 1,
  ),
  _TesbihatStep(
    title: 'Sübhâne Rabbike (Kapanış)',
    arabic:
        'سُبْحَانَ رَبِّكَ رَبِّ الْعِزَّةِ عَمَّا يَصِفُونَ ۝ وَسَلَامٌ عَلَى الْمُرْسَلِينَ ۝ وَالْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    reading: 'Sübhâne rabbike rabbil izzeti ammâ yesifûn... (Sâffât, 180-182)',
    credit: 'Kâri: Mişâri Râşid el-Afâsî',
    audioAsset: 'assets/audio/tesbihat/subhane_rabbike.mp3',
    target: 1,
  ),
];

/// Takma ad: şartnamedeki `TesbihScreen` doğrudan bu ekrana işaret eder.
typedef TesbihScreen = TasbihHubScreen;

/// Kısa & Uzun Tesbihat, dokunsal 3D mat taşlar, Sesli Tesbihat ve 99 Esma Merkezi.
class TasbihHubScreen extends ConsumerStatefulWidget {
  const TasbihHubScreen({super.key});

  /// İbadet & zikir ekranı: reklam gösterimi teknik olarak kalıcı kilitlidir.
  static const bool allowAds = false;

  @override
  ConsumerState<TasbihHubScreen> createState() => _TasbihHubScreenState();
}

class _TasbihHubScreenState extends ConsumerState<TasbihHubScreen>
    with SingleTickerProviderStateMixin {
  static const String _soundPrefKey = 'tasbih_sound_profile_v1';
  static const String _autoFlowPrefKey = 'tasbih_auto_flow_v1';

  int _section = 0; // 0: Zikir Taşları, 1: Sesli Tesbihat, 2: 99 Esma
  TasbihCategory _selectedCategory = TasbihCategory.namazTesbihati;
  int _selectedNamazVakitIndex = 0; // 0: Sabah .. 4: Yatsı
  bool _isLongMode = false; // false: Kısa Tesbihat, true: Uzun Tesbihat
  bool _autoFlowEnabled = true;
  bool _filtersExpanded = false;
  bool _toolsExpanded = false;
  DhikrPreset _activePreset = kShortTesbihatSequence.first;
  BeadTextureStyle _texture = BeadTextureStyle.matteJade;
  TesbihSoundProfile _soundProfile = TesbihSoundProfile.woodKuka;
  int _tesbihatIndex = 0;
  String _esmaQuery = '';
  late final AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    Future<void>.microtask(_hydratePreferences);
  }

  Future<void> _hydratePreferences() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? savedSound = await db.getPreference(_soundPrefKey);
      final String? savedAuto = await db.getPreference(_autoFlowPrefKey);
      if (mounted) {
        setState(() {
          if (savedSound != null) {
            _soundProfile = TesbihSoundProfile.fromStorageKey(savedSound);
          }
          if (savedAuto != null) {
            _autoFlowEnabled = savedAuto != '0';
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleAutoFlow(bool value) async {
    HapticFeedback.selectionClick();
    setState(() => _autoFlowEnabled = value);
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_autoFlowPrefKey, value ? '1' : '0');
    } catch (_) {}
  }

  List<DhikrPreset> get _activeCategorySequence {
    return switch (_selectedCategory) {
      TasbihCategory.namazTesbihati =>
        _isLongMode ? kLongTesbihatPresets : kShortTesbihatSequence,
      TasbihCategory.sabahAksamEvrad => kEvradPresets,
      TasbihCategory.salavat => kSalavatPresets,
      TasbihCategory.istigfar => kIstigfarPresets,
      TasbihCategory.halDualari => kHalDualariPresets,
      TasbihCategory.esma || TasbihCategory.ozelZikirlerim =>
        kShortTesbihatSequence,
    };
  }

  Future<void> _selectSoundProfile(TesbihSoundProfile profile) async {
    HapticFeedback.selectionClick();
    setState(() => _soundProfile = profile);
    if (profile.assetPath != null) {
      PlatformContentAudioService.playTesbihAssetSound(profile.assetPath!);
    }
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_soundPrefKey, profile.storageKey);
    } catch (_) {}
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _slideBead() async {
    _slideController.forward(from: 0);
    final TasbihSession? active =
        ref.read(tasbihControllerProvider).activeSession;
    final int target = active?.targetCount ?? _activePreset.target;
    final int next = (active?.currentCount ?? 0) + 1;
    final bool hitTarget = target > 0 && next % target == 0;
    if (hitTarget) {
      HapticFeedback.mediumImpact();
      if (_soundProfile != TesbihSoundProfile.silent) {
        PlatformContentAudioService.playTesbihAssetSound(
          TesbihSoundProfile.targetChimeAsset,
        );
      }
    } else {
      HapticFeedback.lightImpact();
      if (_soundProfile.assetPath != null) {
        PlatformContentAudioService.playTesbihAssetSound(
          _soundProfile.assetPath!,
        );
      }
    }
    await ref.read(tasbihControllerProvider.notifier).increment();

    // Otomatik Akış açıkken hedef tamamlandığında sıradaki zikre akıcı geçiş yap.
    if (hitTarget && _autoFlowEnabled && mounted) {
      final List<DhikrPreset> seq = _activeCategorySequence;
      final int currentIdx = seq.indexWhere(
        (DhikrPreset p) => p.id == _activePreset.id,
      );
      if (currentIdx >= 0 && currentIdx + 1 < seq.length) {
        final DhikrPreset nextPreset = seq[currentIdx + 1];
        await _activatePreset(
          nextPreset,
          shortIndex: _selectedCategory == TasbihCategory.namazTesbihati &&
                  !_isLongMode
              ? currentIdx + 1
              : null,
        );
        await ref.read(tasbihControllerProvider.notifier).resetCurrent();
      }
    }
  }

  Future<void> _activatePreset(DhikrPreset preset, {int? shortIndex}) async {
    HapticFeedback.selectionClick();
    setState(() {
      _activePreset = preset;
      _section = 0;
    });
    final TasbihController ctrl = ref.read(tasbihControllerProvider.notifier);
    final TasbihState st = ref.read(tasbihControllerProvider);
    final TasbihSession? existing = st.sessions
        .cast<TasbihSession?>()
        .firstWhere(
          (TasbihSession? s) =>
              s != null &&
              s.title.toLowerCase() == preset.title.toLowerCase() &&
              s.targetCount == preset.target,
          orElse: () => null,
        );
    if (existing != null) {
      await ctrl.selectSession(existing.id);
    } else {
      await ctrl.createCustomSession(
        title: preset.title,
        targetCount: preset.target,
      );
    }
  }

  Future<void> _transferEsmaToBeads(EsmaItem esma) async {
    final TasbihController ctrl = ref.read(tasbihControllerProvider.notifier);
    await ctrl.createCustomSession(title: esma.turkish, targetCount: 99);
    if (!mounted) return;
    setState(() {
      _activePreset = DhikrPreset(
        id: 'esma_${esma.number}',
        title: esma.turkish,
        arabic: esma.arabic,
        reading: esma.turkish,
        meaning: esma.meaning,
        source: 'Esmâü’l-Hüsnâ #${esma.number}',
        target: 99,
      );
      _section = 0;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('${esma.turkish} Zikir Taşlarına aktarıldı'),
        ),
      );
  }

  void _openDhikrSelectorSheet(TasbihState state) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DhikrSelectorModal(
        state: state,
        onSelected: (TasbihSession s) {
          ref.read(tasbihControllerProvider.notifier).selectSession(s.id);
          setState(() {
            _activePreset = DhikrPreset(
              id: 'custom_${s.id}',
              title: s.title,
              arabic: _findArabicForTitle(s.title),
              reading: s.title,
              meaning: '',
              source: '',
              target: s.targetCount,
            );
          });
        },
        onCreated: (String title, int target) async {
          await ref
              .read(tasbihControllerProvider.notifier)
              .createCustomSession(title: title, targetCount: target);
          if (!mounted) return;
          setState(() {
            _activePreset = DhikrPreset(
              id: 'custom_new',
              title: title,
              arabic: _findArabicForTitle(title),
              reading: title,
              meaning: '',
              source: '',
              target: target,
            );
          });
        },
      ),
    );
  }

  String _findArabicForTitle(String title) {
    final String low = title.toLowerCase();
    for (final DhikrPreset p in <DhikrPreset>[
      ...kShortTesbihatSequence,
      ...kLongTesbihatPresets,
      ...kEvradPresets,
      ...kSalavatPresets,
      ...kIstigfarPresets,
      ...kHalDualariPresets,
    ]) {
      if (low.contains('sübhan') && p.id == 'short_subhanallah') return p.arabic;
      if (low.contains('elhamd') && p.id == 'short_elhamdulillah') return p.arabic;
      if (low.contains('ekber') && p.id == 'short_allahu_ekber') return p.arabic;
      if (p.title.toLowerCase() == low) return p.arabic;
    }
    return 'سُبْحَانَ اللّٰهِ وَبِحَمْدِهِ';
  }

  @override
  Widget build(BuildContext context) {
    final TasbihState tasbih = ref.watch(tasbihControllerProvider);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return AmbientGeometricBackdrop(
      child: Column(
        key: const ValueKey<String>('tasbih_hub_screen'),
        children: [
          // Üst 3 temiz mod: Zikir Taşları | Sesli Tesbihat | 99 Esma
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Container(
              key: const ValueKey<String>('tasbih_hub_segmented'),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.nightCard
                    : AppColors.cardSurface.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppShadows.softCard(brightness),
              ),
              child: Row(
                children: [
                  _TopModePill(
                    key: const ValueKey<String>('tasbih_tab_beads'),
                    label: l10n.t('tasbihTabBeads'),
                    selected: _section == 0,
                    onTap: () => setState(() => _section = 0),
                  ),
                  _TopModePill(
                    key: const ValueKey<String>('tasbih_tab_voice'),
                    label: 'Sesli Tesbihat',
                    selected: _section == 1,
                    onTap: () => setState(() => _section = 1),
                  ),
                  _TopModePill(
                    key: const ValueKey<String>('tasbih_tab_esma'),
                    label: '99 Esma',
                    selected: _section == 2,
                    onTap: () => setState(() => _section = 2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: switch (_section) {
              0 => _buildBeadsTab(context, theme, tasbih, l10n),
              1 => _buildVoiceTesbihatTab(context, theme, tasbih),
              _ => _buildEsmaTab(context, theme),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBeadsTab(
    BuildContext context,
    ThemeData theme,
    TasbihState state,
    AppL10n l10n,
  ) {
    final TasbihSession? active = state.activeSession;
    final TasbihController ctrl = ref.read(tasbihControllerProvider.notifier);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final int currentCount = active?.currentCount ?? 0;
    final int targetCount = active?.targetCount ?? _activePreset.target;
    final bool targetReached = targetCount > 0 && currentCount >= targetCount;
    final List<DhikrPreset> activeSeq = _activeCategorySequence;
    final int activeSeqIdx = activeSeq.indexWhere(
      (DhikrPreset p) => p.id == _activePreset.id,
    );
    final DhikrPreset? nextInSeq =
        (activeSeqIdx >= 0 && activeSeqIdx + 1 < activeSeq.length)
            ? activeSeq[activeSeqIdx + 1]
            : null;
    final String displayTitle = active?.title ?? _activePreset.title;
    final String displayArabic = _activePreset.title.toLowerCase() ==
            displayTitle.toLowerCase()
        ? _activePreset.arabic
        : _findArabicForTitle(displayTitle);

    final String activeSummarySubtitle =
        _selectedCategory == TasbihCategory.namazTesbihati
            ? '${kNamazTesbihatVakitleri[_selectedNamazVakitIndex]} · ${_isLongMode ? l10n.t('tasbihLongMode') : l10n.t('tasbihShortMode')}'
            : '${activeSeq.length} zikir';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
      children: [
        // 1) Derli toplu, açılır-kapanır Kategori & Vakit Seçici Kartı (üst yığılmayı sıfırlar!)
        AppStandardCard(
          key: const ValueKey<String>('tasbih_selector_summary_bar'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: const ValueKey<String>('tasbih_toggle_filters_btn'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _filtersExpanded = !_filtersExpanded);
                },
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.sagePrimary.withValues(
                          alpha: isDark ? 0.22 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _selectedCategory.icon,
                        size: 19,
                        color: AppColors.sagePrimary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t(_selectedCategory.l10nKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            activeSummarySubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.t('tasbihFilterToggle'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            _filtersExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _filtersExpanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              key: const ValueKey<String>(
                                'tasbih_categories_bar',
                              ),
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final TasbihCategory cat
                                    in TasbihCategory.values)
                                  AppPillChip(
                                    key: ValueKey<String>(
                                      'tasbih_cat_${cat.name}',
                                    ),
                                    label: l10n.t(cat.l10nKey),
                                    leadingIcon: cat.icon,
                                    selected: _selectedCategory == cat,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      if (cat == TasbihCategory.esma) {
                                        setState(() {
                                          _filtersExpanded = false;
                                          _section = 2;
                                        });
                                        return;
                                      }
                                      if (cat ==
                                          TasbihCategory.ozelZikirlerim) {
                                        setState(() {
                                          _selectedCategory = cat;
                                          _filtersExpanded = false;
                                        });
                                        _openDhikrSelectorSheet(state);
                                        return;
                                      }
                                      setState(() => _selectedCategory = cat);
                                      final List<DhikrPreset> seq =
                                          _activeCategorySequence;
                                      if (seq.isNotEmpty) {
                                        _activatePreset(
                                          seq.first,
                                          shortIndex: cat ==
                                                      TasbihCategory
                                                          .namazTesbihati &&
                                                  !_isLongMode
                                              ? 0
                                              : null,
                                        );
                                      }
                                    },
                                  ),
                              ],
                            ),
                            if (_selectedCategory ==
                                TasbihCategory.namazTesbihati) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 34,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: kNamazTesbihatVakitleri.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 6),
                                  itemBuilder: (_, int i) => AppPillChip(
                                    key: ValueKey<String>('tasbih_vakit_$i'),
                                    label: kNamazTesbihatVakitleri[i],
                                    selected: _selectedNamazVakitIndex == i,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(
                                        () => _selectedNamazVakitIndex = i,
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppPillChip(
                                      key: const ValueKey<String>(
                                        'tasbih_mode_short',
                                      ),
                                      label: l10n.t('tasbihShortMode'),
                                      selected: !_isLongMode,
                                      onTap: () {
                                        setState(() => _isLongMode = false);
                                        _activatePreset(
                                          kShortTesbihatSequence.first,
                                          shortIndex: 0,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: AppPillChip(
                                      key: const ValueKey<String>(
                                        'tasbih_mode_long',
                                      ),
                                      label: l10n.t('tasbihLongMode'),
                                      selected: _isLongMode,
                                      onTap: () {
                                        setState(() => _isLongMode = true);
                                        _activatePreset(
                                          kLongTesbihatPresets.first,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2) Aktif tesbihat akışı (tek satır sade adım seçici)
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: activeSeq.length,
            separatorBuilder: (_, _) => const SizedBox(width: 7),
            itemBuilder: (_, int i) {
              final DhikrPreset p = activeSeq[i];
              final bool isSelected = _activePreset.id == p.id;
              final String keyStr =
                  _selectedCategory == TasbihCategory.namazTesbihati
                      ? (_isLongMode
                          ? 'tasbih_long_${p.id}'
                          : 'tasbih_short_$i')
                      : 'tasbih_preset_${p.id}';
              final String label = p.subTag != null
                  ? '${p.subTag} · ${p.target}'
                  : '${p.target} ${p.title}';
              return AppPillChip(
                key: ValueKey<String>(keyStr),
                label: label,
                selected: isSelected,
                onTap: () => _activatePreset(
                  p,
                  shortIndex:
                      _selectedCategory == TasbihCategory.namazTesbihati &&
                              !_isLongMode
                          ? i
                          : null,
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        // 4) Aktif Zikir Canlı Nabız Vurgulu Kartı (Arapça + Okunuş + Anlam her çekmede parlar!)
        AnimatedBuilder(
          animation: _slideController,
          builder: (_, _) {
            final double pulse = math.sin(_slideController.value * math.pi);
            return Transform.scale(
              scale: 1.0 + 0.02 * pulse,
              child: AppStandardCard(
                key: const ValueKey<String>('tasbih_open_selector'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                borderRadius: 20,
                showCornerMotif: true,
                onTap: () => _openDhikrSelectorSheet(state),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppColors.sagePrimary.withValues(alpha: 0.10 * pulse),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _activePreset.subTag != null
                                  ? '${_activePreset.subTag} · $displayTitle'
                                  : displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.sagePrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSoftSurface
                                  : AppColors.lightSoftSurface,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.t('tasbihChangeBtn'),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 15,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        displayArabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.arabicFontFamily,
                          fontSize: 22,
                          height: 1.55,
                          fontWeight: FontWeight.w600,
                          color: Color.lerp(
                            isDark ? AppColors.mistWhite : AppColors.inkText,
                            AppColors.sagePrimary,
                            pulse * 0.72,
                          ),
                        ),
                      ),
                      if (_activePreset.reading.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          _activePreset.reading,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Color.lerp(
                              AppColors.sagePrimary,
                              AppColors.slateBluePrimary,
                              pulse * 0.5,
                            ),
                          ),
                        ),
                      ],
                      if (_activePreset.meaning.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _activePreset.meaning,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Color.lerp(
                              isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                              isDark ? AppColors.mistWhite : AppColors.inkText,
                              pulse * 0.65,
                            ),
                          ),
                        ),
                      ],
                      if (_activePreset.source.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _activePreset.source,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            color: (isDark
                                    ? AppColors.darkMutedText
                                    : AppColors.lightMutedText)
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        // Hedef tamamlanınca sıradaki zikir önerisi
        if (targetReached) ...[
          const SizedBox(height: 10),
          AppTactileScale(
            key: const ValueKey<String>('tasbih_next_suggestion_btn'),
            borderRadius: 16,
            onTap: nextInSeq != null
                ? () async {
                    await _activatePreset(
                      nextInSeq,
                      shortIndex:
                          _selectedCategory == TasbihCategory.namazTesbihati &&
                                  !_isLongMode
                              ? activeSeqIdx + 1
                              : null,
                    );
                    await ctrl.resetCurrent();
                  }
                : () => ctrl.resetCurrent(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.primaryGradient),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nextInSeq != null
                          ? '${l10n.t('tasbihNextSuggested')}: ${nextInSeq.target} ${nextInSeq.title}'
                          : l10n.t('tasbihTargetComplete'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),

        // 4) Kayan Dokunsal 3D Mat Tesbih Taşları Paneli
        _SlidingBeadsPanel(
          key: const ValueKey<String>('sliding_beads_panel'),
          title: displayTitle,
          currentCount: currentCount,
          targetCount: targetCount,
          totalCount: active?.totalCount ?? 0,
          texture: _texture,
          slideAnimation: _slideController,
          onTapOrSwipe: _slideBead,
          onReset: () => ctrl.resetCurrent(),
        ),

        const SizedBox(height: 12),

        // 5) Çerçevesiz Kontrol Şeridi (Taş Dokusu · Hedef 33/66/99 · Ses)
        AppStandardCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 20,
          child: Column(
            children: [
              Row(
                children: [
                  Text('Taş:', style: theme.textTheme.labelMedium),
                  const SizedBox(width: 8),
                  for (final BeadTextureStyle style in BeadTextureStyle.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Tooltip(
                        message: style.label,
                        child: GestureDetector(
                          key: ValueKey<String>('bead_texture_${style.name}'),
                          onTap: () => setState(() => _texture = style),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: _texture == style ? 28 : 22,
                            height: _texture == style ? 28 : 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.35, -0.35),
                                colors: <Color>[
                                  style.highlightColor,
                                  style.baseColor,
                                ],
                              ),
                              boxShadow: _texture == style
                                  ? <BoxShadow>[
                                      BoxShadow(
                                        color: style.highlightColor
                                            .withValues(alpha: 0.48),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: _texture == style
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  Icon(
                    _soundProfile == TesbihSoundProfile.silent
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    size: 16,
                    color: _soundProfile == TesbihSoundProfile.silent
                        ? (isDark
                            ? AppColors.darkMutedText
                            : AppColors.lightMutedText)
                        : AppColors.sagePrimary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Sade açılır-kapanır Ses & Hedef ayar başlığı
              InkWell(
                key: const ValueKey<String>('tasbih_toggle_tools_btn'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _toolsExpanded = !_toolsExpanded);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        _soundProfile.icon,
                        size: 16,
                        color: AppColors.sagePrimary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${l10n.t('tasbihToolsToggle')} · ${l10n.t(_soundProfile.l10nKey)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        _toolsExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _toolsExpanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          // Otomatik Akış anahtarı
                          Row(
                            children: [
                              const Icon(
                                Icons.auto_mode_rounded,
                                size: 17,
                                color: AppColors.sagePrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.t('tasbihAutoFlowLabel'),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Switch.adaptive(
                                key: const ValueKey<String>(
                                  'tasbih_auto_flow_switch',
                                ),
                                value: _autoFlowEnabled,
                                onChanged: _toggleAutoFlow,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // 4 Ses Profili Seçicisi
                          Wrap(
                            key: const ValueKey<String>(
                              'tasbih_sound_profile_row',
                            ),
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.start,
                            children: [
                              for (final TesbihSoundProfile p
                                  in TesbihSoundProfile.values)
                                AppPillChip(
                                  key: ValueKey<String>(
                                    'tasbih_sound_${p.storageKey}',
                                  ),
                                  label: l10n.t(p.l10nKey),
                                  leadingIcon: p.icon,
                                  selected: _soundProfile == p,
                                  onTap: () => _selectSoundProfile(p),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Text('Hedef:', style: theme.textTheme.labelMedium),
                              const SizedBox(width: 10),
                              for (final int target
                                  in const <int>[33, 66, 99]) ...[
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      if (active != null) {
                                        ctrl.createCustomSession(
                                          title: active.title,
                                          targetCount: target,
                                        );
                                      }
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: (active?.targetCount ?? 33) ==
                                                target
                                            ? const LinearGradient(
                                                colors:
                                                    AppColors.primaryGradient,
                                              )
                                            : null,
                                        color: (active?.targetCount ?? 33) ==
                                                target
                                            ? null
                                            : (isDark
                                                ? AppColors.darkSoftSurface
                                                : AppColors.lightSoftSurface),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '$target',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: (active?.targetCount ?? 33) ==
                                                  target
                                              ? Colors.white
                                              : (isDark
                                                  ? AppColors.mistWhite
                                                  : AppColors.inkText),
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (target != 99) const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${l10n.t('tasbihSwipeHint')} · ${_texture.label}',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color:
                isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
          ),
        ),
      ],
    );
  }

  /// Sesli Tesbihat (üst oynatıcı + alt sabit kayan 3D taşlar).
  Widget _buildVoiceTesbihatTab(
    BuildContext context,
    ThemeData theme,
    TasbihState state,
  ) {
    final AudioPlayerState audio = ref.watch(audioPlayerControllerProvider);
    final _TesbihatStep currentStep = _kVoiceTesbihatSteps[_tesbihatIndex];
    final String contentId = 'voice_tesbihat_$_tesbihatIndex';
    final bool isPlaying = audio.isPlaying(contentId);
    final TasbihSession? active = state.activeSession;
    final bool isDark = theme.brightness == Brightness.dark;

    return Padding(
      key: const ValueKey<String>('voice_tesbihat_split_view'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              for (int i = 0; i < _kVoiceTesbihatSteps.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tesbihatIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _tesbihatIndex
                            ? AppColors.sagePrimary
                            : AppColors.sagePrimary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
                if (i < _kVoiceTesbihatSteps.length - 1)
                  const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AppStandardCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey<String>(
                          'voice_tesbihat_play_button',
                        ),
                        onPressed: () => ref
                            .read(audioPlayerControllerProvider.notifier)
                            .togglePlay(
                              contentId: contentId,
                              audioAsset: currentStep.audioAsset,
                              fallbackText: '',
                              title: currentStep.title,
                              subtitle: currentStep.credit,
                              sourceTag: 'tesbihat',
                            ),
                        icon: Icon(
                          isPlaying
                              ? Icons.stop_circle_rounded
                              : Icons.play_circle_filled_rounded,
                          size: 36,
                          color: AppColors.sagePrimary,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_tesbihatIndex + 1}/${_kVoiceTesbihatSteps.length} · ${currentStep.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            Text(
                              currentStep.credit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.sagePrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _tesbihatIndex = (_tesbihatIndex -
                                  1 +
                                  _kVoiceTesbihatSteps.length) %
                              _kVoiceTesbihatSteps.length;
                        }),
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _tesbihatIndex = (_tesbihatIndex + 1) %
                              _kVoiceTesbihatSteps.length;
                        }),
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSoftSurface
                                  : AppColors.lightSoftSurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              currentStep.arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: AppTheme.arabicFontFamily,
                                fontSize: 22,
                                height: 1.65,
                                color: isDark
                                    ? AppColors.mistWhite
                                    : AppColors.inkText,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            currentStep.reading,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _SlidingBeadsPanel(
            key: const ValueKey<String>('voice_tesbihat_sliding_beads'),
            title: currentStep.title,
            currentCount: active?.currentCount ?? 0,
            targetCount: currentStep.target,
            totalCount: active?.totalCount ?? 0,
            texture: _texture,
            slideAnimation: _slideController,
            compact: true,
            onTapOrSwipe: _slideBead,
            onReset: () =>
                ref.read(tasbihControllerProvider.notifier).resetCurrent(),
          ),
        ],
      ),
    );
  }

  Widget _buildEsmaTab(BuildContext context, ThemeData theme) {
    final bool isDark = theme.brightness == Brightness.dark;
    final String q =
        _esmaQuery.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().trim();
    final List<EsmaItem> items = q.isEmpty
        ? kEsmaulHusna99
        : kEsmaulHusna99
            .where(
              (EsmaItem e) =>
                  e.turkish
                      .replaceAll('İ', 'i')
                      .replaceAll('I', 'ı')
                      .toLowerCase()
                      .contains(q) ||
                  e.meaning.toLowerCase().contains(q) ||
                  e.number.toString() == q,
            )
            .toList();

    return Column(
      key: const ValueKey<String>('esma_list_tab'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color:
                  isDark ? AppColors.nightCard : AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppShadows.softCard(theme.brightness),
            ),
            child: TextField(
              onChanged: (String v) => setState(() => _esmaQuery = v),
              decoration: const InputDecoration(
                isDense: true,
                hintText: '99 Esma içinde ara (ör. Rahmân, Vedûd)...',
                prefixIcon: Icon(Icons.search_rounded, size: 19),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, int i) {
              final EsmaItem esma = items[i];
              return AppStandardCard(
                key: ValueKey<String>('esma_item_${esma.number}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                borderRadius: 18,
                onTap: () => _transferEsmaToBeads(esma),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor:
                          AppColors.sagePrimary.withValues(alpha: 0.16),
                      child: Text(
                        '${esma.number}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.sagePrimary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  esma.turkish,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                esma.arabic,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontFamily: AppTheme.arabicFontFamily,
                                  fontSize: 20,
                                  color: AppColors.sagePrimary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            esma.meaning,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey<String>('esma_transfer_${esma.number}'),
                      tooltip: 'Zikir Taşlarına Aktar',
                      icon: const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.sagePrimary,
                      ),
                      onPressed: () => _transferEsmaToBeads(esma),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TopModePill extends StatelessWidget {
  const _TopModePill({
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
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(colors: AppColors.primaryGradient)
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : (isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DhikrSelectorModal extends StatefulWidget {
  const _DhikrSelectorModal({
    required this.state,
    required this.onSelected,
    required this.onCreated,
  });

  final TasbihState state;
  final ValueChanged<TasbihSession> onSelected;
  final Future<void> Function(String title, int target) onCreated;

  @override
  State<_DhikrSelectorModal> createState() => _DhikrSelectorModalState();
}

class _DhikrSelectorModalState extends State<_DhikrSelectorModal> {
  final TextEditingController _customCtrl = TextEditingController();
  int _customTarget = 33;

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Zikir Seç veya Ekle',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: widget.state.sessions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, int i) {
                final TasbihSession s = widget.state.sessions[i];
                final bool selected = widget.state.activeSession?.id == s.id;
                return Material(
                  color: selected
                      ? AppColors.sagePrimary.withValues(alpha: 0.16)
                      : (isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.lightSoftSurface),
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.grain_rounded,
                      color: AppColors.sagePrimary,
                    ),
                    title: Text(s.title, style: theme.textTheme.titleSmall),
                    subtitle: Text(
                      '${s.currentCount} / ${s.targetCount} · Toplam ${s.totalCount}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    onTap: () {
                      widget.onSelected(s);
                      Navigator.of(context).pop();
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSoftSurface
                        : AppColors.lightSoftSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _customCtrl,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Yeni zikir adı (ör. Estağfirullah)',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _customTarget,
                underline: const SizedBox.shrink(),
                items: const <int>[33, 66, 99, 100]
                    .map(
                      (int v) => DropdownMenuItem<int>(
                        value: v,
                        child: Text('$v'),
                      ),
                    )
                    .toList(),
                onChanged: (int? v) {
                  if (v != null) setState(() => _customTarget = v);
                },
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sagePrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(52, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () async {
                  final String t = _customCtrl.text.trim();
                  if (t.isEmpty) return;
                  await widget.onCreated(t, _customTarget);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Ekle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SlidingBeadsPanel extends StatelessWidget {
  const _SlidingBeadsPanel({
    super.key,
    required this.title,
    required this.currentCount,
    required this.targetCount,
    required this.totalCount,
    required this.texture,
    required this.slideAnimation,
    required this.onTapOrSwipe,
    required this.onReset,
    this.compact = false,
  });

  final String title;
  final int currentCount;
  final int targetCount;
  final int totalCount;
  final BeadTextureStyle texture;
  final Animation<double> slideAnimation;
  final VoidCallback onTapOrSwipe;
  final VoidCallback onReset;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final bool isMilestone = currentCount > 0 &&
        (currentCount % 33 == 0 || currentCount == targetCount);
    final double ratio = targetCount > 0
        ? (currentCount % targetCount == 0 && currentCount > 0
            ? 1.0
            : (currentCount % targetCount) / targetCount)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isMilestone
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.sagePrimary.withValues(alpha: 0.24),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : AppShadows.elevatedCard(theme.brightness),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTapOrSwipe,
        onHorizontalDragEnd: (_) => onTapOrSwipe(),
        onVerticalDragEnd: (_) => onTapOrSwipe(),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Hedef $targetCount · Toplam $totalCount',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFeatures: AppTheme.tabularFigures,
                            color: isDark
                                ? AppColors.darkMutedText
                                : AppColors.lightMutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: slideAnimation,
                    builder: (_, Widget? child) {
                      final double pop =
                          1.0 + 0.12 * math.sin(slideAnimation.value * math.pi);
                      return Transform.scale(scale: pop, child: child);
                    },
                    child: Text(
                      '$currentCount',
                      key: const ValueKey<String>('beads_current_count'),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 26 : 36,
                        color: isMilestone
                            ? AppColors.sagePrimary
                            : (isDark
                                ? AppColors.mistWhite
                                : AppColors.slateBluePrimary),
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Sıfırla',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    onPressed: onReset,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 5,
                  color: AppColors.sagePrimary,
                  backgroundColor: isDark
                      ? AppColors.darkSoftSurface
                      : AppColors.lightSoftSurface,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: compact ? 88 : 132,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (BuildContext ctx, BoxConstraints constraints) {
                    final double w = constraints.maxWidth;
                    final double h = compact ? 88.0 : 132.0;
                    final Color cordColor = isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText;
                    return AnimatedBuilder(
                      animation: slideAnimation,
                      builder: (_, _) {
                        final double slideProgress = Curves.easeOutCubic
                            .transform(slideAnimation.value);
                        const int beadCount = 7;
                        final List<Widget> beadWidgets = <Widget>[
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _CurvedCordPainter(
                                cordColor: cordColor,
                              ),
                            ),
                          ),
                        ];
                        for (int i = 0; i < beadCount; i++) {
                          final double baseT = (i + 0.5) / beadCount;
                          final double shift = slideProgress * (1.0 / beadCount);
                          final double t =
                              (baseT + shift * 0.78).clamp(0.06, 0.94);
                          final double u = 1.0 - t;
                          final double x = u * u * 14 +
                              2 * u * t * (w * 0.5) +
                              t * t * (w - 14);
                          final double y = u * u * (h * 0.72) +
                              2 * u * t * (h * 0.14) +
                              t * t * (h * 0.72);
                          final bool isCenter = i == 3;
                          final bool isDurak = (isCenter && isMilestone) ||
                              ((currentCount + i) % 33 == 0 &&
                                  (currentCount + i) > 0);
                          final double baseRadius = compact ? 15.0 : 19.0;
                          final double radius = isDurak
                              ? baseRadius + 4.5
                              : (isCenter
                                  ? baseRadius +
                                      2.5 +
                                      1.5 * math.sin(slideProgress * math.pi)
                                  : baseRadius - 2.2);
                          final double dim = radius * 2.18;
                          beadWidgets.add(
                            Positioned(
                              left: x - dim / 2,
                              top: y - dim / 2,
                              width: dim,
                              height: dim,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  if (isDurak)
                                    Container(
                                      width: dim * 1.18,
                                      height: dim * 1.18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.sagePrimary
                                            .withValues(alpha: 0.22),
                                      ),
                                    ),
                                  Transform.translate(
                                    offset: const Offset(0, 4.0),
                                    child: Container(
                                      width: radius * 1.65,
                                      height: radius * 1.65,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: <BoxShadow>[
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.22),
                                            blurRadius: 7,
                                            spreadRadius: 0.5,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Safe3DAsset(
                                    key: i == 3
                                        ? const ValueKey<String>(
                                            'tasbih_3d_center_bead',
                                          )
                                        : null,
                                    assetPath: texture.assetPath,
                                    width: dim,
                                    height: dim,
                                    excludeFromSemantics: true,
                                    fallbackBuilder: (_) => DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          center: const Alignment(-0.35, -0.35),
                                          radius: 0.90,
                                          colors: isDurak
                                              ? const <Color>[
                                                  Color(0xFF83C5BB),
                                                  AppColors.slateBluePrimary,
                                                ]
                                              : <Color>[
                                                  texture.highlightColor,
                                                  texture.baseColor,
                                                ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return Stack(
                          clipBehavior: Clip.none,
                          children: beadWidgets,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurvedCordPainter extends CustomPainter {
  const _CurvedCordPainter({required this.cordColor});

  final Color cordColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path stringPath = Path()
      ..moveTo(14, h * 0.72)
      ..quadraticBezierTo(w * 0.5, h * 0.14, w - 14, h * 0.72);
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = cordColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedCordPainter oldDelegate) {
    return oldDelegate.cordColor != cordColor;
  }
}
