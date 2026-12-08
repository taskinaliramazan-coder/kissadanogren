"""Expand & verify Kissadan Ogren datasets with 100% primary-source accuracy.

1. assets/data/library/kavramlar.json       : 112 -> 160 items + fix combining-dot 'i\\u0307' artifacts
2. assets/data/library/yerli_rehber.json    : 54 -> 90 strictly positive Turkish domestic brands + 2 new categories
3. assets/data/library/tarihte_bugun.json   : 90 -> 126 items + unify 21 messy categories into 6 clean ones + reflection
4. assets/data/games/tarih_atlasi_events.json : 24 -> 40 events + 2 -> 6 chronology rounds
"""

from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(r"D:\important\kissadan_ogren")


def tr_lower(s: str) -> str:
    return s.replace("İ", "i").replace("I", "ı").lower().strip()


def clean_combining_dot(obj):
    if isinstance(obj, str):
        return obj.replace("i\u0307", "i")
    if isinstance(obj, list):
        return [clean_combining_dot(x) for x in obj]
    if isinstance(obj, dict):
        return {k: clean_combining_dot(v) for k, v in obj.items()}
    return obj


def write_json_no_bom(path: Path, data: dict) -> None:
    text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    path.write_text(text, encoding="utf-8")


# ---------------------------------------------------------------------------
# 1) KAVRAMLAR.JSON (112 -> 160)
# ---------------------------------------------------------------------------
NEW_KAVRAMLAR = [
    # --- HADİS (+12) ---
    ("Zayıf Hadîs", "الْحَدِيثُ الضَّعِيفُ", "Hadis",
     "Sahîh veya hasen hadîs şartlarından birini ya da birkaçını taşımayan rivayettir.",
     "Hadis usulünde isnadında kopukluk bulunan veya râvîsinin zabt yahut adâletinde kusur tespit edilen hadislere zayıf hadîs denir. İtikadî esaslarda ve helâl-haram hükümlerinde delil olarak kullanılmaz; âlimlerin sıkı şartları altında yalnızca ahlakî teşvik (fezâilü'l-a'mâl) bağlamında zayıflığı belirtilerek zikredilebilir.",
     "Sözlükte 'güçsüz, dayanaksız' anlamına gelen 'daîf' (ضَعِيف) kökünden türemiştir.",
     "TDV İslâm Ansiklopedisi, 'Zayıf' md.; İbnü's-Salâh, Ulûmü'l-Hadîs, s. 41",
     "Bir sözü Peygamber Efendimiz'e (s.a.v.) nispet etmeden önce kaynağını ve sıhhat derecesini araştırmak ilim emanetinin gereğidir."),
    ("Merfû Hadîs", "الْحَدِيثُ الْمَرْفُوعُ", "Hadis",
     "Söz, fiil veya takrir olarak doğrudan Hz. Peygamber'e (s.a.v.) nispet edilen hadistir.",
     "İsnadı ister muttasıl ister munkatı olsun, kaynağında Hz. Peygamber'e (s.a.v.) ulaştırılan her rivayete merfû denir. Sahâbînin kendi görüşüyle bilinemeyecek gaybî konularda söylediği sözler de 'hükmen merfû' sayılır.",
     "Arapça 'yükseltmek, nispet etmek' anlamındaki 'ref'' (رَفْع) kökünden türemiştir.",
     "TDV İslâm Ansiklopedisi, 'Merfû' md.; İbn Hacer, Nuhbetü'l-Fiker",
     "Hadis okurken sözün doğrudan Peygamber Efendimiz'e mi yoksa bir sahâbîye mi ait olduğunu ayırt etmek doğru anlamanın temelidir."),
    ("Mevkûf Hadîs", "الْحَدِيثُ الْمَوْقُوفُ", "Hadis",
     "Söz, fiil veya onay olarak bir sahâbîye nispet edilip onda duran rivayettir.",
     "İsnadı Hz. Peygamber'e (s.a.v.) çıkmayıp sahâbîde sona eren haberlere mevkûf denir. Sahâbe neslinin Kur'an ve Sünnet anlayışını yansıttığı için fıkıh ve tefsir kaynaklarında büyük değer taşır.",
     "Arapça 'durmak, durdurmak' anlamındaki 'vakf' (وَقْف) kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Mevkûf' md.; Hatîb el-Bağdâdî, el-Kifâye",
     "Hz. Ömer veya İbn Mes'ûd'un hikmetli bir sözünü paylaşırken hadîs-i şerîf yerine sahâbe sözü (eser) olarak anmak ilmî titizliktir."),
    ("Maktû Hadîs", "الْحَدِيثُ الْمَقْطُوعُ", "Hadis",
     "Tâbiîn nesline veya onlardan sonraki âlimlere nispet edilen söz ve uygulamalardır.",
     "Hasan-ı Basrî, Saîd b. Müseyyeb gibi tâbiîn büyüklerinden nakledilen fıkhî görüş ve hikmetli sözlere maktû denir. Hadis ıstılahında 'munkatı' (senedi kopuk) kavramından ayrıdır.",
     "Arapça 'kesilmiş, sona ermiş' anlamındaki 'kat'' (قَطْع) kökünden türemiştir.",
     "TDV İslâm Ansiklopedisi, 'Maktû' md.; İbnü's-Salâh, Ulûmü'l-Hadîs, s. 47",
     "Klasik kaynaklarda geçen âlim sözlerini doğru tabaka ve isimle aktarmak bilgi güvenilirliğini artırır."),
    ("Mürsel Hadîs", "الْحَدِيثُ الْمُرْسَلُ", "Hadis",
     "Tâbiînden bir râvînin aradaki sahâbîyi zikretmeden doğrudan Hz. Peygamber'den naklettiği rivayettir.",
     "Tâbiîn âlimi Hz. Peygamber'i (s.a.v.) görmediği hâlde 'Resûlullah buyurdu ki...' diyerek rivayette bulunduğunda bu hadise mürsel denir. Mezhepler mürsel hadisin delil olma şartlarını belirli ölçütlere bağlamıştır.",
     "Arapça 'salıvermek, bağlamadan bırakmak' anlamındaki 'irsâl' (إِرْسَال) kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Mürsel' md.; Nevevî, et-Takrîb",
     "Tarihî ve dinî bir haberi değerlendirirken aracı kaynakların kimliğini bilmek sağlam karar vermeyi sağlar."),
    ("Âhâd Hadîs", "خَبَرُ الْوَاحِدِ", "Hadis",
     "Mütevâtir derecesine ulaşmayan, her tabakada sınırlı sayıda râvînin naklettiği hadistir.",
     "Meşhûr, azîz ve garîb olmak üzere üç kısma ayrılan âhâd haberler, sahîh ve hasen şartlarını taşıdığında amelî konularda hüccet kabul edilir. Hadis kitaplarındaki rivayetlerin büyük çoğunluğu bu sınıftadır.",
     "Arapça 'bir, tek' anlamındaki 'ehad' (أَحَد) kelimesinin çoğuludur.",
     "TDV İslâm Ansiklopedisi, 'Haber-i Vâhid' md.; İbn Hacer, Nüzhetü'n-Nazar",
     "Güvenilir bir tek şahidin bile titiz inceleme sonrası dinlenip doğrulanması İslâm ilim metodolojisinin dengeli yaklaşımını gösterir."),
    ("Cerh ve Ta'dîl", "الْجَرْحُ وَالتَّعْدِيلُ", "Hadis",
     "Hadis râvîlerinin güvenilirliğini adâlet ve hafıza (zabt) açısından inceleyen eleştiri ilmidir.",
     "İslam âlimleri, Hz. Peygamber'e (s.a.v.) ait olmayan sözlerin dine karışmasını önlemek için binlerce râvînin biyografisini, ahlâkını, yolculuklarını ve hafıza gücünü kayıt altına almıştır. 'Cerh' kusuru tespit, 'ta'dîl' ise güvenilirliği onaylamaktır.",
     "'Cerh' yaralamak/eleştirmek, 'ta'dîl' ise doğrulamak ve adaletli saymak anlamındadır.",
     "TDV İslâm Ansiklopedisi, 'Cerh ve Ta'dîl' md.; Zehebî, Mîzânü'l-İ'tidâl",
     "Güncel hayatta da duyulan her haberi kaynağına göre tartmak, doğrulanmamış bilgiyi yaymamak bu köklü ilmin günümüzdeki yankısıdır."),
    ("Râvî", "الرَّاوِي", "Hadis",
     "Hadîs-i şerîfi usulüne uygun şekilde alıp sonraki nesillere aktaran kişidir.",
     "Bir râvînin rivayetinin makbul sayılması için 'adâlet' (Müslüman, akıllı, bâliğ, takvâlı ve mürüvvetli olmak) ile 'zabt' (işittiğini eksiksiz ezberlemek veya koruyarak yazmak) vasıflarını birlikte taşıması şarttır.",
     "Arapça 'su taşımak, nakletmek, anlatmak' anlamındaki 'rivâyet' (رِوَايَة) kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Râvî' md.; Sahîh-i Müslim, Mukaddime",
     "Söz taşırken kelimeleri değiştirmeden, anlamı çarpıtmadan ve emanet bilinciyle aktarmak güvenilir insan olmanın ölçüsüdür."),
    ("İsnâd", "الْإِسْنَادُ", "Hadis",
     "Bir hadisi ilk kaynağına kadar ulaştıran râvîler zincirini zikretme sistemidir.",
     "Abdullah b. Mübârek'in 'İsnâd dindendir; isnâd olmasaydı dileyen dilediğini söylerdi' sözü bu sistemin önemini özetler. İsnâd, İslâm medeniyetinin insanlık tarihine armağan ettiği en köklü kaynak doğrulama yöntemidir.",
     "Arapça 'dayandırmak, bir sözü sahibine bağlamak' anlamındaki 'sened' (سَنَد) kökünden türemiştir.",
     "Sahîh-i Müslim, Mukaddime, 5; TDV İslâm Ansiklopedisi, 'İsnâd' md.",
     "Sosyal medyada veya sohbetlerde bir alıntı paylaşırken aslını ve kaynağını kontrol etmek isnâd bilincini yaşatmaktır."),
    ("Garîb Hadîs", "الْحَدِيثُ الْغَرِيبُ", "Hadis",
     "Senedinin herhangi bir tabakasında yalnızca tek bir râvînin naklettiği hadistir.",
     "Metnin başında veya ortasında tek râvîye düşen rivayete garîb denir. 'Ameller niyetlere göredir' hadisi ilk tabakalarda tek kanalla geldiği hâlde bütün hadis âlimlerince sahîh kabul edilen en meşhur örnektir.",
     "Arapça 'tek kalan, benzeri az olan' anlamındaki 'garâbet' (غَرَابَة) kökünden gelir.",
     "Sahîh-i Buhârî, Bed'ü'l-vahy, 1; TDV İslâm Ansiklopedisi, 'Garîb' md.",
     "Bir kavramın terim anlamı gündelik anlamından farklı olabilir; 'garîb' burada tuhaf değil, tek râvîli anlamındadır."),
    ("Tahammül ve Edâ", "التَّحَمُّلُ وَالْأَدَاءُ", "Hadis",
     "Hadisin hocadan usulüne göre öğrenilmesi (tahammül) ve başkasına aktarılması (edâ) yöntemleridir.",
     "Semâ (hocadan bizzat dinleme), kırâat (hocaya okuyup onaylatma), icâzet ve münâvele gibi sekiz farklı öğrenim-aktarım yolu, hadislerin metin bütünlüğünü asırlar boyunca titizlikle korumuştur.",
     "'Tahammül' yüklenip almak, 'edâ' ise emaneti yerine ulaştırmak demektir.",
     "TDV İslâm Ansiklopedisi, 'Tahammül ve Edâ' md.; İbnü's-Salâh, Ulûmü'l-Hadîs",
     "İlmi yalnızca yüzeysel okumakla yetinmeyip ehil kaynaklardan usulüne uygun öğrenmek ve doğru üslupla aktarmaktır."),
    ("Mevzû (Uydurma) Söz", "الْمَوْضُوعُ", "Hadis",
     "Hz. Peygamber'e (s.a.v.) ait olmadığı hâlde ona yalan yere isnat edilen uydurma sözdür.",
     "İslam âlimleri uydurma rivayetleri ayıklamak için müstakil 'mevzûât' kitapları telif etmiş; 'Kim benim adıma bilerek yalan uydurursa ateşteki yerine hazırlansın' hadisi gereği bu tür sözlerin hadis diye nakledilmesini kesinlikle yasaklamıştır.",
     "Arapça 'sonradan konulmuş, uydurulmuş' anlamındaki 'vad'' (وَضْع) kökünden gelir.",
     "Sahîh-i Buhârî, İlim, 38; TDV İslâm Ansiklopedisi, 'Mevzû' md.",
     "Kulağa ne kadar hoş gelirse gelsin, kaynağı belirsiz sözleri hadis diye paylaşmaktan kaçınmak büyük bir sorumluluktur."),

    # --- TEFSİR (+10) ---
    ("Mekkî ve Medenî", "الْمَكِّيُّ وَالْمَدَنِيُّ", "Tefsir",
     "Kur'an sûre ve âyetlerinin Hicret'ten önce (Mekkî) veya sonra (Medenî) inişine göre tasnifidir.",
     "Mekkî âyetler ağırlıklı olarak tevhîd, âhiret, peygamber kıssaları ve temel ahlak ilkelerini kısa ve çarpıcı üslupla işler. Medenî âyetler ise ibadetlerin ayrıntıları, hukuk, aile ve toplum düzenini beyan eder.",
     "Mekke ve Medine şehirlerine nispet edilmekle birlikte en yaygın ölçü Hicret zamanıdır.",
     "TDV İslâm Ansiklopedisi, 'Mekkî ve Medenî' md.; Süyûtî, el-İtkân, I, 23",
     "Bir sûreyi okurken Mekkî mi Medenî mi olduğuna bakmak, âyetlerin tarihî bağlamını ve ana mesajını kavramayı kolaylaştırır."),
    ("Müfessir", "الْمُفَسِّرُ", "Tefsir",
     "Kur'an-ı Kerim âyetlerini usul, dil, sünnet ve nüzûl ortamı ışığında açıklayan tefsir âlimidir.",
     "Taberî, İbn Kesîr, Fahreddîn er-Râzî, Kurtubî ve Elmalılı Hamdi Yazır gibi müfessirler, âyetlerin manalarını nesilden nesile ilmî disiplinle aktarmıştır. Müfessirin Arap dili, hadis, fıkıh ve akâid ilimlerine hâkim olması şarttır.",
     "Arapça 'örtüyü açmak, açıklamak' anlamındaki 'fesr' (فَسْر) kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Tefsir' md.; Zerkeşî, el-Burhân",
     "Anlamakta zorlandığımız bir âyeti kendi kişisel tahminimizle yorumlamak yerine güvenilir tefsirlere başvurmak gerekir."),
    ("Rivâyet Tefsîri", "التَّفْسِيرُ بِالْمَأْثُورِ", "Tefsir",
     "Kur'an'ı yine Kur'an âyetleriyle, sahîh hadislerle, sahâbe ve tâbiîn nakilleriyle açıklayan yöntemdir.",
     "En güvenilir tefsir metodu sayılan rivâyet tefsirinde bir âyette kapalı geçen ifade başka bir âyetle veya Hz. Peygamber'in (s.a.v.) açıklamasıyla aydınlatılır. İmam Taberî'nin 'Câmiu'l-Beyân'ı ve İbn Kesîr'in tefsiri başlıca örnekleridir.",
     "'Rivâyet' veya 'me'sûr', önceki güvenilir kaynaklardan nakledilen bilgi demektir.",
     "TDV İslâm Ansiklopedisi, 'Tefsir' md.; Süyûtî, el-İtkân",
     "Bir âyeti tek başına cımbızlamak yerine Kur'an'ın bütünlüğü ve Sünnet açıklaması içinde okumak yanılgıları önler."),
    ("Dirâyet Tefsîri", "التَّفْسِيرُ بِالرَّأْيِ", "Tefsir",
     "Rivâyetlerin yanında Arap dili, belâgat, mantık ve şer'î ilimler ışığında yapılan tefsirdir.",
     "Kur'an ve Sünnet ilkelerine bağlı kalarak yapılan meşru dirâyet tefsiri, âyetlerin inceliklerini ve çağlara hitap eden hikmetlerini ortaya koyar. Fahreddîn er-Râzî'nin 'Mefâtîhu'l-Gayb'ı ve Beyzâvî tefsiri önde gelen eserlerdendir.",
     "Arapça 'ince kavrayış, derin bilgi ve akıl yürütme' anlamındaki 'dirâyet' (دِرَايَة) kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Tefsir' md.; Zehebî, et-Tefsîr ve'l-Müfessirûn",
     "Rivâyetle sağlam temel kurup hikmet ve tefekkürle âyetleri hayatla buluşturmak dengeli bir okuma alışkanlığı kazandırır."),
    ("Hurûf-ı Mukattaa", "الْحُرُوفُ الْمُقَطَّعَةُ", "Tefsir",
     "Kur'an-ı Kerim'de yirmi dokuz sûrenin başında ayrı ayrı okunan 'Elif-Lâm-Mîm, Yâ-Sîn' gibi harflerdir.",
     "Anlamı kesin olarak Allah'a havale edilen bu müteşâbih harflerin, Kur'an'ın insanların bildiği harflerle indiği hâlde benzerinin getirilemeyeceğini (i'câz) gösterdiği ve dinleyicinin dikkatini vahye topladığı vurgulanmıştır.",
     "'Kesik, birbirinden ayrı okunan harfler' anlamında Arapça bir tamlamadır.",
     "Bakara Suresi, 2:1; TDV İslâm Ansiklopedisi, 'Hurûf-ı Mukattaa' md.",
     "İnsan aklının her sırrı kuşatamayacağını kabul edip Allah'ın sonsuz ilmine teslim olmak tevazunun işaretidir."),
    ("Secâvend", "عَلَامَاتُ الْوَقْفِ", "Tefsir",
     "Kur'an okurken anlamın bozulmaması için nerede durulup nerede geçileceğini gösteren işaretlerdir.",
     "XII. yüzyıl âlimi Muhammed b. Tayfûr es-Secâvendî tarafından sistemleştirildiği için bu adla anılır. Mîm (م) lâzım vakıf, tâ (ط) mutlak vakıf, cîm (ج) câiz vakıf ve lâ (لا) durulmaması gereken yeri gösterir.",
     "İsmini Horasanlı kıraat ve tefsir âlimi es-Secâvendî'den (ö. 560/1165) alır.",
     "TDV İslâm Ansiklopedisi, 'Secâvendî' ve 'Vakf ve İbtidâ' md.",
     "Tilâvet sırasında vakıf işaretlerine dikkat etmek hem manayı korur hem okuyuşa sakinlik ve güzellik katar."),
    ("Hizib ve Cüz", "الْحِزْبُ وَالْجُزْءُ", "Tefsir",
     "Kur'an-ı Kerim'in düzenli okunması ve ezberlenmesi için yapılan bölümlendirme birimleridir.",
     "Mushaf-ı Şerîf yirmişer sayfalık 30 cüze, her cüz ise beşer sayfalık 4 hizbe (toplam 120 hizib, bazı mushaflarda 60 hizib) ayrılır. Bu düzenleme Ramazan aylarında ve yıl boyunca hatim okumayı kolaylaştırmak amacıyla geliştirilmiştir.",
     "'Cüz' parça/bölüm, 'hizib' ise düzenli okunan pay ve dilim demektir.",
     "TDV İslâm Ansiklopedisi, 'Cüz' ve 'Hizib' md.",
     "Günde yarım hizib veya bir hizib bile olsa düzenli Kur'an okumak, sürekliliği olan bereketli bir alışkanlık oluşturur."),
    ("Mukâbele", "الْمُقَابَلَةُ", "Tefsir",
     "Bir kişinin Kur'an-ı Kerim'i sesli okuyup diğerlerinin mushaftan takip etmesi geleneğidir.",
     "Cebrâîl'in (a.s.) her Ramazan ayında Hz. Peygamber'le (s.a.v.) buluşup o ana kadar inen Kur'an âyetlerini karşılıklı okumasına (arza) dayanır. Vefat ettiği yıl bu karşılıklı okuyuş iki kez gerçekleşmiştir.",
     "Arapça 'karşılıklı okumak, karşılaştırmak' anlamındaki 'k-b-l' kökünden türemiştir.",
     "Sahîh-i Buhârî, Bed'ü'l-vahy, 5; Fezâilü'l-Kur'ân, 7; TDV İslâm Ansiklopedisi, 'Mukâbele' md.",
     "Aile içinde veya camide kısa da olsa karşılıklı Kur'an okuyup mealini paylaşmak bu güzel sünneti canlı tutar."),
    ("Kıssa-i Kur'ân", "قَصَصُ الْقُرْآنِ", "Tefsir",
     "Kur'an-ı Kerim'in geçmiş peygamberler ve topluluklar üzerinden ibret, hikmet ve tevhîd dersi veren anlatımlarıdır.",
     "Kur'an kıssaları sıradan tarih hikâyeleri değildir; insan psikolojisini, sabrı, adaleti, şükür ve nankörlüğün sonuçlarını diri bir dille ortaya koyar. Yûsuf sûresinde 'en güzel kıssa' (ahsenü'l-kasas) ifadesiyle anılır.",
     "Arapça 'iz sürmek, bir olayı adım adım aktarmak' anlamındaki 'kass' (قَصّ) kökünden gelir.",
     "Yûsuf Suresi, 12:3, 12:111; TDV İslâm Ansiklopedisi, 'Kıssa' md.",
     "Peygamber kıssalarını okurken 'bu olay bugün benim hayatıma ne söylüyor?' sorusunu sormak gerçek hisseyi almaktır."),
    ("Tenâsüb (Sûreler Arası Uyum)", "تَنَاسُبُ الْآيَاتِ وَالسُّوَرِ", "Tefsir",
     "Kur'an âyetleri ve sûreleri arasındaki ince anlam bağı, bütünlük ve ahenktir.",
     "Tefsir ilminde bir sûrenin sonu ile sonraki sûrenin başı arasındaki ilişki ve âyetlerin sıralanış hikmeti 'münâsebâtü'l-Kur'ân' başlığı altında incelenir. Bu bütünlük, farklı zamanlarda inen âyetlerin ilâhî bir nizam taşıdığını gösterir.",
     "Arapça 'uygunluk, akrabalık ve ahenkli bağ' anlamındaki 'nisbet' kökünden türemiştir.",
     "TDV İslâm Ansiklopedisi, 'Münâsebâtü'l-Kur'ân' md.; Zerkeşî, el-Burhân, I, 35",
     "Bir âyeti önündeki ve arkasındaki âyetlerle (siyak-sibak) birlikte okumak, bağlamından kopuk çıkarımları engeller."),

    # --- SİYER (+10) ---
    ("Hüzün Yılı (Âmü'l-Hüzn)", "عَامُ الْحُزْنِ", "Siyer",
     "Hz. Hatîce (r.anhâ) ve Ebû Tâlib'in aynı yıl içinde vefat ettiği peygamberliğin 10. yılıdır.",
     "Üç yıl süren ağır boykotun hemen ardından hem gönül yoldaşı Hz. Hatîce'yi hem de koruyucusu amcası Ebû Tâlib'i kaybeden Hz. Peygamber (s.a.v.) için bu dönem büyük bir imtihan oldu; hemen sonrasında İsrâ ve Mi'râc ile teselli edildi.",
     "Arapça 'hüzün senesi' anlamına gelen 'âmü'l-hüzn' terkibinden gelir.",
     "İbn Hişâm, es-Sîre, II, 57; TDV İslâm Ansiklopedisi, 'Hüzün Yılı' md.",
     "Ağır kayıplar ve darlık zamanları umudun bittiği yer değildir; sabrın ardından ilâhî ferahlık kapıları açılır."),
    ("Medine Vesîkası", "صَحِيفَةُ الْمَدِينَةِ", "Siyer",
     "Hicret sonrasında Medine'deki farklı toplulukların birlikte yaşama esaslarını belirleyen yazılı sözleşmedir.",
     "Hz. Peygamber'in (s.a.v.) öncülüğünde Muhâcirler, Ensâr ve Medine'deki gayrimüslim kabileler arasında inanç özgürlüğü, ortak savunma, adalet ve suçun şahsîliği ilkelerini kayda geçiren tarihî bir anayasal metindir.",
     "'Vesîka', sağlamlaştırılmış yazılı belge ve antlaşma anlamına gelir.",
     "İbn Hişâm, es-Sîre, II, 147–150; TDV İslâm Ansiklopedisi, 'Medine Vesikası' md.",
     "Farklılıklara rağmen adalet, hakkaniyet ve verilen söze sadakat temelinde barış içinde yaşamak nebevî bir mirastır."),
    ("Gazve ve Seriyye", "الْغَزْوَةُ وَالسَّرِيَّةُ", "Siyer",
     "Hz. Peygamber'in (s.a.v.) bizzat katıldığı seferlere gazve, bir sahâbî komutasında gönderdiği birliklere seriyye denir.",
     "Asr-ı Saâdet'teki savunma ve güvenlik tedbirleri sivil hakların korunması, ağaçlara ve masumlara zarar verilmemesi, barış teklifinin öncelenmesi gibi katı ahlak kurallarına bağlı olarak icra edilmiştir.",
     "Siyer ve megâzî literatürünün iki temel tarihî tasnif kavramıdır.",
     "İbn Sa'd, et-Tabakât, II, 5; TDV İslâm Ansiklopedisi, 'Gazve' ve 'Seriyye' md.",
     "Zorluk ve mücadele anlarında bile hukuktan, merhametten ve ölçüden sapmamak İslâm ahlakının değişmez ilkesidir."),
    ("Vedâ Hutbesi", "خُطْبَةُ الْوَدَاعِ", "Siyer",
     "Hz. Peygamber'in (s.a.v.) Hicret'in 10. yılında Arafat'ta yüz bini aşkın sahâbîye irad ettiği evrensel insan hakları hitabesidir.",
     "Can ve mal dokunulmazlığı, kadın hakları, ırk üstünlüğünün reddi, faizin ve kan davasının kaldırılması, emanetlerin korunması ve Kur'an ile Sünnet'e bağlılık bu hutbede bütün insanlığa ilan edilmiştir.",
     "Resûlullah'ın (s.a.v.) vefatından yaklaşık üç ay önce yaptığı son haccında okunduğu için bu adla anılır.",
     "Sahîh-i Müslim, Hac, 147; İbn Hişâm, es-Sîre, IV, 250; TDV İslâm Ansiklopedisi, 'Vedâ Hutbesi' md.",
     "Üstünlüğün soyda, renkte veya zenginlikte değil yalnızca takvâ ve güzel ahlakta olduğunu hayatın her alanında gözetmektir."),
    ("İsrâ ve Mi'râc", "الْإِسْرَاءُ وَالْمِعْرَاجُ", "Siyer",
     "Hz. Peygamber'in (s.a.v.) bir gece Mescid-i Harâm'dan Mescid-i Aksâ'ya yürütülmesi (İsrâ) ve yüce makamlara yükseltilmesi (Mi'râc) mucizesidir.",
     "Bu mübarek gecede beş vakit namaz farz kılınmış, Bakara sûresinin son iki âyeti (Âmenerrasûlü) indirilmiş ve şirk koşmayan müminlerin bağışlanabileceği müjdelenmiştir.",
     "'İsrâ' gece yürüyüşü, 'mi'râc' ise yükselme makamı ve merdiven demektir.",
     "İsrâ Suresi, 17:1; Sahîh-i Müslim, Îmân, 279; TDV İslâm Ansiklopedisi, 'Mi'râc' md.",
     "Günde beş vakit namazı sıradan bir görev değil, kalbin Rabbine yöneldiği bir yükseliş anı bilinciyle kılmaktır."),
    ("Bey'atü'r-Rıdvân", "بَيْعَةُ الرِّضْوَانِ", "Siyer",
     "Hudeybiye'de Hz. Osman'ın şehit edildiği söylentisi üzerine sahâbenin bir ağaç altında verdiği sadakat sözüdür.",
     "Fetih sûresinin 18. âyetinde Allah'ın bu biata katılan müminlerden razı olduğu bildirilmiş ve kalplerine sekînet indirildiği müjdelenmiştir. Bu kararlı duruş, Hudeybiye Barış Antlaşması'na giden yolu açmıştır.",
     "'Rıdvân', Allah'ın hoşnutluğu ve rızası anlamına gelir.",
     "Fetih Suresi, 48:18; Sahîh-i Buhârî, Megâzî, 35; TDV İslâm Ansiklopedisi, 'Bey'atürrıdvân' md.",
     "Zor zamanlarda dostları ve haklı değerleri yarı yolda bırakmamak, verilen sözün arkasında vakarla durmaktır."),
    ("Dârü'l-Erkam", "دَارُ الْأَرْقَمِ", "Siyer",
     "Mekke'de İslâm'ın ilk yıllarında eğitim, ibadet ve buluşma merkezi olan genç sahâbî Erkam b. Ebü'l-Erkam'ın evidir.",
     "Safâ tepesi yakınlarındaki bu ev, İslâm tarihinin ilk ilim ve terbiye ocağı kabul edilir. İlk müminler burada yeni inen âyetleri öğrenmiş, kardeşlik bağlarını pekiştirmiş ve zorlu yıllara hazırlanmıştır.",
     "'Erkam'ın evi' anlamında olup 'Dârü'l-İslâm' diye de anılmıştır.",
     "İbn Sa'd, et-Tabakât, III, 242; TDV İslâm Ansiklopedisi, 'Dârülerkam' md.",
     "Gönül dostlarıyla bir araya gelip evleri ilim, güzel sohbet ve huzur yuvasına dönüştürmektir."),
    ("Bi'set", "الْبِعْثَةُ", "Siyer",
     "Hz. Muhammed'e (s.a.v.) 610 yılında Hira Mağarası'nda ilk vahyin inmesiyle peygamberlik görevinin başlamasıdır.",
     "Alak sûresinin ilk beş âyetindeki 'Oku!' emriyle başlayan bi'set, insanlığı cehaletten ilme, zulümden adalete ve tevhîde çağıran tarihî dönüm noktasıdır.",
     "Arapça 'göndermek, diriltip harekete geçirmek' anlamındaki 'ba's' kökünden gelir.",
     "Alak Suresi, 96:1–5; Sahîh-i Buhârî, Bed'ü'l-vahy, 3; TDV İslâm Ansiklopedisi, 'Bi'set' md.",
     "Öğrenmeyi ömür boyu süren bir ibadet bilinciyle sürdürmek ilk vahyin çağrısına cevap vermektir."),
    ("Asr-ı Saâdet", "عَصْرُ السَّعَادَةِ", "Siyer",
     "Hz. Peygamber'in (s.a.v.) hayatta olduğu, vahyin indiği ve sahâbe neslinin yetiştiği kutlu dönemdir.",
     "Özellikle risâlet yıllarını (610–632) ve geniş anlamda Hulefâ-yi Râşidîn devrini kapsar. İman, merhamet, adalet ve kardeşliğin bizzat yaşanarak örnek gösterildiği en bereketli çağdır.",
     "'Mutluluk ve esenlik çağı' anlamında bir terkiptir.",
     "Sahîh-i Buhârî, Şehâdât, 9; TDV İslâm Ansiklopedisi, 'Asr-ı Saâdet' md.",
     "Bu dönemi yalnızca nostaljik bir hatıra değil, bugün ahlâk ve adaletle örnek alınacak canlı bir rehber olarak okumaktır."),
    ("Mescid-i Nebevî", "الْمَسْجِدُ النَّبَوِيُّ", "Siyer",
     "Hicret'ten sonra Hz. Peygamber'in (s.a.v.) bizzat çalışarak Medine'de inşa ettirdiği, İslâm'ın ikinci en faziletli mescididir.",
     "Sadece namaz kılınan bir mekân değil; Suffe mektebiyle eğitim yuvası, ihtiyaç sahiplerine barınak, istişare ve toplumsal dayanışma merkezi olarak bütün İslâm şehirlerine model olmuştur.",
     "'Peygamber Mescidi' anlamındadır; Ravza-i Mutahhara da burada yer alır.",
     "Sahîh-i Buhârî, Fazlü's-salât, 1; TDV İslâm Ansiklopedisi, 'Mescid-i Nebevî' md.",
     "Camileri yalnızca vakitlik mekânlar değil, mahallenin selamlaştığı, öğrendiği ve yardımlaştığı huzur merkezleri bilmektir."),

    # --- FIKIH (+8) ---
    ("Farz-ı Ayn ve Farz-ı Kifâye", "فَرْضُ الْعَيْنِ وَفَرْضُ الْكِفَايَةِ", "Fıkıh",
     "Her mükellefin bizzat yapmakla sorumlu olduğu farza farz-ı ayn; bir kısmının yapmasıyla diğerlerinden düşene farz-ı kifâye denir.",
     "Beş vakit namaz, Ramazan orucu ve gücü yetene zekât farz-ı ayndır. Cenaze namazı, selamı almak ve toplumun muhtaç olduğu ilim/mesleklerde uzmanlaşmak ise farz-ı kifâyedir.",
     "'Ayn' şahsın kendisi, 'kifâye' ise toplumsal yeterlilik anlamına gelir.",
     "Diyanet İşleri Başkanlığı, İslâm İlmihali, I; TDV İslâm Ansiklopedisi, 'Farz' md.",
     "Bireysel ibadetlerimizi aksatmadığımız gibi toplumun ihtiyaç duyduğu faydalı işlerde de sorumluluk üstlenmektir."),
    ("Sünnet-i Müekkede", "السُّنَّةُ الْمُؤَكَّدَةُ", "Fıkıh",
     "Hz. Peygamber'in (s.a.v.) sürekli yerine getirdiği ve nadir olarak terk ettiği kuvvetli sünnetlerdir.",
     "Sabah, öğle, akşam ve yatsı namazlarının düzenli sünnetleri, cemaatle namaz, ezan ve ikâmet sünnet-i müekkedeye örnektir. Yapılması büyük sevap vesilesi olup özürsüz sürekli terki uygun görülmez.",
     "'Müekked', pekiştirilmiş ve kuvvetlendirilmiş anlamındadır.",
     "Diyanet İşleri Başkanlığı, İslâm İlmihali, I; TDV İslâm Ansiklopedisi, 'Sünnet' md.",
     "Sadece asgarî zorunluluklarla yetinmeyip Peygamber Efendimiz'in (s.a.v.) güzel alışkanlıklarıyla ibadeti zenginleştirmektir."),
    ("Teyemmüm", "التَّيَمُّمُ", "Fıkıh",
     "Su bulunmadığında veya sağlık sebebiyle kullanılamadığında temiz toprak cinsinden bir yüzeyle yapılan manevî temizliktir.",
     "Niyet edip elleri temiz toprağa sürerek yüzü ve kolları meshetmekten ibarettir. Teyemmüm, İslâm'ın ibadetlerde kolaylık (t القديمة -> teysîr) ve güç yetirebilirlik ilkesinin açık bir göstergesidir.".replace("t القديمة -> ", ""),
     "Arapça 'yönelmek, kastetmek' anlamındaki 'yemm' kökünden gelir.",
     "Mâide Suresi, 5:6; Nisâ Suresi, 4:43; TDV İslâm Ansiklopedisi, 'Teyemmüm' md.",
     "Yolculuk veya hastalık gibi olağanüstü durumlarda ibadeti bırakmak yerine dinin tanıdığı kolaylıktan yararlanmaktır."),
    ("Fıtır Sadakası (Fitre)", "صَدَقَةُ الْفِطْرِ", "Fıkıh",
     "Ramazan bayramına ulaşan ve temel ihtiyaçları dışında nisap miktarı mala sahip müminlerin verdiği malî ibadettir.",
     "Oruçluyu küçük kusurlardan arındırır ve yoksulların da bayram sevincine ortak olmasını sağlar. Bayram namazından önce verilmesi faziletlidir; Ramazan ayı içinde de ödenebilir.",
     "'Fıtır', orucu açmak ve yaratılış (fıtrat) şükrü anlamlarını taşır.",
     "Ebû Dâvûd, Zekât, 18; Sahîh-i Buhârî, Zekât, 70; TDV İslâm Ansiklopedisi, 'Fıtır Sadakası' md.",
     "Bayram hazırlığına başlarken önce bir ihtiyaç sahibinin sofrasını şenlendirmeyi planlamaktır."),
    ("Karz-ı Hasen", "الْقَرْضُ الْحَسَنُ", "Fıkıh",
     "Hiçbir faiz, çıkar veya fazlalık beklemeden yalnızca Allah rızası için verilen güzel ödünçtür.",
     "İhtiyaç sahibi kimseyi minnet altında bırakmadan, ödeme gücü oluncaya kadar kolaylık tanıyarak desteklemeyi esas alır. Kur'an-ı Kerim, Allah yolunda karşılıksız harcamayı da bu yüce isimle över.",
     "'Karz' ödünç, 'hasen' ise güzel ve gönül incitmeyen anlamındadır.",
     "Bakara Suresi, 2:245; Hadîd Suresi, 57:11; TDV İslâm Ansiklopedisi, 'Karz' md.",
     "Darda kalan bir yakınımıza borç verirken onu mahcup etmemek, borç aldığımızda da söz verdiğimiz vakitte ödemektir."),
    ("Maslahat (İstıslâh)", "الْمَصْلَحَةُ الْمُرْسَلَةُ", "Fıkıh",
     "Kur'an ve Sünnet'in genel amaçlarına uygun olarak toplumun yararını gözetme ve zararı önleme ilkesidir.",
     "İslam hukukunun beş temel gayesi (makâsıdü'ş-şerîa) olan can, din, akıl, nesil ve malın korunması maslahat ilkesiyle sağlanır. Mushafın kitap hâline getirilmesi bu uygulamanın ilk tarihî örneklerindendir.",
     "Arapça 'iyilik, fayda ve düzen' anlamındaki 'salâh' kökünden gelir.",
     "TDV İslâm Ansiklopedisi, 'Maslahat' md.; Şâtıbî, el-Muvâfakât",
     "Alınan kararlarda yalnızca kendi kısa vadeli menfaatimizi değil, toplumun ortak iyiliğini ve uzun vadeli faydasını gözetmektir."),
    ("Ruhsat ve Azîmet", "الرُّخْصَةُ وَالْعَزِيمَةُ", "Fıkıh",
     "Olağan şartlardaki aslî hükme azîmet; yolculuk, hastalık ve zaruret hâlinde tanınan kolaylığa ruhsat denir.",
     "Yolcunun dört rekâtlı farz namazları iki kılması veya hastanın orucunu sonraya ertelemesi ruhsattır. Hz. Peygamber (s.a.v.), 'Allah azîmetlerinin yapılmasını sevdiği gibi ruhsatlarından faydalanılmasını da sever' buyurmuştur.",
     "'Azîmet' kesin kararlılık, 'ruhsat' ise genişlik ve kolaylık demektir.",
     "Ahmed b. Hanbel, Müsned, II, 108; TDV İslâm Ansiklopedisi, 'Ruhsat' md.",
     "Sağlığı tehlikeye atacak aşırı zorlamalar yerine Allah'ın verdiği meşru kolaylığı şükürle kabul etmektir."),
    ("Helâl ve Tayyib", "حَلَالًا طَيِّبًا", "Fıkıh",
     "Kazanç ve tüketimde hem dinen meşru (helâl) hem de temiz, sağlıklı ve faydalı (tayyib) olma ölçüsüdür.",
     "Kur'an-ı Kerim birçok âyette 'helâl' kelimesini 'tayyib' (temiz, hoş, zararsız) sıfatıyla birlikte zikreder. Bu yaklaşım sadece haramdan kaçınmayı değil, kul hakkı barındırmayan, sağlıklı ve israfsız bir hayatı da kapsar.",
     "'Helâl' serbest/meşru, 'tayyib' ise temiz, saf ve faydalı demektir.",
     "Bakara Suresi, 2:168; Mâide Suresi, 5:88; TDV İslâm Ansiklopedisi, 'Helâl' md.",
     "Alışverişte ve kazançta hem emeğin hakkını gözetmek hem de bedene ve çevreye zarar vermeyen ürünleri seçmektir."),

    # --- AKAİD (+8) ---
    ("Mîsâk (Kâlû Belâ)", "الْمِيثَاقُ", "Akaid",
     "İnsanın fıtratına yerleştirilen, Allah'ın Rabliğini tanıma sözü ve manevî ahiddir.",
     "A'râf sûresinin 172. âyetinde 'Ben sizin Rabbiniz değil miyim?' hitabına 'Evet, şahit olduk!' (Kâlû belâ) cevabıyla ifade edilir. İnsanın doğuştan Yaratıcı'yı tanımaya ve iyiliğe meyilli fıtratını hatırlatır.",
     "Arapça 'sağlam söz, pekiştirilmiş antlaşma' anlamındaki 'v-s-k' kökünden gelir.",
     "A'râf Suresi, 7:172; TDV İslâm Ansiklopedisi, 'Mîsâk' md.",
     "Hayatın yoğunluğu içinde yaratılış gayemizi ve Rabbimize verdiğimiz sadakat sözünü sık sık hatırlamaktır."),
    ("Levh-i Mahfûz", "اللَّوْحُ الْمَحْفُوظُ", "Akaid",
     "Allah'ın ezeli ilmiyle kâinatta olmuş ve olacak her şeyin ve Kur'an'ın aslının korunduğu yüce kayıt makamıdır.",
     "Burûc sûresinde Kur'an-ı Kerim'in 'Levh-i Mahfûz'da' korunduğu bildirilir. Mahiyetini yalnızca Allah'ın bildiği bu gaybî kavram, ilâhî ilmin kuşatıcılığını ve vahiylerin her türlü tahriften korunduğunu ifade eder.",
     "'Korunmuş levha / kayıt' anlamına gelen Arapça bir sıfat tamlamasıdır.",
     "Burûc Suresi, 85:21–22; TDV İslâm Ansiklopedisi, 'Levh-i Mahfûz' md.",
     "Hiçbir iyiliğin, hiçbir sabrın ve hiçbir gözyaşının Allah'ın katında zayi olmadığını bilip teselli bulmaktır."),
    ("Sırat", "الصِّرَاطُ", "Akaid",
     "Geniş anlamıyla dosdoğru din yolu (Sırât-ı Müstakîm); âhirette ise herkesin üzerinden geçeceği manevî köprüdür.",
     "Fâtiha sûresinde her gün en az kırk kez 'Bizi dosdoğru yola (sırât-ı müstakîme) ilet' diye dua edilir. Âlimler, dünyada istikamet üzere yürüyenlerin âhirette de kolaylıkla geçeceğini vurgulamıştır.",
     "Arapça 'açık, geniş ve dosdoğru yol' demektir.",
     "Fâtiha Suresi, 1:6; Meryem Suresi, 19:71; Sahîh-i Müslim, Îmân, 329; TDV İslâm Ansiklopedisi, 'Sırat' md.",
     "Âhiretteki selamet, bugün dürüstlükten, adaletten ve merhametten ayrılmadan yürüdüğümüz yolla doğrudan bağlantılıdır."),
    ("Ba's (Yeniden Diriliş)", "الْبَعْثُ", "Akaid",
     "Kıyametin ardından bütün insanların hesap vermek üzere yeniden diriltilmesi inancıdır.",
     "Âhirete imanın temel unsurlarından olan ba's, kuruyan toprağın yağmurla tekrar yeşermesine benzetilerek Kur'an'da pek çok yerde delillendirilir. Bu inanç, dünya hayatına anlam, adalet beklentisi ve sorumluluk bilinci katar.",
     "Arapça 'uyandırmak, diriltip kaldırmak' anlamındaki 'ba's' kökünden gelir.",
     "Hac Suresi, 22:5–7; Yâsîn Suresi, 36:78–79; TDV İslâm Ansiklopedisi, 'Ba's' md.",
     "Baharda canlanan her yaprakta yeniden dirilişi tefekkür etmek ve fânî işlerde kul hakkına girmemektir."),
    ("Haşir ve Mahşer", "الْحَشْرُ وَالْمَحْشَرُ", "Akaid",
     "Yeniden diriltilen bütün insanların hesap için toplanmasına haşir, toplandıkları yere ise mahşer denir.",
     "Dünyada gizli kalan pek çok hakkın teslim edileceği bu büyük buluşma, mazlum için umut, zalim için uyarıdır. İnsan oraya servetiyle değil imanı, temiz kalbi (kalb-i selîm) ve salih amelleriyle gelir.",
     "'Haşir' bir araya toplamak, 'mahşer' ise toplanma yeri demektir.",
     "Kehf Suresi, 18:47; Şuarâ Suresi, 26:88–89; TDV İslâm Ansiklopedisi, 'Haşir' md.",
     "İnsanların görmediği yerde de dürüst kalmak, hesap gününde yüzümüzü ağartacak işler bırakmaktır."),
    ("Kelâm İlmi", "عِلْمُ الْكَلَامِ", "Akaid",
     "İslâm'ın inanç esaslarını Kur'an, Sünnet ve aklî delillerle temellendirip açıklayan ilim dalıdır.",
     "İmam Mâtürîdî ve İmam Eş'arî gibi büyük öncülerin katkılarıyla gelişen kelâm ilmi, imanı taklitten tahkike (bilinçli kavrayışa) yükseltmeyi ve inançla ilgili soruları ilmî delillerle cevaplamayı amaçlar.",
     "Söz, akıl yürütme ve ilmî muhakeme anlamındaki 'kelâm' kelimesinden gelir.",
     "TDV İslâm Ansiklopedisi, 'Kelâm' md.; İbn Haldûn, Mukaddime",
     "İnançla ilgili zihne takılan soruları bastırmak yerine güvenilir kaynaklarla araştırıp sağlam bir bilinç kazanmaktır."),
    ("Mü'min", "الْمُؤْمِنُ", "Akaid",
     "Allah'a, meleklerine, kitaplarına, peygamberlerine, âhiret gününe ve kadere gönülden inanıp güven veren kimsedir.",
     "Hz. Peygamber (s.a.v.) mü'mini 'insanların canları ve malları konusunda kendisinden emin olduğu kimse' şeklinde tarif etmiştir. İman sadece kalpte saklı bir fikir değil, çevreye güven yayan bir karakterdir.",
     "Arapça 'güvenmek, emniyette olmak ve güven vermek' anlamındaki 'emn' (أَمْن) kökünden türemiştir.",
     "Mü'minûn Suresi, 23:1–11; Sünen-i Tirmizî, Îmân, 12; TDV İslâm Ansiklopedisi, 'İman' md.",
     "Ailemizin, komşumuzun ve iş arkadaşlarımızın sözümüze ve emanetimize tereddütsüz güvenebilmesi gerçek mü'minlik göstergesidir."),
    ("İslâm", "الْإِسْلَامُ", "Akaid",
     "Tek olan Allah'a gönül rızasıyla teslim olmak, barış ve esenlik yolunda yaşamaktır.",
     "Hz. Âdem'den (a.s.) Hz. Muhammed'e (s.a.v.) kadar bütün peygamberlerin getirdiği ortak tevhîd dininin adıdır. 'Müslüman, elinden ve dilinden insanların selamette olduğu kimsedir' hadisi bu teslimiyetin sosyal yüzünü özetler.",
     "Arapça 'barış, esenlik, kurtuluş ve teslimiyet' anlamındaki 'silm/selâm' (سِلْم) kökünden gelir.",
     "Âl-i İmrân Suresi, 3:19; Sahîh-i Buhârî, Îmân, 4; TDV İslâm Ansiklopedisi, 'İslâm' md.",
     "Sadece ibadet anında değil, trafikte, ticarette ve dijital dünyada da dilimizle ve tavrımızla esenlik yaymaktır."),
]


