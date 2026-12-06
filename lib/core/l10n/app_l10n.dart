import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../features/prayer_times/prayer_times_models.dart';
import '../security/secure_prefs.dart';

/// Desteklenen 4 kurumsal uygulama dili (TR · EN · DE · AR — Arapça tam RTL).
enum AppLanguage {
  tr(code: 'tr', country: 'TR', nativeLabel: 'Türkçe', shortCode: 'TR', isRtl: false),
  en(code: 'en', country: 'US', nativeLabel: 'English', shortCode: 'EN', isRtl: false),
  de(code: 'de', country: 'DE', nativeLabel: 'Deutsch', shortCode: 'DE', isRtl: false),
  ar(code: 'ar', country: 'SA', nativeLabel: 'العربية', shortCode: 'AR', isRtl: true);

  const AppLanguage({
    required this.code,
    required this.country,
    required this.nativeLabel,
    required this.shortCode,
    required this.isRtl,
  });

  final String code;
  final String country;
  final String nativeLabel;
  final String shortCode;
  final bool isRtl;

  Locale get locale => Locale(code, country);

  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  static AppLanguage fromCode(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'en' => AppLanguage.en,
      'de' => AppLanguage.de,
      'ar' => AppLanguage.ar,
      _ => AppLanguage.tr,
    };
  }
}

/// Tüm desteklenen diller için `intl` tarih sembollerini güvenli biçimde başlatır.
bool _intlInitialized = false;

Future<void> ensureIntlDateFormattingInitialized() async {
  if (_intlInitialized) return;
  for (final String localeTag in const <String>['tr_TR', 'en_US', 'de_DE', 'ar_SA']) {
    try {
      await initializeDateFormatting(localeTag);
    } catch (_) {}
  }
  _intlInitialized = true;
}

/// Aktif `Localizations.localeOf(context)` değerine göre `intl` tarih biçimlendirir.
/// Test ortamında sembol tablosu henüz yüklenmemişse çökmeden yerel yedeğe düşer.
String formatLocalizedDate(
  BuildContext context,
  DateTime date, {
  String pattern = 'd MMMM y, EEEE',
}) {
  final Locale? locale = Localizations.maybeLocaleOf(context);
  final String langCode = (locale?.languageCode ?? 'tr').toLowerCase();
  final String tag = switch (langCode) {
    'en' => 'en_US',
    'de' => 'de_DE',
    'ar' => 'ar_SA',
    _ => 'tr_TR',
  };
  try {
    return DateFormat(pattern, tag).format(date);
  } catch (_) {
    try {
      return DateFormat(pattern, langCode).format(date);
    } catch (_) {
      return formatTurkishGregorianDate(date);
    }
  }
}

/// Kısa gün/ay formatı (`6 Ara`, `6 Dec`, `6. Dez`, `6 ديسمبر`).
String formatLocalizedShortDay(BuildContext context, DateTime date) {
  return formatLocalizedDate(context, date, pattern: 'd MMM');
}

/// 30 günlük imsakiye için gün + ay + kısa hafta günü (`08 Ara Sal`, `08 Dec Tue`, `08. Dez Di`, `08 ديسمبر ثلاثاء`).
String formatLocalizedImsakiyeDate(
  BuildContext context,
  DateTime date, {
  AppLanguage? language,
}) {
  final Locale? locale = Localizations.maybeLocaleOf(context);
  final String langCode =
      (language?.code ?? locale?.languageCode ?? 'tr').toLowerCase();
  final String tag = switch (langCode) {
    'en' => 'en_US',
    'de' => 'de_DE',
    'ar' => 'ar_SA',
    _ => 'tr_TR',
  };
  try {
    return DateFormat('dd MMM EEE', tag).format(date);
  } catch (_) {
    final String dd = date.day.toString().padLeft(2, '0');
    return switch (langCode) {
      'en' => '$dd ${_kEnShortMonths[date.month - 1]} ${_kEnShortDays[date.weekday - 1]}',
      'de' => '$dd. ${_kDeShortMonths[date.month - 1]} ${_kDeShortDays[date.weekday - 1]}',
      'ar' => '$dd ${_kArShortMonths[date.month - 1]} ${_kArShortDays[date.weekday - 1]}',
      _ => '$dd ${_kTrShortMonths[date.month - 1]} ${_kTrShortDays[date.weekday - 1]}',
    };
  }
}

const List<String> _kTrShortMonths = <String>[
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];
const List<String> _kTrShortDays = <String>[
  'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz',
];
const List<String> _kEnShortMonths = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _kEnShortDays = <String>[
  'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
];
const List<String> _kDeShortMonths = <String>[
  'Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun',
  'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez',
];
const List<String> _kDeShortDays = <String>[
  'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So',
];
const List<String> _kArShortMonths = <String>[
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];
const List<String> _kArShortDays = <String>[
  'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد',
];

/// Başlangıç dil / isim / Hicri ofset sağlayıcıları (`main.dart` tarafından override edilir).
final initialAppLanguageProvider =
    Provider<AppLanguage>((ref) => AppLanguage.tr);
final initialUserDisplayNameProvider = Provider<String>((ref) => '');
final initialHijriOffsetDaysProvider = Provider<int>((ref) => 0);

class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => ref.watch(initialAppLanguageProvider);

  Future<void> setLanguage(AppLanguage language) async {
    state = language;
    try {
      await ref.read(securePrefsProvider).setLanguageCode(language.code);
    } catch (_) {}
  }
}

final appLanguageProvider =
    NotifierProvider<AppLanguageNotifier, AppLanguage>(AppLanguageNotifier.new);

class UserDisplayNameNotifier extends Notifier<String> {
  @override
  String build() => ref.watch(initialUserDisplayNameProvider);

  Future<void> setDisplayName(String name) async {
    final String cleaned = name.trim();
    state = cleaned;
    try {
      await ref.read(securePrefsProvider).setUserDisplayName(cleaned);
    } catch (_) {}
  }
}

final userDisplayNameProvider =
    NotifierProvider<UserDisplayNameNotifier, String>(
  UserDisplayNameNotifier.new,
);

class HijriOffsetNotifier extends Notifier<int> {
  @override
  int build() => ref.watch(initialHijriOffsetDaysProvider).clamp(-1, 1);

  Future<void> setOffset(int days) async {
    final int clamped = days.clamp(-1, 1);
    state = clamped;
    try {
      await ref.read(securePrefsProvider).setHijriOffsetDays(clamped);
    } catch (_) {}
  }
}

final hijriOffsetDaysProvider =
    NotifierProvider<HijriOffsetNotifier, int>(HijriOffsetNotifier.new);

/// 4 dilli metin sözlüğü — eksik anahtarda otomatik Türkçeye düşer (çökmez).
class AppL10n {
  const AppL10n(this.language);

  final AppLanguage language;

  static AppL10n of(WidgetRef ref) => AppL10n(ref.watch(appLanguageProvider));

  static AppL10n fromContext(BuildContext context) {
    final Locale? locale = Localizations.maybeLocaleOf(context);
    return AppL10n(AppLanguage.fromCode(locale?.languageCode));
  }

  /// Namaz vakti adını aktif uygulama dilinde döndürür.
  String prayerName(PrayerName prayer) {
    return switch (prayer) {
      PrayerName.fajr => t('prayerFajr'),
      PrayerName.sunrise => t('prayerSunrise'),
      PrayerName.dhuhr => t('prayerDhuhr'),
      PrayerName.asr => t('prayerAsr'),
      PrayerName.maghrib => t('prayerMaghrib'),
      PrayerName.isha => t('prayerIsha'),
    };
  }

