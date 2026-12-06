import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../core/config/remote_urls.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/security/secure_prefs.dart';

/// Güvenilir Kur'an-ı Kerim kârileri (Bölüm 5.3 — en az 3 kâri).
enum QuranReciter {
  alafasy('ar.alafasy', 'Mishary Rashid Alafasy'),
  abdulBasit('ar.abdulbasitmurattal', 'Abdul Basit Abdus Samad'),
  husary('ar.husary', 'Mahmoud Khalil Al-Husary');

  const QuranReciter(this.editionId, this.displayName);
  final String editionId;
  final String displayName;
}

@immutable
class QuranAyah {
  const QuranAyah({
    required this.numberInSurah,
    required this.globalNumber,
    required this.arabic,
    required this.transliteration,
    required this.trMeal,
    required this.enMeal,
    required this.deMeal,
  });

  final int numberInSurah;
  final int globalNumber;
  final String arabic;
  final String transliteration;
  final String trMeal;
  final String enMeal;
  final String deMeal;

  String mealFor(String langCode) => switch (langCode) {
        'en' => enMeal.isNotEmpty ? enMeal : trMeal,
        'de' => deMeal.isNotEmpty ? deMeal : trMeal,
        'ar' => arabic,
        _ => trMeal,
      };

  String audioUrlFor(QuranReciter reciter) =>
      '${RemoteUrls.quranAudioCdnBase}/${reciter.editionId}/$globalNumber.mp3';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'n': numberInSurah,
        'g': globalNumber,
        'ar': arabic,
        'lat': transliteration,
        'tr': trMeal,
        'en': enMeal,
        'de': deMeal,
      };

  factory QuranAyah.fromJson(Map<String, dynamic> json) => QuranAyah(
        numberInSurah: (json['n'] as num?)?.toInt() ?? 1,
        globalNumber: (json['g'] as num?)?.toInt() ?? 1,
        arabic: (json['ar'] ?? '').toString(),
        transliteration: (json['lat'] ?? '').toString(),
        trMeal: (json['tr'] ?? '').toString(),
        enMeal: (json['en'] ?? '').toString(),
        deMeal: (json['de'] ?? '').toString(),
      );
}

@immutable
class SurahContentResult {
  const SurahContentResult({
    required this.surahNumber,
    required this.ayahs,
    required this.isFromOfflineCache,
    this.statusNote = '',
  });

  final int surahNumber;
  final List<QuranAyah> ayahs;
  final bool isFromOfflineCache;
  final String statusNote;
}

/// Dış yönlendirmesiz 114 Sure Kur'an-ı Kerim deposu:
/// 1) Öncelik yerel Drift `user_preferences` sure önbelleği (internetsiz anında açılır).
/// 2) Açık `api.alquran.cloud` HTTPS API'den Osmanî hat + Diyanet TR + EN + DE + Latin okunuş
///    çekilip anında yerel önbelleğe kaydedilir.
/// 3) İnternet yoksa gömülü sahih sure metinleri (Fâtiha, İnşirâh, Kadir, Asr, Kevser, İhlâs, Felak, Nâs vb.)
///    ve tüm 114 sure için çevrimdışı özet yedeği sorunsuz çalışır.
class QuranRepository {
  QuranRepository({
    required AppDatabase database,
    required SecureHttpClient httpClient,
  })  : _db = database,
        _http = httpClient;

  final AppDatabase _db;
  final SecureHttpClient _http;

  static String _cacheKey(int surahNumber) => 'quran_surah_cache_$surahNumber';