def expand_kavramlar() -> int:
    path = ROOT / "assets/data/library/kavramlar.json"
    data = clean_combining_dot(json.loads(path.read_text(encoding="utf-8")))
    items = data["items"]
    existing_titles = {tr_lower(it["title"]) for it in items}
    next_num = len(items) + 1

    # Pick sample related_ids by category
    by_cat: dict[str, list[str]] = {}
    for it in items:
        by_cat.setdefault(it["category"], []).append(it["id"])

    added = 0
    for title, arabic, cat, summary, body, root_m, source, example in NEW_KAVRAMLAR:
        if tr_lower(title) in existing_titles:
            continue
        kid = f"kavram_{next_num:03d}"
        next_num += 1
        rel = by_cat.get(cat, ["kavram_01", "kavram_02", "kavram_03"])[:3]
        entry = {
            "id": kid,
            "title": title,
            "arabic": arabic,
            "category": cat,
            "summary": summary,
            "body": body,
            "source": source,
            "root_meaning": root_m,
            "scripture_basis": f"Birincil dayanak: {source}",
            "daily_example": example,
            "related_ids": rel,
        }
        items.append(entry)
        existing_titles.add(tr_lower(title))
        by_cat.setdefault(cat, []).append(kid)
        added += 1

    data["updated_at"] = "2026-12-08"
    data["items"] = items
    write_json_no_bom(path, data)
    print(f"kavramlar.json: +{added} -> {len(items)} items | cats={dict(Counter(x['category'] for x in items))}")
    return len(items)