  static const Map<String, Map<String, String>> _strings =
      <String, Map<String, String>>{
    'tr': <String, String>{
      'appName': 'Kıssadan Öğren',
      // 4 Ana Sekme (Faz 1)
      'tabVakit': 'Vakit',
      'tabExplore': 'Keşfet',
      'tabLearnPlay': 'Öğren & Oyna',
      'tabWorship': 'İbadet',
      // Eski anahtar uyumluluğu
      'tabAlarm': 'Alarm',
      'tabDays': 'Günler',
      'tabGames': 'Öğren & Oyna',
      'tabQibla': 'Kıble',
      'tabTasbih': 'Tesbih',
      'pillQuran': "Kur'an-ı Kerim",
      'pillKissa': 'Kıssalar',
      // Keşfet alt sekmeleri
      'exploreKissalar': 'Kıssalar',
      'exploreQuran': "Kur'an-ı Kerim",
      'exploreReflection': 'Tefekkür & Hâl',
      'reflectionTitle': 'Günün Manevi Destesi',
      'reflectionSubtitle': 'Ayet, hadis, dua ve ruh hâline göre rehber',
      'reflectionMoodHeading': 'Şu An Nasıl Hissediyorsun?',
      'reflectionMoodSubtitle': 'Kalbinin hâline göre ayet, dua ve kıssa önerisi',
      'readRecommendedKissa': 'Önerilen Kıssayı Oku',
      // AppBar
      'favoritesTitle': 'Favoriler',
      'favoritesFullTitle': 'Favori & Hisse Defterim',
      'settingsTitle': 'Ayarlar',
      // Namaz vakit isimleri
      'prayerFajr': 'İmsak',
      'prayerSunrise': 'Güneş',
      'prayerDhuhr': 'Öğle',
      'prayerAsr': 'İkindi',
      'prayerMaghrib': 'Akşam',
      'prayerIsha': 'Yatsı',
      'prayerWitr': 'Vitir',
      'prayerTimeAt': 'Vakit saati',
      'activePrayerLabel': 'Aktif vakit',
      'nextPrayer': 'Sıradaki Vakit',
      'iftarCountdown': 'İftara Kalan Süre',
      'sahurCountdown': 'Sahura Kalan Süre',
      'sukunetMode': 'Sükûnet',
      'sukunetModeTitle': 'Sükûnet Modu',
      // Vakit Ana Ekran bölümleri
      'howDoYouFeel': 'Şu An Nasıl Hissediyorsun?',
      'howDoYouFeelHint': 'Hâline uygun ayet, dua ve kıssaya dokun',
      'storyOfTheDay': 'Günün Kıssası',
      'storyOfTheDayCta': 'Kıssayı Oku',
      'allStories': 'Tüm Kıssalar',
      'minuteReadSuffix': 'dk okuma',
      'goodnessGardenCardTitle': 'İyilik Bahçesi',
      'openGarden': 'Bahçeyi Aç',
      'totalDeedsLabel': 'Toplam iyilik',
      'fridayMode': 'Cuma Modu',
      'fridayKehfHint': 'Kehf Suresi · Salavat · Cuma Duası',
      'fridayOpenKehf': 'Oku',
      'nightRoutine': 'Gece Rutini',
      'nightRoutineHint': 'Yatsı sonrası Mülk Suresi, kıssa ve 33’lü tesbihat',
      'nightRoutineDesc':
          'Yatsı sonrası kalbi dinginleştiren sünnet ve tefekkür adımları:',
      'nightMulkTitle': 'Mülk Suresi Oku / Dinle',
      'nightMulkSubtitle': '30 ayet • 15/30 dk uyku zamanlayıcılı',
      'nightKissaTitle': 'Günün Kıssasını Oku',
      'nightKissaSubtitle': 'Sahih kıssa ve tefekkür notu',
      'nightTasbihTitle': "33'lü Gece Tesbihatı",
      'nightTasbihSubtitle': 'Sübhanallah · Elhamdülillah · Allahu Ekber',
      'nightDuaMeal':
          "“Allah'ım! Senin adınla uyur ve Senin adınla uyanırım.” (Sahîh-i Buhârî, Deavât, 7)",
      // Öğren & Oyna
      'academyTab': 'Akademi',
      'familyGamesTab': 'Oyunlar',
      'academyHeading': 'Akademi',
      'academySubtitle': 'Önce bilgi kartları, sonra ayrı pekiştirme testleri',
      'gamesHeading': 'Oyunlar',
      'gamesSubtitle': 'Her biri bağımsız tam ekran çevrimdışı oyunlar',
      'moduleElifbaTitle': 'Elif-Ba',
      'moduleElifbaSubtitle':
          '28 harfte gerçek insan telaffuzu, yazılışlar, harekeler ve dinle-seç pratiği',
      'moduleElifbaBadge': '28 Harf',
      'moduleAbdestNamazTitle': 'Abdest & Namaz Rehberi',
      'moduleAbdestNamazSubtitle':
          'Tek çatı altında abdest adımları, 5 vakit kılınış, kâri tilavetli sureler ve alıştırmalar',
      'moduleAbdestNamazBadge': 'Birleşik Rehber',
      'moduleDinimiTitle': 'Dinimi Öğreniyorum',
      'moduleDinimiSubtitle':
          'Adım adım ilmihal bilgi kartları, ardından ayrı pekiştirme testi',
      'moduleDinimiBadge': 'Kart + Test',
      'gameLudoTitle': 'Bilgili Kızma Birader',
      'gameLudoSubtitle':
          '1 Oyuncu + 3 Bot veya aynı cihazda 2–4 kişi · 8 Hikmet Karesi',
      'gameLudoBadge': '2–4 Kişi',
      'gameHistoryTitle': 'Dini Tarih Yolculuğu',
      'gameHistorySubtitle':
          'Peygamberler, Asr-ı Saadet, bilim insanları ve kronoloji',
      'gameHistoryBadge': '4 Kademe',
      'gameTabooTitle': 'Kıssa Tabu',
      'gameTabooSubtitle':
          'Ailece oynanan çevrimdışı 105 kartlı İslami kavram oyunu',
      'gameTabooBadge': '105 Kart',
      'gameQuizTitle': 'Bilgi Yarışması',
      'gameQuizSubtitle':
          'Günlük serili, kaynak doğrulamalı sahih bilgi soruları',
      'gameQuizBadge': 'Günlük Seri',
      'gameKidsTitle': 'Minik Kaşifler',
      'gameKidsSubtitle':
          'Harf hafıza kartları, abdest sıralama yapbozu ve kıssa masalları',
      'gameKidsBadge': 'Reklamsız',
      // İbadet Grid Kartları
      'worshipHeaderTitle': 'İbadet Araçları',
      'worshipHeaderSubtitle': 'Günlük ibadetlerin için düzenli ve sade rehber',
      'worshipQiblaTitle': 'Kıble Pusulası & Yakın Camiler',
      'worshipQiblaSubtitle': 'Canlı yön & harita',
      'worshipTasbihTitle': 'Tesbih & 99 Esma',
      'worshipTasbihSubtitle': 'Zikir & sesli tesbihat',
      'worshipQadaTitle': 'Kaza Namazı Takibi',
      'worshipQadaSubtitle': '6 vakit & hesaplayıcı',
      'worshipZakatTitle': 'Zekât Hesaplayıcı',
      'worshipZakatSubtitle': 'Nisap & fitre hesabı',
      'worshipImsakiyeTitle': 'Aylık 30 Günlük İmsakiye',
      'worshipImsakiyeSubtitle': 'Şehrine özel tablo',
      'worshipDaysTitle': 'Dini Günler & Takvim Yaprağı',
      'worshipDaysSubtitle': 'Yırtılan yaprak & kandiller',
      'worshipAlarmsTitle': 'Ezan Alarmları',
      'worshipAlarmsSubtitle': 'Vakit & hatırlatmalar',
      'imsakiyeColumnDate': 'Tarih',
      'imsakiyeTodayBadge': 'Bugün',
      // Kaza Namazı
      'qadaTotalLabel': 'Toplam Kalan Kaza',
      'qadaUnitLabel': 'Vakit',
      'qadaLocalNote': 'Yalnızca cihazınızda saklanır',
      'qadaCalculatorTitle': 'Toplu Kaza Hesaplayıcı',
      'qadaCalculatorHint': 'Yıl, ay veya gün girerek topluca ekle',
      'qadaYears': 'Yıl',
      'qadaMonths': 'Ay',
      'qadaDays': 'Gün',
      'qadaIncludeWitr': 'Vitir namazını dâhil et',
      'qadaCalculateBtn': 'Hesapla ve Ekle',
      'qadaFasting': 'Kaza Orucu',
      'qadaResetTooltip': 'Sayaçları Sıfırla',
      'qadaDecTooltip': '1 Kaza Kıldım',
      'qadaIncTooltip': '1 Kaza Ekle',
      'qadaInvalidInput': 'Hesaplama için en az 1 gün, ay veya yıl girin.',
      'qadaSixPrayersHeading': '6 Vakit Kaza Sayacı',
      // Onboarding & Genel
      'onboardingWelcome': 'Hoş Geldiniz',
      'onboardingChooseLang': 'Dil ve Görünüm Seçin',
      'onboardingNameQuestion': 'Sana nasıl hitap edelim?',
      'onboardingNameHint': 'İsim veya takma ad (isteğe bağlı)',
      'onboardingNameNote':
          'İsminiz yalnızca bu cihazda saklanır; sunucuya gönderilmez. Atlayabilirsiniz.',
      'onboardingSkip': 'Atla',
      'onboardingContinue': 'Devam Et',
      'onboardingStart': 'Uygulamaya Başla',
      'onboardingBack': 'Geri',
      'onboardingCityTitle': 'Konum ve Bildirimler',
      'shortcutKissa': 'Kıssa',
      'shortcutQuran': "Kur'an Dinle",
      'shortcutQada': 'Kaza Namazı',
      'shortcutMonthly': 'Aylık Vakit',
      'deckAyet': 'Ayet',
      'deckHadis': 'Hadis',
      'deckDua': 'Dua',
      'deckCharity': 'İyilik Çiçeği',
      'charityQuestion': 'Bugün sadaka verdin mi? / Birine iyilik yaptın mı?',
      'charityConfirm': 'Evet, yaptım',
      'charityDoneToday': 'Bugünün iyilik tohumu gönlüne işlendi',
      'charityGentleHint':
          'Her gün yeni bir hayır kapısıdır; dilersen bir tebessümle bile başlayabilirsin.',
      'shareCardTitle': 'Paylaşım Kartı Stüdyosu',
      'sharePng': 'PNG Paylaş',
      'copy': 'Kopyala',
      'copied': 'Kopyalandı',
      'save': 'Kaydet',
      'saved': 'Kaydedildi',
      'close': 'Kapat',
      'loading': 'Yükleniyor...',
      'retry': 'Tekrar Dene',
      'errorGeneric': 'İçerik yüklenirken bir sorun oluştu.',
      'languageLabel': 'Uygulama Dili',
      'displayNameLabel': 'Hitap İsmi',
      'hijriOffsetLabel': 'Hicri Takvim Ayarı',
      'goodnessGardenSuffix': 'İyilik Bahçesi',
      'myGoodnessGarden': 'İyilik Bahçem',
      'calendarTab': 'Yaprak Takvim',
      'religiousDaysTab': 'Dini Günler',
      'adhanAlarmsTab': 'Ezan Alarmları',
      'smartRemindersTab': 'Akıllı Hatırlatmalar',
      'qiblaCompassTab': 'Kıble Pusulası',
      'nearbyMosquesTab': 'Yakındaki Camiler',
      'tasbihBeadsTab': 'Zikir Taşları',
      'voiceTesbihatTab': 'Sesli Tesbihat',
      'esmaTab': '99 Esma',
      'duaLabel': 'Dua',
      'verseLabel': 'Ayet',
      // Faz 2 — Dini Tarih, Camiler, Abdest, Ludo, Ayarlar, Bahçe & Kıble
      'historyHeaderTitle': '4 Kademeli Tarih Serüveni',
      'historyLocked': 'Kilitli',
      'historyUnlockHint': 'Önceki bölümü tamamladığında bu kademe açılır.',
      'historyCompleteUnlockBtn': 'Bölümü Tamamla ve Sonraki Kilidi Aç',
      'historyAnswerAllHint': 'Sonraki bölüm için tüm soruları doğru yanıtla',
      'historyNotePrefix': 'Tarih Notu',
      'historyCorrectFeedback': 'Doğru cevap',
      'historyWrongFeedback': 'Yanlış cevap · Tekrar deneyebilirsin',
      'historyChronoTitle': 'Kronoloji Sıralama',
      'historyReset': 'Sıfırla',
      'mosquesScanning': 'Yakındaki camiler taranıyor...',
      'mosquesGrantPermission': 'Konum İzni Ver',
      'mosquesPermissionBanner':
          'Size en yakın camileri göstermek için konum izni verebilir veya seçili şehir merkezinden arayabilirsiniz.',
      'mosquesCityFallbackNote': 'Seçili şehir merkezi kullanılıyor',
      'mosquesDirections': 'Yol Tarifi',
      'mosquesChangeCity': 'Şehir Değiştir',
      'mosquesSearchAgain': 'Tekrar Ara',
      'mosquesOpenSettings': 'Ayarlara Git',
      'mosquesUseGps': 'GPS Konumumu Kullan',
      'mosquesRefresh': 'Camileri Yenile',
      'ludoVsBots': '1 Oyuncu + 3 Bot',
      'ludoSameDevice': 'Aynı Cihaz',
      'ludoPlayersUnit': 'Kişi',
      'ludoHikmetTitle': 'Hikmet Karesi Sorusu',
      'ludoCorrectBadge': 'Doğru! Kalkan + Ekstra Zar',
      'ludoWrongBadge': 'Yanlış Cevap',
      'ludoStartLabel': 'BAŞLA',
      'ludoHomeLabel': 'HEDEF',
      'abdestRuleFarz': 'Farz',
      'abdestRuleSunnet': 'Sünnet',
      'abdestGeneralHint':
          'Önce niyet edip temizliğe baştan başlayın; ardından yüz, kollar, baş ve ayak sırasını izleyin.',
      'abdestNextGood': 'Harika! Şimdi sıradaki adımı seç.',
      'abdestCompleted':
          'Tebrikler! Tüm 7 abdest adımını doğru sırayla tamamladın.',
      'abdestStep0': 'Niyet & Elleri Yıka',
      'abdestStep1': 'Ağza Su Ver (3 Kez)',
      'abdestStep2': 'Burna Su Çek (3 Kez)',
      'abdestStep3': 'Yüzü Yıka',
      'abdestStep4': 'Kolları Dirseklere Kadar Yıka',
      'abdestStep5': 'Başı Meshet',
      'abdestStep6': 'Ayakları Yıka',
      'settingsCityCalcMethod': 'Türkiye • Diyanet Takvim Hesabı',
      'settingsAnnouncementsTitle': 'Duyuru ve Hatırlatmalar',
      'settingsAnnouncementsDesc':
          'İsteğe bağlı ve gizlilik dostu duyurular alırsınız; izleme, reklam veya kişisel profil oluşturulmaz.',
      'settingsAnnouncementsSynced': 'Duyuru tercihleri güncel',
      'settingsAnnouncementsLocal': 'Yerel tercih kayıtlı (çevrimdışı hazır)',
      'settingsAnnouncementsDeferred': 'Çevrimdışı — bağlantıda güncellenecek',
      'settingsAnnouncementsOff': 'Duyuru hatırlatmaları kapalı',
      'settingsNetworkSecurityLabel': 'Bağlantı Güvenliği',
      'settingsNetworkSecurityValue': 'Güvenli şifreli bağlantı',
      'settingsBackupTitle': 'Verilerimi Yedekle / Geri Yükle',
      'settingsBackupSubtitle':
          'Hatim, Elif-Ba, İyilik Bahçesi, kaza ve notlarınızı aktarın.',
      'settingsBackupDialogTitle': 'Veri Yedekleme ve Geri Yükle',
      'settingsBackupDialogDesc':
          'Hatim, Elif-Ba, İyilik Bahçesi, kaza ve tefekkür notlarınızı yedek metni olarak kopyalayabilir veya yapıştırıp geri yükleyebilirsiniz.',
      'settingsBackupExportBtn': 'Yedeği Kopyala',
      'settingsBackupCopied': 'Yedeğiniz panoya kopyalandı',
      'settingsBackupPasteHint': 'Geri yüklenecek yedek metnini yapıştırın...',
      'settingsBackupImportBtn': 'Geri Yükle',
      'settingsBackupInvalid': 'Geçerli bir Kıssadan Öğren yedeği girin.',
      'gardenStageSeed': 'Tohum',
      'gardenStageSprout': 'Filiz',
      'gardenStageSapling': 'Yapraklı Fidan',
      'gardenStageTree': 'Çiçek Açan Ağaç',
      'gardenWaterDrops': 'su damlası',
      'gardenRewardEarned': 'İyilik Bahçesi sulandı (+1 su damlası)',
      'qiblaAligned': 'Kıble Yönündesiniz',
      'qiblaTurnRight': 'Sağa dönün',
      'qiblaTurnLeft': 'Sola dönün',
      'qiblaBearingLabel': 'Kıble Açısı',
      'qiblaHeadingLabel': 'Cihaz Yönü',
      'qiblaNoSensor': 'Sensör yok',
      'qiblaDistancePrefix': 'Kâbe’ye mesafe',
      'qiblaCalibrationTip':
          'Yüksek doğruluk için telefonu metal nesnelerden uzak tutun ve havada sekiz (∞) çizerek kalibre edin.',
      'qiblaCardinalN': 'K',
      'qiblaCardinalE': 'D',
      'qiblaCardinalS': 'G',
      'qiblaCardinalW': 'B',
      'calendarSwipeHint': 'Sola çekerek yaprağı yırtın',
    },
    'en': <String, String>{
      'appName': 'Kıssadan Öğren',
      'tabVakit': 'Times',
      'tabExplore': 'Explore',
      'tabLearnPlay': 'Learn & Play',
      'tabWorship': 'Worship',
      'tabAlarm': 'Alarm',
      'tabDays': 'Days',
      'tabGames': 'Learn & Play',
      'tabQibla': 'Qibla',
      'tabTasbih': 'Tasbih',
      'pillQuran': 'Holy Quran',
      'pillKissa': 'Stories',
      'exploreKissalar': 'Stories',
      'exploreQuran': 'Holy Quran',
      'exploreReflection': 'Reflect & Mood',
      'reflectionTitle': 'Daily Spiritual Deck',
      'reflectionSubtitle': 'Verse, hadith, dua, and mood guidance',
      'reflectionMoodHeading': 'How Are You Feeling Now?',
      'reflectionMoodSubtitle': 'A verse, dua, and story matched to your heart',
      'readRecommendedKissa': 'Read Recommended Story',
      'favoritesTitle': 'Favorites',
      'favoritesFullTitle': 'Bookmarks & Reflections',
      'settingsTitle': 'Settings',
      'prayerFajr': 'Fajr',
      'prayerSunrise': 'Sunrise',
      'prayerDhuhr': 'Dhuhr',
      'prayerAsr': 'Asr',
      'prayerMaghrib': 'Maghrib',
      'prayerIsha': 'Isha',
      'prayerWitr': 'Witr',
      'prayerTimeAt': 'Prayer time',
      'activePrayerLabel': 'Current prayer',
      'nextPrayer': 'Next Prayer',
      'iftarCountdown': 'Time Until Iftar',
      'sahurCountdown': 'Time Until Suhoor',
      'sukunetMode': 'Serenity',
      'sukunetModeTitle': 'Serenity Mode',
      'howDoYouFeel': 'How Are You Feeling Now?',
      'howDoYouFeelHint': 'Tap a mood for a matching verse, dua, and story',
      'storyOfTheDay': 'Story of the Day',
      'storyOfTheDayCta': 'Read Story',
      'allStories': 'All Stories',
      'minuteReadSuffix': 'min read',
      'goodnessGardenCardTitle': 'Goodness Garden',
      'openGarden': 'Open Garden',
      'totalDeedsLabel': 'Total deeds',
      'fridayMode': 'Friday Mode',
      'fridayKehfHint': 'Surah Al-Kahf · Salawat · Friday Dua',
      'fridayOpenKehf': 'Read',
      'nightRoutine': 'Night Routine',
      'nightRoutineHint': 'Surah Al-Mulk, story & 33× evening tasbihat',
      'nightRoutineDesc': 'Calming sunnah steps before sleep after Isha:',
      'nightMulkTitle': 'Read / Listen to Surah Al-Mulk',
      'nightMulkSubtitle': '30 verses • 15/30 min sleep timer',
      'nightKissaTitle': 'Read Today’s Story',
      'nightKissaSubtitle': 'Authentic story & reflection note',
      'nightTasbihTitle': 'Evening Tasbihat (33×)',
      'nightTasbihSubtitle': 'Subhanallah · Alhamdulillah · Allahu Akbar',
      'nightDuaMeal':
          '“In Your name, O Allah, I die and I live.” (Sahih al-Bukhari, Da’awat, 7)',
      'academyTab': 'Academy',
      'familyGamesTab': 'Games',
      'academyHeading': 'Academy',
      'academySubtitle': 'Study cards first, then separate review quizzes',
      'gamesHeading': 'Games',
      'gamesSubtitle': 'Full-screen offline family and knowledge games',
      'moduleElifbaTitle': 'Elif-Ba',
      'moduleElifbaSubtitle':
          '28 letters with real human pronunciation, forms, vowels & listening practice',
      'moduleElifbaBadge': '28 Letters',
      'moduleAbdestNamazTitle': 'Wudu & Prayer Guide',
      'moduleAbdestNamazSubtitle':
          'Unified guide for wudu steps, 5 daily prayers, recited surahs & drills',
      'moduleAbdestNamazBadge': 'Unified Guide',
      'moduleDinimiTitle': 'Learning My Faith',
      'moduleDinimiSubtitle':
          'Step-by-step study cards followed by a separate quiz stage',
      'moduleDinimiBadge': 'Cards + Quiz',
      'gameLudoTitle': 'Wisdom Ludo',
      'gameLudoSubtitle':
          '1 Player + 3 Bots or 2–4 pass-and-play · 8 Wisdom Tiles',
      'gameLudoBadge': '2–4 Players',
      'gameHistoryTitle': 'Islamic History Journey',
      'gameHistorySubtitle':
          'Prophets, companions, scholars, civilization & timeline',
      'gameHistoryBadge': '4 Tiers',
      'gameTabooTitle': 'Story Taboo',
      'gameTabooSubtitle':
          'Offline family Islamic word game with 105 curated cards',
      'gameTabooBadge': '105 Cards',
      'gameQuizTitle': 'Knowledge Quiz',
      'gameQuizSubtitle': 'Daily-streak quiz with verified primary sources',
      'gameQuizBadge': 'Daily Streak',
      'gameKidsTitle': 'Little Explorers',
      'gameKidsSubtitle':
          'Letter memory cards, wudu order puzzle & story tales',
      'gameKidsBadge': 'Ad-Free',
      'worshipHeaderTitle': 'Worship Tools',
      'worshipHeaderSubtitle': 'Clean daily companions for prayer and remembrance',
      'worshipQiblaTitle': 'Qibla Compass & Mosques',
      'worshipQiblaSubtitle': 'Live compass & map',
      'worshipTasbihTitle': 'Tasbih & 99 Names',
      'worshipTasbihSubtitle': 'Beads & audio dhikr',
      'worshipQadaTitle': 'Qada Prayer Tracker',
      'worshipQadaSubtitle': '6 prayers & calculator',
      'worshipZakatTitle': 'Zakat Calculator',
      'worshipZakatSubtitle': 'Nisab & fitrah calc',
      'worshipImsakiyeTitle': '30-Day Prayer Timetable',
      'worshipImsakiyeSubtitle': 'Monthly city schedule',
      'worshipDaysTitle': 'Holy Days & Tear-Off Leaf',
      'worshipDaysSubtitle': 'Calendar leaf & nights',
      'worshipAlarmsTitle': 'Adhan Alarms',
      'worshipAlarmsSubtitle': 'Alerts & reminders',
      'imsakiyeColumnDate': 'Date',
      'imsakiyeTodayBadge': 'Today',
      'qadaTotalLabel': 'Total Remaining Qada',
      'qadaUnitLabel': 'Prayers',
      'qadaLocalNote': 'Stored strictly on this device',
      'qadaCalculatorTitle': 'Bulk Qada Calculator',
      'qadaCalculatorHint': 'Add missed prayers by years, months, or days',
      'qadaYears': 'Years',
      'qadaMonths': 'Months',
      'qadaDays': 'Days',
      'qadaIncludeWitr': 'Include Witr prayer',
      'qadaCalculateBtn': 'Calculate & Add',
      'qadaFasting': 'Missed Fasts',
      'qadaResetTooltip': 'Reset Counters',
      'qadaDecTooltip': 'Completed 1 Qada',
      'qadaIncTooltip': 'Add 1 Qada',
      'qadaInvalidInput': 'Enter at least 1 day, month, or year.',
      'qadaSixPrayersHeading': '6 Prayer Counters',
      'onboardingWelcome': 'Welcome',
      'onboardingChooseLang': 'Choose Language & Theme',
      'onboardingNameQuestion': 'How should we address you?',
      'onboardingNameHint': 'Name or nickname (optional)',
      'onboardingNameNote':
          'Your name stays strictly on your device and is never sent to any server.',
      'onboardingSkip': 'Skip',
      'onboardingContinue': 'Continue',
      'onboardingStart': 'Get Started',
      'onboardingBack': 'Back',
      'onboardingCityTitle': 'Location & Notifications',
      'shortcutKissa': 'Stories',
      'shortcutQuran': 'Listen Quran',
      'shortcutQada': 'Qada Log',
      'shortcutMonthly': 'Monthly',
      'deckAyet': 'Verse',
      'deckHadis': 'Hadith',
      'deckDua': 'Dua',
      'deckCharity': 'Goodness',
      'charityQuestion': 'Did you give charity or do a good deed today?',
      'charityConfirm': 'Yes, I did',
      'charityDoneToday': 'Today’s seed of goodness has blossomed',
      'charityGentleHint':
          'Every day opens a fresh door of kindness—even a warm smile counts.',
      'shareCardTitle': 'Share Card Studio',
      'sharePng': 'Share PNG',
      'copy': 'Copy',
      'copied': 'Copied',
      'save': 'Save',
      'saved': 'Saved',
      'close': 'Close',
      'loading': 'Loading...',
      'retry': 'Try Again',
      'errorGeneric': 'Could not load content. Please try again.',
      'languageLabel': 'App Language',
      'displayNameLabel': 'Display Name',
      'hijriOffsetLabel': 'Hijri Date Offset',
      'goodnessGardenSuffix': 'Goodness Garden',
      'myGoodnessGarden': 'My Goodness Garden',
      'calendarTab': 'Wisdom Leaf',
      'religiousDaysTab': 'Holy Days',
      'adhanAlarmsTab': 'Adhan Alarms',
      'smartRemindersTab': 'Smart Reminders',
      'qiblaCompassTab': 'Qibla Compass',
      'nearbyMosquesTab': 'Nearby Mosques',
      'tasbihBeadsTab': 'Beads',
      'voiceTesbihatTab': 'Audio Dhikr',
      'esmaTab': '99 Names',
      'duaLabel': 'Dua',
      'verseLabel': 'Verse',
      'historyHeaderTitle': '4-Tier History Journey',
      'historyLocked': 'Locked',
      'historyUnlockHint': 'Complete the previous chapter to unlock this tier.',
      'historyCompleteUnlockBtn': 'Complete Chapter & Unlock Next',
      'historyAnswerAllHint': 'Answer all questions correctly to unlock next',
      'historyNotePrefix': 'History Note',
      'historyCorrectFeedback': 'Correct answer',
      'historyWrongFeedback': 'Incorrect · You can try again',
      'historyChronoTitle': 'Timeline Sorting',
      'historyReset': 'Reset',
      'mosquesScanning': 'Searching nearby mosques...',
      'mosquesGrantPermission': 'Allow Location',
      'mosquesPermissionBanner':
          'Allow location access to find mosques closest to you, or browse around your selected prayer city.',
      'mosquesCityFallbackNote': 'Using selected city center',
      'mosquesDirections': 'Directions',
      'mosquesChangeCity': 'Change City',
      'mosquesSearchAgain': 'Search Again',
      'mosquesOpenSettings': 'Open Settings',
      'mosquesUseGps': 'Use GPS Location',
      'mosquesRefresh': 'Refresh Mosques',
      'ludoVsBots': '1 Player + 3 Bots',
      'ludoSameDevice': 'Same Device',
      'ludoPlayersUnit': 'Players',
      'ludoHikmetTitle': 'Wisdom Tile Question',
      'ludoCorrectBadge': 'Correct! Shield + Bonus Roll',
      'ludoWrongBadge': 'Incorrect Answer',
      'ludoStartLabel': 'START',
      'ludoHomeLabel': 'HOME',
      'abdestRuleFarz': 'Fard',
      'abdestRuleSunnet': 'Sunnah',
      'abdestGeneralHint':
          'Start with intention and rinsing, then follow the natural top-to-bottom sequence from face and arms to head and feet.',
      'abdestNextGood': 'Great! Now pick the next step.',
      'abdestCompleted':
          'Well done! You ordered all 7 wudu steps correctly.',
      'abdestStep0': 'Intention & Wash Hands',
      'abdestStep1': 'Rinse Mouth (3×)',
      'abdestStep2': 'Rinse Nose (3×)',
      'abdestStep3': 'Wash Face',
      'abdestStep4': 'Wash Arms to Elbows',
      'abdestStep5': 'Wipe Head (Masah)',
      'abdestStep6': 'Wash Feet',
      'settingsCityCalcMethod': 'Turkey • Diyanet Timetable',
      'settingsAnnouncementsTitle': 'Announcements & Reminders',
      'settingsAnnouncementsDesc':
          'Receive optional, privacy-friendly reminders with zero tracking, ads, or personal profiling.',
      'settingsAnnouncementsSynced': 'Reminder preferences up to date',
      'settingsAnnouncementsLocal': 'Saved locally (offline ready)',
      'settingsAnnouncementsDeferred': 'Offline — will sync when connected',
      'settingsAnnouncementsOff': 'Announcement reminders off',
      'settingsNetworkSecurityLabel': 'Connection Security',
      'settingsNetworkSecurityValue': 'Secure encrypted connection',
      'settingsBackupTitle': 'Backup / Restore My Data',
      'settingsBackupSubtitle':
          'Transfer your Khatm, Elif-Ba, Goodness Garden, Qada, and notes.',
      'settingsBackupDialogTitle': 'Backup & Restore Data',
      'settingsBackupDialogDesc':
          'Copy your local progress as a backup text or paste a previous backup to restore it.',
      'settingsBackupExportBtn': 'Copy Backup',
      'settingsBackupCopied': 'Your backup has been copied to clipboard',
      'settingsBackupPasteHint': 'Paste backup text to restore...',
      'settingsBackupImportBtn': 'Restore',
      'settingsBackupInvalid': 'Please enter a valid Kıssadan Öğren backup.',
      'gardenStageSeed': 'Seed',
      'gardenStageSprout': 'Sprout',
      'gardenStageSapling': 'Leafy Sapling',
      'gardenStageTree': 'Blooming Tree',
      'gardenWaterDrops': 'water drops',
      'gardenRewardEarned': 'Goodness Garden watered (+1 drop)',
      'qiblaAligned': 'Aligned with Qibla',
      'qiblaTurnRight': 'Turn right',
      'qiblaTurnLeft': 'Turn left',
      'qiblaBearingLabel': 'Qibla Angle',
      'qiblaHeadingLabel': 'Device Heading',
      'qiblaNoSensor': 'No sensor',
      'qiblaDistancePrefix': 'Distance to Kaaba',
      'qiblaCalibrationTip':
          'Keep your phone away from metal objects and move it in a figure-8 (∞) to calibrate.',
      'qiblaCardinalN': 'N',
      'qiblaCardinalE': 'E',
      'qiblaCardinalS': 'S',
      'qiblaCardinalW': 'W',
      'calendarSwipeHint': 'Swipe left to tear the page',
    },
    'de': <String, String>{
      'appName': 'Kıssadan Öğren',
      'tabVakit': 'Zeiten',
      'tabExplore': 'Entdecken',
      'tabLearnPlay': 'Lernen',
      'tabWorship': 'Ibadet',
      'tabAlarm': 'Wecker',
      'tabDays': 'Tage',
      'tabGames': 'Lernen',
      'tabQibla': 'Qibla',
      'tabTasbih': 'Tasbih',
      'pillQuran': 'Koran',
      'pillKissa': 'Geschichten',
      'exploreKissalar': 'Geschichten',
      'exploreQuran': 'Koran',
      'exploreReflection': 'Besinnung',
      'reflectionTitle': 'Tägliches Geistiges Deck',
      'reflectionSubtitle': 'Vers, Hadith, Dua und Seelen-Wegweiser',
      'reflectionMoodHeading': 'Wie fühlst du dich gerade?',
      'reflectionMoodSubtitle': 'Vers, Dua und Geschichte für dein Herz',
      'readRecommendedKissa': 'Empfohlene Geschichte lesen',
      'favoritesTitle': 'Favoriten',
      'favoritesFullTitle': 'Lesezeichen & Notizen',
      'settingsTitle': 'Einstellungen',
      'prayerFajr': 'Imsak',
      'prayerSunrise': 'Sonne',
      'prayerDhuhr': 'Mittag',
      'prayerAsr': 'Nachm.',
      'prayerMaghrib': 'Abend',
      'prayerIsha': 'Nacht',
      'prayerWitr': 'Witr',
      'prayerTimeAt': 'Gebetszeit',
      'activePrayerLabel': 'Aktuelle Zeit',
      'nextPrayer': 'Nächstes Gebet',
      'iftarCountdown': 'Bis zum Iftar',
      'sahurCountdown': 'Bis zum Sahur',
      'sukunetMode': 'Ruhe',
      'sukunetModeTitle': 'Ruhemodus',
      'howDoYouFeel': 'Wie fühlst du dich gerade?',
      'howDoYouFeelHint': 'Tippe auf ein Gefühl für Vers, Dua & Geschichte',
      'storyOfTheDay': 'Geschichte des Tages',
      'storyOfTheDayCta': 'Lesen',
      'allStories': 'Alle',
      'minuteReadSuffix': 'Min.',
      'goodnessGardenCardTitle': 'Garten der Güte',
      'openGarden': 'Öffnen',
      'totalDeedsLabel': 'Gute Taten',
      'fridayMode': 'Freitagsmodus',
      'fridayKehfHint': 'Sure Al-Kahf · Salawat · Freitags-Dua',
      'fridayOpenKehf': 'Lesen',
      'nightRoutine': 'Nachtroutine',
      'nightRoutineHint': 'Sure Al-Mulk, Geschichte & 33× Abend-Tasbih',
      'nightRoutineDesc': 'Beruhigende Sunnah-Schritte vor dem Schlaf:',
      'nightMulkTitle': 'Sure Al-Mulk lesen / hören',
      'nightMulkSubtitle': '30 Verse • 15/30 Min. Schlaftimer',
      'nightKissaTitle': 'Geschichte des Tages lesen',
      'nightKissaSubtitle': 'Authentische Geschichte & Notiz',
      'nightTasbihTitle': 'Abend-Tasbihat (33×)',
      'nightTasbihSubtitle': 'Subhanallah · Alhamdulillah · Allahu Akbar',
      'nightDuaMeal':
          '„In Deinem Namen, o Allah, sterbe und lebe ich.“ (Sahih al-Bukhari, Da’awat, 7)',
      'academyTab': 'Akademie',
      'familyGamesTab': 'Spiele',
      'academyHeading': 'Akademie',
      'academySubtitle': 'Erst Lernkarten, danach separate Übungstests',
      'gamesHeading': 'Spiele',
      'gamesSubtitle': 'Eigenständige Offline-Vollbildspiele',
      'moduleElifbaTitle': 'Elif-Ba',
      'moduleElifbaSubtitle':
          '28 Buchstaben mit echter Aussprache, Formen, Vokalen & Hörübungen',
      'moduleElifbaBadge': '28 Zeichen',
      'moduleAbdestNamazTitle': 'Wudu- & Gebetsführer',
      'moduleAbdestNamazSubtitle':
          'Gebetswaschung, 5 Gebete, rezitierte Suren und Übungen vereint',
      'moduleAbdestNamazBadge': 'Komplett',
      'moduleDinimiTitle': 'Meinen Glauben lernen',
      'moduleDinimiSubtitle':
          'Ilmihal-Lernkarten Schritt für Schritt, danach separates Quiz',
      'moduleDinimiBadge': 'Karte + Test',
      'gameLudoTitle': 'Wissens-Ludo',
      'gameLudoSubtitle':
          '1 Spieler + 3 Bots oder 2–4 am Gerät · 8 Weisheitsfelder',
      'gameLudoBadge': '2–4 Spieler',
      'gameHistoryTitle': 'Reise durch die Geschichte',
      'gameHistorySubtitle':
          'Propheten, Gefährten, Gelehrte und Zeitleiste',
      'gameHistoryBadge': '4 Stufen',
      'gameTabooTitle': 'Kıssa-Tabu',
      'gameTabooSubtitle':
          'Offline-Familienspiel mit 105 islamischen Begriffskarten',
      'gameTabooBadge': '105 Karten',
      'gameQuizTitle': 'Wissensquiz',
      'gameQuizSubtitle': 'Tägliche Serie mit belegten Primärquellen',
      'gameQuizBadge': 'Tages-Serie',
      'gameKidsTitle': 'Kleine Entdecker',
      'gameKidsSubtitle':
          'Buchstaben-Memory, Wudu-Puzzle und Geschichten',
      'gameKidsBadge': 'Werbefrei',
      'worshipHeaderTitle': 'Ibadet-Werkzeuge',
      'worshipHeaderSubtitle': 'Klare Begleiter für Gebet und Gedenken',
      'worshipQiblaTitle': 'Qibla & Moscheen',
      'worshipQiblaSubtitle': 'Kompass & Karte',
      'worshipTasbihTitle': 'Tasbih & 99 Namen',
      'worshipTasbihSubtitle': 'Perlen & Audio-Dhikr',
      'worshipQadaTitle': 'Nachholgebete (Qada)',
      'worshipQadaSubtitle': '6 Zeiten & Rechner',
      'worshipZakatTitle': 'Zakat-Rechner',
      'worshipZakatSubtitle': 'Nisab & Fitra',
      'worshipImsakiyeTitle': '30-Tage-Gebetsplan',
      'worshipImsakiyeSubtitle': 'Monatsübersicht',
      'worshipDaysTitle': 'Festtage & Kalenderblatt',
      'worshipDaysSubtitle': 'Abreißblatt & Nächte',
      'worshipAlarmsTitle': 'Ezan-Wecker',
      'worshipAlarmsSubtitle': 'Alarme & Hinweise',
      'imsakiyeColumnDate': 'Datum',
      'imsakiyeTodayBadge': 'Heute',
      'qadaTotalLabel': 'Offene Nachholgebete',
      'qadaUnitLabel': 'Gebete',
      'qadaLocalNote': 'Wird nur lokal auf dem Gerät gespeichert',
      'qadaCalculatorTitle': 'Qada-Sammelrechner',
      'qadaCalculatorHint': 'Jahre, Monate oder Tage gesammelt hinzufügen',
      'qadaYears': 'Jahre',
      'qadaMonths': 'Monate',
      'qadaDays': 'Tage',
      'qadaIncludeWitr': 'Witr-Gebet einschließen',
      'qadaCalculateBtn': 'Berechnen & hinzufügen',
      'qadaFasting': 'Fastentage',
      'qadaResetTooltip': 'Zurücksetzen',
      'qadaDecTooltip': '1 Gebet nachgeholt',
      'qadaIncTooltip': '1 Gebet hinzufügen',
      'qadaInvalidInput': 'Bitte mindestens 1 Tag, Monat oder Jahr eingeben.',
      'qadaSixPrayersHeading': '6 Gebetszähler',
      'onboardingWelcome': 'Willkommen',
      'onboardingChooseLang': 'Sprache & Design wählen',
      'onboardingNameQuestion': 'Wie dürfen wir dich ansprechen?',
      'onboardingNameHint': 'Name oder Spitzname (optional)',
      'onboardingNameNote':
          'Dein Name bleibt ausschließlich lokal auf diesem Gerät.',
      'onboardingSkip': 'Überspringen',
      'onboardingContinue': 'Weiter',
      'onboardingStart': 'App starten',
      'onboardingBack': 'Zurück',
      'onboardingCityTitle': 'Standort & Benachrichtigungen',
      'shortcutKissa': 'Kıssa',
      'shortcutQuran': 'Koran hören',
      'shortcutQada': 'Nachholgebete',
      'shortcutMonthly': 'Monatsplan',
      'deckAyet': 'Vers',
      'deckHadis': 'Hadith',
      'deckDua': 'Dua',
      'deckCharity': 'Gutes tun',
      'charityQuestion':
          'Hast du heute Sadaqa gegeben oder jemandem Gutes getan?',
      'charityConfirm': 'Ja, habe ich',
      'charityDoneToday': 'Die heutige gute Tat blüht in deinem Garten',
      'charityGentleHint':
          'Jeder Tag schenkt neue Gelegenheiten für Güte – selbst ein Lächeln zählt.',
      'shareCardTitle': 'Karten-Studio',
      'sharePng': 'PNG teilen',
      'copy': 'Kopieren',
      'copied': 'Kopiert',
      'save': 'Speichern',
      'saved': 'Gespeichert',
      'close': 'Schließen',
      'loading': 'Wird geladen...',
      'retry': 'Erneut versuchen',
      'errorGeneric': 'Inhalt konnte nicht geladen werden.',
      'languageLabel': 'App-Sprache',
      'displayNameLabel': 'Anrede / Name',
      'hijriOffsetLabel': 'Hijri-Korrektur',
      'goodnessGardenSuffix': 'Garten der Güte',
      'myGoodnessGarden': 'Mein Garten der Güte',
      'calendarTab': 'Kalenderblatt',
      'religiousDaysTab': 'Festtage',
      'adhanAlarmsTab': 'Ezan-Wecker',
      'smartRemindersTab': 'Erinnerungen',
      'qiblaCompassTab': 'Qibla-Kompass',
      'nearbyMosquesTab': 'Moscheen',
      'tasbihBeadsTab': 'Perlen',
      'voiceTesbihatTab': 'Audio-Dhikr',
      'esmaTab': '99 Namen',
      'duaLabel': 'Dua',
      'verseLabel': 'Vers',
      'historyHeaderTitle': '4-Stufen-Geschichtsreise',
      'historyLocked': 'Gesperrt',
      'historyUnlockHint':
          'Schließe das vorherige Kapitel ab, um diese Stufe freizuschalten.',
      'historyCompleteUnlockBtn': 'Kapitel abschließen & freischalten',
      'historyAnswerAllHint':
          'Beantworte alle Fragen richtig, um fortzufahren',
      'historyNotePrefix': 'Hinweis',
      'historyCorrectFeedback': 'Richtige Antwort',
      'historyWrongFeedback': 'Falsch · Versuche es erneut',
      'historyChronoTitle': 'Chronologie ordnen',
      'historyReset': 'Zurücksetzen',
      'mosquesScanning': 'Moscheen in der Nähe werden gesucht...',
      'mosquesGrantPermission': 'Standort erlauben',
      'mosquesPermissionBanner':
          'Erlaube den Standortzugriff für die nächsten Moscheen oder suche rund um deine gewählte Gebetsstadt.',
      'mosquesCityFallbackNote': 'Gewähltes Stadtzentrum aktiv',
      'mosquesDirections': 'Route',
      'mosquesChangeCity': 'Stadt wählen',
      'mosquesSearchAgain': 'Erneut suchen',
      'mosquesOpenSettings': 'Einstellungen',
      'mosquesUseGps': 'GPS nutzen',
      'mosquesRefresh': 'Aktualisieren',
      'ludoVsBots': '1 Spieler + 3 Bots',
      'ludoSameDevice': 'Ein Gerät',
      'ludoPlayersUnit': 'Spieler',
      'ludoHikmetTitle': 'Weisheitsfeld-Frage',
      'ludoCorrectBadge': 'Richtig! Schild + Extrawurf',
      'ludoWrongBadge': 'Falsche Antwort',
      'ludoStartLabel': 'START',
      'ludoHomeLabel': 'ZIEL',
      'abdestRuleFarz': 'Fard',
      'abdestRuleSunnet': 'Sunnah',
      'abdestGeneralHint':
          'Beginne mit der Absicht und dem Reinigen; folge dann der Reihenfolge von Gesicht, Armen, Kopf und Füßen.',
      'abdestNextGood': 'Super! Wähle nun den nächsten Schritt.',
      'abdestCompleted':
          'Glückwunsch! Alle 7 Wudu-Schritte wurden richtig sortiert.',
      'abdestStep0': 'Absicht & Hände waschen',
      'abdestStep1': 'Mund ausspülen (3×)',
      'abdestStep2': 'Nase reinigen (3×)',
      'abdestStep3': 'Gesicht waschen',
      'abdestStep4': 'Arme bis Ellbogen waschen',
      'abdestStep5': 'Kopf streichen (Masah)',
      'abdestStep6': 'Füße waschen',
      'settingsCityCalcMethod': 'Türkei • Diyanet-Gebetskalender',
      'settingsAnnouncementsTitle': 'Hinweise & Ankündigungen',
      'settingsAnnouncementsDesc':
          'Optionale, datenschutzfreundliche Hinweise ohne Tracking, Werbung oder Nutzerprofile.',
      'settingsAnnouncementsSynced': 'Hinweis-Einstellungen aktuell',
      'settingsAnnouncementsLocal': 'Lokal gespeichert (offline bereit)',
      'settingsAnnouncementsDeferred': 'Offline — wird bei Verbindung aktualisiert',
      'settingsAnnouncementsOff': 'Ankündigungen deaktiviert',
      'settingsNetworkSecurityLabel': 'Verbindungssicherheit',
      'settingsNetworkSecurityValue': 'Sichere verschlüsselte Verbindung',
      'settingsBackupTitle': 'Meine Daten sichern / wiederherstellen',
      'settingsBackupSubtitle':
          'Khatm, Elif-Ba, Garten der Güte, Qada und Notizen übertragen.',
      'settingsBackupDialogTitle': 'Datensicherung & Wiederherstellung',
      'settingsBackupDialogDesc':
          'Kopiere deinen lokalen Fortschritt als Sicherungstext oder füge eine Sicherung zum Wiederherstellen ein.',
      'settingsBackupExportBtn': 'Sicherung kopieren',
      'settingsBackupCopied': 'Sicherung in die Zwischenablage kopiert',
      'settingsBackupPasteHint': 'Sicherungstext hier einfügen...',
      'settingsBackupImportBtn': 'Wiederherstellen',
      'settingsBackupInvalid': 'Bitte gib eine gültige Sicherung ein.',
      'gardenStageSeed': 'Samen',
      'gardenStageSprout': 'Keimling',
      'gardenStageSapling': 'Blatt-Setzling',
      'gardenStageTree': 'Blühender Baum',
      'gardenWaterDrops': 'Wassertropfen',
      'gardenRewardEarned': 'Garten der Güte gegossen (+1 Tropfen)',
      'qiblaAligned': 'Auf Qibla ausgerichtet',
      'qiblaTurnRight': 'Nach rechts drehen',
      'qiblaTurnLeft': 'Nach links drehen',
      'qiblaBearingLabel': 'Qibla-Winkel',
      'qiblaHeadingLabel': 'Ausrichtung',
      'qiblaNoSensor': 'Kein Sensor',
      'qiblaDistancePrefix': 'Entfernung zur Kaaba',
      'qiblaCalibrationTip':
          'Halte das Gerät von Metall fern und bewege es zur Kalibrierung in einer Acht (∞).',
      'qiblaCardinalN': 'N',
      'qiblaCardinalE': 'O',
      'qiblaCardinalS': 'S',
      'qiblaCardinalW': 'W',
      'calendarSwipeHint': 'Zum Abreißen nach links wischen',
    },
    'ar': <String, String>{
      'appName': 'قصّادن أوغرن',
      'tabVakit': 'المواقيت',
      'tabExplore': 'استكشف',
      'tabLearnPlay': 'تعلّم والعب',
      'tabWorship': 'العبادة',
      'tabAlarm': 'المنبّه',
      'tabDays': 'الأيام',
      'tabGames': 'تعلّم والعب',
      'tabQibla': 'القبلة',
      'tabTasbih': 'التسبيح',
      'pillQuran': 'القرآن الكريم',
      'pillKissa': 'القصص',
      'exploreKissalar': 'القصص',
      'exploreQuran': 'القرآن الكريم',
      'exploreReflection': 'تفكّر وحال',
      'reflectionTitle': 'البطاقة الروحية اليومية',
      'reflectionSubtitle': 'آية وحديث ودعاء ودليل لحال القلب',
      'reflectionMoodHeading': 'بماذا تشعر الآن؟',
      'reflectionMoodSubtitle': 'آية ودعاء وقصة تناسب حال قلبك',
      'readRecommendedKissa': 'اقرأ القصة المقترحة',
      'favoritesTitle': 'المفضلة',
      'favoritesFullTitle': 'المفضلة ودفتر التأمل',
      'settingsTitle': 'الإعدادات',
      'prayerFajr': 'الفجر',
      'prayerSunrise': 'الشروق',
      'prayerDhuhr': 'الظهر',
      'prayerAsr': 'العصر',
      'prayerMaghrib': 'المغرب',
      'prayerIsha': 'العشاء',
      'prayerWitr': 'الوتر',
      'prayerTimeAt': 'وقت الصلاة',
      'activePrayerLabel': 'الوقت الحالي',
      'nextPrayer': 'الصلاة القادمة',
      'iftarCountdown': 'المتبقي للإفطار',
      'sahurCountdown': 'المتبقي للسحور',
      'sukunetMode': 'سكينة',
      'sukunetModeTitle': 'وضع السكينة',
      'howDoYouFeel': 'بماذا تشعر الآن؟',
      'howDoYouFeelHint': 'اختر شعورك لآية ودعاء وقصة مناسبة',
      'storyOfTheDay': 'قصة اليوم',
      'storyOfTheDayCta': 'اقرأ القصة',
      'allStories': 'كل القصص',
      'minuteReadSuffix': 'د قراءة',
      'goodnessGardenCardTitle': 'حديقة الإحسان',
      'openGarden': 'افتح الحديقة',
      'totalDeedsLabel': 'إجمالي الحسنات',
      'fridayMode': 'وضع الجمعة',
      'fridayKehfHint': 'سورة الكهف · الصلاة على النبي · الدعاء',
      'fridayOpenKehf': 'اقرأ',
      'nightRoutine': 'أذكار النوم',
      'nightRoutineHint': 'سورة الملك، قصة اليوم وتسبيح المساء ٣٣×',
      'nightRoutineDesc': 'خطوات سنّة مطمئنة للقلب قبل النوم بعد العشاء:',
      'nightMulkTitle': 'قراءة / استماع سورة الملك',
      'nightMulkSubtitle': '٣٠ آية • مؤقّت نوم ١٥/٣٠ دقيقة',
      'nightKissaTitle': 'اقرأ قصة اليوم',
      'nightKissaSubtitle': 'قصة موثّقة ومذكرة تأمل',
      'nightTasbihTitle': 'تسبيح النوم (٣٣×)',
      'nightTasbihSubtitle': 'سبحان الله · الحمد لله · الله أكبر',
      'nightDuaMeal':
          '«باسمك اللهم أموت وأحيا» (صحيح البخاري، الدعوات، ٧)',
      'academyTab': 'الأكاديمية',
      'familyGamesTab': 'الألعاب',
      'academyHeading': 'الأكاديمية',
      'academySubtitle': 'بطاقات تعليمية أولاً، ثم اختبارات ترسيخ منفصلة',
      'gamesHeading': 'الألعاب',
      'gamesSubtitle': 'ألعاب عائلية ومعرفية مستقلة دون إنترنت',
      'moduleElifbaTitle': 'ألف باء',
      'moduleElifbaSubtitle':
          '٢٨ حرفاً بنطق بشري صحيح مع الحركات وأشكال الكتابة والاستماع',
      'moduleElifbaBadge': '٢٨ حرفاً',
      'moduleAbdestNamazTitle': 'دليل الوضوء والصلاة',
      'moduleAbdestNamazSubtitle':
          'خطوات الوضوء والصلوات الخمس والسور القصيرة والتمارين معاً',
      'moduleAbdestNamazBadge': 'دليل موحّد',
      'moduleDinimiTitle': 'أتعلّم ديني',
      'moduleDinimiSubtitle':
          'بطاقات فقهية وعقدية متدرجة يليها اختبار مستقل',
      'moduleDinimiBadge': 'بطاقة + اختبار',
      'gameLudoTitle': 'لودو المعرفة',
      'gameLudoSubtitle':
          'لاعب + ٣ روبوتات أو ٢–٤ على نفس الجهاز · ٨ خانات حكمة',
      'gameLudoBadge': '٢–٤ لاعبين',
      'gameHistoryTitle': 'رحلة التاريخ الإسلامي',
      'gameHistorySubtitle': 'الأنبياء والسيرة والعلماء والتسلسل الزمني',
      'gameHistoryBadge': '٤ مراحل',
      'gameTabooTitle': 'تابو القصص',
      'gameTabooSubtitle': 'لعبة كلمات إسلامية عائلية تضم ١٠٥ بطاقات',
      'gameTabooBadge': '١٠٥ بطاقات',
      'gameQuizTitle': 'مسابقة المعرفة',
      'gameQuizSubtitle': 'أسئلة موثّقة بالمصادر مع سلسلة يومية',
      'gameQuizBadge': 'سلسلة يومية',
      'gameKidsTitle': 'المستكشفون الصغار',
      'gameKidsSubtitle': 'بطاقات الذاكرة، لغز الوضوء وحكايات تربوية',
      'gameKidsBadge': 'بلا إعلانات',
      'worshipHeaderTitle': 'أدوات العبادة',
      'worshipHeaderSubtitle': 'رفيق منظّم وهادئ للصلاة والذكر اليومي',
      'worshipQiblaTitle': 'القبلة والمساجد القريبة',
      'worshipQiblaSubtitle': 'بوصلة وخريطة حية',
      'worshipTasbihTitle': 'التسبيح و٩٩ اسماً',
      'worshipTasbihSubtitle': 'مسبحة وتسبيح صوتي',
      'worshipQadaTitle': 'متابعة صلاة القضاء',
      'worshipQadaSubtitle': '٦ أوقات وحاسبة',
      'worshipZakatTitle': 'حاسبة الزكاة',
      'worshipZakatSubtitle': 'النصاب والفطرة',
      'worshipImsakiyeTitle': 'إمساكية ٣٠ يوماً',
      'worshipImsakiyeSubtitle': 'جدول الشهر لمدينتك',
      'worshipDaysTitle': 'المناسبات وورقة التقويم',
      'worshipDaysSubtitle': 'تقويم يومي ومناسبات',
      'worshipAlarmsTitle': 'منبّه الأذان',
      'worshipAlarmsSubtitle': 'تنبيهات وتذكيرات',
      'imsakiyeColumnDate': 'التاريخ',
      'imsakiyeTodayBadge': 'اليوم',
      'qadaTotalLabel': 'إجمالي القضاء المتبقي',
      'qadaUnitLabel': 'صلاة',
      'qadaLocalNote': 'تُحفظ محلياً على جهازك فقط',
      'qadaCalculatorTitle': 'حاسبة القضاء الجماعية',
      'qadaCalculatorHint': 'أضف الفوائت بالسنوات أو الأشهر أو الأيام',
      'qadaYears': 'سنة',
      'qadaMonths': 'شهر',
      'qadaDays': 'يوم',
      'qadaIncludeWitr': 'تضمين صلاة الوتر',
      'qadaCalculateBtn': 'احسب وأضف',
      'qadaFasting': 'قضاء الصيام',
      'qadaResetTooltip': 'إعادة التعيين',
      'qadaDecTooltip': 'أتممت صلاة واحدة',
      'qadaIncTooltip': 'إضافة صلاة واحدة',
      'qadaInvalidInput': 'أدخل يوماً أو شهراً أو سنة واحدة على الأقل.',
      'qadaSixPrayersHeading': 'عداد الصلوات الست',
      'onboardingWelcome': 'أهلاً وسهلاً',
      'onboardingChooseLang': 'اختر اللغة والمظهر',
      'onboardingNameQuestion': 'بماذا تحب أن نناديك؟',
      'onboardingNameHint': 'الاسم أو اللقب (اختياري)',
      'onboardingNameNote':
          'يُحفظ اسمك محلياً على جهازك فقط ولا يُرسل إلى أي خادم.',
      'onboardingSkip': 'تخطي',
      'onboardingContinue': 'متابعة',
      'onboardingStart': 'ابدأ التطبيق',
      'onboardingBack': 'رجوع',
      'onboardingCityTitle': 'الموقع والتنبيهات',
      'shortcutKissa': 'القصص',
      'shortcutQuran': 'استماع للقرآن',
      'shortcutQada': 'قضاء الصلاة',
      'shortcutMonthly': 'المواقيت الشهرية',
      'deckAyet': 'آية',
      'deckHadis': 'حديث',
      'deckDua': 'دعاء',
      'deckCharity': 'زهرة الإحسان',
      'charityQuestion': 'هل تصدقت اليوم أو أحسنت إلى أحد؟',
      'charityConfirm': 'نعم، فعلت',
      'charityDoneToday': 'أزهرت بذرة إحسانك لهذا اليوم',
      'charityGentleHint':
          'كل يوم باب جديد للخير؛ وتبسمك في وجه أخيك صدقة.',
      'shareCardTitle': 'استوديو بطاقات المشاركة',
      'sharePng': 'مشاركة PNG',
      'copy': 'نسخ',
      'copied': 'تم النسخ',
      'save': 'حفظ',
      'saved': 'محفوظ',
      'close': 'إغلاق',
      'loading': 'جارٍ التحميل...',
      'retry': 'إعادة المحاولة',
      'errorGeneric': 'تعذّر تحميل المحتوى. حاول مجدداً.',
      'languageLabel': 'لغة التطبيق',
      'displayNameLabel': 'الاسم للترحيب',
      'hijriOffsetLabel': 'تعديل التاريخ الهجري',
      'goodnessGardenSuffix': 'حديقة الإحسان',
      'myGoodnessGarden': 'حديقة الإحسان',
      'calendarTab': 'ورقة التقويم',
      'religiousDaysTab': 'المناسبات الدينية',
      'adhanAlarmsTab': 'منبّه الأذان',
      'smartRemindersTab': 'تذكيرات ذكية',
      'qiblaCompassTab': 'بوصلة القبلة',
      'nearbyMosquesTab': 'المساجد القريبة',
      'tasbihBeadsTab': 'حبّات التسبيح',
      'voiceTesbihatTab': 'تسبيح صوتي',
      'esmaTab': 'أسماء الله الحسنى',
      'duaLabel': 'دعاء',
      'verseLabel': 'آية',
      'historyHeaderTitle': 'رحلة التاريخ من ٤ مراحل',
      'historyLocked': 'مغلق',
      'historyUnlockHint': 'أكمل الفصل السابق لفتح هذه المرحلة.',
      'historyCompleteUnlockBtn': 'إكمال الفصل وفتح التالي',
      'historyAnswerAllHint': 'أجب عن جميع الأسئلة بشكل صحيح للمتابعة',
      'historyNotePrefix': 'معلومة تاريخية',
      'historyCorrectFeedback': 'إجابة صحيحة',
      'historyWrongFeedback': 'إجابة خاطئة · يمكنك المحاولة مجدداً',
      'historyChronoTitle': 'ترتيب التسلسل الزمني',
      'historyReset': 'إعادة',
      'mosquesScanning': 'جارٍ البحث عن المساجد القريبة...',
      'mosquesGrantPermission': 'منح إذن الموقع',
      'mosquesPermissionBanner':
          'امنح إذن الموقع لإظهار أقرب المساجد إليك، أو تصفّح حول مدينتك المختارة لمواقيت الصلاة.',
      'mosquesCityFallbackNote': 'يتم استخدام مركز المدينة المختارة',
      'mosquesDirections': 'الاتجاهات',
      'mosquesChangeCity': 'تغيير المدينة',
      'mosquesSearchAgain': 'بحث مجدداً',
      'mosquesOpenSettings': 'فتح الإعدادات',
      'mosquesUseGps': 'استخدام موقع GPS',
      'mosquesRefresh': 'تحديث المساجد',
      'ludoVsBots': 'لاعب + ٣ روبوتات',
      'ludoSameDevice': 'نفس الجهاز',
      'ludoPlayersUnit': 'لاعبين',
      'ludoHikmetTitle': 'سؤال خانة الحكمة',
      'ludoCorrectBadge': 'صحيح! درع + رمية إضافية',
      'ludoWrongBadge': 'إجابة خاطئة',
      'ludoStartLabel': 'بداية',
      'ludoHomeLabel': 'الهدف',
      'abdestRuleFarz': 'فرض',
      'abdestRuleSunnet': 'سنّة',
      'abdestGeneralHint':
          'ابدأ بالنية والطهارة الأولية، ثم اتبع الترتيب الطبيعي من الوجه واليدين إلى الرأس والقدمين.',
      'abdestNextGood': 'رائع! اختر الخطوة التالية.',
      'abdestCompleted': 'أحسنت! رتّبت خطوات الوضوء السبع بشكل صحيح.',
      'abdestStep0': 'النية وغسل اليدين',
      'abdestStep1': 'المضمضة (٣ مرات)',
      'abdestStep2': 'الاستنشاق (٣ مرات)',
      'abdestStep3': 'غسل الوجه',
      'abdestStep4': 'غسل اليدين إلى المرفقين',
      'abdestStep5': 'مسح الرأس',
      'abdestStep6': 'غسل القدمين',
      'settingsCityCalcMethod': 'تركيا • تقويم الشؤون الدينية',
      'settingsAnnouncementsTitle': 'الإشعارات والتذكيرات',
      'settingsAnnouncementsDesc':
          'تذكيرات اختيارية تحترم خصوصيتك دون تتبع أو إعلانات أو ملفات شخصية.',
      'settingsAnnouncementsSynced': 'تفضيلات الإشعارات محدّثة',
      'settingsAnnouncementsLocal': 'محفوظ محلياً (جاهز دون إنترنت)',
      'settingsAnnouncementsDeferred': 'دون إنترنت — سيُحدّث عند الاتصال',
      'settingsAnnouncementsOff': 'إشعارات التذكير متوقفة',
      'settingsNetworkSecurityLabel': 'أمان الاتصال',
      'settingsNetworkSecurityValue': 'اتصال مشفّر وآمن',
      'settingsBackupTitle': 'نسخ احتياطي / استعادة بياناتي',
      'settingsBackupSubtitle':
          'انقل ختمتك وألف باء وحديقة الإحسان والقضاء وملاحظاتك.',
      'settingsBackupDialogTitle': 'النسخ الاحتياطي والاستعادة',
      'settingsBackupDialogDesc':
          'انسخ تقدّمك المحلي كنص احتياطي أو الصق نسخة سابقة لاستعادتها.',
      'settingsBackupExportBtn': 'نسخ النسخة الاحتياطية',
      'settingsBackupCopied': 'تم نسخ النسخة الاحتياطية إلى الحافظة',
      'settingsBackupPasteHint': 'الصق نص النسخة الاحتياطية هنا...',
      'settingsBackupImportBtn': 'استعادة',
      'settingsBackupInvalid': 'أدخل نسخة احتياطية صالحة للتطبيق.',
      'gardenStageSeed': 'بذرة',
      'gardenStageSprout': 'برعم',
      'gardenStageSapling': 'شتلة مورقة',
      'gardenStageTree': 'شجرة مزهرة',
      'gardenWaterDrops': 'قطرات ماء',
      'gardenRewardEarned': 'تم سقي حديقة الإحسان (+١ قطرة ماء)',
      'qiblaAligned': 'أنت باتجاه القبلة',
      'qiblaTurnRight': 'استدر يميناً',
      'qiblaTurnLeft': 'استدر يساراً',
      'qiblaBearingLabel': 'زاوية القبلة',
      'qiblaHeadingLabel': 'اتجاه الجهاز',
      'qiblaNoSensor': 'لا يوجد مستشعر',
      'qiblaDistancePrefix': 'المسافة إلى الكعبة',
      'qiblaCalibrationTip':
          'أبعد الهاتف عن المعادن وحرّكه بشكل رقم (∞) في الهواء للمعايرة.',
      'qiblaCardinalN': 'ش',
      'qiblaCardinalE': 'ق',
      'qiblaCardinalS': 'ج',
      'qiblaCardinalW': 'غ',
      'calendarSwipeHint': 'اسحب لتمزيق الورقة',
    },
  };

