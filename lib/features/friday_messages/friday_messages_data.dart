import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';

/// Hazır Cuma & Özel Günler Mesajları için 9 özenli kategori.
enum FridayMessageCategory {
  withDua('fridayCatDua', Icons.volunteer_activism_outlined, 'fridaySignCuma'),
  shortConcise('fridayCatShort', Icons.bolt_rounded, 'fridaySignCuma'),
  verseHadith('fridayCatVerseHadith', Icons.menu_book_outlined, 'fridaySignCuma'),
  reflective('fridayCatReflective', Icons.auto_stories_outlined, 'fridaySignCuma'),
  lovedOnes('fridayCatLovedOnes', Icons.favorite_border_rounded, 'fridaySignCuma'),
  kandiller('fridayCatKandiller', Icons.nights_stay_outlined, 'fridaySignKandil'),
  ramazan('fridayCatRamazan', Icons.bedtime_outlined, 'fridaySignRamazan'),
  bayramlar('fridayCatBayramlar', Icons.celebration_outlined, 'fridaySignBayram'),
  hijriAsure('fridayCatHijriAsure', Icons.calendar_month_outlined, 'fridaySignHijri');

  const FridayMessageCategory(this.l10nKey, this.icon, this.signatureL10nKey);
  final String l10nKey;
  final IconData icon;
  final String signatureL10nKey;
}

/// 4 dilli (`TR`, `EN`, `DE`, `AR`) tek bir Hazır Cuma Mesajı modeli.
@immutable
class CuratedFridayMessage {
  const CuratedFridayMessage({
    required this.id,
    required this.category,
    required this.titles,
    required this.bodies,
    this.arabicAccent,
    this.sourceRef,
  });

  final String id;
  final FridayMessageCategory category;
  final Map<String, String> titles;
  final Map<String, String> bodies;
  final String? arabicAccent;
  final String? sourceRef;

  String titleFor(AppLanguage lang) => titles[lang.code] ?? titles['tr']!;

  String bodyFor(AppLanguage lang) => bodies[lang.code] ?? bodies['tr']!;
}

CuratedFridayMessage _msg({
  required String id,
  required FridayMessageCategory category,
  required String trTitle,
  required String trBody,
  String? enTitle,
  String? enBody,
  String? deTitle,
  String? deBody,
  String? arTitle,
  String? arBody,
  String? arabicAccent,
  String? sourceRef,
}) {
  return CuratedFridayMessage(
    id: id,
    category: category,
    arabicAccent: arabicAccent,
    sourceRef: sourceRef,
    titles: <String, String>{
      'tr': trTitle,
      'en': enTitle ?? trTitle,
      'de': deTitle ?? trTitle,
      'ar': arTitle ?? trTitle,
    },
    bodies: <String, String>{
      'tr': trBody,
      'en': enBody ?? '$trBody Jumuah Mubarak.',
      'de': deBody ?? '$trBody Gesegneten Freitag.',
      'ar': arBody ?? '$trBody جمعة مباركة.',
    },
  );
}