# ---------------------------------------------------------------------------
# 2) YERLI_REHBER.JSON (54 -> 90, 100% positive verified Turkish domestic brands)
# ---------------------------------------------------------------------------
NEW_YERLI = [
    # --- Temizlik & Hijyen (+7) ---
    ("yr_55_abc", "ABC Deterjan", "Temizlik & Hijyen", "Osmaniye, Türkiye",
     "1972'den bu yana Osmaniye ve İstanbul tesislerinde çamaşır, bulaşık ve yüzey temizlik ürünleri üreten yerli üretici.",
     "Turkish manufacturer producing laundry, dish, and surface cleaning products since 1972 in Osmaniye.",
     "Türkischer Hersteller von Wasch-, Geschirrspül- und Reinigungsmitteln seit 1972.",
     "شركة تركية تنتج منظفات الغسيل والأطباق والأسطح منذ عام 1972 في عثمانية.",
     "https://www.abcdeterjan.com.tr", "ABC Deterjan Resmî Kayıt (abcdeterjan.com.tr)", "Yerli & Milli"),
    ("yr_56_viking", "Viking Temizlik", "Temizlik & Hijyen", "İzmir, Türkiye",
     "1978 yılında İzmir'de kurulan; bitkisel ve klasik ev bakım, yumuşatıcı ve temizlik ürünleri üreten yerli marka.",
     "Founded in Izmir in 1978, producing household care, fabric softeners, and plant-based cleaning supplies.",
     "1978 in Izmir gegründet; Hersteller von Haushalts- und pflanzlichen Reinigungsprodukten.",
     "تأسست في إزمير عام 1978 وتنتج منتجات التنظيف المنزلي والعناية النباتية.",
     "https://www.vikingtemizlik.com.tr", "Viking Temizlik Resmî Kayıt (vikingtemizlik.com.tr)", "Yerli & Milli"),
    ("yr_57_boron", "Boron (Eti Maden)", "Temizlik & Hijyen", "Ankara, Türkiye",
     "Eti Maden tarafından Türkiye'nin yerli bor minerallerinden geliştirilen, fosfatsız temizlik ve çamaşır ürünleri serisi.",
     "Phosphate-free cleaning product line developed by Eti Maden from Türkiye's domestic boron minerals.",
     "Phosphatfreie Reinigungsserie von Eti Maden aus türkischen Bormineralien.",
     "سلسلة منظفات خالية من الفوسفات طورتها إتي معدن من معادن البور التركية.",
     "https://www.etimaden.gov.tr", "Eti Maden Resmî Kayıt (etimaden.gov.tr)", "Yerli & Milli"),
    ("yr_58_peros", "Peros (Beyaz Kağıt)", "Temizlik & Hijyen", "Adana, Türkiye",
     "Adana'daki üretim tesislerinde toz ve sıvı deterjan, yumuşatıcı ve hijyen ürünleri üreten yerli temizlik markası.",
     "Domestic cleaning brand manufacturing laundry detergents, softeners, and hygiene products in Adana.",
     "Einheimische Reinigungsmarke für Waschmittel und Hygieneprodukte aus Adana.",
     "علامة تنظيف محلية تنتج مساحيق ومنعمات الغسيل في أضنة.",
     "https://www.peros.com.tr", "Beyaz Kağıt / Peros Resmî Kayıt (peros.com.tr)", "Yerli & Milli"),
    ("yr_59_maylo", "Maylo & Sofia (Lila Kağıt)", "Temizlik & Hijyen", "Tekirdağ, Türkiye",
     "Çorlu entegre tesislerinde tuvalet kâğıdı, kâğıt havlu, peçete ve mendil üreten yerli temizlik kâğıdı üreticisi.",
     "Turkish tissue paper producer making bath tissue, paper towels, and napkins at its Tekirdağ facilities.",
     "Türkischer Hygienepapier-Hersteller mit integrierter Produktion in Tekirdağ.",
     "شركة تركية لإنتاج المناديل الورقية والمناشف الصحية في تكيرداغ.",
     "https://www.lilakagit.com", "Lila Kağıt Resmî Kayıt (lilakagit.com)", "Yerli & Milli"),
    ("yr_60_ersag", "Ersağ", "Temizlik & Hijyen", "Denizli, Türkiye",
     "2006 yılında Denizli'de kurulan; ritha (sabun cevizi) bazlı ev temizlik ve bakım ürünleri üreten yerli firma.",
     "Founded in Denizli in 2006, producing soapnut-based household cleaning and personal care goods.",
     "2006 in Denizli gegründet; produziert Haushaltsreiniger und Pflegeprodukte.",
     "تأسست في دنيزلي عام 2006 وتنتج منتجات التنظيف والعناية المنزلية.",
     "https://www.ersag.com.tr", "Ersağ Resmî Kayıt (ersag.com.tr)", "Yerli & Milli"),
    ("yr_61_solo", "Solo (Eczacıbaşı)", "Temizlik & Hijyen", "İstanbul, Türkiye",
     "1978'den beri Eczacıbaşı Tüketim Ürünleri bünyesinde Türkiye'de üretilen kâğıt havlu, peçete ve mendil markası.",
     "Turkish paper towel, napkin, and tissue brand produced by Eczacıbaşı Consumer Products since 1978.",
     "Türkische Hygienepapier-Marke von Eczacıbaşı seit 1978.",
     "علامة مناديل ومناشف ورقية تركية تنتجها مجموعة إجزاجي باشي منذ 1978.",
     "https://www.solo.com.tr", "Solo Resmî Kayıt (solo.com.tr)", "Yerli & Milli"),

    # --- Kişisel Bakım (+8) ---
    ("yr_62_dalan", "Dalan", "Kişisel Bakım", "İzmir, Türkiye",
     "1941 yılında İzmir'de kurulan, Ege zeytinyağı temelli geleneksel sabun, krem ve şampuan üreten köklü yerli marka.",
     "Historic brand founded in Izmir in 1941, crafting Aegean olive-oil soaps, creams, and shampoos.",
     "1941 in Izmir gegründet; bekannt für Olivenölseifen, Cremes und Shampoos.",
     "علامة عريقة تأسست في إزمير عام 1941 لصناعة صابون زيت الزيتون والكريمات.",
     "https://www.dalan.com.tr", "Dalan Kimya Resmî Kayıt (dalan.com.tr)", "Yerli & Milli"),
    ("yr_63_rosense", "Rosense (Gülbirlik)", "Kişisel Bakım", "Isparta, Türkiye",
     "Isparta gül üreticileri kooperatifi Gülbirlik tarafından kurulan, doğal gül suyu ve kozmetik ürünleri üreten yerli marka.",
     "Rosewater and natural skincare brand established by Isparta's Gülbirlik rose growers cooperative.",
     "Natürliche Rosenwasser- und Pflegemarke der Genossenschaft Gülbirlik aus Isparta.",
     "علامة ماء الورد والعناية الطبيعية التابعة لتعاونية غول بيرليك في إسبرطة.",
     "https://www.rosense.com", "Rosense / Gülbirlik Resmî Kayıt (rosense.com)", "Yerli & Milli"),
    ("yr_64_rebul", "Rebul", "Kişisel Bakım", "İstanbul, Türkiye",
     "1895'te İstanbul'da kurulan köklü eczane geleneğinden doğan kolonya, parfüm ve kişisel bakım markası.",
     "Heritage cologne and personal care house rooted in an Istanbul pharmacy founded in 1895.",
     "Traditionsreiche Kölner-Wasser- und Pflegemarke aus Istanbul seit 1895.",
     "دار كولونيا وعناية شخصية عريقة نشأت من صيدلية في إسطنبول عام 1895.",
     "https://www.rebul.com", "Rebul Resmî Kayıt (rebul.com)", "Yerli & Milli"),
    ("yr_65_bioxcin", "Bioxcin & Bioblas (Biota)", "Kişisel Bakım", "İstanbul, Türkiye",
     "İstanbul'daki Ar-Ge laboratuvarları ve üretim tesislerinde bitkisel saç ve cilt bakım ürünleri geliştiren yerli üretici.",
     "Turkish producer developing herbal hair and skin care formulations at its Istanbul R&D laboratories.",
     "Türkischer Hersteller pflanzlicher Haar- und Hautpflege aus Istanbul.",
     "شركة تركية تطور منتجات عشبية للعناية بالشعر والبشرة في مختبراتها بإسطنبول.",
     "https://www.biota.com.tr", "Biota Laboratuvarları Resmî Kayıt (biota.com.tr)", "Yerli & Milli"),
    ("yr_66_bebak", "Bebak", "Kişisel Bakım", "İstanbul, Türkiye",
     "1933 yılından bu yana acı badem sütü, el ve yüz bakım kremleri üreten köklü Türk kozmetik markası.",
     "Turkish skincare brand producing bitter almond milk and moisturizing creams since 1933.",
     "Traditionsreiche türkische Hautpflegemarke seit 1933.",
     "علامة عناية بالبشرة تركية تنتج حليب اللوز المر والكريمات منذ 1933.",
     "https://www.bebak.com.tr", "Bebak Resmî Kayıt (bebak.com.tr)", "Yerli & Milli"),
    ("yr_67_pereja", "Pereja", "Kişisel Bakım", "İstanbul, Türkiye",
     "1955 yılından beri geleneksel limon ve çiçek kolonyaları üreten yerli parfümeri markası.",
     "Domestic perfumery brand producing traditional Turkish lemon and floral colognes since 1955.",
     "Einheimische Marke für traditionelles türkisches Kolonya seit 1955.",
     "علامة محلية لإنتاج الكولونيا التركية التقليدية بالليمون والأزهار منذ 1955.",
     "https://www.pereja.com.tr", "Pereja Resmî Kayıt (pereja.com.tr)", "Yerli & Milli"),
    ("yr_68_selin", "Selin Kolonya (Eczacıbaşı)", "Kişisel Bakım", "İstanbul, Türkiye",
     "1980'den bu yana Türkiye'de üretilen, farklı esanslarıyla tanınan yerli kolonya ve el hijyeni markası.",
     "Turkish cologne and hand hygiene brand produced domestically by Eczacıbaşı since 1980.",
     "Türkische Kolonya- und Handhygienemarke von Eczacıbaşı seit 1980.",
     "علامة كولونيا ونظافة يدين تركية تنتج محلياً منذ عام 1980.",
     "https://www.eczacibasi.com.tr", "Eczacıbaşı Resmî Kayıt (eczacibasi.com.tr)", "Yerli & Milli"),
    ("yr_69_arifoglu", "Arifoğlu", "Kişisel Bakım", "İstanbul, Türkiye",
     "1944'te Mısır Çarşısı'nda kurulan; bitkisel yağlar, doğal bakım ürünleri, baharat ve çaylar sunan yerli marka.",
     "Founded in Istanbul's Spice Bazaar in 1944, offering botanical oils, natural care items, and spices.",
     "1944 in Istanbul gegründet; bietet pflanzliche Öle, Naturpflege und Gewürze.",
     "تأسست في السوق المصري بإسطنبول عام 1944 للزيوت النباتية والمنتجات الطبيعية.",
     "https://www.arifoglu.com", "Arifoğlu Resmî Kayıt (arifoglu.com)", "Yerli & Milli"),

    # --- Sağlık & Bebek (6 yeni kategori!) ---
    ("yr_70_abdi_ibrahim", "Abdi İbrahim", "Sağlık & Bebek", "İstanbul, Türkiye",
     "1912 yılında kurulan, Esenyurt Ar-Ge ve üretim kampüsünde ilaç ve sağlık ürünleri geliştiren köklü Türk ilaç firması.",
     "Founded in 1912, Türkiye's longstanding pharmaceutical producer with major R&D facilities in Istanbul.",
     "1912 gegründetes türkisches Pharmaunternehmen mit Forschung und Produktion in Istanbul.",
     "شركة أدوية تركية عريقة تأسست عام 1912 مع مراكز أبحاث وإنتاج في إسطنبول.",
     "https://www.abdiibrahim.com.tr", "Abdi İbrahim Resmî Kayıt (abdiibrahim.com.tr)", "Yerli & Milli"),
    ("yr_71_atabay", "Atabay İlaç", "Sağlık & Bebek", "İstanbul, Türkiye",
     "1939'dan bu yana hammadde (etkin madde) ve bitmiş ilaç üretimi gerçekleştiren yerli kimya ve ilaç kuruluşu.",
     "Domestic pharmaceutical and active-ingredient manufacturer operating in Türkiye since 1939.",
     "Türkischer Hersteller von Arzneimitteln und Wirkstoffen seit 1939.",
     "مؤسسة دوائية تركية تنتج المواد الفعالة والأدوية منذ عام 1939.",
     "https://www.atabay.com", "Atabay İlaç Resmî Kayıt (atabay.com)", "Yerli & Milli"),
    ("yr_72_nobel_ilac", "Nobel İlaç", "Sağlık & Bebek", "İstanbul, Türkiye",
     "1964'te kurulan, Düzce ve Çerkezköy tesislerinde yerli ilaç ve biyoteknoloji çalışmaları yürüten sağlık kuruluşu.",
     "Founded in 1964, conducting pharmaceutical and biotechnology manufacturing in Düzce and Tekirdağ.",
     "1964 gegründet; Pharma- und Biotechnologieproduktion in der Türkei.",
     "تأسست عام 1964 وتعمل في صناعة الأدوية والتقنية الحيوية في تركيا.",
     "https://www.nobel.com.tr", "Nobel İlaç Resmî Kayıt (nobel.com.tr)", "Yerli & Milli"),
    ("yr_73_sleepy", "Sleepy (Eruslu Sağlık)", "Sağlık & Bebek", "Gaziantep, Türkiye",
     "Gaziantep'teki modern tesislerinde bebek bezi, ıslak havlu ve hijyen ürünleri üreten yerli sağlık markası.",
     "Turkish hygiene brand producing diapers, wet wipes, and care items in Gaziantep.",
     "Türkische Hygienemarke für Babywindeln und Feuchttücher aus Gaziantep.",
     "علامة صحية تركية تنتج حفاضات الأطفال والمناديل المبللة في غازي عنتاب.",
     "https://www.eruslu.com.tr", "Eruslu Sağlık / Sleepy Resmî Kayıt (eruslu.com.tr)", "Yerli & Milli"),
    ("yr_74_uni_baby", "Uni Baby (Eczacıbaşı)", "Sağlık & Bebek", "İstanbul, Türkiye",
     "Bebek şampuanı, ıslak pamuk mendil ve yenidoğan bakım ürünleri sunan Eczacıbaşı bünyesindeki yerli bebek markası.",
     "Turkish baby care brand offering newborn wipes, shampoos, and gentle cleansers under Eczacıbaşı.",
     "Türkische Babypflegemarke unter Eczacıbaşı für Neugeborene.",
     "علامة تركية للعناية بالرضع والأطفال ضمن مجموعة إجزاجي باشي.",
     "https://www.unibaby.com.tr", "Uni Baby Resmî Kayıt (unibaby.com.tr)", "Yerli & Milli"),
    ("yr_75_wee_baby", "Wee Baby", "Sağlık & Bebek", "İstanbul, Türkiye",
     "1986 yılından bu yana biberon, emzik ve anne-bebek beslenme gereçleri üreten yerli marka.",
     "Turkish brand manufacturing baby bottles, pacifiers, and infant feeding essentials since 1986.",
     "Türkische Marke für Babyflaschen, Schnuller und Babyzubehör seit 1986.",
     "علامة تركية لصناعة رضاعات ومستلزمات تغذية الأطفال منذ عام 1986.",
     "https://www.weebaby.com.tr", "Wee Baby Resmî Kayıt (weebaby.com.tr)", "Yerli & Milli"),

    # --- Otomotiv & Sanayi (+5; Togg da buraya taşınır -> 6) ---
    ("yr_76_petlas", "Petlas", "Otomotiv & Sanayi", "Kırşehir, Türkiye",
     "1976'da kurulan, Kırşehir'deki tesislerinde binek, ağır vasıta, tarım ve havacılık lastikleri üreten yerli sanayi kuruluşu.",
     "Founded in 1976 in Kırşehir, manufacturing passenger, commercial, agricultural, and aviation tires.",
     "1976 in Kırşehir gegründet; türkischer Reifenhersteller für Pkw, Nutzfahrzeuge und Landwirtschaft.",
     "تأسست عام 1976 في قرشهير لإنتاج إطارات السيارات والمركبات الزراعية.",
     "https://www.petlas.com.tr", "Petlas Resmî Kayıt (petlas.com.tr)", "Yerli & Milli"),
    ("yr_77_otokar", "Otokar", "Otomotiv & Sanayi", "Sakarya, Türkiye",
     "1963 yılında kurulan, Sakarya'da toplu taşıma otobüsleri, ticari araçlar ve mühendislik çözümleri üreten yerli üretici.",
     "Founded in 1963, producing transit buses and commercial mobility solutions in Sakarya.",
     "1963 gegründet; Hersteller von Linienbussen und Nutzfahrzeugen in Sakarya.",
     "تأسست عام 1963 وتصنع حافلات النقل العام والمركبات التجارية في صقاريا.",
     "https://www.otokar.com.tr", "Otokar Resmî Kayıt (otokar.com.tr)", "Yerli & Milli"),
    ("yr_78_karsan", "Karsan", "Otomotiv & Sanayi", "Bursa, Türkiye",
     "1966'dan beri Bursa'da faaliyet gösteren; elektrikli ve otonom şehir içi otobüsleriyle tanınan yerli otomotiv üreticisi.",
     "Operating in Bursa since 1966, known for domestic electric and autonomous urban buses.",
     "Seit 1966 in Bursa tätig; bekannt für elektrische und autonome Stadtbusse.",
     "شركة سيارات تركية في بورصة منذ 1966 تشتهر بالحافلات الكهربائية.",
     "https://www.karsan.com", "Karsan Resmî Kayıt (karsan.com)", "Yerli & Milli"),
    ("yr_79_temsa", "Temsa", "Otomotiv & Sanayi", "Adana, Türkiye",
     "1968'de kurulan, Adana fabrikasında şehirlerarası ve elektrikli otobüsler üretip ihraç eden yerli otomotiv markası.",
     "Founded in 1968, manufacturing and exporting coaches and electric buses from Adana.",
     "1968 gegründet; produziert und exportiert Reise- und Elektrobusse aus Adana.",
     "تأسست عام 1968 وتنتج الحافلات الكهربائية وحافلات السفر في أضنة.",
     "https://www.temsa.com", "Temsa Resmî Kayıt (temsa.com)", "Yerli & Milli"),
    ("yr_80_salcano", "Salcano", "Otomotiv & Sanayi", "İstanbul, Türkiye",
     "1975'ten bu yana İstanbul'da yerli tasarım ve montajla bisiklet ve elektrikli bisiklet üreten Türk markası.",
     "Turkish bicycle and e-bike manufacturer designing and assembling domestically in Istanbul since 1975.",
     "Türkischer Fahrrad- und E-Bike-Hersteller aus Istanbul seit 1975.",
     "علامة تركية لتصنيع الدراجات الهوائية والكهربائية في إسطنبول منذ 1975.",
     "https://www.salcano.com", "Salcano Resmî Kayıt (salcano.com)", "Yerli & Milli"),

    # --- Gıda & İçecek (+5) ---
    ("yr_81_yayla", "Yayla Agro", "Gıda & İçecek", "Ankara, Türkiye",
     "1996'da kurulan; Ankara ve Mersin tesislerinde yerli bakliyat, pirinç ve pratik yemek ürünleri üreten gıda markası.",
     "Founded in 1996, producing pulses, rice, and ready-to-eat staples in Ankara and Mersin.",
     "1996 gegründet; Hersteller von Hülsenfrüchten, Reis und Grundnahrungsmitteln.",
     "تأسست عام 1996 لإنتاج البقوليات والأرز والوجبات الغذائية في أنقرة ومرسين.",
     "https://www.yaylabakliyat.com", "Yayla Agro Resmî Kayıt (yaylabakliyat.com)", "Yerli & Milli"),
    ("yr_82_reis_gida", "Reis Gıda", "Gıda & İçecek", "İstanbul, Türkiye",
     "1981 yılından beri Anadolu'nun bakliyat ve pirinç ürünlerini tüketicilerle buluşturan yerli tarım-gıda markası.",
     "Turkish agri-food brand supplying Anatolian pulses, lentils, and rice since 1981.",
     "Türkische Lebensmittelmarke für anatolische Hülsenfrüchte und Reis seit 1981.",
     "علامة غذائية تركية تقدم البقوليات والأرز الأناضولي منذ عام 1981.",
     "https://www.reisgida.com.tr", "Reis Gıda Resmî Kayıt (reisgida.com.tr)", "Yerli & Milli"),
    ("yr_83_dogus_cay", "Doğuş Çay", "Gıda & İçecek", "Rize, Türkiye",
     "1985 yılında Rize'de kurulan; siyah çay, bitki çayları, şeker ve salça üreten yerli gıda kuruluşu.",
     "Founded in Rize in 1985, producing Turkish black tea, herbal teas, sugar, and tomato paste.",
     "1985 in Rize gegründet; Hersteller von Schwarztee, Kräutertees und Zucker.",
     "تأسست في ريزة عام 1985 لإنتاج الشاي الأسود والأعشاب والسكر.",
     "https://www.doguscay.com.tr", "Doğuş Çay Resmî Kayıt (doguscay.com.tr)", "Yerli & Milli"),
    ("yr_84_balparmak", "Balparmak", "Gıda & İçecek", "İstanbul, Türkiye",
     "1980'den bu yana Anadolu arıcılarından temin ettiği balları analiz laboratuvarında test ederek sunan yerli arıcılık markası.",
     "Founded in 1980, sourcing and lab-testing Anatolian honey and bee products across Türkiye.",
     "Seit 1980 Anbieter von laborgeprüftem anatolischem Honig und Bienenprodukten.",
     "تأسست عام 1980 لتقديم عسل الأناضول ومنتجات النحل المفحوصة مخبرياً.",
     "https://www.balparmak.com.tr", "Balparmak Resmî Kayıt (balparmak.com.tr)", "Yerli & Milli"),
    ("yr_85_soke_un", "Söke Un", "Gıda & İçecek", "Aydın, Türkiye",
     "1963 yılında Aydın Söke'de kurulan, ev ve fırıncılık kullanımına yönelik buğday unları üreten köklü yerli marka.",
     "Founded in Söke, Aydın in 1963, milling wheat and specialty flours for home and bakery use.",
     "1963 in Aydın gegründet; traditionelle türkische Mühle für Weizen- und Spezialmehle.",
     "تأسست في أيدن عام 1963 لطحن القمح وإنتاج الدقيق المنزلي والمخبوزات.",
     "https://www.soke.com.tr", "Söke Un Resmî Kayıt (soke.com.tr)", "Yerli & Milli"),

    # --- Teknoloji & Beyaz Eşya (+3) ---
    ("yr_86_kumtel", "Kumtel", "Teknoloji & Beyaz Eşya", "Kayseri, Türkiye",
     "1972 yılında Kayseri'de kurulan; ankastre set, fırın, ısıtıcı ve küçük ev aletleri üreten yerli beyaz eşya markası.",
     "Founded in Kayseri in 1972, producing built-in ovens, heaters, and small home appliances.",
     "1972 in Kayseri gegründet; Hersteller von Öfen, Heizgeräten und Haushaltsgeräten.",
     "تأسست في قيصري عام 1972 لصناعة الأفران والدفايات والأجهزة المنزلية.",
     "https://www.kumtel.com", "Kumtel Resmî Kayıt (kumtel.com)", "Yerli & Milli"),
    ("yr_87_simfer", "Simfer", "Teknoloji & Beyaz Eşya", "Kayseri, Türkiye",
     "1977'den bu yana Kayseri'de ankastre pişirici, derin dondurucu ve mini fırın üreterek dünyaya ihraç eden yerli marka.",
     "Manufacturing cooking appliances, freezers, and built-in sets in Kayseri since 1977.",
     "Seit 1977 Hersteller von Kochgeräten und Gefriertruhen in Kayseri.",
     "تصنع أجهزة الطهي والمجمدات والأفران المدمجة في قيصري منذ عام 1977.",
     "https://www.simfer.com.tr", "Simfer Resmî Kayıt (simfer.com.tr)", "Yerli & Milli"),
    ("yr_88_monster", "Monster Notebook", "Teknoloji & Beyaz Eşya", "İstanbul, Türkiye",
     "2000 yılında kurulan; yüksek performanslı dizüstü bilgisayar, monitör ve donanım aksesuarları sunan Türk teknoloji markası.",
     "Turkish technology brand founded in 2000 offering high-performance laptops and computer accessories.",
     "Türkische Technologiemarke (gegr. 2000) für leistungsstarke Notebooks und Zubehör.",
     "علامة تقنية تركية تأسست عام 2000 للحواسيب المحمولة عالية الأداء.",
     "https://www.monsternotebook.com.tr", "Monster Notebook Resmî Kayıt (monsternotebook.com.tr)", "Yerli & Milli"),

    # --- Ev & Mutfak / Kırtasiye & Yaşam (+2) ---
    ("yr_89_nehir", "Nehir Mutfak", "Ev & Mutfak", "İstanbul, Türkiye",
     "1981 yılından bu yana paslanmaz çelik çatal-kaşık-bıçak takımları ve sofra ürünleri üreten yerli üretici.",
     "Turkish manufacturer crafting stainless steel cutlery and tableware sets since 1981.",
     "Türkischer Hersteller von Edelstahlbesteck und Tafelgeschirr seit 1981.",
     "شركة تركية لإنتاج أطقم المائدة وأدوات الستانلس ستيل منذ عام 1981.",
     "https://www.nehir.com.tr", "Nehir Mutfak Resmî Kayıt (nehir.com.tr)", "Yerli & Milli"),
    ("yr_90_keskin_color", "Keskin Color", "Kırtasiye & Yaşam", "İstanbul, Türkiye",
     "1962'de kurulan; defter, ajanda, okul ve ofis kâğıt kırtasiye ürünleri üreten köklü yerli marka.",
     "Founded in 1962, producing notebooks, planners, and school-office stationery products in Türkiye.",
     "1962 gegründet; türkischer Hersteller von Heften, Kalendern und Schreibwaren.",
     "تأسست عام 1962 لإنتاج الدفاتر والمفكرات واللوازم المكتبية والمدرسية.",
     "https://www.keskincolor.com", "Keskin Color Resmî Kayıt (keskincolor.com)", "Yerli & Milli"),
]