  String t(String key) {
    return _strings[language.code]?[key] ?? _strings['tr']?[key] ?? key;
  }

  /// Kaza namazı satır etiketi (4 dil).
  String qadaTypeLabel(String keyName) {
    return switch (keyName) {
      'fajr' => prayerName(PrayerName.fajr),
      'dhuhr' => prayerName(PrayerName.dhuhr),
      'asr' => prayerName(PrayerName.asr),
      'maghrib' => prayerName(PrayerName.maghrib),
      'isha' => prayerName(PrayerName.isha),
      'witr' => t('prayerWitr'),
      'fasting' => t('qadaFasting'),
      _ => keyName,
    };
  }

  /// Toplu kaza eklendi mesajı (4 dil).
  String qadaAddedMessage(int totalDays) {
    return switch (language) {
      AppLanguage.tr => '$totalDays günlük kaza namazı vakitlere eklendi.',
      AppLanguage.en => 'Added $totalDays days of Qada prayers.',
      AppLanguage.de => '$totalDays Tage Nachholgebete wurden hinzugefügt.',
      AppLanguage.ar => 'تمت إضافة قضاء $totalDays يوماً إلى الصلوات.',
    };
  }

  /// Vakte, Cuma gününe ve özel dini günlere duyarlı canlı kişisel selamlama.
  String buildLiveGreeting({
    required DateTime now,
    required String displayName,
    PrayerName? currentPrayer,
    String? specialReligiousDayTitle,
  }) {
    final String cleanName = displayName.trim();
    final String suffix = cleanName.isEmpty ? '' : ', $cleanName';

    if (specialReligiousDayTitle != null &&
        specialReligiousDayTitle.trim().isNotEmpty) {
      final String dayLower = specialReligiousDayTitle.toLowerCase();
      if (dayLower.contains('ramazan') && !dayLower.contains('bayram')) {
        return switch (language) {
          AppLanguage.tr => 'Hayırlı Ramazanlar$suffix',
          AppLanguage.en => 'Ramadan Mubarak$suffix',
          AppLanguage.de => 'Gesegneten Ramadan$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'رمضان مبارك' : 'رمضان مبارك، $cleanName',
        };
      }
      if (dayLower.contains('bayram')) {
        return switch (language) {
          AppLanguage.tr => 'Hayırlı Bayramlar$suffix',
          AppLanguage.en => 'Eid Mubarak$suffix',
          AppLanguage.de => 'Gesegnetes Fest$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'عيد مبارك' : 'عيد مبارك، $cleanName',
        };
      }
      if (dayLower.contains('kandil') || dayLower.contains('kadir')) {
        return switch (language) {
          AppLanguage.tr => 'Hayırlı Kandiller$suffix',
          AppLanguage.en => 'Blessed Night$suffix',
          AppLanguage.de => 'Gesegnete Nacht$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'ليلة مباركة' : 'ليلة مباركة، $cleanName',
        };
      }
    }

    if (now.weekday == DateTime.friday && now.hour >= 6 && now.hour < 18) {
      return switch (language) {
        AppLanguage.tr => 'Hayırlı Cumalar$suffix',
        AppLanguage.en => 'Jumuah Mubarak$suffix',
        AppLanguage.de => 'Gesegneten Freitag$suffix',
        AppLanguage.ar =>
          cleanName.isEmpty ? 'جمعة مباركة' : 'جمعة مباركة، $cleanName',
      };
    }

    final PrayerName effectivePrayer = currentPrayer ?? _inferPrayerFromHour(now);
    return switch (effectivePrayer) {
      PrayerName.fajr || PrayerName.sunrise => switch (language) {
          AppLanguage.tr => 'Hayırlı sabahlar$suffix',
          AppLanguage.en => 'Blessed morning$suffix',
          AppLanguage.de => 'Guten Morgen$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'صباح الخير' : 'صباح الخير، $cleanName',
        },
      PrayerName.dhuhr || PrayerName.asr => switch (language) {
          AppLanguage.tr => 'Hayırlı günler$suffix',
          AppLanguage.en => 'Blessed day$suffix',
          AppLanguage.de => 'Guten Tag$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'طاب يومك' : 'طاب يومك، $cleanName',
        },
      PrayerName.maghrib => switch (language) {
          AppLanguage.tr => 'Hayırlı akşamlar$suffix',
          AppLanguage.en => 'Peaceful evening$suffix',
          AppLanguage.de => 'Guten Abend$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'مساء الخير' : 'مساء الخير، $cleanName',
        },
      PrayerName.isha => switch (language) {
          AppLanguage.tr => 'Hayırlı geceler$suffix',
          AppLanguage.en => 'Peaceful night$suffix',
          AppLanguage.de => 'Gute Nacht$suffix',
          AppLanguage.ar =>
            cleanName.isEmpty ? 'ليلة هادئة' : 'ليلة هادئة، $cleanName',
        },
    };
  }

  /// `[İsim]'in İyilik Bahçesi` başlığını güvenli biçimde üretir.
  String goodnessGardenTitle(String displayName) {
    final String clean = displayName.trim();
    if (clean.isEmpty) return t('myGoodnessGarden');
    return switch (language) {
      AppLanguage.tr => "$clean'in İyilik Bahçesi",
      AppLanguage.en => "$clean's Goodness Garden",
      AppLanguage.de => '${clean}s Garten der Güte',
      AppLanguage.ar => 'حديقة إحسان $clean',
    };
  }

  static PrayerName _inferPrayerFromHour(DateTime now) {
    final int h = now.hour;
    if (h >= 4 && h < 11) return PrayerName.fajr;
    if (h >= 11 && h < 15) return PrayerName.dhuhr;
    if (h >= 15 && h < 18) return PrayerName.asr;
    if (h >= 18 && h < 21) return PrayerName.maghrib;
    return PrayerName.isha;
  }
}