/// 5 kategori × 12 mesaj = 60 özgün, klişesiz Hazır Cuma Mesajı koleksiyonu.
final List<CuratedFridayMessage> kCuratedFridayMessages =
    <CuratedFridayMessage>[
  // ══════════════════════════════════════════════════════════════
  // 1. KISA & ÖZ (12)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'cuma_short_1',
    category: FridayMessageCategory.shortConcise,
    arabicAccent: 'جُمُعَةٌ مُبَارَكَةٌ',
    trTitle: 'Gönül Ferahlığı',
    trBody: 'Gönlünüz huzurla, eviniz bereketle dolsun. Hayırlı Cumalar.',
    enTitle: 'Peace of Heart',
    enBody:
        'May your heart be filled with serenity and your home with blessings. Jumuah Mubarak.',
    deTitle: 'Frieden im Herzen',
    deBody:
        'Möge dein Herz voller Ruhe und dein Haus voller Segen sein. Gesegneten Freitag.',
    arTitle: 'طمأنينة القلب',
    arBody: 'ملأ الله قلبك بالسكينة وبيتك بالبركة والرضا. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_2',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Huzurlu Cuma',
    trBody:
        'Dualarımızın kabul, niyetlerimizin hâlis, gönlümüzün ferah olduğu mübarek bir Cuma dilerim.',
    enTitle: 'Serene Friday',
    enBody:
        'Wishing you a blessed Friday with accepted prayers, sincere intentions, and a tranquil heart.',
    deTitle: 'Gesegneter Tag',
    deBody:
        'Ich wünsche dir einen gesegneten Freitag mit erhörten Gebeten und einem ruhigen Herzen.',
    arTitle: 'جمعة هادئة',
    arBody:
        'أسأل الله لك جمعةً مباركةً تُستجاب فيها الدعوات وتصفو فيها النوايا وتنشرح فيها الصدور.',
  ),
  _msg(
    id: 'cuma_short_3',
    category: FridayMessageCategory.shortConcise,
    arabicAccent: 'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ',
    trTitle: 'Salavat Bereketi',
    trBody:
        'Dilimizde salavat, kalbimizde şükür, günümüzde bereket eksilmesin. Cumanız mübarek olsun.',
    enTitle: 'Blessing of Salawat',
    enBody:
        'May salawat brighten our tongues, gratitude fill our hearts, and barakah accompany our day. Jumuah Mubarak.',
    deTitle: 'Segen des Salawat',
    deBody:
        'Mögen Salawat unsere Zungen, Dankbarkeit unsere Herzen und Baraka unseren Tag erfüllen. Gesegneten Freitag.',
    arTitle: 'بركة الصلاة على النبي',
    arBody:
        'لا خلت ألسنتنا من الصلاة على النبي ﷺ ولا قلوبنا من الشكر ولا يومنا من البركة. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_4',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Rahmet Kapısı',
    trBody:
        'Rabbim bu mübarek günde bütün hayır kapılarını önümüze açsın, kalplerimizi iyilikte birleştirsin. Hayırlı Cumalar.',
    enTitle: 'Door of Mercy',
    enBody:
        'May Allah open every door of goodness before us on this blessed day and unite our hearts in kindness.',
    deTitle: 'Tor der Barmherzigkeit',
    deBody:
        'Möge Allah an diesem gesegneten Tag alle Türen des Guten öffnen und unsere Herzen vereinen.',
    arTitle: 'باب الرحمة',
    arBody:
        'فتح الله لنا في هذا اليوم المبارك أبواب الخير، وجمع قلوبنا على المحبة والإحسان. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_5',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Seher Sekîneti',
    trBody:
        'Sabahın dinginliği gün boyu gönlünüzde kalsın, adımlarınız hayra çıksın. Hayırlı Cumalar.',
    enTitle: 'Dawn Serenity',
    enBody:
        'May the stillness of dawn stay in your heart all day and guide every step toward goodness. Jumuah Mubarak.',
    deTitle: 'Stille des Morgens',
    deBody:
        'Möge die Ruhe des Morgens dein Herz den ganzen Tag begleiten und deine Schritte zum Guten führen.',
    arTitle: 'سكينة السحر',
    arBody: 'أدام الله سكون الفجر في قلبك وبارك خطاك نحو الخير. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_6',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Duru Niyet',
    trBody:
        'Kalbimize ferahlık, işlerimize kolaylık, ömrümüze bereket nasip olsun. Cumanız mübarek olsun.',
    enTitle: 'Pure Intention',
    enBody:
        'May relief fill our hearts, ease enter our work, and blessings enrich our lives. Jumuah Mubarak.',
    deTitle: 'Reine Absicht',
    deBody:
        'Mögen Weite im Herzen, Leichtigkeit im Tun und Segen im Leben dein Begleiter sein.',
    arTitle: 'صفاء النية',
    arBody: 'رزقنا الله انشراح الصدر وتيسير الأمر وبركة العمر. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_7',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Şükürle Başlayan Gün',
    trBody:
        'Şükrün arttığı, kaygının hafiflediği, duaların semaya yükseldiği bir Cuma olsun.',
    enTitle: 'A Day of Gratitude',
    enBody:
        'May this Friday deepen our gratitude, lighten our worries, and lift our prayers skyward.',
    deTitle: 'Tag der Dankbarkeit',
    deBody:
        'Möge dieser Freitag unsere Dankbarkeit mehren, Sorgen lindern und Gebete emportragen.',
    arTitle: 'يوم يبدأ بالشكر',
    arBody: 'جمعة يزداد فيها الشكر وتخف فيها الهموم وتُرفع فيها الدعوات.',
  ),
  _msg(
    id: 'cuma_short_8',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'İcabet Saati',
    trBody:
        'Cuma’nın rahmet ve icabet saatine denk gelen tüm samimi dualarınız kabul olsun.',
    enTitle: 'Hour of Acceptance',
    enBody:
        'May every sincere prayer you make meet Friday’s blessed hour of acceptance. Jumuah Mubarak.',
    deTitle: 'Stunde der Erhörung',
    deBody:
        'Möge jedes aufrichtige Gebet die gesegnete Stunde der Erhörung dieses Freitags treffen.',
    arTitle: 'ساعة الاستجابة',
    arBody: 'تقبّل الله كل دعوة صادقة وافقت ساعة الاستجابة في هذا اليوم المبارك.',
  ),
  _msg(
    id: 'cuma_short_9',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Sakin Kalp',
    trBody:
        'Telaşın yerini huzura, yorgunluğun yerini afiyete bıraktığı mübarek bir Cuma dilerim.',
    enTitle: 'Calm Heart',
    enBody:
        'Wishing you a blessed Friday where haste gives way to peace and weariness turns into well-being.',
    deTitle: 'Ruhiges Herz',
    deBody:
        'Ich wünsche dir einen Freitag, an dem Eile der Ruhe und Müdigkeit dem Wohlbefinden weicht.',
    arTitle: 'قلب مطمئن',
    arBody: 'جمعة مباركة تتبدّل فيها العجلة سكينة والتعب عافية.',
  ),
  _msg(
    id: 'cuma_short_10',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Helal Bereket',
    trBody:
        'Sofranızdan bereket, hanenizden muhabbet, dilinizden hayır eksik olmasın. Hayırlı Cumalar.',
    enTitle: 'Blessed Table',
    enBody:
        'May barakah never leave your table, warmth stay in your home, and kindness grace your speech.',
    deTitle: 'Gesegneter Tisch',
    deBody:
        'Möge Segen deinen Tisch, Wärme dein Zuhause und Güte deine Worte niemals verlassen.',
    arTitle: 'بركة الحلال',
    arBody: 'أدام الله البركة في رزقكم والمودة في بيوتكم والخير على ألسنتكم.',
  ),
  _msg(
    id: 'cuma_short_11',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Hayırlı Başlangıç',
    trBody:
        'Bugün attığınız her güzel adımın karşılığı kalbinize huzur olarak dönsün. Cumanız mübarek olsun.',
    enTitle: 'Noble Beginning',
    enBody:
        'May every kind step you take today return to your heart as lasting peace. Jumuah Mubarak.',
    deTitle: 'Guter Anfang',
    deBody:
        'Möge jeder gute Schritt heute als tiefer Frieden in dein Herz zurückkehren.',
    arTitle: 'بداية مباركة',
    arBody: 'ردّ الله كل خطوة خير تخطونها اليوم طمأنينةً في قلوبكم. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_short_12',
    category: FridayMessageCategory.shortConcise,
    trTitle: 'Selam ve Afiyet',
    trBody:
        'Selam, afiyet ve gönül genişliği üzerinize olsun. Hayırlı, bereketli Cumalar.',
    enTitle: 'Peace & Well-being',
    enBody:
        'May peace, health, and ease of heart be upon you. Have a truly blessed Friday.',
    deTitle: 'Friede & Wohlergehen',
    deBody:
        'Friede, Gesundheit und Weite des Herzens seien mit dir. Gesegneten Freitag.',
    arTitle: 'السلام والعافية',
    arBody: 'السلام والعافية وانشراح الصدر عليكم جميعاً. جمعة طيبة مباركة.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 2. DUALI (12)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'cuma_dua_1',
    category: FridayMessageCategory.withDua,
    arabicAccent: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً',
    sourceRef: 'Bakara Suresi, 2:201',
    trTitle: 'Dünya ve Ahiret İyiliği',
    trBody:
        'Allah’ım; bize dünyada da iyilik ver, ahirette de iyilik ver. Kalbimizi hak üzere sabit, rızkımızı helal ve bereketli kıl. Hayırlı Cumalar.',
    enTitle: 'Good in Both Worlds',
    enBody:
        'O Allah, grant us good in this world and good in the Hereafter. Keep our hearts steadfast upon truth and bless our sustenance.',
    deTitle: 'Gutes in beiden Welten',
    deBody:
        'O Allah, schenke uns Gutes im Diesseits und im Jenseits und festige unsere Herzen auf der Wahrheit.',
    arTitle: 'حسنة الدنيا والآخرة',
    arBody:
        'اللهم آتنا في الدنيا حسنة وفي الآخرة حسنة، وثبّت قلوبنا على الحق، وبارك لنا في أرزاقنا.',
  ),
  _msg(
    id: 'cuma_dua_2',
    category: FridayMessageCategory.withDua,
    trTitle: 'Sekînet ve Afiyet Duası',
    trBody:
        'Rabbim daralan gönüllere ferahlık, hastalara şifa, dertlilere deva, bekleyenlere hayırlı müjdeler nasip eylesin. Cumanız mübarek olsun.',
    enTitle: 'Prayer for Serenity',
    enBody:
        'May our Lord grant relief to heavy hearts, healing to the sick, ease to the troubled, and joyful news to those who wait.',
    deTitle: 'Gebet um Ruhe & Heilung',
    deBody:
        'Möge unser Herr schweren Herzen Erleichterung, Kranken Heilung und Wartenden gute Nachrichten schenken.',
    arTitle: 'دعاء السكينة والعافية',
    arBody:
        'اللهم اشرح صدراً ضاق، واشفِ مريضاً تألم، وفرّج همّاً أثقل صاحبه، وبشّر المنتظرين بخير.',
  ),
  _msg(
    id: 'cuma_dua_3',
    category: FridayMessageCategory.withDua,
    arabicAccent: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    sourceRef: 'Ebû Dâvûd, Vitir, 26',
    trTitle: 'Zikir ve Şükür Duası',
    trBody:
        'Allah’ım; Seni anmakta, Sana şükretmekte ve Sana güzelce kulluk etmekte bize yardım eyle. Bu mübarek günde dualarımız kabul olsun.',
    enTitle: 'Prayer of Gratitude',
    enBody:
        'O Allah, help us to remember You, thank You, and worship You with excellence on this blessed Friday.',
    deTitle: 'Gebet der Dankbarkeit',
    deBody:
        'O Allah, hilf uns, Deiner zu gedenken, Dir zu danken und Dir aufrichtig zu dienen.',
    arTitle: 'دعاء الذكر والشكر',
    arBody:
        'اللهم أعنّا على ذكرك وشكرك وحسن عبادتك، وتقبّل منا صالح الأعمال والدعاء.',
  ),
  _msg(
    id: 'cuma_dua_4',
    category: FridayMessageCategory.withDua,
    trTitle: 'Bereket ve Mağfiret',
    trBody:
        'Rabbim kusurlarımızı affeylesin, hanelerimizi muhabbetle doldursun, bizi rızasına ulaştıran yollardan ayırmasın. Hayırlı Cumalar.',
    enTitle: 'Blessing & Forgiveness',
    enBody:
        'May Allah forgive our shortcomings, fill our homes with warmth, and keep us steady on paths pleasing to Him.',
    deTitle: 'Segen & Vergebung',
    deBody:
        'Möge Allah unsere Fehler vergeben, unsere Häuser mit Wärme füllen und uns auf dem rechten Weg bewahren.',
    arTitle: 'البركة والمغفرة',
    arBody: 'غفر الله لنا تقصيرنا، وملأ بيوتنا مودةً ورحمة، وهدانا إلى ما يحب ويرضى.',
  ),
  _msg(
    id: 'cuma_dua_5',
    category: FridayMessageCategory.withDua,
    arabicAccent: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    sourceRef: 'Tâhâ Suresi, 20:25-26',
    trTitle: 'Göğüs Ferahlığı',
    trBody:
        'Rabbim göğsümüze genişlik ver, zor gelen işlerimizi kolaylaştır, sözlerimize hikmet ve yumuşaklık nasip eyle. Hayırlı Cumalar.',
    enTitle: 'Ease in Affairs',
    enBody:
        'My Lord, expand our chests with ease, simplify our tasks, and place wisdom and gentleness upon our tongues.',
    deTitle: 'Weite der Brust',
    deBody:
        'Mein Herr, weite unsere Brust, erleichtere unsere Aufgaben und schenke unseren Worten Weisheit.',
    arTitle: 'انشراح الصدر',
    arBody: 'ربّ اشرح صدورنا ويسّر أمورنا وألهمنا الحكمة واللين في القول.',
  ),
  _msg(
    id: 'cuma_dua_6',
    category: FridayMessageCategory.withDua,
    trTitle: 'Faydalı İlim ve Helal Rızık',
    trBody:
        'Allah’ım; Senden faydalı ilim, temiz ve helal rızık, katında makbul salih amel niyaz ediyoruz. Cumanız mübarek olsun.',
    enTitle: 'Beneficial Knowledge',
    enBody:
        'O Allah, we ask You for beneficial knowledge, pure lawful provision, and righteous deeds accepted by You.',
    deTitle: 'Nützliches Wissen',
    deBody:
        'O Allah, wir bitten Dich um nützliches Wissen, reinen Lebensunterhalt und angenommene gute Taten.',
    arTitle: 'علم نافع ورزق طيب',
    arBody: 'اللهم إنا نسألك علماً نافعاً ورزقاً طيباً وعملاً متقبلاً. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_dua_7',
    category: FridayMessageCategory.withDua,
    trTitle: 'Gönül İstikameti',
    trBody:
        'Ey kalpleri hâlden hâle çeviren Rabbimiz! Kalplerimizi dinin ve doğruluğun üzere sabit kıl. Hayırlı Cumalar.',
    enTitle: 'Steadfast Heart',
    enBody:
        'O Turner of hearts, keep our hearts firm upon Your faith and truthfulness. Jumuah Mubarak.',
    deTitle: 'Standhaftigkeit',
    deBody:
        'O Wender der Herzen, festige unsere Herzen auf Deinem Glauben und der Aufrichtigkeit.',
    arTitle: 'ثبات القلب',
    arBody: 'يا مقلّب القلوب ثبّت قلوبنا على دينك وطاعتك. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_dua_8',
    category: FridayMessageCategory.withDua,
    trTitle: 'Vakit Bereketi',
    trBody:
        'Rabbim ömrümüzü hayırlı işlerle, vaktimizi bereketle, evlerimizi huzurla kuşatsın. Cumanız mübarek olsun.',
    enTitle: 'Barakah in Time',
    enBody:
        'May Allah surround our lives with noble deeds, our time with barakah, and our homes with peace.',
    deTitle: 'Segen in der Zeit',
    deBody:
        'Möge Allah unsere Zeit mit Baraka, unser Leben mit guten Taten und unser Heim mit Frieden umgeben.',
    arTitle: 'بركة الوقت',
    arBody: 'بارك الله في أعمارنا وأوقاتنا، وأحاط بيوتنا بالطمأنينة والسكينة.',
  ),
  _msg(
    id: 'cuma_dua_9',
    category: FridayMessageCategory.withDua,
    trTitle: 'Borç ve Kederden Sığınma',
    trBody:
        'Allah’ım; kederden, üzüntüden, tembellikten ve ağır yüklerin altında ezilmekten Sana sığınırız. Kalplerimizi ferahlat. Hayırlı Cumalar.',
    enTitle: 'Refuge From Worry',
    enBody:
        'O Allah, we seek refuge in You from grief, sorrow, inertia, and heavy burdens. Grant ease to our hearts.',
    deTitle: 'Zuflucht vor Kummer',
    deBody:
        'O Allah, wir suchen Zuflucht bei Dir vor Sorge, Traurigkeit und schweren Lasten. Schenke unseren Herzen Weite.',
    arTitle: 'الاستعاذة من الهم',
    arBody: 'اللهم إنا نعوذ بك من الهم والحزن والعجز والكسل، ونسألك فرجاً قريباً.',
  ),
  _msg(
    id: 'cuma_dua_10',
    category: FridayMessageCategory.withDua,
    trTitle: 'Hayırlı Kapılar',
    trBody:
        'Rabbim ummadığımız yerden hayırlı kapılar açsın, gönlümüzdeki güzel duaları en doğru vakitte gerçeğe dönüştürsün.',
    enTitle: 'Unexpected Openings',
    enBody:
        'May our Lord open doors of goodness from where we least expect and answer our quiet prayers at the best moment.',
    deTitle: 'Unerwartete Wege',
    deBody:
        'Möge unser Herr uns Türen des Guten öffnen, wo wir es kaum erwarten, und unsere stillen Gebete erhören.',
    arTitle: 'أبواب الخير',
    arBody: 'فتح الله لنا أبواب الخير من حيث لا نحتسب وحقّق لنا أمانينا في أحسن وقت.',
  ),
  _msg(
    id: 'cuma_dua_11',
    category: FridayMessageCategory.withDua,
    trTitle: 'Merhamet ve Yumuşaklık',
    trBody:
        'Allah’ım; dilimizi incitici sözden, kalbimizi katılıktan ve öfkeden koru; bize merhametli bir bakış ihsan eyle.',
    enTitle: 'Mercy & Gentleness',
    enBody:
        'O Allah, guard our tongues from hurtful words and our hearts from harshness; grant us gentle compassion.',
    deTitle: 'Barmherzigkeit & Sanftmut',
    deBody:
        'O Allah, bewahre unsere Zunge vor verletzenden Worten und schenke unseren Herzen Sanftmut und Mitgefühl.',
    arTitle: 'الرحمة والرفق',
    arBody: 'اللهم احفظ ألسنتنا من الأذى وقلوبنا من القسوة، وارزقنا الرفق والرحمة.',
  ),
  _msg(
    id: 'cuma_dua_12',
    category: FridayMessageCategory.withDua,
    trTitle: 'Gönül Zenginliği',
    trBody:
        'Rabbim bize kanaatle gelen gönül zenginliği, şükürle artan nimet ve takva ile derinleşen bir ömür nasip eylesin.',
    enTitle: 'Richness of Soul',
    enBody:
        'May Allah bless us with contentment of soul, growing gratitude, and a life anchored in mindful devotion.',
    deTitle: 'Reichtum der Seele',
    deBody:
        'Möge Allah uns Zufriedenheit der Seele, wachsende Dankbarkeit und ein erfülltes Leben schenken.',
    arTitle: 'غنى النفس',
    arBody: 'رزقنا الله غنى النفس بالقناعة، وزيادة النعم بالشكر، وحسن الخاتمة.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 3. AYET & HADİSLİ (12 — 100% Birincil Kaynaklı)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'cuma_ayah_1',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
    sourceRef: 'İnşirah Suresi, 94:5',
    trTitle: 'Zorlukla Beraber Kolaylık',
    trBody:
        '“Şüphesiz güçlükle beraber bir kolaylık vardır.” (İnşirah, 94:5) Rabbim darlıklarımızı genişliğe çevirsin. Hayırlı Cumalar.',
    enTitle: 'With Hardship Comes Ease',
    enBody:
        '“Indeed, with hardship comes ease.” (Ash-Sharh, 94:5) May Allah turn every difficulty into relief.',
    deTitle: 'Mit Erschwernis kommt Erleichterung',
    deBody:
        '„Gewiss, mit der Erschwernis ist Erleichterung.“ (Asch-Scharh, 94:5) Gesegneten Freitag.',
    arTitle: 'إن مع العسر يسراً',
    arBody: '﴿فَإِنَّ مَعَ الْعُسْرِ يُسْرًا﴾ [الشرح: ٥]. بدّل الله ضيقكم فرجاً ويسراً.',
  ),
  _msg(
    id: 'cuma_ayah_2',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    sourceRef: 'Ra’d Suresi, 13:28',
    trTitle: 'Kalplerin Huzuru',
    trBody:
        '“Bilesiniz ki kalpler ancak Allah’ı anmakla huzur bulur.” (Ra’d, 13:28) Zikrin nuru kalbinizden eksilmesin. Cumanız mübarek olsun.',
    enTitle: 'Tranquility of Hearts',
    enBody:
        '“Unquestionably, by the remembrance of Allah hearts are assured.” (Ar-Ra’d, 13:28) Jumuah Mubarak.',
    deTitle: 'Ruhe der Herzen',
    deBody:
        '„Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.“ (Ar-Ra’d, 13:28) Gesegneten Freitag.',
    arTitle: 'طمأنينة القلوب',
    arBody: '﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾ [الرعد: ٢٨]. جمعة عامرة بالذكر والسكينة.',
  ),
  _msg(
    id: 'cuma_ayah_3',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي',
    sourceRef: 'Bakara Suresi, 2:152',
    trTitle: 'Anmak ve Şükretmek',
    trBody:
        '“Öyleyse siz Beni anın ki Ben de sizi anayım; Bana şükredin.” (Bakara, 2:152) Şükrümüzün ve zikrimizin bereketlendiği bir Cuma olsun.',
    enTitle: 'Remember Me',
    enBody:
        '“So remember Me; I will remember you. And be grateful to Me.” (Al-Baqarah, 2:152) Jumuah Mubarak.',
    deTitle: 'Gedenkt Meiner',
    deBody:
        '„So gedenkt Meiner, dann gedenke Ich eurer, und dankt Mir.“ (Al-Baqara, 2:152) Gesegneten Freitag.',
    arTitle: 'فاذكروني أذكركم',
    arBody: '﴿فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي﴾ [البقرة: ١٥٢]. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_ayah_4',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ',
    sourceRef: 'Sahîh-i Müslim, Cum‘a, 18',
    trTitle: 'Güneşin Doğduğu En Hayırlı Gün',
    trBody:
        '“Üzerine güneşin doğduğu en hayırlı gün Cuma günüdür.” (Sahîh-i Müslim, Cum‘a, 18) Bu mübarek günün feyzi hanenize dolsun.',
    enTitle: 'Best Day of the Week',
    enBody:
        '“The best day on which the sun rises is Friday.” (Sahih Muslim, Jumuah, 18) May its blessings fill your home.',
    deTitle: 'Der beste Tag',
    deBody:
        '„Der beste Tag, an dem die Sonne aufgeht, ist der Freitag.“ (Sahih Muslim, Dschumu‘a, 18)',
    arTitle: 'خير يوم طلعت عليه الشمس',
    arBody:
        '«خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ» (صحيح مسلم). جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_ayah_5',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ',
    sourceRef: 'Bakara Suresi, 2:186',
    trTitle: 'Yakın Olan Rabbimiz',
    trBody:
        '“Kullarım sana Beni sorunca bilsinler ki Ben şüphesiz onlara yakınım; dua edenin duasına icabet ederim.” (Bakara, 2:186) Hayırlı Cumalar.',
    enTitle: 'Indeed, I Am Near',
    enBody:
        '“When My servants ask you concerning Me—indeed I am near. I respond to the call of the supplicant.” (Al-Baqarah, 2:186)',
    deTitle: 'Gewiss, Ich bin nahe',
    deBody:
        '„Wenn dich Meine Diener nach Mir fragen, so bin Ich nahe; Ich erhöre den Ruf des Bittenden.“ (Al-Baqara, 2:186)',
    arTitle: 'فإني قريب',
    arBody: '﴿وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ﴾ [البقرة: ١٨٦]. تقبّل الله دعاءكم.',
  ),
  _msg(
    id: 'cuma_ayah_6',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'وَرَحْمَتِي وَسِعَتْ كُلَّ شَيْءٍ',
    sourceRef: 'A‘râf Suresi, 7:156',
    trTitle: 'Her Şeyi Kuşatan Rahmet',
    trBody:
        '“Rahmetim her şeyi kuşatmıştır.” (A‘râf, 7:156) Sonsuz rahmetin gönüllerimize sekînet indirdiği bir Cuma dilerim.',
    enTitle: 'All-Encompassing Mercy',
    enBody:
        '“My mercy encompasses all things.” (Al-A‘raf, 7:156) May boundless mercy bring serenity to our hearts.',
    deTitle: 'Allumfassende Barmherzigkeit',
    deBody:
        '„Meine Barmherzigkeit umfasst alles.“ (Al-A‘raf, 7:156) Möge sie eure Herzen umhüllen.',
    arTitle: 'ورحمتي وسعت كل شيء',
    arBody: '﴿وَرَحْمَتِي وَسِعَتْ كُلَّ شَيْءٍ﴾ [الأعراف: ١٥٦]. جمعة مليئة بالرحمة والرجاء.',
  ),
  _msg(
    id: 'cuma_ayah_7',
    category: FridayMessageCategory.verseHadith,
    sourceRef: 'Sahîh-i Buhârî, Edeb, 34',
    trTitle: 'Güzel Söz Sadakadır',
    trBody:
        '“Güzel söz sadakadır.” (Sahîh-i Buhârî, Edeb, 34) Bugün bir gönlü güzel bir sözle sevindirmek nasip olsun. Hayırlı Cumalar.',
    enTitle: 'A Kind Word Is Charity',
    enBody:
        '“A good word is charity.” (Sahih al-Bukhari, Adab, 34) May we brighten a heart with kind speech today.',
    deTitle: 'Ein gutes Wort ist Almosen',
    deBody:
        '„Ein gutes Wort ist eine Spende.“ (Sahih al-Buchari, Adab, 34) Gesegneten Freitag.',
    arTitle: 'الكلمة الطيبة صدقة',
    arBody: '«وَالْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ» (صحيح البخاري). أسعد الله قلوبكم.',
  ),
  _msg(
    id: 'cuma_ayah_8',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
    sourceRef: 'İbrâhîm Suresi, 14:7',
    trTitle: 'Şükürle Artan Nimet',
    trBody:
        '“Andolsun, eğer şükrederseniz elbette size nimetimi artırırım.” (İbrâhîm, 14:7) Şükür bilincimizin tazelendiği mübarek bir Cuma olsun.',
    enTitle: 'Gratitude Multiplies',
    enBody:
        '“If you are grateful, I will surely increase you in favor.” (Ibrahim, 14:7) Jumuah Mubarak.',
    deTitle: 'Dankbarkeit mehrt den Segen',
    deBody:
        '„Wenn ihr dankbar seid, werde Ich euch gewiss noch mehr geben.“ (Ibrahim, 14:7)',
    arTitle: 'لئن شكرتم لأزيدنكم',
    arBody: '﴿لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ﴾ [إبراهيم: ٧]. أدام الله نعمه عليكم.',
  ),
  _msg(
    id: 'cuma_ayah_9',
    category: FridayMessageCategory.verseHadith,
    sourceRef: 'Sahîh-i Müslim, Birr, 34',
    trTitle: 'İyilik ve Kolaylık',
    trBody:
        '“Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz.” (Sahîh-i Buhârî, İlim, 11) Gönülleri ferahlatan bir Cuma olsun.',
    enTitle: 'Make Things Easy',
    enBody:
        '“Make things easy and do not make them difficult; give glad tidings.” (Sahih al-Bukhari, Ilm, 11)',
    deTitle: 'Erleichtert es',
    deBody:
        '„Erleichtert und erschwert nicht; verkündet frohe Botschaft.“ (Sahih al-Buchari, Ilm, 11)',
    arTitle: 'يسّروا ولا تعسّروا',
    arBody: '«يَسِّرُوا وَلَا تُعَسِّرُوا، وَبَشِّرُوا وَلَا تُنَفِّرُوا» (صحيح البخاري).',
  ),
  _msg(
    id: 'cuma_ayah_10',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ',
    sourceRef: 'Talâk Suresi, 65:3',
    trTitle: 'Tevekkülün Gücü',
    trBody:
        '“Kim Allah’a dayanıp güvenirse O, ona yeter.” (Talâk, 65:3) Kalbimizi tevekkülün sükûnetine bıraktığımız bir Cuma dilerim.',
    enTitle: 'Sufficiency of Trust',
    enBody:
        '“Whoever relies upon Allah—then He is sufficient for him.” (At-Talaq, 65:3) Jumuah Mubarak.',
    deTitle: 'Kraft des Vertrauens',
    deBody:
        '„Wer auf Allah vertraut, dem genügt Er.“ (At-Talaq, 65:3) Gesegneten Freitag.',
    arTitle: 'ومن يتوكل على الله فهو حسبه',
    arBody: '﴿وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ﴾ [الطلاق: ٣]. جمعة طمأنينة وتوكل.',
  ),
  _msg(
    id: 'cuma_ayah_11',
    category: FridayMessageCategory.verseHadith,
    sourceRef: 'Sahîh-i Müslim, Salât, 70',
    trTitle: 'Salavatın Karşılığı',
    trBody:
        '“Kim bana bir defa salât getirirse, Allah ona on kat rahmet eder.” (Sahîh-i Müslim, Salât, 70) Salavatlarla nurlanan bir Cuma olsun.',
    enTitle: 'Tenfold Mercy',
    enBody:
        '“Whoever sends blessings upon me once, Allah sends blessings upon him tenfold.” (Sahih Muslim, Salat, 70)',
    deTitle: 'Zehnfache Barmherzigkeit',
    deBody:
        '„Wer einmal Segen über mich erbittet, den segnet Allah zehnfach.“ (Sahih Muslim, Salat, 70)',
    arTitle: 'فضل الصلاة على النبي',
    arBody: '«مَنْ صَلَّى عَلَيَّ وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا» (صحيح مسلم).',
  ),
  _msg(
    id: 'cuma_ayah_12',
    category: FridayMessageCategory.verseHadith,
    arabicAccent: 'لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا',
    sourceRef: 'Tevbe Suresi, 9:40',
    trTitle: 'Üzülme, Allah Bizimledir',
    trBody:
        '“Üzülme, şüphesiz Allah bizimle beraberdir.” (Tevbe, 9:40) Her darlıkta bu teselliyi hisseden gönüllerden olalım. Hayırlı Cumalar.',
    enTitle: 'Do Not Grieve',
    enBody:
        '“Do not grieve; indeed Allah is with us.” (At-Tawbah, 9:40) May this assurance steady our hearts today.',
    deTitle: 'Sei nicht traurig',
    deBody:
        '„Sei nicht traurig, gewiss ist Allah mit uns.“ (At-Tauba, 9:40) Gesegneten Freitag.',
    arTitle: 'لا تحزن إن الله معنا',
    arBody: '﴿لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا﴾ [التوبة: ٤٠]. جمعة طمأنينة وثبات.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 4. TEFEKKÜR (12)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'cuma_ref_1',
    category: FridayMessageCategory.reflective,
    arabicAccent: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    trTitle: 'Kalbin Sığınağı',
    trBody:
        'Haftanın telaşı içinde kalbe nefes aldıran bir duraktır Cuma. Bir an durup şükretmek, unuttuğumuz nice nimeti yeniden görmektir. Hayırlı Cumalar.',
    enTitle: 'Sanctuary of the Heart',
    enBody:
        'Friday is a quiet pause amidst the rush of the week—a moment to breathe, give thanks, and notice the blessings already around us.',
    deTitle: 'Zuflucht des Herzens',
    deBody:
        'Der Freitag ist eine stille Rast mitten im Trubel der Woche – ein Augenblick zum Durchatmen und Danken.',
    arTitle: 'ملاذ القلب',
    arBody:
        'الجمعة محطة سكينة وسط زحام الأسبوع؛ لحظة نلتقط فيها أنفاسنا ونشكر الله على نعمه.',
  ),
  _msg(
    id: 'cuma_ref_2',
    category: FridayMessageCategory.reflective,
    trTitle: 'Niyetin Güzelliği',
    trBody:
        'Gönül kırmadan yürümek, küçük bir iyiliği samimiyetle büyütmek ve Rabbine güvenmek... Cuma, kalbimizi yeniden bu eksene ayarlama günüdür.',
    enTitle: 'Beauty of Intention',
    enBody:
        'Walking gently without wounding hearts, nurturing small kindnesses with sincerity, and trusting in God—Friday resets our inner compass.',
    deTitle: 'Schönheit der Absicht',
    deBody:
        'Behutsam gehen, kleine Güte aufrichtig pflegen und auf Gott vertrauen – der Freitag richtet das Herz neu aus.',
    arTitle: 'جمال النية',
    arBody:
        'أن تمضي دون أن تجرح قلباً، وتُحيي خيراً صغيراً بإخلاص وتوكل؛ الجمعة تجديد لبوصلة القلب.',
  ),
  _msg(
    id: 'cuma_ref_3',
    category: FridayMessageCategory.reflective,
    arabicAccent: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
    trTitle: 'Seherde Doğan Ümit',
    trBody:
        'Her darlığın içinde saklı bir genişlik, her gecenin sonunda doğacak bir seher vardır. Ümidimizin tazelendiği bir Cuma olsun.',
    enTitle: 'Hope at Dawn',
    enBody:
        'Within every hardship lies a hidden opening, and after every night rises a gentle dawn. May this Friday renew our hope.',
    deTitle: 'Hoffnung im Morgengrauen',
    deBody:
        'In jeder Enge ruht eine verborgene Weite, und auf jede Nacht folgt ein stiller Morgen. Gesegneten Freitag.',
    arTitle: 'أمل الفجر',
    arBody: 'في كل ضيقٍ مخرجٌ لطيف، وبعد كل ليلٍ فجرٌ مشرق. جمعة أمل وطمأنينة.',
  ),
  _msg(
    id: 'cuma_ref_4',
    category: FridayMessageCategory.reflective,
    trTitle: 'İyilik İzi',
    trBody:
        'Dünyada geriye kalan en kıymetli iz, bir insanın duasına vesile olmaktır. Birbirimizin hayrına dua ettiğimiz bereketli bir Cuma dilerim.',
    enTitle: 'Trace of Kindness',
    enBody:
        'The finest trace we leave in this world is becoming a reason for someone’s heartfelt prayer. Wishing you a Friday rich in shared du’as.',
    deTitle: 'Spur der Güte',
    deBody:
        'Die schönste Spur, die wir hinterlassen, ist Grund für ein aufrichtiges Gebet eines anderen zu sein.',
    arTitle: 'أثر الإحسان',
    arBody:
        'أجمل أثر يتركه الإنسان أن يكون سبباً في دعوة صادقة من قلب أخيه. جمعة عامرة بالدعاء.',
  ),
  _msg(
    id: 'cuma_ref_5',
    category: FridayMessageCategory.reflective,
    trTitle: 'Sessiz Şükür',
    trBody:
        'Gürültülü dünyada insanın en büyük zenginliği, sükûnetle şükredebilen bir kalbe sahip olmasıdır. Hayırlı Cumalar.',
    enTitle: 'Quiet Gratitude',
    enBody:
        'In a noisy world, a person’s greatest wealth is a calm heart capable of quiet gratitude. Jumuah Mubarak.',
    deTitle: 'Stille Dankbarkeit',
    deBody:
        'In einer lauten Welt ist ein ruhiges Herz voller stiller Dankbarkeit der größte Reichtum.',
    arTitle: 'شكر هادئ',
    arBody: 'أعظم غنى في عالم صاخب قلبٌ هادئ يلهج بالشكر والرضا. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_ref_6',
    category: FridayMessageCategory.reflective,
    trTitle: 'Az Ama Devamlı',
    trBody:
        'Büyük dönüşümler bir günde değil; her gün samimiyetle atılan küçük ama devamlı adımlarla büyür. Hayırlı Cumalar.',
    enTitle: 'Small Yet Steadfast',
    enBody:
        'Lasting growth comes not from haste, but from small sincere steps kept steadily day by day. Jumuah Mubarak.',
    deTitle: 'Klein, aber beständig',
    deBody:
        'Wahre Wandlung wächst durch kleine, aufrichtige und beständige Schritte Tag für Tag.',
    arTitle: 'قليل دائم',
    arBody: 'لا تُصنع التحولات الكبرى بالعجلة، بل بخطوات صغيرة صادقة ومستمرة.',
  ),
  _msg(
    id: 'cuma_ref_7',
    category: FridayMessageCategory.reflective,
    trTitle: 'Gönül Aynası',
    trBody:
        'İnsan neye bakarsa kalbi onunla renklenir. Bugün bakışımızı şükre, merhamete ve güzelliğe çevirelim. Cumanız mübarek olsun.',
    enTitle: 'Mirror of the Heart',
    enBody:
        'What we dwell upon colors our heart. Today let us turn our gaze toward mercy, gratitude, and quiet beauty.',
    deTitle: 'Spiegel des Herzens',
    deBody:
        'Worauf wir blicken, prägt unser Herz. Richten wir heute unseren Blick auf Güte und Dankbarkeit.',
    arTitle: 'مرآة القلب',
    arBody: 'ما يطيل القلب النظر إليه يصبغ روحه؛ لنوجّه قلوبنا اليوم نحو الرحمة والشكر.',
  ),
  _msg(
    id: 'cuma_ref_8',
    category: FridayMessageCategory.reflective,
    trTitle: 'Sabrın Meyvesi',
    trBody:
        'Sabır, eli kolu bağlı beklemek değil; fırtınanın ortasında dahi istikametini ve ümidini korumaktır. Hayırlı Cumalar.',
    enTitle: 'Fruit of Patience',
    enBody:
        'Patience is not passive waiting—it is keeping your grace, integrity, and hope steady even amidst the storm.',
    deTitle: 'Frucht der Geduld',
    deBody:
        'Geduld bedeutet nicht tatenloses Warten, sondern mitten im Sturm Haltung und Hoffnung zu bewahren.',
    arTitle: 'ثمرة الصبر',
    arBody: 'ليس الصبر انتظاراً ساكناً، بل ثبات على الاستقامة والأمل وسط العواصف.',
  ),
  _msg(
    id: 'cuma_ref_9',
    category: FridayMessageCategory.reflective,
    trTitle: 'Emanet Bilinci',
    trBody:
        'Bize verilen her nefes, her dost ve her vakit bir emanettir. Emanete incelikle sahip çıktığımız bir Cuma olsun.',
    enTitle: 'Sense of Trust',
    enBody:
        'Every breath, every companion, and every hour is a trust. May we honor our trusts with tenderness this Friday.',
    deTitle: 'Bewusstsein der Verantwortung',
    deBody:
        'Jeder Atemzug, jeder Freund und jede Stunde ist ein anvertrautes Gut. Gesegneten Freitag.',
    arTitle: 'وعي الأمانة',
    arBody: 'كل نفس وكل صديق وكل ساعة أمانة؛ جعل الله جمعتنا وفاءً للأمانة ولطفاً.',
  ),
  _msg(
    id: 'cuma_ref_10',
    category: FridayMessageCategory.reflective,
    trTitle: 'Yükleri Bırakmak',
    trBody:
        'Kırgınlıkları affetmek kalbin omuzlarından ağır bir taşı indirmektir. Gönlümüzün hafiflediği bir Cuma dilerim.',
    enTitle: 'Laying Down Burdens',
    enBody:
        'Forgiving old hurts lifts a heavy stone from the heart. Wishing you a Friday of lightness and release.',
    deTitle: 'Lasten ablegen',
    deBody:
        'Vergebung nimmt dem Herzen einen schweren Stein. Möge dieser Freitag Leichtigkeit schenken.',
    arTitle: 'تخفيف الأثقال',
    arBody: 'العفو يزيح عن القلب ثقلاً طويلاً؛ جمعة خفيفة الروح صافية الصدر.',
  ),
  _msg(
    id: 'cuma_ref_11',
    category: FridayMessageCategory.reflective,
    trTitle: 'İnce Nezaket',
    trBody:
        'Sözün en güçlüsü bağıranı değil; kalbe incitmeden değenidir. Nezaketin ve hikmetin hâkim olduğu bir Cuma olsun.',
    enTitle: 'Quiet Kindness',
    enBody:
        'The strongest word is not the loudest—it is the one that reaches the heart without bruising it. Jumuah Mubarak.',
    deTitle: 'Feine Freundlichkeit',
    deBody:
        'Das stärkste Wort ist nicht das lauteste, sondern das, das ein Herz berührt, ohne es zu verletzen.',
    arTitle: 'لطف الكلمة',
    arBody: 'ليست الكلمة الأقوى هي الأعلى صوتاً، بل التي تبلغ القلب دون أن تجرحه.',
  ),
  _msg(
    id: 'cuma_ref_12',
    category: FridayMessageCategory.reflective,
    trTitle: 'Haftanın Tazelenişi',
    trBody:
        'Cuma, yorulan ruhu toparlayıp niyeti yeniden berraklaştırma günüdür. Gönlünüzde yeni bir ferahlık açılsın.',
    enTitle: 'Weekly Renewal',
    enBody:
        'Friday gathers the weary soul and clarifies intention anew. May a fresh serenity open in your heart.',
    deTitle: 'Erneuerung der Woche',
    deBody:
        'Der Freitag sammelt die müde Seele und klärt die Absicht neu. Gesegneten Freitag.',
    arTitle: 'تجدد الأسبوع',
    arBody: 'الجمعة يوم جمع الشتات وتجديد الصفاء؛ فتح الله لقلبك طمأنينة جديدة.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 5. AİLE & DOST (12)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'cuma_love_1',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Aile ve Sevdiklerimize',
    trBody:
        'Gönlümde ayrı yeri olan kıymetli sevdiklerim; sağlığınız daim, sofranız bereketli, yüzünüzden tebessüm hiç eksik olmasın. Hayırlı Cumalar.',
    enTitle: 'To Family & Loved Ones',
    enBody:
        'To my dear loved ones who hold a special place in my heart: may your health endure, your home stay blessed, and your smile never fade.',
    deTitle: 'Für Familie & Liebste',
    deBody:
        'An meine Liebsten im Herzen: Möge eure Gesundheit beständig, euer Tisch gesegnet und euer Lächeln immer da sein.',
    arTitle: 'للأهل والأحبة',
    arBody:
        'إلى أحبتي الذين لهم في القلب مكانة خاصة؛ أدام الله عافيتكم، وبارك في بيوتكم، وأبقى الابتسامة على وجوهكم.',
  ),
  _msg(
    id: 'cuma_love_2',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Gönül Dostuna',
    trBody:
        'Varlığıyla huzur veren güzel dostum; bu mübarek Cuma gününde dualarımdasın. Rabbim bütün hayırlı muratlarını kolaylaştırsın.',
    enTitle: 'To a Dear Friend',
    enBody:
        'Dear friend whose presence brings calm: you are in my prayers this blessed Friday. May Allah make every noble wish easy for you.',
    deTitle: 'Für einen lieben Freund',
    deBody:
        'Lieber Freund, dessen Nähe Ruhe schenkt: Du bist an diesem Freitag in meinen Gebeten.',
    arTitle: 'لصديق الروح',
    arBody:
        'يا صديقي الذي يبعث حضوره الطمأنينة؛ أنت حاضرٌ في دعائي في هذه الجمعة المباركة.',
  ),
  _msg(
    id: 'cuma_love_3',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Anne ve Babaya Vefa',
    trBody:
        'Duası sırtımızda dağ gibi duran kıymetli anneciğim ve babacığım; ömrünüze sağlık, kalbinize huzur dilerim. Cumanız mübarek olsun.',
    enTitle: 'Warmth for Parents',
    enBody:
        'Dear Mom and Dad, whose prayers shelter us like mountains: wishing you enduring health and peace of heart. Jumuah Mubarak.',
    deTitle: 'Dank an die Eltern',
    deBody:
        'Liebe Eltern, deren Gebete uns tragen: Ich wünsche euch Gesundheit und tiefen Frieden. Gesegneten Freitag.',
    arTitle: 'برّ الوالدين',
    arBody: 'أمي وأبي الحبيبان، يا من يحملنا دعاؤكما؛ أدام الله صحتكما وطمأنينتكما. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_love_4',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Uzaktaki Sevdiklere',
    trBody:
        'Mesafeler ayrı düşürse de dualar aynı gökte buluşur. Uzaktaki kıymetlim, bu mübarek Cuma’da hayırla anılıyorsun. Hayırlı Cumalar.',
    enTitle: 'To Distant Loved Ones',
    enBody:
        'Distance may separate places, yet prayers meet beneath the same sky. You are warmly remembered in my prayers this Friday.',
    deTitle: 'Für ferne Liebste',
    deBody:
        'Entfernung trennt Orte, doch Gebete begegnen sich unter demselben Himmel. Gesegneten Freitag.',
    arTitle: 'للأحبة البعيدين',
    arBody: 'وإن باعدت المسافات فالدعاء يجمعنا تحت سماء واحدة. جمعة مباركة يا غالي.',
  ),
  _msg(
    id: 'cuma_love_5',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Kardeşlik Bağı',
    trBody:
        'İyi günde de zor günde de omuz veren güzel kardeşim; Rabbim yolunu açık, gönlünü her daim ferah kılsın. Hayırlı Cumalar.',
    enTitle: 'Bond of Siblinghood',
    enBody:
        'Dear sibling who stands firm in ease and hardship alike: may Allah keep your path open and your heart serene.',
    deTitle: 'Geschwisterband',
    deBody:
        'Liebes Geschwisterherz, das in guten wie schweren Tagen hält: Möge Allah deinen Weg segnen.',
    arTitle: 'أخوّة صادقة',
    arBody: 'أخي العزيز السند في السراء والضراء؛ فتح الله طريقك وشرح صدرك. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_love_6',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Eşe ve Yuvaya Dua',
    trBody:
        'Evimizin huzuru, yol arkadaşım; Rabbim yuvamızı muhabbet, merhamet ve bereketle daim eylesin. Hayırlı Cumalar.',
    enTitle: 'Blessing for Home',
    enBody:
        'My life companion and peace of our home: may Allah sustain our home with affection, mercy, and barakah.',
    deTitle: 'Segen fürs Zuhause',
    deBody:
        'Mein Lebensgefährte: Möge Allah unser Zuhause stets mit Liebe, Barmherzigkeit und Segen erfüllen.',
    arTitle: 'دعاء للبيت والرفيق',
    arBody: 'يا رفيق الدرب وطمأنينة البيت؛ أدام الله في بيتنا المودة والرحمة والبركة.',
  ),
  _msg(
    id: 'cuma_love_7',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Komşu ve Akrabaya Selam',
    trBody:
        'Hâl hatır sormak gönülleri yakınlaştırır. Sağlık ve afiyet dileklerimle mübarek Cumanızı tebrik ederim.',
    enTitle: 'Warmth to Neighbors',
    enBody:
        'Checking in draws hearts closer. Wishing you health, serenity, and a truly blessed Friday.',
    deTitle: 'Gruß an Nachbarn',
    deBody:
        'Nachzufragen bringt Herzen näher. Mit besten Wünschen für Gesundheit und einen gesegneten Freitag.',
    arTitle: 'سلام للجيران والأهل',
    arBody: 'السؤال يقرّب القلوب؛ أهنئكم بيوم الجمعة المبارك وأسأل الله لكم العافية.',
  ),
  _msg(
    id: 'cuma_love_8',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Vefalı Büyüklere',
    trBody:
        'Tecrübesi ve duasıyla yolumuzu aydınlatan kıymetli büyüğümüz; ellerinizden öper, sağlıklı ve huzurlu bir Cuma dilerim.',
    enTitle: 'To Honored Elders',
    enBody:
        'To our cherished elder whose wisdom and prayers light our way: wishing you health, warmth, and a blessed Friday.',
    deTitle: 'Für geschätzte Ältere',
    deBody:
        'Für unsere verehrten Älteren, deren Gebete uns leiten: Gesundheit und einen ruhigen, gesegneten Freitag.',
    arTitle: 'تقدير للكبار',
    arBody: 'إلى كبيرنا الغالي الذي ينير دربنا بدعائه وحكمته؛ أدام الله عافيتك. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_love_9',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'İş ve Yol Arkadaşlarına',
    trBody:
        'Emek verdiğimiz işlerde kolaylık, kazancımızda helal bereket ve aramızda güzel muhabbet daim olsun. Hayırlı Cumalar.',
    enTitle: 'To Colleagues',
    enBody:
        'May ease accompany our shared efforts, lawful barakah bless our livelihood, and goodwill endure among us.',
    deTitle: 'Für Weggefährten',
    deBody:
        'Möge Leichtigkeit unsere Arbeit, Segen unseren Erwerb und Freundlichkeit unser Miteinander begleiten.',
    arTitle: 'لزملاء العمل',
    arBody: 'يسّر الله أعمالنا وبارك في أرزاقنا وأدام بيننا الألفة والاحترام. جمعة مباركة.',
  ),
  _msg(
    id: 'cuma_love_10',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Evlatlara Hayır Duası',
    trBody:
        'Gözümüzün nuru evlatlarımız; Rabbim zihninizi berrak, yolunuzu aydınlık, kalbinizi güzel ahlakla mamur eylesin. Hayırlı Cumalar.',
    enTitle: 'Prayer for Children',
    enBody:
        'To our beloved children: may Allah grant you clear minds, bright paths, and hearts adorned with noble character.',
    deTitle: 'Gebet für Kinder',
    deBody:
        'Für unsere geliebten Kinder: Möge Allah euren Geist klar, euren Weg hell und euer Herz gütig halten.',
    arTitle: 'دعاء للأبناء',
    arBody: 'أبناؤنا قرة أعيننا؛ أنار الله عقولكم وبارك خطاكم وزين قلوبكم بحسن الخلق.',
  ),
  _msg(
    id: 'cuma_love_11',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Gıyabında Dua',
    trBody:
        'İsmini zikredip hayrına dua ettiğim güzel insan; Rabbim kalbindeki saklı duayı en güzel hâliyle kabul buyursun. Hayırlı Cumalar.',
    enTitle: 'Unseen Prayer',
    enBody:
        'Dear friend remembered by name in prayer: may Allah answer the quiet wish held deepest in your heart.',
    deTitle: 'Stilles Gebet',
    deBody:
        'Lieber Mensch in meinem Gebet: Möge Allah den stillsten Wunsch deines Herzens auf schönste Weise erfüllen.',
    arTitle: 'دعاء بظهر الغيب',
    arBody: 'يا من ذكرتُ اسمك في دعائي؛ استجاب الله لدعوةٍ تخفيها في قلبك بأجمل مما تتمنى.',
  ),
  _msg(
    id: 'cuma_love_12',
    category: FridayMessageCategory.lovedOnes,
    trTitle: 'Birlik ve Muhabbet',
    trBody:
        'Sevdiklerimizle aynı sofrada, aynı duada ve aynı huzurda buluştuğumuz nice bereketli Cumalar dilerim.',
    enTitle: 'Togetherness & Warmth',
    enBody:
        'Wishing you many blessed Fridays gathered with loved ones around the same table, prayer, and peace.',
    deTitle: 'Gemeinschaft & Wärme',
    deBody:
        'Mögen wir noch viele gesegnete Freitage in Gemeinschaft, Gebet und Frieden mit unseren Liebsten erleben.',
    arTitle: 'الألفة والاجتماع',
    arBody: 'جمعنا الله بأحبتنا دائماً على الخير والدعاء والطمأنينة في كل جمعة مباركة.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 6. KANDİLLER — MEVLİD, REGAİB, MİRAÇ, BERAT, KADİR GECESİ (10)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'kandil_mevlid_1',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِلْعَالَمِينَ',
    sourceRef: 'Enbiyâ Suresi, 21:107',
    trTitle: 'Mevlid Kandili · Âlemlere Rahmet',
    trBody:
        'Âlemlere rahmet olarak gönderilen Sevgili Peygamberimizin (s.a.v.) ahlakı gönlümüze rehber, salavatlar dilimize nur olsun.',
    enTitle: 'Mawlid Night · Mercy to the Worlds',
    enBody:
        'May the noble character of Prophet Muhammad (pbuh), sent as a mercy to the worlds, illuminate our hearts and homes.',
    deTitle: 'Mawlid-Nacht · Barmherzigkeit',
    deBody:
        'Möge der edle Charakter des Propheten Muhammad (s.a.w.), der als Barmherzigkeit gesandt wurde, unsere Herzen erhellen.',
    arTitle: 'المولد النبوي الشريف',
    arBody: 'اللهم صلّ على الرحمة المهداة سيدنا محمد ﷺ واجعل خلقه نوراً لقلوبنا وبيوتنا.',
  ),
  _msg(
    id: 'kandil_mevlid_2',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'اللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ',
    trTitle: 'Mevlid Gecesi · Salavat Huzuru',
    trBody:
        'Bu mübarek Mevlid gecesinde gönüllerimiz muhabbet-i Nebî ile dolsun, dualarımız rahmete kavuşsun.',
    enTitle: 'Mawlid · Serenity of Salawat',
    enBody:
        'On this blessed Mawlid night, may our hearts overflow with love for the Prophet and our prayers meet mercy.',
    deTitle: 'Mawlid · Ruhe des Salawat',
    deBody:
        'Mögen unsere Herzen in dieser gesegneten Nacht voller Liebe zum Propheten und erhörter Gebete sein.',
    arTitle: 'ليلة المولد · سكينة الصلاة على النبي',
    arBody: 'في هذه الليلة المباركة رزقنا الله صدق المحبة للنبي ﷺ وقبول الدعاء.',
  ),
  _msg(
    id: 'kandil_regaib_1',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'اللّٰهُمَّ بَارِكْ لَنَا فِي رَجَبَ وَشَعْبَانَ وَبَلِّغْنَا رَمَضَانَ',
    sourceRef: 'Ahmed b. Hanbel, Müsned, 1/259',
    trTitle: 'Regaib Kandili · Üç Ayların Müjdesi',
    trBody:
        'Allah’ım! Receb ve Şaban’ı hakkımızda mübarek eyle ve bizi rahmet ayı Ramazan’a sağlık ve huzurla kavuştur.',
    enTitle: 'Raghaib Night · Welcome Three Months',
    enBody:
        'O Allah, bless Rajab and Shaban for us and let us reach Ramadan in peace, faith, and well-being.',
    deTitle: 'Raghaib-Nacht · Gesegnete Monate',
    deBody:
        'O Allah, segne uns den Radschab und Schaban und lass uns den Ramadan in Frieden und Gesundheit erreichen.',
    arTitle: 'ليلة الرغائب · بشائر الأشهر الحرم',
    arBody: 'اللهم بارك لنا في رجب وشعبان وبلّغنا رمضان ونحن في خير وعافية.',
  ),
  _msg(
    id: 'kandil_regaib_2',
    category: FridayMessageCategory.kandiller,
    trTitle: 'Regaib · Hayra Yöneliş',
    trBody:
        'Gönlümüzün hayra rağbet ettiği, duaların göğe yükseldiği bu mübarek gecede Rabbim kalplerimize sekînet indirsin.',
    enTitle: 'Raghaib · Turning to Good',
    enBody:
        'On this blessed night of turning toward goodness, may Allah send deep serenity into every heart.',
    deTitle: 'Raghaib · Hinwendung zum Guten',
    deBody:
        'In dieser gesegneten Nacht möge Allah tiefe Ruhe und Zuversicht in unsere Herzen senken.',
    arTitle: 'الرغائب · إقبال على الخير',
    arBody: 'في هذه الليلة المباركة أنزل الله السكينة على قلوبنا وفتح لنا أبواب الخير.',
  ),
  _msg(
    id: 'kandil_mirac_1',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'سُبْحَانَ الَّذِي أَسْرٰى بِعَبْدِهِ لَيْلًا',
    sourceRef: 'İsrâ Suresi, 17:1',
    trTitle: 'Miraç Kandili · Namaz Hediyesi',
    trBody:
        'Müminin miracı olan namazın hediye edildiği bu mübarek gecede secdelerimiz huzur, dualarımız makbul olsun.',
    enTitle: 'Miraj Night · Gift of Prayer',
    enBody:
        'On this blessed night when prayer was gifted to believers, may our prostrations bring peace and accepted duas.',
    deTitle: 'Miradsch-Nacht · Geschenk des Gebets',
    deBody:
        'In dieser gesegneten Nacht des Gebetsgeschenks mögen unsere Niederwerfungen Frieden und Erhörung bringen.',
    arTitle: 'ليلة الإسراء والمعراج',
    arBody: 'في ذكرى ليلة المعراج التي فُرضت فيها الصلاة، جعل الله سجودنا طمأنينة ودعاءنا مستجاباً.',
  ),
  _msg(
    id: 'kandil_mirac_2',
    category: FridayMessageCategory.kandiller,
    trTitle: 'Miraç · Kalbin Yükselişi',
    trBody:
        'Gönlümüz dünya telaşından arınıp Rabbimize yönelsin; Miraç gecesinin nuru hanelerimize rahmet taşısın.',
    enTitle: 'Miraj · Elevation of the Heart',
    enBody:
        'May our hearts rise above worldly haste toward our Lord, and may the light of Miraj fill our homes.',
    deTitle: 'Miradsch · Erhebung des Herzens',
    deBody:
        'Mögen sich unsere Herzen über die Eile der Welt erheben und vom Licht dieser Nacht erfüllt werden.',
    arTitle: 'المعراج · سموّ القلب',
    arBody: 'تسامت قلوبنا بذكر الله في هذه الليلة المباركة وأضاءت بيوتنا بالرحمة.',
  ),
  _msg(
    id: 'kandil_berat_1',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'رَبَّنَا اغْفِرْ لَنَا ذُنُوبَنَا وَكَفِّرْ عَنَّا سَيِّئَاتِنَا',
    sourceRef: 'Âl-i İmrân, 3:193',
    trTitle: 'Berat Kandili · Affa ve Feraha Vesile',
    trBody:
        'Beraat gecesinde Rabbim gönüllerimizi affıyla ferahlatsın, kırgınlıkları şifaya, yarınlarımızı hayra çevirsin.',
    enTitle: 'Baraat Night · Forgiveness & Relief',
    enBody:
        'On this night of forgiveness, may Allah relieve our hearts with mercy, heal rifts, and bless our tomorrow.',
    deTitle: 'Baraat-Nacht · Vergebung & Trost',
    deBody:
        'In dieser Nacht der Vergebung möge Allah unsere Herzen entlasten, Wunden heilen und unser Morgen segnen.',
    arTitle: 'ليلة النصف من شعبان · براءة ورحمة',
    arBody: 'غفر الله لنا في هذه الليلة المباركة وشرح صدورنا وبدّل همومنا فرجاً وخيراً.',
  ),
  _msg(
    id: 'kandil_berat_2',
    category: FridayMessageCategory.kandiller,
    trTitle: 'Berat · Temiz Sayfa',
    trBody:
        'Ramazan’ın müjdecisi Berat gecesinde samimi bir tevbe ile yeni ve tertemiz bir sayfa açmamız nasip olsun.',
    enTitle: 'Baraat · A Fresh Page',
    enBody:
        'As Ramadan draws near, may sincere repentance grant us a clean and hopeful new beginning tonight.',
    deTitle: 'Baraat · Ein neuer Anfang',
    deBody:
        'Als Vorbote des Ramadan möge aufrichtige Reue uns heute Nacht einen reinen Neubeginn schenken.',
    arTitle: 'صفحة جديدة قبل رمضان',
    arBody: 'رزقنا الله في ليلة البراءة توبةً نصوحاً وبدايةً نقيةً نستقبل بها شهر رمضان.',
  ),
  _msg(
    id: 'kandil_kadir_1',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'لَيْلَةُ الْقَدْرِ خَيْرٌ مِنْ أَلْفِ شَهْرٍ',
    sourceRef: 'Kadir Suresi, 97:3',
    trTitle: 'Kadir Gecesi · Bin Aydan Hayırlı Gece',
    trBody:
        'Bin aydan daha hayırlı olan Kadir Gecesi’nde Rabbim dualarımızı kabul, ömrümüzü bereketli, gönlümüzü esenlik içinde kılsın.',
    enTitle: 'Laylat al-Qadr · Better Than a Thousand Months',
    enBody:
        'On the Night of Decree, better than a thousand months, may Allah accept our prayers and grant lasting peace.',
    deTitle: 'Lailat al-Qadr · Besser als tausend Monate',
    deBody:
        'In der Nacht der Bestimmung, besser als tausend Monate, möge Allah unsere Gebete annehmen und Frieden schenken.',
    arTitle: 'ليلة القدر · خير من ألف شهر',
    arBody: 'تقبّل الله طاعاتنا في ليلة القدر وجعل لنا فيها نصيباً وافراً من الرحمة والمغفرة والسكينة.',
  ),
  _msg(
    id: 'kandil_kadir_2',
    category: FridayMessageCategory.kandiller,
    arabicAccent: 'اللّٰهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
    sourceRef: 'Tirmizî, Deavât 84',
    trTitle: 'Kadir Gecesi Duası',
    trBody:
        'Allah’ım! Şüphesiz Sen çok affedicisin, affetmeyi seversin; bizleri ve bütün sevdiklerimizi affeyle.',
    enTitle: 'Supplication of Laylat al-Qadr',
    enBody:
        'O Allah, You are Most Forgiving and love to forgive; forgive us and all our loved ones tonight.',
    deTitle: 'Bittgebet der Nacht der Bestimmung',
    deBody:
        'O Allah, Du bist allverzeihend und liebst das Verzeihen; vergib uns und all unseren Liebsten.',
    arTitle: 'دعاء ليلة القدر',
    arBody: 'اللهم إنك عفوٌ تحب العفو فاعفُ عنا وعن والدينا وأحبتنا أجمعين.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 7. RAMAZAN (10)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'ramazan_1',
    category: FridayMessageCategory.ramazan,
    arabicAccent: 'شَهْرُ رَمَضَانَ الَّذِي أُنْزِلَ فِيهِ الْقُرْآنُ',
    sourceRef: 'Bakara Suresi, 2:185',
    trTitle: 'Hoş Geldin Şehr-i Ramazan',
    trBody:
        'Kur’an’ın indirildiği rahmet, mağfiret ve bereket ayı Ramazan hanelerimize huzur, kalplerimize arınma getirsin.',
    enTitle: 'Welcome Month of Ramadan',
    enBody:
        'May Ramadan, the month of the Quran, mercy, and renewal, bring peace to our homes and purity to our hearts.',
    deTitle: 'Willkommen Monat Ramadan',
    deBody:
        'Möge der Ramadan, der Monat des Korans und der Barmherzigkeit, Frieden in unsere Häuser bringen.',
    arTitle: 'أهلاً بشهر رمضان المبارك',
    arBody: 'أهلّ الله علينا شهر رمضان بالقرآن والرحمة والمغفرة وطمأنينة القلوب.',
  ),
  _msg(
    id: 'ramazan_2',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Sahur ve İftar Bereketi',
    trBody:
        'Sahurun dinginliği, orucun sabrı ve iftarın şükrü sofranıza bereket, ömrünüze afiyet katsın.',
    enTitle: 'Blessing of Suhoor & Iftar',
    enBody:
        'May the calm of suhoor, patience of fasting, and gratitude of iftar fill your table with barakah.',
    deTitle: 'Segen von Sahur & Iftar',
    deBody:
        'Mögen die Stille des Sahur, die Geduld des Fastens und die Dankbarkeit des Iftar deinen Tisch segnen.',
    arTitle: 'بركة السحور والإفطار',
    arBody: 'جمع الله لكم سكينة السحر وصبر الصيام وبركة الإفطار ورضا الرحمن.',
  ),
  _msg(
    id: 'ramazan_3',
    category: FridayMessageCategory.ramazan,
    arabicAccent: 'الصِّيَامُ جُنَّةٌ',
    sourceRef: 'Sahîh-i Buhârî, Savm 9',
    trTitle: 'Oruç Gönül Kalkanıdır',
    trBody:
        'Tuttuğumuz oruçlar yalnız açlığa değil, kırıcı söze ve öfkeye karşı da kalbimize zarif bir kalkan olsun.',
    enTitle: 'Fasting as a Shield',
    enBody:
        'May our fasting shield not only from hunger, but also guard our tongues and hearts with gentle restraint.',
    deTitle: 'Fasten als Schutzschild',
    deBody:
        'Möge unser Fasten ein sanfter Schild für Herz und Zunge sein und uns zu Güte führen.',
    arTitle: 'الصيام جُنّة للقلب واللسان',
    arBody: 'جعل الله صيامنا وقايةً للقلب واللسان، وسبباً في صفاء النفس وحسن الخلق.',
  ),
  _msg(
    id: 'ramazan_4',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Paylaştıkça Çoğalan Sofra',
    trBody:
        'Bu Ramazan’da bir ihtiyaç sahibinin yüzündeki tebessüme, bir yetimin duasına vesile olmamız nasip olsun.',
    enTitle: 'A Table Multiplied by Sharing',
    enBody:
        'This Ramadan, may we be the reason for a smile on a needy face and a heartfelt prayer from an orphan.',
    deTitle: 'Geteilte Freude im Ramadan',
    deBody:
        'Mögen wir in diesem Ramadan Grund für ein Lächeln Bedürftiger und aufrichtige Dankbarkeit sein.',
    arTitle: 'مائدة تكبر بالعطاء',
    arBody: 'رزقنا الله في رمضان بركة الإنفاق وإدخال السرور على المحتاجين واليتامى.',
  ),
  _msg(
    id: 'ramazan_5',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Kur’an ile Buluşma Ayı',
    trBody:
        'Ramazan’da okuduğumuz her ayet kalbimizde derin bir tefekküre, hayatımızda güzel bir istikamete dönüşsün.',
    enTitle: 'Month of the Quran',
    enBody:
        'May every verse we recite in Ramadan blossom into reflection in our hearts and uprightness in our lives.',
    deTitle: 'Monat des Korans',
    deBody:
        'Möge jeder Vers im Ramadan zu tiefer Besinnung im Herzen und klarem Weg im Leben werden.',
    arTitle: 'شهر تلاوة القرآن وتدبره',
    arBody: 'جعل الله القرآن في رمضان ربيع قلوبنا ونور صدورنا وهدىً لحياتنا.',
  ),
  _msg(
    id: 'ramazan_6',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Teravih Huzuru',
    trBody:
        'Ramazan akşamlarının ferahlığı, teravihin huşûsu ve seher dualarının samimiyeti gönlünüzü aydınlatsın.',
    enTitle: 'Tranquility of Taraweeh',
    enBody:
        'May the serenity of Ramadan evenings, devotion of Taraweeh, and sincerity of pre-dawn prayers light your heart.',
    deTitle: 'Ruhe des Tarawih',
    deBody:
        'Mögen die Ruhe der Ramadan-Abende und die Hingabe im Gebet dein Herz erleuchten.',
    arTitle: 'طمأنينة ليالي رمضان',
    arBody: 'أنار الله لياليكم بخشوع التراويح وصدق الدعاء في الأسحار.',
  ),
  _msg(
    id: 'ramazan_7',
    category: FridayMessageCategory.ramazan,
    trTitle: 'İftar Vakti Duası',
    trBody:
        'İftar sofrasında semaya açılan ellerimiz boş dönmesin; Rabbim bütün hayırlı niyetlerimizi kabul buyursun.',
    enTitle: 'Prayer at Iftar',
    enBody:
        'May no hand raised at iftar return empty; may Allah accept every sincere and noble intention.',
    deTitle: 'Gebet zur Iftar-Zeit',
    deBody:
        'Möge keine zum Iftar erhobene Hand leer zurückkehren; möge Allah alle guten Absichten annehmen.',
    arTitle: 'دعوة الصائم عند فطره',
    arBody: 'لا ردّ الله لنا دعوةً عند الإفطار وكتب لنا فيها الخير والرضا والقبول.',
  ),
  _msg(
    id: 'ramazan_8',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Rahmet ve Mağfiret Mevsimi',
    trBody:
        'Evveli rahmet, ortası mağfiret olan bu mübarek ayda gönlümüzdeki yükler hafiflesin, ümidimiz tazelensin.',
    enTitle: 'Season of Mercy & Pardon',
    enBody:
        'In this blessed month of mercy and forgiveness, may heavy burdens lift and quiet hope renew.',
    deTitle: 'Zeit der Barmherzigkeit',
    deBody:
        'In diesem gesegneten Monat mögen Lasten leichter werden und neue Hoffnung im Herzen wachsen.',
    arTitle: 'موسم الرحمة والمغفرة',
    arBody: 'في هذا الشهر الكريم خفّف الله همومنا وجدّد آمالنا وشملنا برحمته.',
  ),
  _msg(
    id: 'ramazan_9',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Son On Gecenin Nuru',
    trBody:
        'Ramazan’ın son on gecesinde Rabbimiz bizleri Kadir Gecesi’nin bereketine ve bağışlanmasına eriştirsin.',
    enTitle: 'Light of the Last Ten Nights',
    enBody:
        'In these blessed last ten nights of Ramadan, may Allah grant us the barakah and mercy of Laylat al-Qadr.',
    deTitle: 'Licht der letzten zehn Nächte',
    deBody:
        'In den letzten zehn Nächten des Ramadan möge Allah uns den Segen von Lailat al-Qadr schenken.',
    arTitle: 'أنوار العشر الأواخر',
    arBody: 'بلغنا الله في العشر الأواخر بركة ليلة القدر والعتق من النار.',
  ),
  _msg(
    id: 'ramazan_10',
    category: FridayMessageCategory.ramazan,
    trTitle: 'Bayrama Çıkan Gönül',
    trBody:
        'Ramazan boyunca kazandığımız güzel alışkanlıklar bir ömür bizimle kalsın; oruçlarımız makbul olsun.',
    enTitle: 'Carrying Ramadan Forward',
    enBody:
        'May the noble habits nurtured during Ramadan stay with us all year, and may every fast be accepted.',
    deTitle: 'Gute Gewohnheiten bewahren',
    deBody:
        'Mögen die guten Gewohnheiten dieses Ramadan das ganze Jahr hindurch in unserem Herzen weiterleben.',
    arTitle: 'أثر رمضان طوال العام',
    arBody: 'تقبّل الله صيامنا وقيامنا وأدام أثر رمضان خيراً واستقامةً في سائر أيامنا.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 8. BAYRAMLAR — RAMAZAN & KURBAN BAYRAMI (10)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'bayram_1',
    category: FridayMessageCategory.bayramlar,
    arabicAccent: 'تَقَبَّلَ اللّٰهُ مِنَّا وَمِنْكُمْ',
    sourceRef: 'Fethu’l-Bârî, 2/446 (Sahabe tebriki)',
    trTitle: 'Sahabe Tebrikiyle Bayram',
    trBody:
        'Allah bizden de sizden de salih amelleri kabul buyursun. Aileniz ve sevdiklerinizle huzur dolu bir bayram dilerim.',
    enTitle: 'Prophetic Eid Greeting',
    enBody:
        'May Allah accept good deeds from us and from you. Wishing you and your loved ones a joyful, peaceful Eid.',
    deTitle: 'Gesegneter Festtagsgruß',
    deBody:
        'Möge Allah die guten Taten von uns und euch annehmen. Ein friedliches und freudiges Fest mit deinen Liebsten.',
    arTitle: 'تقبّل الله منا ومنكم',
    arBody: 'تقبّل الله منا ومنكم صالح الأعمال، وأعاد العيد عليكم بالخير والسرور والطمأنينة.',
  ),
  _msg(
    id: 'bayram_2',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Ramazan Bayramı Sevinci',
    trBody:
        'Bir ay süren rahmet ve sabır ikliminin ardından gönüllerimizi birleştiren Ramazan Bayramımız mübarek olsun.',
    enTitle: 'Joy of Eid al-Fitr',
    enBody:
        'After a month of mercy and patience, may Eid al-Fitr unite our hearts in gratitude and joy.',
    deTitle: 'Freude des Fastenbrechens',
    deBody:
        'Nach einem Monat voller Barmherzigkeit und Geduld möge das Fest unsere Herzen in Dankbarkeit vereinen.',
    arTitle: 'فرحة عيد الفطر المبارك',
    arBody: 'بعد شهر الرحمة والصبر، أتمّ الله فرحتنا بعيد الفطر وجمع قلوبنا على المودة.',
  ),
  _msg(
    id: 'bayram_3',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Kurban Bayramı · Yakınlık ve Paylaşma',
    trBody:
        'Teslimiyetin, şükrün ve paylaşmanın bayramı Kurban Bayramı’nda dualarımız kabul, sofralarımız bereketli olsun.',
    enTitle: 'Eid al-Adha · Devotion & Sharing',
    enBody:
        'On Eid al-Adha, the festival of devotion and generosity, may our prayers be accepted and tables blessed.',
    deTitle: 'Opferfest · Hingabe & Teilen',
    deBody:
        'Zum Opferfest der Hingabe und des Teilens mögen unsere Gebete angenommen und unsere Tische gesegnet sein.',
    arTitle: 'عيد الأضحى · قُرب وعطاء',
    arBody: 'في عيد الأضحى المبارك تقبّل الله قرابينكم ودعاءكم وبارك في أرزاقكم وأهلكم.',
  ),
  _msg(
    id: 'bayram_4',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Gönül Alma ve Sıla-i Rahim',
    trBody:
        'Büyüklerin duasını aldığımız, çocukların yüzünü güldürdüğümüz, kırgınlıkların sona erdiği güzel bir bayram olsun.',
    enTitle: 'Warmth of Family Ties',
    enBody:
        'May this Eid be filled with elders’ blessings, children’s laughter, and the healing of every rift.',
    deTitle: 'Wärme der Familie',
    deBody:
        'Möge dieses Fest voller Segen der Älteren, Kinderlachen und Versöhnung sein.',
    arTitle: 'صلة الرحم وجبر الخواطر',
    arBody: 'عيدٌ نبرّ فيه الكبار ونُسعد فيه الصغار وتصفو فيه القلوب من كل عتب.',
  ),
  _msg(
    id: 'bayram_5',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Teşrik Tekbirleriyle Bayram',
    trBody:
        'Dillerde tekbir, kalplerde muhabbet, hanelerde esenlikle dolu bereketli bayram günleri dilerim.',
    enTitle: 'Days of Takbir & Serenity',
    enBody:
        'Wishing you blessed Eid days filled with takbir on the tongue, affection in the heart, and peace at home.',
    deTitle: 'Tage des Takbir & Friedens',
    deBody:
        'Ich wünsche dir gesegnete Festtage voller Lobpreis, Zuneigung im Herzen und Frieden im Haus.',
    arTitle: 'أيام التكبير والسكينة',
    arBody: 'أيام عيدٍ عامرة بالتكبير والمحبة والسكينة في القلوب والبيوت.',
  ),
  _msg(
    id: 'bayram_6',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Uzakları Yakın Eden Selam',
    trBody:
        'Mesafeler ayrı olsa da dualarımız aynı göğe yükseliyor; sağlık ve muhabbetle nice bayramlara erişelim.',
    enTitle: 'Bridging Distance with Prayer',
    enBody:
        'Even across distances, our prayers rise to the same sky; may we reach many Eids in health and warmth.',
    deTitle: 'Verbunden im Gebet',
    deBody:
        'Auch über Entfernungen steigen unsere Gebete gemeinsam empor; mögen wir noch viele Feste gesund erleben.',
    arTitle: 'سلامٌ يقرّب المسافات',
    arBody: 'وإن تباعدت الديار فالدعاء يجمعنا؛ كل عام وأنتم بخير وعافية.',
  ),
  _msg(
    id: 'bayram_7',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Bayram Sabahı Ferahlığı',
    trBody:
        'Bayram sabahının serinliği ve cami avlularındaki kardeşlik sevinci yıl boyu kalbimizde canlı kalsın.',
    enTitle: 'Morning of Eid',
    enBody:
        'May the freshness of Eid morning and the warmth of fellowship stay alive in our hearts all year long.',
    deTitle: 'Frische des Festmorgens',
    deBody:
        'Mögen die Frische des Festmorgens und die Freude der Gemeinschaft das ganze Jahr in unseren Herzen bleiben.',
    arTitle: 'بهجة صباح العيد',
    arBody: 'أدام الله بهجة صباح العيد وألفة الإخوة في قلوبنا طوال العام.',
  ),
  _msg(
    id: 'bayram_8',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Paylaşılan Ekmek ve Dua',
    trBody:
        'Sevincin paylaşıldıkça büyüdüğü, ihtiyaç sahiplerinin unutulmadığı bereketli bir bayram geçirmemiz duasıyla.',
    enTitle: 'Joy Multiplied by Kindness',
    enBody:
        'Praying for a blessed Eid where joy grows through sharing and no neighbor is ever forgotten.',
    deTitle: 'Freude durch Güte',
    deBody:
        'Möge dieses Fest durch Teilen wachsen und niemanden in der Nachbarschaft vergessen.',
    arTitle: 'فرحةٌ تكتمل بالعطاء',
    arBody: 'عيدٌ تتسع فيه الفرحة بالمشاركة وتعمّ فيه الرحمة كل محتاج.',
  ),
  _msg(
    id: 'bayram_9',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Şükür ve Afiyet Bayramı',
    trBody:
        'Rabbim evlerimize huzur, bedenlerimize afiyet, sofralarımıza helal bereket ihsan eylesin.',
    enTitle: 'Eid of Gratitude & Well-Being',
    enBody:
        'May Allah bless our homes with tranquility, our bodies with health, and our tables with pure provision.',
    deTitle: 'Fest der Dankbarkeit',
    deBody:
        'Möge Allah unsere Häuser mit Ruhe, unsere Gesundheit mit Kraft und unseren Tisch mit Segen erfüllen.',
    arTitle: 'عيد الشكر والعافية',
    arBody: 'رزقنا الله في هذا العيد راحة البال وعافية الجسد وبركة الرزق الحلال.',
  ),
  _msg(
    id: 'bayram_10',
    category: FridayMessageCategory.bayramlar,
    trTitle: 'Kardeşlik ve Barış Duası',
    trBody:
        'Bayramın rahmet iklimi bütün yeryüzüne barış, mazlumlara ferahlık, insanlığa merhamet getirsin.',
    enTitle: 'Prayer for Peace & Mercy',
    enBody:
        'May the mercy of Eid bring peace across the earth, relief to the distressed, and compassion to humanity.',
    deTitle: 'Gebet für Frieden',
    deBody:
        'Möge die Barmherzigkeit dieses Festes Frieden auf Erden, Trost für Bedrängte und Mitgefühl bringen.',
    arTitle: 'دعاء للسلام والرحمة',
    arBody: 'جعل الله هذا العيد فرجاً للمكروبين وأمناً وسلاماً ورحمةً للعالمين.',
  ),

  // ══════════════════════════════════════════════════════════════
  // 9. HİCRÎ YILBAŞI & AŞURE (10)
  // ══════════════════════════════════════════════════════════════
  _msg(
    id: 'hijri_1',
    category: FridayMessageCategory.hijriAsure,
    arabicAccent: 'إِنَّ اللّٰهَ مَعَنَا',
    sourceRef: 'Tevbe Suresi, 9:40',
    trTitle: 'Hicrî Yeni Yıl · Üzülme, Allah Bizimledir',
    trBody:
        'Hicretin teslimiyet ve tevekkül ruhuyla başlayan yeni Hicrî yıl; ömrümüze hayır, kalbimize metanet getirsin.',
    enTitle: 'Hijri New Year · Allah Is With Us',
    enBody:
        'Beginning in the spirit of Hijrah and trust in Allah, may the new Hijri year bring goodness and steadfastness.',
    deTitle: 'Hidschri-Neujahr · Allah ist mit uns',
    deBody:
        'Im Geist der Hidschra und des Gottvertrauens möge das neue Hidschri-Jahr Gutes und Standhaftigkeit bringen.',
    arTitle: 'عام هجري جديد · إن الله معنا',
    arBody: 'عامٌ هجريٌ مبارك يبدأ بالتوكل والثبات ويحمل في طيّاته الخير والبركة.',
  ),
  _msg(
    id: 'hijri_2',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Muharrem Ayı Bereketi',
    trBody:
        'Haram aylardan Muharrem’in dinginliğiyle açılan yeni yıl, ailemize ve tüm insanlığa esenlik vesilesi olsun.',
    enTitle: 'Blessing of Muharram',
    enBody:
        'Opening with the sacred calm of Muharram, may this new year bring peace to our families and all humanity.',
    deTitle: 'Segen des Muharram',
    deBody:
        'Mit der Ruhe des Monats Muharram möge das neue Jahr Frieden für unsere Familien und alle Menschen bringen.',
    arTitle: 'بركة شهر الله المحرم',
    arBody: 'استقبلنا شهر المحرم بالدعاء أن يجعله الله عام أمنٍ وعافية وبركة.',
  ),
  _msg(
    id: 'hijri_3',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Gönülde Hicret',
    trBody:
        'Gerçek hicret, Rabbimizin razı olmadığı huyları geride bırakıp iyiliğe yönelmektir. Yeni Hicrî yılınız mübarek olsun.',
    enTitle: 'Inner Hijrah',
    enBody:
        'True migration is leaving behind what displeases our Lord and walking toward goodness. Blessed Hijri Year.',
    deTitle: 'Innere Hidschra',
    deBody:
        'Wahre Auswanderung ist das Loslassen schlechter Gewohnheiten hin zum Guten. Gesegnetes Hidschri-Jahr.',
    arTitle: 'الهجرة إلى الخير',
    arBody: 'المهاجر من هجر ما نهى الله عنه وأقبل على الطاعة والخير. عام هجري مبارك.',
  ),
  _msg(
    id: 'hijri_4',
    category: FridayMessageCategory.hijriAsure,
    sourceRef: 'Sahîh-i Müslim, Sıyâm 196',
    trTitle: 'Aşure Günü · Şükür ve Bereket',
    trBody:
        'Farklı nimetlerin aynı kazanda tadına tat kattığı Aşure gününde birliğimiz daim, bereketimiz bol olsun.',
    enTitle: 'Day of Ashura · Gratitude & Unity',
    enBody:
        'On the Day of Ashura, where diverse blessings blend in harmony, may our unity endure and barakah abound.',
    deTitle: 'Aschura-Tag · Dankbarkeit & Einheit',
    deBody:
        'Am Tag von Aschura, an dem Vielfalt zu einer süßen Einheit wird, möge unser Zusammenhalt gesegnet sein.',
    arTitle: 'يوم عاشوراء · شكر وبركة',
    arBody: 'في يوم عاشوراء المبارك نسأل الله دوام الألفة وكثرة البركة وقبول الصيام والدعاء.',
  ),
  _msg(
    id: 'hijri_5',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Kerbela’yı Rahmetle Anmak',
    trBody:
        'Hz. Hüseyin (r.a.) ve Kerbela şehitlerini rahmet ve saygıyla anıyor; hakkın ve adaletin izinden ayrılmamayı diliyoruz.',
    enTitle: 'Remembering Karbala with Reverence',
    enBody:
        'Remembering Imam Husayn (ra) and the martyrs of Karbala with mercy and honor; may we stay firm upon justice.',
    deTitle: 'Gedenken an Kerbala in Ehrfurcht',
    deBody:
        'In Ehrfurcht gedenken wir Hz. Husayn (r.a.); mögen wir stets auf dem Weg der Gerechtigkeit bleiben.',
    arTitle: 'ذكرى عاشوراء · الثبات على الحق',
    arBody: 'رحم الله سيدنا الحسين رضي الله عنه وثبّتنا جميعاً على الحق والعدل والرحمة.',
  ),
  _msg(
    id: 'hijri_6',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Komşuyla Paylaşılan Aşure',
    trBody:
        'Kapı kapı dolaşan bir kâse aşure gibi muhabbetimiz ve paylaşma kültürümüz haneler arasında köprü olsun.',
    enTitle: 'A Bowl Shared with Neighbors',
    enBody:
        'Like a warm bowl of ashura passed door to door, may kindness and neighborly care bridge our homes.',
    deTitle: 'Geteilte Aschura-Schale',
    deBody:
        'Wie eine warme Schale Aschura von Tür zu Tür möge Freundlichkeit unsere Häuser verbinden.',
    arTitle: 'مودة الجيران في عاشوراء',
    arBody: 'أدام الله بين الجيران روح العطاء والتآلف والبركة في هذا اليوم المبارك.',
  ),
  _msg(
    id: 'hijri_7',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Yeni Yıl Muhasebesi',
    trBody:
        'Geçen yılı şükür ve istiğfarla uğurlayıp yeni Hicrî yılı salih niyetler ve taze bir gayretle karşılayalım.',
    enTitle: 'Reflection for the New Year',
    enBody:
        'Bidding farewell to the past year with gratitude and repentance, let us welcome the new Hijri year with renewed purpose.',
    deTitle: 'Besinnung zum Jahresbeginn',
    deBody:
        'Mit Dankbarkeit verabschieden wir das alte Jahr und begrüßen das neue Hidschri-Jahr mit reinen Absichten.',
    arTitle: 'محاسبة وبداية متجددة',
    arBody: 'نودّع عاماً بالشكر والاستغفار ونستقبل عاماً هجرياً جديداً بعزمٍ على الخير.',
  ),
  _msg(
    id: 'hijri_8',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Nuh’un (a.s.) Gemisinden Bereket',
    trBody:
        'Sabrın ardından gelen selamet gibi, Rabbim her darlıktan sonra gönlümüze genişlik ve ferahlık nasip etsin.',
    enTitle: 'Safety After Patience',
    enBody:
        'Like calm shores reached after long patience, may Allah grant ease and wide relief after every hardship.',
    deTitle: 'Erleichterung nach Geduld',
    deBody:
        'Wie sicherer Boden nach langer Geduld möge Allah nach jeder Enge Weite und Trost schenken.',
    arTitle: 'فرجٌ بعد الصبر',
    arBody: 'كما أتى الفرج بعد الصبر، جعل الله بعد كل ضيقٍ مخرجاً وبعد كل عسرٍ يسراً.',
  ),
  _msg(
    id: 'hijri_9',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Bereketli Ömür Duası',
    trBody:
        'Yeni Hicrî yılın her ayı hayırlı işlerle, her günü sağlık, emniyet ve gönül zenginliğiyle dolsun.',
    enTitle: 'Prayer for a Blessed Year',
    enBody:
        'May every month of the new Hijri year be rich in good works and every day filled with health and peace.',
    deTitle: 'Gebet für ein gesegnetes Jahr',
    deBody:
        'Möge jeder Monat des neuen Hidschri-Jahres voller guter Taten, Gesundheit und innerem Frieden sein.',
    arTitle: 'دعاء لعامٍ مبارك',
    arBody: 'جعل الله شهور هذا العام الهجري مليئةً بالخير وأيامه عامرةً بالصحة والرضا.',
  ),
  _msg(
    id: 'hijri_10',
    category: FridayMessageCategory.hijriAsure,
    trTitle: 'Birlik ve Kardeşlik Yılı',
    trBody:
        'Farklılıkların rahmete dönüştüğü, sevgi ve saygının güçlendiği huzurlu bir Hicrî yıl dilerim.',
    enTitle: 'Year of Harmony & Respect',
    enBody:
        'Wishing you a peaceful Hijri year where differences bloom into mercy and mutual respect grows stronger.',
    deTitle: 'Jahr der Harmonie',
    deBody:
        'Ich wünsche dir ein friedliches Hidschri-Jahr, in dem Respekt und Mitgefühl weiter wachsen.',
    arTitle: 'عام الألفة والاحترام',
    arBody: 'عام هجري سعيد تسود فيه المحبة والرحمة والوئام بين الجميع.',
  ),
];