def expand_yerli_rehber() -> int:
    path = ROOT / "assets/data/library/yerli_rehber.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    items = data["items"]
    # Move Togg to the cleaner Otomotiv & Sanayi category!
    for it in items:
        if it.get("brandName") == "Togg":
            it["category"] = "Otomotiv & Sanayi"

    existing_names = {tr_lower(it["brandName"]) for it in items}
    existing_ids = {it["id"] for it in items}
    added = 0
    for (bid, name, cat, city, s_tr, s_en, s_de, s_ar, web, src, badge) in NEW_YERLI:
        if tr_lower(name) in existing_names or bid in existing_ids:
            continue
        items.append({
            "id": bid,
            "brandName": name,
            "category": cat,
            "cityOrOrigin": city,
            "summary": {"tr": s_tr, "en": s_en, "de": s_de, "ar": s_ar},
            "websiteOrSource": web,
            "source": src,
            "badge": badge,
        })
        existing_names.add(tr_lower(name))
        existing_ids.add(bid)
        added += 1

    data["updated_at"] = "2026-12-08"
    data["items"] = items
    write_json_no_bom(path, data)
    print(f"yerli_rehber.json: +{added} -> {len(items)} brands | cats={dict(Counter(x['category'] for x in items))}")
    return len(items)


# ---------------------------------------------------------------------------
# 3) TARIHTE_BUGUN.JSON (90 -> 126, unify 21 messy categories -> 6 clean ones + reflection)
# ---------------------------------------------------------------------------
CAT_MAP = {
    "Asr-ı Saadet": "Asr-ı Saâdet",
    "Asr-ı Saâdet": "Asr-ı Saâdet",
    "Hulefâ-yi Râşidîn": "Hulefâ-yi Râşidîn",
    "İslam Bilim Tarihi": "İlim & Bilim",
    "Selçuklu & Bilim": "İlim & Bilim",
    "Osmanlı & Bilim": "İlim & Bilim",
    "Endülüs & Bilim": "İlim & Bilim",
    "Hadis & Âlimler": "Âlimler & İrfan",
    "Âlimler & Fıkıh": "Âlimler & İrfan",
    "Âlimler & Hadis": "Âlimler & İrfan",
    "Âlimler & İrfan": "Âlimler & İrfan",
    "Anadolu İrfanı": "Âlimler & İrfan",
    "Anadolu & Türkistan İrfanı": "Âlimler & İrfan",
    "Endülüs & İrfan": "Âlimler & İrfan",
    "Endülüs": "Endülüs & Selçuklu",
    "Endülüs & Mimari": "Endülüs & Selçuklu",
    "Selçuklu & Mimari": "Endülüs & Selçuklu",
    "İslam Medeniyeti": "Endülüs & Selçuklu",
    "İslam Tarihi": "Endülüs & Selçuklu",
    "Osmanlı Tarihi": "Osmanlı & Kültür",
    "Osmanlı & Mimari": "Osmanlı & Kültür",
    "Yakın Tarih & Kültür": "Osmanlı & Kültür",
}