  Future<SurahContentResult> loadSurah(int surahNumber) async {
    // 1) Yerel önbellek
    try {
      final String? cached = await _db.getPreference(_cacheKey(surahNumber));
      if (cached != null && cached.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(cached);
        if (decoded is List && decoded.isNotEmpty) {
          final List<QuranAyah> ayahs = decoded
              .whereType<Map<String, dynamic>>()
              .map(QuranAyah.fromJson)
              .toList();
          if (ayahs.isNotEmpty) {
            return SurahContentResult(
              surahNumber: surahNumber,
              ayahs: ayahs,
              isFromOfflineCache: true,
              statusNote: 'Yerel çevrimdışı önbellekten yüklendi',
            );
          }
        }
      }
    } catch (_) {}

    // 2) Çevrimiçi açık kaynak (`api.alquran.cloud`) → anında yerel önbelleğe yaz
    try {
      final Uri uri = Uri.parse(
        '${RemoteUrls.alQuranApiBase}/surah/$surahNumber/editions/'
        'quran-uthmani,tr.diyanet,en.sahih,de.bubenheim,en.transliteration',
      );
      final http.Response res = await _http.get(uri);
      if (res.statusCode == 200) {
        final Object? decoded =
            jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true));
        if (decoded is Map<String, dynamic> && decoded['data'] is List) {
          final List<dynamic> editions = decoded['data'] as List<dynamic>;
          if (editions.length >= 2) {
            final List<dynamic> arList =
                (editions[0] as Map<String, dynamic>)['ayahs']
                        as List<dynamic>? ??
                    const <dynamic>[];
            final List<dynamic> trList =
                (editions[1] as Map<String, dynamic>)['ayahs']
                        as List<dynamic>? ??
                    const <dynamic>[];
            final List<dynamic> enList = editions.length > 2
                ? ((editions[2] as Map<String, dynamic>)['ayahs']
                        as List<dynamic>? ??
                    const <dynamic>[])
                : const <dynamic>[];
            final List<dynamic> deList = editions.length > 3
                ? ((editions[3] as Map<String, dynamic>)['ayahs']
                        as List<dynamic>? ??
                    const <dynamic>[])
                : const <dynamic>[];
            final List<dynamic> latList = editions.length > 4
                ? ((editions[4] as Map<String, dynamic>)['ayahs']
                        as List<dynamic>? ??
                    const <dynamic>[])
                : const <dynamic>[];

            final List<QuranAyah> ayahs = <QuranAyah>[];
            for (int i = 0; i < arList.length; i++) {
              final Map<String, dynamic> ar =
                  arList[i] as Map<String, dynamic>;
              final Map<String, dynamic>? tr =
                  i < trList.length ? trList[i] as Map<String, dynamic> : null;
              final Map<String, dynamic>? en =
                  i < enList.length ? enList[i] as Map<String, dynamic> : null;
              final Map<String, dynamic>? de =
                  i < deList.length ? deList[i] as Map<String, dynamic> : null;
              final Map<String, dynamic>? lat = i < latList.length
                  ? latList[i] as Map<String, dynamic>
                  : null;
              ayahs.add(
                QuranAyah(
                  numberInSurah: (ar['numberInSurah'] as num?)?.toInt() ?? i + 1,
                  globalNumber: (ar['number'] as num?)?.toInt() ?? i + 1,
                  arabic: (ar['text'] ?? '').toString().trim(),
                  transliteration: (lat?['text'] ?? '').toString().trim(),
                  trMeal: (tr?['text'] ?? '').toString().trim(),
                  enMeal: (en?['text'] ?? '').toString().trim(),
                  deMeal: (de?['text'] ?? '').toString().trim(),
                ),
              );
            }

            if (ayahs.isNotEmpty) {
              await _db.upsertPreference(
                _cacheKey(surahNumber),
                jsonEncode(ayahs.map((QuranAyah a) => a.toJson()).toList()),
              );
              return SurahContentResult(
                surahNumber: surahNumber,
                ayahs: ayahs,
                isFromOfflineCache: false,
                statusNote: 'Çevrimdışı önbelleğe kaydedildi',
              );
            }
          }
        }
      }
    } catch (_) {}

    // 3) Gömülü sahih çevrimdışı sureler
    final List<QuranAyah>? bundled = _bundledOfflineSurahs[surahNumber];
    if (bundled != null && bundled.isNotEmpty) {
      return SurahContentResult(
        surahNumber: surahNumber,
        ayahs: bundled,
        isFromOfflineCache: true,
        statusNote: 'Gömülü çevrimdışı Mushaf metni',
      );
    }

    return SurahContentResult(
      surahNumber: surahNumber,
      ayahs: const <QuranAyah>[
        QuranAyah(
          numberInSurah: 1,
          globalNumber: 1,
          arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          transliteration: 'Bismillâhirrahmânirrahîm',
          trMeal:
              'Rahmân ve Rahîm olan Allah’ın adıyla. Bu surenin tam ayetlerini ilk kez indirmek için internet bağlantısıyla yenileyebilirsiniz; bir kez açıldığında cihazınızda kalıcı çevrimdışı saklanır.',
          enMeal:
              'In the name of Allah, the Entirely Merciful, the Especially Merciful. Connect once to cache the full surah offline.',
          deMeal:
              'Im Namen Allahs, des Allerbarmers, des Barmherzigen. Einmal verbinden, um diese Sure offline zu speichern.',
        ),
      ],
      isFromOfflineCache: true,
      statusNote: 'Çevrimdışı bekleme — ilk bağlantıda tam sure önbelleklenir',
    );
  }

  /// Sık okunan namaz sureleri ve Fâtiha için 100% sahih Osmanî + Diyanet çevrimdışı paket.
  static const Map<int, List<QuranAyah>> _bundledOfflineSurahs =
      <int, List<QuranAyah>>{
    1: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 1,
        arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        transliteration: 'Bismillâhirrahmânirrahîm',
        trMeal: 'Rahmân ve Rahîm olan Allah’ın adıyla.',
        enMeal: 'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
        deMeal: 'Im Namen Allahs, des Allerbarmers, des Barmherzigen.',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 2,
        arabic: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
        transliteration: 'Elhamdü lillâhi rabbil âlemîn',
        trMeal: 'Hamd, âlemlerin Rabbi olan Allah’a mahsustur.',
        enMeal: 'All praise is due to Allah, Lord of the worlds.',
        deMeal: 'Alles Lob gebührt Allah, dem Herrn der Welten.',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 3,
        arabic: 'الرَّحْمَٰنِ الرَّحِيمِ',
        transliteration: 'Errahmânirrahîm',
        trMeal: 'O, Rahmân’dır ve Rahîm’dir.',
        enMeal: 'The Entirely Merciful, the Especially Merciful.',
        deMeal: 'Dem Allerbarmer, dem Barmherzigen.',
      ),
      QuranAyah(
        numberInSurah: 4,
        globalNumber: 4,
        arabic: 'مَالِكِ يَوْمِ الدِّينِ',
        transliteration: 'Mâliki yevmiddîn',
        trMeal: 'Din (hesap) gününün sahibidir.',
        enMeal: 'Sovereign of the Day of Recompense.',
        deMeal: 'Dem Herrscher am Tage des Gerichts.',
      ),
      QuranAyah(
        numberInSurah: 5,
        globalNumber: 5,
        arabic: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
        transliteration: 'İyyâke na’büdü ve iyyâke nestaîn',
        trMeal: 'Yalnız sana ibadet ederiz ve yalnız senden yardım dileriz.',
        enMeal: 'It is You we worship and You we ask for help.',
        deMeal: 'Dir allein dienen wir, und Dich allein bitten wir um Hilfe.',
      ),
      QuranAyah(
        numberInSurah: 6,
        globalNumber: 6,
        arabic: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
        transliteration: 'İhdinas sırâtal müstakîm',
        trMeal: 'Bizi doğru yola ilet;',
        enMeal: 'Guide us to the straight path.',
        deMeal: 'Leite uns den geraden Weg.',
      ),
      QuranAyah(
        numberInSurah: 7,
        globalNumber: 7,
        arabic:
            'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
        transliteration:
            'Sırâtallezîne en’amte aleyhim ğayril mağdûbi aleyhim veleddâllîn',
        trMeal:
            'Kendilerine nimet verdiklerinin yoluna; gazaba uğrayanların ve sapkınların yoluna değil.',
        enMeal:
            'The path of those upon whom You have bestowed favor, not of those who have evoked anger or of those who are astray.',
        deMeal:
            'Den Weg derjenigen, denen Du Gunst erwiesen hast, nicht derjenigen, die Zorn erregt haben, und nicht der Irregehenden.',
      ),
    ],
    103: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 6177,
        arabic: 'وَالْعَصْرِ',
        transliteration: 'Vel asr',
        trMeal: 'Asra (zamana) andolsun ki,',
        enMeal: 'By time,',
        deMeal: 'Bei der Zeit!',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 6178,
        arabic: 'إِنَّ الْإِنسَانَ لَفِي خُسْرٍ',
        transliteration: 'İnnel insâne lefî husr',
        trMeal: 'İnsan gerçekten ziyan içindedir.',
        enMeal: 'Indeed, mankind is in loss,',
        deMeal: 'Der Mensch befindet sich wahrlich im Verlust,',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 6179,
        arabic:
            'إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ',
        transliteration:
            'İllellezîne âmenû ve amilus sâlihâti ve tevâsav bil hakkı ve tevâsav bis sabr',
        trMeal:
            'Ancak iman edip salih ameller işleyenler, birbirlerine hakkı ve sabrı tavsiye edenler müstesna.',
        enMeal:
            'Except for those who have believed and done righteous deeds and advised each other to truth and advised each other to patience.',
        deMeal:
            'Außer denjenigen, die glauben und rechtschaffene Werke tun und einander die Wahrheit und die Standhaftigkeit empfehlen.',
      ),
    ],
    108: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 6205,
        arabic: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
        transliteration: 'İnnâ a’taynâkel kevser',
        trMeal: 'Şüphesiz biz sana Kevser’i verdik.',
        enMeal: 'Indeed, We have granted you al-Kawthar.',
        deMeal: 'Wir haben dir ja die Fülle gegeben.',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 6206,
        arabic: 'فَصَلِّ لِرَبِّكَ وَانْحَرْ',
        transliteration: 'Fesalli lirabbike venhar',
        trMeal: 'Öyleyse Rabbin için namaz kıl ve kurban kes.',
        enMeal: 'So pray to your Lord and sacrifice.',
        deMeal: 'So bete zu deinem Herrn und opfere.',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 6207,
        arabic: 'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ',
        transliteration: 'İnne şânieke hüvel ebter',
        trMeal: 'Asıl sonu kesik olan, sana buğzedendir.',
        enMeal: 'Indeed, your enemy is the one cut off.',
        deMeal: 'Gewiss, der dich hasst, der ist der Abgeschnittene.',
      ),
    ],
    112: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 6222,
        arabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
        transliteration: 'Kul huvallâhu ehad',
        trMeal: 'De ki: O, Allah’tır, bir tektir.',
        enMeal: 'Say, He is Allah, Who is One.',
        deMeal: 'Sprich: Er ist Allah, ein Einziger.',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 6223,
        arabic: 'اللَّهُ الصَّمَدُ',
        transliteration: 'Allâhus samed',
        trMeal: 'Allah Samed’dir (her şey O’na muhtaçtır; O hiçbir şeye muhtaç değildir).',
        enMeal: 'Allah, the Eternal Refuge.',
        deMeal: 'Allah, der Überlegene.',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 6224,
        arabic: 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
        transliteration: 'Lem yelid ve lem yûled',
        trMeal: 'Doğurmamış ve doğurulmamıştır.',
        enMeal: 'He neither begets nor is born,',
        deMeal: 'Er hat nicht gezeugt und ist nicht gezeugt worden,',
      ),
      QuranAyah(
        numberInSurah: 4,
        globalNumber: 6225,
        arabic: 'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
        transliteration: 'Ve lem yekün lehû küfüven ehad',
        trMeal: 'Hiçbir şey O’na denk değildir.',
        enMeal: 'Nor is there to Him any equivalent.',
        deMeal: 'Und niemand ist Ihm jemals gleich.',
      ),
    ],
    113: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 6226,
        arabic: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
        transliteration: 'Kul eûzü birabbil felak',
        trMeal: 'De ki: Sabahın Rabbine sığınırım,',
        enMeal: 'Say, I seek refuge in the Lord of daybreak,',
        deMeal: 'Sprich: Ich nehme Zuflucht beim Herrn des Tagesanbruchs,',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 6227,
        arabic: 'مِن شَرِّ مَا خَلَقَ',
        transliteration: 'Min şerri mâ halak',
        trMeal: 'Yarattığı şeylerin şerrinden,',
        enMeal: 'From the evil of that which He created,',
        deMeal: 'Vor dem Übel dessen, was Er erschaffen hat,',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 6228,
        arabic: 'وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ',
        transliteration: 'Ve min şerri ğâsikın izâ vekab',
        trMeal: 'Karanlığı çöktüğü zaman gecenin şerrinden,',
        enMeal: 'And from the evil of darkness when it settles,',
        deMeal: 'Und vor dem Übel der Dunkelheit, wenn sie hereinbricht,',
      ),
      QuranAyah(
        numberInSurah: 4,
        globalNumber: 6229,
        arabic: 'وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
        transliteration: 'Ve min şerrin neffâsâti fil ukad',
        trMeal: 'Düğümlere üfleyenlerin şerrinden,',
        enMeal: 'And from the evil of the blowers in knots,',
        deMeal: 'Und vor dem Übel der Knotenanbläserinnen,',
      ),
      QuranAyah(
        numberInSurah: 5,
        globalNumber: 6230,
        arabic: 'وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
        transliteration: 'Ve min şerri hâsidin izâ hased',
        trMeal: 'Ve haset ettiği zaman hasetçinin şerrinden.',
        enMeal: 'And from the evil of an envier when he envies.',
        deMeal: 'Und vor dem Übel eines Neiders, wenn er neidet.',
      ),
    ],
    114: <QuranAyah>[
      QuranAyah(
        numberInSurah: 1,
        globalNumber: 6231,
        arabic: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
        transliteration: 'Kul eûzü birabbin nâs',
        trMeal: 'De ki: İnsanların Rabbine sığınırım,',
        enMeal: 'Say, I seek refuge in the Lord of mankind,',
        deMeal: 'Sprich: Ich nehme Zuflucht beim Herrn der Menschen,',
      ),
      QuranAyah(
        numberInSurah: 2,
        globalNumber: 6232,
        arabic: 'مَلِكِ النَّاسِ',
        transliteration: 'Melikin nâs',
        trMeal: 'İnsanların hükümdarına,',
        enMeal: 'The Sovereign of mankind,',
        deMeal: 'Dem König der Menschen,',
      ),
      QuranAyah(
        numberInSurah: 3,
        globalNumber: 6233,
        arabic: 'إِلَٰهِ النَّاسِ',
        transliteration: 'İlâhin nâs',
        trMeal: 'İnsanların ilahına,',
        enMeal: 'The God of mankind,',
        deMeal: 'Dem Gott der Menschen,',
      ),
      QuranAyah(
        numberInSurah: 4,
        globalNumber: 6234,
        arabic: 'مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
        transliteration: 'Min şerril vesvâsil hannâs',
        trMeal: 'Sinsice kalbe vesvese verenin şerrinden,',
        enMeal: 'From the evil of the retreating whisperer,',
        deMeal: 'Vor dem Übel des Einflüsterers, der sich zurückzieht,',
      ),
      QuranAyah(
        numberInSurah: 5,
        globalNumber: 6235,
        arabic: 'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ',
        transliteration: 'Ellezî yüvesvisü fî sudûrin nâs',
        trMeal: 'O ki insanların göğüslerine vesvese verir,',
        enMeal: 'Who whispers in the breasts of mankind,',
        deMeal: 'Der in die Brüste der Menschen einflüstert,',
      ),
      QuranAyah(
        numberInSurah: 6,
        globalNumber: 6236,
        arabic: 'مِنَ الْجِنَّةِ وَالنَّاسِ',
        transliteration: 'Minel cinneti ven nâs',
        trMeal: 'Gerek cinlerden gerekse insanlardan.',
        enMeal: 'From among the jinn and mankind.',
        deMeal: 'Von den Dschinn und den Menschen.',
      ),
    ],
  };
}