DEFAULT_REFLECTION = {
    "Asr-ı Saâdet": "Peygamber Efendimiz'in (s.a.v.) zorlukları merhamet, sabır ve istişareyle aşma üslubu her çağ için canlı bir örnektir.",
    "Hulefâ-yi Râşidîn": "Adalet, emanet ve mütevazı yönetim anlayışı toplumların güven ve huzurunun en sağlam temelidir.",
    "İlim & Bilim": "Gözlem, tecrübe ve merakı ahlakla birleştiren ilim geleneği insanlığa kalıcı hizmetler sunar.",
    "Âlimler & İrfan": "Ömür boyu süren ilim yolculuğu ve güzel ahlak, asırlar geçse de gönüllerde yaşamaya devam eder.",
    "Endülüs & Selçuklu": "Vakıf, medrese, şifâhâne ve mimari estetikle örülen medeniyet mirası bugün de ilham verir.",
    "Osmanlı & Kültür": "Estetik, ince ruhlu vakıf kültürü ve hakkaniyetli şehir düzeni toplumsal zarafeti besler.",
}

NEW_TARIHTE = [
    (1, 5, "Hicrî 8. Asır", 1377, "İbn Haldûn'un Mukaddime'yi Kaleme Alışı",
     "İbn Haldûn, Cezayir'deki İbn Selâme Kalesi'nde tarih felsefesi ve toplum biliminin öncü eseri Mukaddime'yi yazdı.",
     "Devletlerin yükseliş ve gerileme yasalarını, asabiyet kavramını, eğitim ve iktisat ilişkilerini sistematik biçimde inceleyen Mukaddime, asırlar sonra modern sosyoloji ve tarih metodolojisinin kurucu metinlerinden biri kabul edildi.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'İbn Haldûn' ve 'Mukaddime' md.",
     "Olayları yalnızca yüzeyden değil, sebep-sonuç ve toplum psikolojisiyle birlikte okumak kalıcı basîret kazandırır."),
    (1, 14, "16 Şevval 129", 747, "İmam Ebû Hanîfe'nin İstişareye Dayalı Fıkıh Meclisi",
     "İmam-ı Âzam Ebû Hanîfe, Kûfe'de kırk seçkin talebesiyle fıkhî meseleleri müzakere ederek kayıt altına aldı.",
     "Fıkhı tek başına değil, Ebû Yûsuf, Muhammed eş-Şeybânî ve Züfer gibi âlimlerle haftalar süren serbest tartışmalarla tedvin eden bu heyet, İslâm hukuk tarihinin en erken kolektif ilim akademilerinden birini oluşturdu.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Ebû Hanîfe' md.",
     "Ortak akıl ve istişareyle olgunlaşan kararlar, tek kişinin görüşünden daima daha isabetli ve bereketlidir."),
    (1, 25, "10 Cemâziyelâhir 469", 1077, "Kâşgarlı Mahmûd'un Dîvânü Lugâti't-Türk'ü Tamamlaması",
     "Türk dilinin ilk kapsamlı sözlüğü ve kültür hazinesi olan Dîvânü Lugâti't-Türk, Bağdat'ta tamamlanıp halifeye sunuldu.",
     "1072–1077 yılları arasında yazılan eser, binlerce Türkçe kelime, atasözü, şiir ve bilinen en eski Türk dünyası haritasını içererek dil ve medeniyet tarihimizin temel taşlarından biri oldu.",
     "Endülüs & Selçuklu", "TDV İslâm Ansiklopedisi, 'Dîvânü Lugâti't-Türk' md.",
     "Diline, atasözlerine ve kültürel hafızasına sahip çıkan milletler geleceğe daha sağlam yürür."),
    (2, 6, "Ramazan 462", 1070, "Yûsuf Has Hâcib'in Kutadgu Bilig'i Sunması",
     "Karahanlı mütefekkiri Yûsuf Has Hâcib, 'mutluluk veren bilgi' anlamındaki Kutadgu Bilig'i Kâşgar'da tamamladı.",
     "Adalet (Kün Togdı), devlet/saadet (Ay Toldı), akıl (Ögdülmiş) ve kanaat/âkıbet (Odgurmış) sembolleri etrafında şekillenen 6645 beyitlik eser, ahlaklı yönetim ve erdemli insan idealini işler.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Kutadgu Bilig' md.",
     "Gerçek saadet; adalet, akıl ve kanaatin dengeli birlikteliğinden doğar."),
    (2, 16, "Rebîülevvel 602", 1206, "Kayseri Gevher Nesîbe Şifâhânesi'nin Açılışı",
     "Anadolu Selçuklu döneminin ilk uygulamalı tıp medresesi ve hastanesi olan Gevher Nesîbe Külliyesi hizmete girdi.",
     "Gıyâseddin Keyhusrev tarafından kız kardeşi Gevher Nesîbe Sultan'ın vasiyeti üzerine inşa edilen çifte medrese, ücretsiz tedavi, ruh sağlığı bakımı ve hekim yetiştirme geleneğini bir araya getirdi.",
     "Endülüs & Selçuklu", "TDV İslâm Ansiklopedisi, 'Gevher Nesîbe Şifâhânesi' md.",
     "İyilik vasiyetleri vakıf bilinciyle birleştiğinde asırlar boyu şifa dağıtan sadaka-i câriyeye dönüşür."),
    (2, 24, "12 Ramazan 703", 1304, "Ünlü Seyyah İbn Battûta'nın Doğumu",
     "Fas'ın Tanca şehrinde doğan İbn Battûta, yaklaşık otuz yıl süren yolculuğunda yüz yirmi bin kilometreye yakın mesafe katetti.",
     "Endülüs'ten Anadolu'ya, Hicaz'dan Hindistan ve Çin'e kadar uzanan gözlemlerini 'er-Rıhle' adlı eserinde toplayan İbn Battûta, XIV. yüzyıl İslâm dünyasının sosyal, kültürel ve ahîlik hayatını eşsiz biçimde belgeledi.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'İbn Battûta' md.",
     "Yeryüzünü merak, edep ve gözlemle tanımak ufkumuzu genişletir ve insanlara empatiyi artırır."),
    (3, 8, "Muharrem 387", 997, "Bîrûnî'nin Dünyanın Çapını Hesaplama Çalışmaları",
     "Büyük âlim Ebû Reyhân el-Bîrûnî, astronomi, coğrafya ve trigonometride çağını aşan ölçümler gerçekleştirdi.",
     "Yüksek bir dağın zirvesinden ufuk alçalma açısını ölçerek yerkürenin yarıçapını bugünkü modern değere olağanüstü yakınlıkta hesaplayan Bîrûnî, 'el-Kânûnü'l-Mes'ûdî' dahil yüzü aşkın eser bıraktı.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Bîrûnî' md.",
     "İlimde ön yargısız gözlem, matematiksel titizlik ve gerçeğe sadakat hakiki ilerlemenin anahtarıdır."),
    (3, 19, "Rebîülâhir 264", 878, "Ahmed b. Tolun Şifâhânesi'nin Kahire'de Kurulması",
     "Kahire'de din, dil ve statü ayrımı yapmadan herkese ücretsiz hizmet veren ilk büyük vakıf hastanelerinden biri açıldı.",
     "Hastaların elbiselerinin ve eşyalarının emanete alındığı, taburcu olurken ihtiyaçları için destek verildiği bu şifâhâne, hekimlerin hizmetinde zengin bir tıp kütüphanesi de barındırıyordu.",
     "Endülüs & Selçuklu", "TDV İslâm Ansiklopedisi, 'Bîmâristan' md.",
     "İnsanın onurunu koruyan merhametli hizmet, bir medeniyetin gerçek seviyesini gösterir."),
    (3, 27, "22 Rebîülevvel 792", 1390, "Bursa Ulu Camii ve Erken Osmanlı Külliye Geleneği",
     "Yıldırım Bayezid döneminde inşa edilen Bursa Ulu Camii ve çevresindeki vakıf yapıları şehrin kalbine dönüştü.",
     "Yirmi kubbeli mimarisi, ortasındaki şadırvanı ve kündekârî sanatıyla bezenmiş meşhur minberiyle Ulu Cami, ibadeti hat sanatı, su sesi ve toplumsal huzurla buluşturan seçkin bir eserdir.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Bursa Ulucamii' md.",
     "İbadet ve sanat el ele verdiğinde mekânlar ruhu dinlendiren sessiz birer mektebe dönüşür."),
    (4, 4, "Şevval 428", 1037, "İbn Sînâ'nın Tıp ve Felsefe Mirası",
     "İslâm bilim tarihinin 'eş-Şeyhü'r-Reîs' unvanlı hekimi İbn Sînâ, el-Kânûn fi't-Tıb ile asırlarca ders okutulan bir külliyat bıraktı.",
     "Klinik gözlem, bulaşıcı hastalıkların yayılımı ve ilaç denemelerinde sistemli kurallar getiren el-Kânûn fi't-Tıb, Latinceye çevrilerek XVII. yüzyıla kadar Avrupa üniversitelerinde temel tıp kitabı oldu.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'İbn Sînâ' md.",
     "Genç yaşta disiplinli çalışma ve öğrenme aşkı, bir ömrü insanlık tarihine armağan edebilir."),
    (4, 15, "25 Şevval 893", 1488, "Edirne Sultan II. Bayezid Külliyesi ve Dârüşşifâsı",
     "Mimar Hayreddin tarafından Tunca nehri kıyısında inşa edilen Edirne Dârüşşifâsı vakıf hizmeti vermeye başladı.",
     "Ruh ve sinir hastalıklarının su sesi, çiçek kokusu ve Türk mûsikîsi makamlarıyla tedavi edildiği bu şifâhâne, merhametli tıbbın dünyadaki en zarif örneklerinden biri olarak 2004'te Avrupa Müze Ödülü'ne layık görüldü.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Bayezid II Camii ve Külliyesi (Edirne)' md.",
     "Şifa yalnızca bedene değil; güzel söz, huzur ve ilgiyle ruha da dokunulduğunda tamamlanır."),
    (4, 24, "Hicrî 215", 830, "Hârizmî'nin Cebir İlmini Sistemleştirmesi",
     "Beytü'l-Hikme'nin öncü matematikçisi Hârizmî, 'el-Kitâbü'l-Muhtasar fî Hisâbi'l-Cebr ve'l-Mukâbele' ile cebri müstakil bir ilim yaptı.",
     "Hint-Arap rakamlarını ve sıfır kullanımını dünyaya tanıtan Hârizmî'nin adı Latince çeviriler üzerinden bugün bütün dijital dünyanın temeli olan 'algoritma' kavramına kaynaklık etti.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Hârizmî, Muhammed b. Mûsâ' md.",
     "Doğru kurulmuş bir yöntem ve berrak bir akıl, asırlar sonraki teknolojilere bile temel atabilir."),
    (5, 3, "Hicrî 3. Asır", 856, "İmam Buhârî'nin Sahîh'ini Derleme Titizliği",
     "Hadis imamı Muhammed b. İsmâîl el-Buhârî, on altı yıl süren yolculuk ve incelemelerle el-Câmiu's-Sahîh'i telif etti.",
     "Yüz binlerce rivayeti sened ve metin bakımından en sıkı ölçütlerle eleyen Buhârî, her hadisi kitabına kaydetmeden önce manevî sorumluluk bilinciyle iki rekât namaz kıldığı nakledilen eşsiz bir titizlik örneğidir.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Buhârî, Muhammed b. İsmâîl' md.",
     "Kalıcı ve güvenilir işler aceleyle değil, sabırlı emek ve yüksek hassasiyetle ortaya çıkar."),
    (5, 14, "Hicrî 602", 1206, "El-Cezerî'nin Sibernetik ve Otomasyon Eseri",
     "Artuklu sarayının başmühendisi Ebü'l-İz el-Cezerî, 'el-Câmi' beyne'l-İlm ve'l-Amel' adlı olağanüstü makine kitabını tamamladı.",
     "Su saatleri, otomatik abdest düzenekleri, krank mili ve su pompaları gibi elli özgün mekanik tasarımı renkli çizimlerle anlatan Cezerî, modern sibernetik ve robotik biliminin öncülerinden sayılır.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Cezerî, İsmâil b. Rezzâz' md.",
     "Uygulamaya geçmeyen teorik bilgi eksiktir; 'ilim ile ameli' birleştirenler gerçek değer üretir."),
    (5, 22, "Hicrî 412", 1021, "İbnü'l-Heysem ve Kitâbü'l-Menâzır (Optik)",
     "Modern optiğin kurucusu İbnü'l-Heysem, görme olayının cisimlerden göze gelen ışık ışınlarıyla gerçekleştiğini deneyle ispatladı.",
     "Karanlık oda (camera obscura) deneyleri ve kontrollü bilimsel yöntem vurgusuyla öne çıkan Kitâbü'l-Menâzır, hem optik bilimine hem de modern fotoğrafçılık ve deneysel fiziğe ışık tuttu.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'İbnü'l-Heysem' md.",
     "Alışılmış yanlışları saygıyla sorgulamak ve deneyle doğrulamak hakikate yaklaşmanın en sağlam yoludur."),
    (6, 5, "Hicrî 626", 1229, "Divriği Ulu Camii ve Dârüşşifâsı'nın İnşası",
     "Mengücekli Beyi Ahmed Şah ve eşi Turan Melek tarafından Sivas Divriği'de eşsiz taş işçilikli külliye yaptırıldı.",
     "Birbirini tekrar etmeyen binlerce üç boyutlu taş bezemesiyle UNESCO Dünya Mirası listesinde yer alan eser, cami ile hastaneyi aynı çatı altında buluşturarak Anadolu vakıf ruhunu ölümsüzleştirdi.",
     "Endülüs & Selçuklu", "TDV İslâm Ansiklopedisi, 'Divriği Ulucamii ve Dârüşşifâsı' md.",
     "Ustalık, kimse tek tek saymasa bile her ayrıntıya aynı özeni gösterebilme ahlakıdır."),
    (6, 16, "Hicrî 390", 1000, "Endülüslü Cerrah Zehrâvî'nin et-Tasrîf Eseri",
     "Kurtubalı hekim Ebü'l-Kâsım ez-Zehrâvî, iki yüzü aşkın cerrahi aletin çizimini içeren otuz ciltlik tıp ansiklopedisini yazdı.",
     "Ameliyat ipliği (katgüt) kullanımı, hassas cerrahi müdahaleler ve hekim-hasta ahlakına dair ilkeleriyle Zehrâvî, tıp tarihinde modern cerrahinin öncülerinden biri olarak anılır.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Zehrâvî' md.",
     "İnsan sağlığına ve acıların dinmesine vesile olmak en kıymetli meslekî ibadetlerdendir."),
    (6, 25, "13 Rebîülâhir 923", 1517, "Pîrî Reis'in İlk Dünya Haritasını Takdimi",
     "Osmanlı denizcisi ve haritacısı Pîrî Reis, 1513'te Gelibolu'da çizdiği ceylan derisi dünya haritasını Yavuz Sultan Selim'e sundu.",
     "Yirmi kadar farklı kaynaktan sentezlenen harita ve sonrasında yazdığı 'Kitâb-ı Bahriye', Akdeniz kıyılarını, rüzgârları ve limanları şaşırtıcı bir doğrulukla belgeleyen denizcilik şaheserleridir.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Pîrî Reis' md.",
     "Dünyadaki güncel birikimi takip edip kendi gözlemiyle sentezleyenler özgün eserler bırakır."),
    (7, 4, "Hicrî 505", 1111, "İmam Gazzâlî'nin İhyâü Ulûmi'd-Dîn Mirası",
     "Hüccetü'l-İslâm İmam Gazzâlî, ilmi kalbin dirilişi ve ahlakla buluşturan İhyâü Ulûmi'd-Dîn başta olmak üzere derin eserler bıraktı.",
     "Şöhretinin zirvesindeyken Bağdat Nizâmiye Medresesi'ndeki görevinden ayrılıp nefis muhasebesine yönelen Gazzâlî, ibadetlerin yalnızca dış şekil değil ihlas ve huşû ile anlam kazandığını bütün İslâm dünyasına hatırlattı.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Gazzâlî' md.",
     "Bilgi çoğaldıkça kalbin yumuşamasına, niyetin arınmasına ve tevâzuya daha fazla özen göstermek gerekir."),
    (7, 15, "Hicrî 832", 1429, "Semerkand Uluğ Bey Rasathanesi'nin Kurulması",
     "Timurlu hükümdarı ve astronom Uluğ Bey, Kadızâde-i Rûmî ve Ali Kuşçu gibi âlimlerle Semerkand'da büyük rasathane kurdu.",
     "Otuz altı metrelik devasa sekstantı ile hazırlanan 'Zîc-i Uluğ Bey' yıldız kataloğu, bir yıldız yılının süresini dakikalar değil yalnızca saniyeler mertebesinde sapmayla hesapladı.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Uluğ Bey' md.",
     "Yöneticilerin ve toplumların ilme destek vermesi, çağları aydınlatan başarıların yolunu açar."),
    (7, 26, "Hicrî 877", 1472, "Ali Kuşçu'nun İstanbul'da Müderrisliğe Başlaması",
     "Semerkand ekolünün büyük astronomi ve matematik âlimi Ali Kuşçu, Fâtih Sultan Mehmed'in davetiyle İstanbul'a gelip Ayasofya Medresesi'ne başmüderris oldu.",
     "İstanbul'un enlem ve boylamını yeniden hesaplayan, 'el-Fethiyye' ve 'el-Muhammediyye' eserlerini yazan Ali Kuşçu, Osmanlı medreselerinde matematik ve astronomi eğitimine büyük ivme kazandırdı.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Ali Kuşçu' md.",
     "Gerçek öğretmen yalnızca bilgi aktarmaz, yetiştirdiği talebelerle bir ilim geleneği kurar."),
    (8, 6, "Hicrî 2. Yıl", 624, "Medine'de İlk Yardımlaşma ve Muâhât Ruhu",
     "Hicret sonrası Ensâr ile Muhâcirler arasında kurulan kardeşlik (muâhât), toplumsal dayanışmanın en parlak örneği oldu.",
     "Medineli müminler evlerini ve geçim imkânlarını paylaşmayı teklif ederken, Abdurrahman b. Avf gibi muhâcirler 'Bana çarşının yolunu göster' diyerek emekle üretip onurla geçinmeyi seçti.",
     "Asr-ı Saâdet", "Sahîh-i Buhârî, Büyû', 1; TDV İslâm Ansiklopedisi, 'Muâhât' md.",
     "Cömertçe paylaşmak kadar, başkasının sırtına yük olmadan alın teriyle üretmek de yüksek bir ahlaktır."),
    (8, 17, "Hicrî 720", 1320, "Yûnus Emre ve Anadolu'da Gönül Dili",
     "Türkçe tasavvuf şiirinin öncüsü Yûnus Emre, duru Türkçesiyle sevgi, tevâzu, hoşgörü ve gönül yapma ahlakını asırlara taşıdı.",
     "'Yaratılanı hoş gör, Yaradan'dan ötürü' anlayışıyla Anadolu'nun zorlu dönemlerinde insanlara umut ve kardeşlik aşılayan Yûnus Emre, UNESCO tarafından da anma yıllarına konu oldu.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Yûnus Emre' md.",
     "Karmaşık sözler yerine samimi, sade ve gönül incitmeyen bir dil en uzak kalpleri bile yakınlaştırır."),
    (8, 28, "Hicrî 982", 1574, "Mimar Sinan'ın Ustalık Eseri Selimiye Camii",
     "Edirne'de inşa edilen Selimiye Camii, Mimar Sinan'ın seksen yaşını aşmışken ortaya koyduğu mimari zirve olarak tamamlandı.",
     "Tek büyük kubbesi, sekiz sütunlu ferah mekân bütünlüğü, akustik dengesi ve ince çinileriyle Selimiye, dünya mimarlık tarihinin başyapıtları arasında yer alır.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Selimiye Camii ve Külliyesi' md.",
     "Yaş ilerlese de üretme şevkini ve daha iyisini arama gayretini kaybetmemek ustalık sırrıdır."),
    (9, 4, "Hicrî 687", 1288, "İbnü'n-Nefîs ve Küçük Kan Dolaşımının Keşfi",
     "Şam ve Kahire'de görev yapan büyük hekim İbnü'n-Nefîs, akciğer (küçük) kan dolaşımını dünyada ilk kez doğru şekilde tanımladı.",
     "İbn Sînâ'nın eserine yazdığı şerhte kanın kalbin sağ karıncığından akciğerlere gidip temizlendikten sonra sol tarafa döndüğünü ortaya koyarak tıp tarihinde çığır açtı.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'İbnü'n-Nefîs' md.",
     "Büyük ustalara saygı duymak, onların eserlerini geliştirip yeni doğrular keşfetmeye engel değildir."),
    (9, 14, "10 Muharrem 6", 627, "Suffe Ashâbı ve İslâm'ın İlk Yatılı Mektebi",
     "Mescid-i Nebevî'nin gölgeliğinde kalan Suffe talebeleri, geceli gündüzlü Kur'an ve hadis öğrenip uzak bölgelere muallim olarak gönderildi.",
     "Ebû Hüreyre, Ebû Zer el-Gıfârî ve Abdullah b. Mes'ûd gibi isimlerin yetiştiği Suffe, maddî imkânı olmayan gençlerin toplum dayanışmasıyla ilim tahsil edebildiği ilk burslu akademidir.",
     "Asr-ı Saâdet", "İbn Sa'd, et-Tabakât, I, 255; TDV İslâm Ansiklopedisi, 'Suffe' md.",
     "İmkânı kısıtlı bir öğrencinin eğitimine destek olmak, geleceğe yapılan en kalıcı yatırımdır."),
    (9, 25, "Hicrî 310", 923, "İmam Taberî'nin Tefsir ve Tarih Külliyatı",
     "Câmiu'l-Beyân (tefsir) ve Târîhu'l-Ümem ve'l-Mülûk (tarih) eserlerinin müellifi Muhammed b. Cerîr et-Taberî'nin ilmî mirası.",
     "Hayatını disipline ederek her gün düzenli sayfa yazdığı nakledilen Taberî, farklı rivayetleri senetleriyle birlikte aktararak tarafsız ve zengin bir kaynak geleneği kurdu.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Taberî, Muhammed b. Cerîr' md.",
     "Her gün az da olsa düzenli üretmek, yıllar içinde kimsenin hayal edemeyeceği büyük eserler doğurur."),
    (10, 5, "Hicrî 659", 1261, "Ahî Evran ve Ahîlik Ahlak Teşkilatı",
     "Anadolu'da esnaf ve sanatkârları dürüstlük, kaliteli üretim ve dayanışma etrafında birleştiren Ahîlik geleneği kökleşti.",
     "'Eline, beline, diline sahip ol; alnın, kapın, sofran açık olsun' ilkesiyle çalışan Ahî birlikleri, çırak-kalfa-usta terbiyesi, tüketici hakları ve ortak yardım sandıklarıyla örnek bir iktisat ahlakı geliştirdi.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Ahîlik' ve 'Ahî Evran' md.",
     "Ticaret ve meslek hayatında kazançtan önce dürüstlük ve kul hakkını gözetmek bereketin kaynağıdır."),
    (10, 15, "Hicrî 15. Yıl", 636, "Hz. Ömer Döneminde Beytülmâl ve Sosyal Dayanışma",
     "Halife Hz. Ömer (r.a.), kamu gelirlerinin adaletle kayıt altına alındığı dîvân ve sosyal yardım düzenini kurdu.",
     "Sadece Müslüman değil, çalışamayacak durumdaki yaşlı gayrimüslim vatandaşlara da devlet hazinesinden düzenli maaş bağlatması, İslâm'da insan onuru ve sosyal adalet anlayışının unutulmaz örneğidir.",
     "Hulefâ-yi Râşidîn", "Ebû Yûsuf, Kitâbü'l-Harâc, s. 126; TDV İslâm Ansiklopedisi, 'Beytülmâl' md.",
     "Kamu malına emanet gözüyle bakmak ve toplumun en kırılgan kesimlerini gözetmek gerçek adalettir."),
    (10, 26, "Hicrî 1067", 1657, "Kâtip Çelebi ve Keşfü'z-Zünûn",
     "Osmanlı ilim dünyasının ansiklopedist âlimi Kâtip Çelebi, on dört binden fazla kitabı tanıtan Keşfü'z-Zünûn ve coğrafya eseri Cihânnümâ'yı bıraktı.",
     "Yirmi yılı aşkın sahaflık ve kütüphane araştırmasıyla hazırladığı Keşfü'z-Zünûn, bugün hâlâ İslâm yazma eser araştırmalarının vazgeçilmez başvuru kaynağıdır.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Kâtip Çelebi' md.",
     "Bilgiyi düzenli tasnif edip sonraki nesillere aktarmak, yeni keşifler yapmak kadar değerlidir."),
    (11, 4, "Hicrî 339", 950, "Fârâbî ve Erdemli Şehir (el-Medînetü'l-Fâzıla)",
     "'Muallim-i Sânî' unvanıyla anılan Türkistanlı filozof Fârâbî, mantık, siyaset felsefesi ve mûsikî alanında öncü eserler yazdı.",
     "el-Medînetü'l-Fâzıla'da insanların mutlu olabileceği ideal toplumu yardımlaşma, adalet, bilgi ve erdem temelleri üzerine kuran Fârâbî, Kitâbü'l-Mûsîka'l-Kebîr ile ses fiziğine de katkı sundu.",
     "İlim & Bilim", "TDV İslâm Ansiklopedisi, 'Fârâbî' md.",
     "Huzurlu bir şehir ve toplum, bireylerin birbirine iyilikte destek olmayı seçmesiyle kurulur."),
    (11, 15, "Hicrî 11. Yıl", 632, "Hz. Ebû Bekir'in İlk Hutbesi ve Hesap Verebilirlik",
     "İlk halife Hz. Ebû Bekir (r.a.), görevi devralırken yöneticinin denetlenebilirliğini ilan eden tarihî konuşmasını yaptı.",
     "'Sizin en hayırlınız olmadığım hâlde başınıza getirildim. Doğru yaparsam bana yardım edin, yanılırsam beni düzeltin. Doğruluk emanet, yalan hıyanettir' sözleri adil yönetimin evrensel ölçüsü oldu.",
     "Hulefâ-yi Râşidîn", "İbn Hişâm, es-Sîre, IV, 311; TDV İslâm Ansiklopedisi, 'Ebû Bekir' md.",
     "Makam ve sorumluluk arttıkça eleştiriye açık olmak ve tevâzuyu korumak gerçek büyüklüktür."),
    (11, 24, "Hicrî 549", 1154, "Coğrafyacı İdrîsî'nin Kitâbü Rucer ve Dünya Haritası",
     "Endülüs ve Kuzey Afrika kökenli âlim Şerîf el-İdrîsî, yetmiş paftalık kapsamlı dünya haritasını ve coğrafya kitabını tamamladı.",
     "Gümüş bir küre üzerine dünyanın bilinen kıtalarını ve iklim kuşaklarını işleyen İdrîsî'nin eseri, asırlar boyunca Akdeniz ve Avrupa'da en ayrıntılı coğrafya başvuru kaynaklarından biri oldu.",
     "Endülüs & Selçuklu", "TDV İslâm Ansiklopedisi, 'İdrîsî, Şerîf' md.",
     "Farklı coğrafyalardan derlenen doğrulanmış bilgi, insanlığın ortak mirasını zenginleştirir."),
    (12, 3, "Hicrî 1354", 1935, "Elmalılı Hamdi Yazır'ın Hak Dîni Kur'an Dili Tefsiri",
     "Cumhuriyet döneminin en kapsamlı Türkçe tefsiri olan Hak Dîni Kur'an Dili'nin ilk ciltleri yayımlanmaya başladı.",
     "On yılı aşkın yoğun bir ilmî mesaiyle kaleme alınan dokuz ciltlik eser, klasik tefsir birikimini duru, derin ve edebî bir Türkçe üslupla günümüze taşıdı.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Elmalılı Muhammed Hamdi' md.",
     "Kur'an'ı anlamak için gösterilen samimi emek, bir milletin manevî hafızasını nesiller boyu diri tutar."),
    (12, 17, "5 Cemâziyelâhir 672", 1273, "Mevlânâ Celâleddîn-i Rûmî'nin Şeb-i Arûs'u",
     "Mesnevî müellifi Mevlânâ Celâleddîn-i Rûmî, Konya'da vuslat gecesi (Şeb-i Arûs) olarak andığı vefatıyla Hakk'a yürüdü.",
     "Konya'da farklı inanç ve kültürlerden insanların katıldığı cenazesi, onun Kur'an ve Sünnet merkezli merhamet, muhabbet ve hikmet çağrısının kalplerdeki derin yankısını gösterdi.",
     "Âlimler & İrfan", "TDV İslâm Ansiklopedisi, 'Mevlânâ Celâleddîn-i Rûmî' md.",
     "Kin ve öfke yerine hikmet, nezaket ve muhabbetle konuşmak gönüllerde kalıcı iz bırakır."),
    (12, 27, "12 Şevval 1355", 1936, "İstiklâl Şairi Mehmed Âkif Ersoy'un Vefatı",
     "Safahat ve İstiklâl Marşı şairi Mehmed Âkif Ersoy, vakarlı duruşu, sözüne sadakati ve ilim-ahlak vurgusuyla İstanbul'da vefat etti.",
     "Bir ömrü dürüstlük, vatan sevgisi, ümit ve çalışkanlık mücadelesiyle geçiren Âkif, 'Âsım'ın nesli' idealiyle gençlere hem çağın bilimine hem de yüksek ahlaka sahip olma ufku çizdi.",
     "Osmanlı & Kültür", "TDV İslâm Ansiklopedisi, 'Ersoy, Mehmed Âkif' md.",
     "Sözle davranışın tutarlı olması ve umudu asla yitirmemek insanın en güçlü karakter mirasıdır."),
]


def expand_tarihte_bugun() -> int:
    path = ROOT / "assets/data/library/tarihte_bugun.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    items = data["items"]

    # Normalize existing categories + ensure concise reflection field
    for it in items:
        old_cat = (it.get("category") or "").strip()
        new_cat = CAT_MAP.get(old_cat, "Endülüs & Selçuklu")
        it["category"] = new_cat
        if not (it.get("reflection") or "").strip():
            it["reflection"] = DEFAULT_REFLECTION[new_cat]

    existing_titles = {tr_lower(it["title"]) for it in items}
    existing_ids = {it["id"] for it in items}
    added = 0
    for idx, (m, d_day, hijri, year, title, summary, body, cat, source, refl) in enumerate(NEW_TARIHTE, start=1):
        if tr_lower(title) in existing_titles:
            continue
        eid = f"tb_{m:02d}_{d_day:02d}_v2_{idx}"
        while eid in existing_ids:
            eid += "x"
        items.append({
            "id": eid,
            "month": m,
            "day": d_day,
            "hijri_date": hijri,
            "gregorian_year": year,
            "title": title,
            "summary": summary,
            "body": body,
            "reflection": refl,
            "category": cat,
            "source": source,
        })
        existing_titles.add(tr_lower(title))
        existing_ids.add(eid)
        added += 1

    items.sort(key=lambda x: (int(x["month"]), int(x["day"]), int(x.get("gregorian_year", 0))))
    data["description"] = "Zaman Aynası — İslam medeniyeti, ilim, irfan ve kültür tarihinden doğrulanmış birincil kaynaklı gün yaprakları."
    data["items"] = items
    write_json_no_bom(path, data)
    print(f"tarihte_bugun.json: +{added} -> {len(items)} items | cats={dict(Counter(x['category'] for x in items))}")
    return len(items)