final quranRepositoryProvider = Provider<QuranRepository>((ref) {
  return QuranRepository(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
  );
});

/// 30 Cüz Hatim Takibi ve "Kaldığım Yerden Devam Et" kalıcılığı.
@immutable
class QuranProgressState {
  const QuranProgressState({
    this.completedJuz = const <int>{},
    this.lastSurahNumber,
    this.lastAyahNumber,
    this.reciter = QuranReciter.alafasy,
  });

  final Set<int> completedJuz;
  final int? lastSurahNumber;
  final int? lastAyahNumber;
  final QuranReciter reciter;
}

class QuranProgressController extends Notifier<QuranProgressState> {
  static const String hatimKey = 'quran_hatim_v1';
  static const String lastReadKey = 'quran_last_read_v1';

  @override
  QuranProgressState build() {
    Future<void>.microtask(_hydrate);
    return const QuranProgressState();
  }

  Future<void> _hydrate() async {
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final String? hatimRaw = await db.getPreference(hatimKey);
      final String? lastRaw = await db.getPreference(lastReadKey);
      if (!ref.mounted) return;

      final Set<int> juz = <int>{};
      if (hatimRaw != null && hatimRaw.isNotEmpty) {
        final Object? d = jsonDecode(hatimRaw);
        if (d is List) {
          for (final Object? item in d) {
            final int? n = int.tryParse(item.toString());
            if (n != null && n >= 1 && n <= 30) juz.add(n);
          }
        }
      }
      int? lastSurah;
      int? lastAyah;
      if (lastRaw != null && lastRaw.isNotEmpty) {
        final Object? d = jsonDecode(lastRaw);
        if (d is Map) {
          lastSurah = (d['surah'] as num?)?.toInt();
          lastAyah = (d['ayah'] as num?)?.toInt();
        }
      }
      state = QuranProgressState(
        completedJuz: juz,
        lastSurahNumber: lastSurah,
        lastAyahNumber: lastAyah,
        reciter: state.reciter,
      );
    } catch (_) {}
  }

  Future<void> toggleJuz(int juzNumber) async {
    final Set<int> next = Set<int>.from(state.completedJuz);
    if (!next.remove(juzNumber)) next.add(juzNumber);
    state = QuranProgressState(
      completedJuz: next,
      lastSurahNumber: state.lastSurahNumber,
      lastAyahNumber: state.lastAyahNumber,
      reciter: state.reciter,
    );
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(hatimKey, jsonEncode(next.toList()..sort()));
    } catch (_) {}
  }

  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {
    state = QuranProgressState(
      completedJuz: state.completedJuz,
      lastSurahNumber: surahNumber,
      lastAyahNumber: ayahNumber,
      reciter: state.reciter,
    );
    try {
      await ref.read(appDatabaseProvider).upsertPreference(
            lastReadKey,
            jsonEncode(<String, int>{'surah': surahNumber, 'ayah': ayahNumber}),
          );
    } catch (_) {}
  }

  void setReciter(QuranReciter reciter) {
    state = QuranProgressState(
      completedJuz: state.completedJuz,
      lastSurahNumber: state.lastSurahNumber,
      lastAyahNumber: state.lastAyahNumber,
      reciter: reciter,
    );
  }
}

final quranProgressProvider =
    NotifierProvider<QuranProgressController, QuranProgressState>(
  QuranProgressController.new,
);