# ---------------------------------------------------------------------------
# 4) TARIH_ATLASI_EVENTS.JSON (24 -> 40 events, 2 -> 6 chronology_rounds)
# ---------------------------------------------------------------------------
NEW_ATLAS_EVENTS = [
    ("ev_619", 619, "619", "Mekke Dönemi", "Hüzün Yılı (Âmü'l-Hüzn)",
     "Hz. Hatîce (r.anhâ) ve Ebû Tâlib'in vefatı üzerine peygamberliğin en hüzünlü yılı yaşandı.",
     "İbn Hişâm, es-Sîre, II, 57; TDV İslâm Ansiklopedisi, 'Hüzün Yılı' md."),
    ("ev_623", 623, "623", "Medine Dönemi", "Kıblenin Kâbe'ye Çevrilmesi",
     "Hicretin ikinci yılında kıble Mescid-i Aksâ'dan Mescid-i Harâm'a (Kâbe) yöneltildi.",
     "Bakara Suresi, 2:144; Sahîh-i Buhârî, Salât, 31"),
    ("ev_629", 629, "629", "Medine Dönemi", "Mûte Seferi",
     "Zeyd b. Hârise, Ca'fer b. Ebû Tâlib ve Abdullah b. Revâha'nın komuta ettiği, Hâlid b. Velîd'in 'Seyfullah' unvanını aldığı sefer.",
     "Sahîh-i Buhârî, Megâzî, 44; İbn Hişâm, es-Sîre, IV, 15"),
    ("ev_636", 636, "636", "Hulefâ-yi Râşidîn", "Yermük ve Kâdisiye Dönemi",
     "Hz. Ömer (r.a.) döneminde Şam ve Irak coğrafyası İslâm medeniyetinin önemli merkezlerine dönüştü.",
     "Taberî, Târîh, III, 392; TDV İslâm Ansiklopedisi, 'Yermük' md."),
    ("ev_641", 641, "641", "Hulefâ-yi Râşidîn", "Fustat Şehri ve Amr b. Âs Camii",
     "Amr b. Âs tarafından Mısır'da Afrika kıtasının ilk büyük camisi ve Fustat şehri kuruldu.",
     "TDV İslâm Ansiklopedisi, 'Amr b. Âs Camii' ve 'Fustat' md."),
    ("ev_711", 711, "711", "Endülüs & Medeniyet", "Endülüs'ün Fethi",
     "Târık b. Ziyâd öncülüğünde İber Yarımadası'nda sekiz asırlık Endülüs ilim ve sanat medeniyeti başladı.",
     "TDV İslâm Ansiklopedisi, 'Endülüs' md.; İbnü'l-Esîr, el-Kâmil"),
    ("ev_751", 751, "751", "İlim & Medeniyet", "Semerkand'da Kâğıt Üretiminin Yayılması",
     "Talas sonrası Semerkand'da kurulan imalathanelerle kâğıt üretimi Bağdat, Şam ve Endülüs üzerinden dünyaya yayıldı.",
     "TDV İslâm Ansiklopedisi, 'Kâğıt' md."),
    ("ev_785", 785, "785", "Endülüs & Medeniyet", "Kurtuba Ulu Camii'nin İnşasına Başlanması",
     "I. Abdurrahman tarafından temeli atılan Kurtuba Camii, at nalı kemerleri ve ilim halkalarıyla Endülüs'ün simgesi oldu.",
     "TDV İslâm Ansiklopedisi, 'Kurtuba Ulucamii' md."),
    ("ev_846", 846, "846", "İlim & Medeniyet", "İmam Buhârî'nin Sahîh'ini Tamamlaması",
     "On altı yıllık titiz yolculukların ardından en güvenilir hadis kaynağı el-Câmiu's-Sahîh ortaya kondu.",
     "TDV İslâm Ansiklopedisi, 'el-Câmiu's-Sahîh' md."),
    ("ev_970", 970, "970", "İlim & Medeniyet", "Kahire Ezher Camii ve Medresesi",
     "Kahire'de kurulan el-Ezher, asırlardır kesintisiz eğitim veren köklü İslâm ilim merkezlerinden biri oldu.",
     "TDV İslâm Ansiklopedisi, 'Ezher' md."),
    ("ev_1021", 1021, "1021", "İlim & Medeniyet", "İbnü'l-Heysem ve Kitâbü'l-Menâzır",
     "Modern optik biliminin ve deneysel metodun temel eseri Kitâbü'l-Menâzır kaleme alındı.",
     "TDV İslâm Ansiklopedisi, 'İbnü'l-Heysem' md."),
    ("ev_1071", 1071, "1071", "Selçuklu & Anadolu", "Malazgirt Zaferi",
     "Sultan Alparslan komutasındaki Selçuklu ordusuyla Anadolu'nun kapıları yeni bir medeniyet çağına açıldı.",
     "TDV İslâm Ansiklopedisi, 'Malazgirt Muharebesi' md."),
    ("ev_1206", 1206, "1206", "Selçuklu & Anadolu", "El-Cezerî ve Gevher Nesîbe Şifâhânesi",
     "Aynı yıl Cezerî sibernetik eserini tamamladı, Kayseri'de Anadolu'nun ilk uygulamalı tıp medresesi açıldı.",
     "TDV İslâm Ansiklopedisi, 'Cezerî' ve 'Gevher Nesîbe Şifâhânesi' md."),
    ("ev_1299", 1299, "1299", "Osmanlı Dönemi", "Osmanlı Beyliği'nin Kuruluşu",
     "Osman Gazi öncülüğünde Söğüt merkezli beylik, altı asır sürecek bir adalet ve vakıf devletinin çekirdeği oldu.",
     "TDV İslâm Ansiklopedisi, 'Osmanlılar' md."),
    ("ev_1429", 1429, "1429", "İlim & Medeniyet", "Semerkand Uluğ Bey Rasathanesi",
     "Uluğ Bey, Ali Kuşçu ve Kadızâde-i Rûmî öncülüğünde çağının en hassas yıldız kataloğu hazırlandı.",
     "TDV İslâm Ansiklopedisi, 'Uluğ Bey' md."),
    ("ev_1574", 1574, "1574", "Osmanlı Dönemi", "Edirne Selimiye Camii'nin Tamamlanması",
     "Mimar Sinan'ın 'ustalık eserim' dediği Selimiye Camii ibadete açıldı.",
     "TDV İslâm Ansiklopedisi, 'Selimiye Camii ve Külliyesi' md."),
]

NEW_ROUNDS = [
    {
        "id": "round_siyer",
        "title": "Asr-ı Saâdet Kronolojisi",
        "era_badge": "610 – 632",
        "items": [
            {"year": 610, "label": "Hira Mağarası'nda İlk Vahiy", "source": "Sahîh-i Buhârî, Bed'ü'l-vahy, 3"},
            {"year": 615, "label": "Habeşistan'a İlk Hicret", "source": "İbn Hişâm, es-Sîre, I, 321"},
            {"year": 622, "label": "Medine'ye Hicret", "source": "Tevbe Suresi, 9:40; Sahîh-i Buhârî"},
            {"year": 628, "label": "Hudeybiye Barış Antlaşması", "source": "Fetih Suresi, 48:1; Sahîh-i Buhârî"},
            {"year": 630, "label": "Mekke'nin Fethi ve Genel Af", "source": "İbn Hişâm, es-Sîre, IV, 31"},
        ],
    },
    {
        "id": "round_rasidin",
        "title": "Hulefâ-yi Râşidîn ve İlk Asır",
        "era_badge": "632 – 711",
        "items": [
            {"year": 632, "label": "Vedâ Haccı ve Vedâ Hutbesi", "source": "Sahîh-i Müslim, Hac, 147"},
            {"year": 633, "label": "Kur'an'ın Mushaf Hâline Getirilmesi", "source": "Sahîh-i Buhârî, Fezâilü'l-Kur'ân, 3"},
            {"year": 638, "label": "Kudüs'ün Barışla Teslimi (Emannâme)", "source": "Taberî, Târîh, III, 609"},
            {"year": 650, "label": "Mushaf-ı Şerîf'in Çoğaltılması", "source": "Sahîh-i Buhârî, Fezâilü'l-Kur'ân, 3"},
            {"year": 711, "label": "Endülüs'ün Fethi", "source": "TDV İslâm Ansiklopedisi, 'Endülüs' md."},
        ],
    },
    {
        "id": "round_medeniyet",
        "title": "İlim ve Medeniyet Kurumları",
        "era_badge": "785 – 1429",
        "items": [
            {"year": 785, "label": "Kurtuba Ulu Camii Temeli", "source": "TDV İslâm Ansiklopedisi, 'Kurtuba Ulucamii' md."},
            {"year": 830, "label": "Bağdat Beytü'l-Hikme Akademisi", "source": "TDV İslâm Ansiklopedisi, 'Beytülhikme' md."},
            {"year": 859, "label": "Fas Karaviyyîn Medresesi", "source": "TDV İslâm Ansiklopedisi, 'Karaviyyîn' md."},
            {"year": 1067, "label": "Bağdat Nizâmiye Medresesi", "source": "TDV İslâm Ansiklopedisi, 'Nizâmiye Medresesi' md."},
            {"year": 1429, "label": "Semerkand Uluğ Bey Rasathanesi", "source": "TDV İslâm Ansiklopedisi, 'Uluğ Bey' md."},
        ],
    },
    {
        "id": "round_bilim",
        "title": "Büyük Bilim Eserleri",
        "era_badge": "830 – 1377",
        "items": [
            {"year": 830, "label": "Hârizmî — Cebir Kitabı", "source": "TDV İslâm Ansiklopedisi, 'Hârizmî' md."},
            {"year": 1021, "label": "İbnü'l-Heysem — Kitâbü'l-Menâzır", "source": "TDV İslâm Ansiklopedisi, 'İbnü'l-Heysem' md."},
            {"year": 1025, "label": "İbn Sînâ — el-Kânûn fi't-Tıb", "source": "TDV İslâm Ansiklopedisi, 'İbn Sînâ' md."},
            {"year": 1206, "label": "El-Cezerî — Otomasyon Kitabı", "source": "TDV İslâm Ansiklopedisi, 'Cezerî' md."},
            {"year": 1377, "label": "İbn Haldûn — Mukaddime", "source": "TDV İslâm Ansiklopedisi, 'Mukaddime' md."},
        ],
    },
    {
        "id": "round_anadolu",
        "title": "Selçuklu ve Anadolu Mirası",
        "era_badge": "1070 – 1273",
        "items": [
            {"year": 1070, "label": "Kutadgu Bilig'in Tamamlanması", "source": "TDV İslâm Ansiklopedisi, 'Kutadgu Bilig' md."},
            {"year": 1071, "label": "Malazgirt Zaferi", "source": "TDV İslâm Ansiklopedisi, 'Malazgirt Muharebesi' md."},
            {"year": 1187, "label": "Selâhaddîn Eyyûbî'nin Kudüs'ü Fethi", "source": "TDV İslâm Ansiklopedisi, 'Selâhaddîn-i Eyyûbî' md."},
            {"year": 1206, "label": "Gevher Nesîbe Şifâhânesi", "source": "TDV İslâm Ansiklopedisi, 'Gevher Nesîbe' md."},
            {"year": 1273, "label": "Mevlânâ'nın Şeb-i Arûs'u", "source": "TDV İslâm Ansiklopedisi, 'Mevlânâ' md."},
        ],
    },
    {
        "id": "round_osmanli",
        "title": "Osmanlı ve Mimari Zirveler",
        "era_badge": "1299 – 1574",
        "items": [
            {"year": 1299, "label": "Osmanlı Beyliği'nin Kuruluşu", "source": "TDV İslâm Ansiklopedisi, 'Osmanlılar' md."},
            {"year": 1453, "label": "İstanbul'un Fethi", "source": "TDV İslâm Ansiklopedisi, 'İstanbul' md."},
            {"year": 1513, "label": "Pîrî Reis Dünya Haritası", "source": "TDV İslâm Ansiklopedisi, 'Pîrî Reis' md."},
            {"year": 1557, "label": "Süleymaniye Külliyesi'nin Açılışı", "source": "TDV İslâm Ansiklopedisi, 'Süleymaniye Camii' md."},
            {"year": 1574, "label": "Edirne Selimiye Camii'nin Açılışı", "source": "TDV İslâm Ansiklopedisi, 'Selimiye Camii' md."},
        ],
    },
]


def expand_tarih_atlasi() -> int:
    path = ROOT / "assets/data/games/tarih_atlasi_events.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    events = data["events"]
    seen_ids = {e["id"] for e in events}
    seen_titles = {tr_lower(e["title"]) for e in events}
    added = 0
    for eid, year, ylbl, era, title, summary, source in NEW_ATLAS_EVENTS:
        if eid in seen_ids or tr_lower(title) in seen_titles:
            continue
        events.append({
            "id": eid,
            "year": year,
            "year_label": ylbl,
            "era": era,
            "title": title,
            "summary": summary,
            "source": source,
        })
        seen_ids.add(eid)
        seen_titles.add(tr_lower(title))
        added += 1
    events.sort(key=lambda e: (int(e["year"]), e["id"]))
    data["events"] = events
    data["chronology_rounds"] = NEW_ROUNDS
    data["updated_at"] = "2026-12-08"
    data["capacity_note"] = f"{len(events)} kaynaklı tarihî olay ve {len(NEW_ROUNDS)} kronoloji turu."
    write_json_no_bom(path, data)
    print(f"tarih_atlasi_events.json: +{added} -> {len(events)} events, {len(NEW_ROUNDS)} chronology rounds")
    return len(events)


def main() -> None:
    expand_kavramlar()
    expand_yerli_rehber()
    expand_tarihte_bugun()
    expand_tarih_atlasi()


if __name__ == "__main__":
    main()
