import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  static const Map<String, Map<String, String>> _strings =
      <String, Map<String, String>>{
    'tr': <String, String>{
      'appName': 'Kıssadan Öğren',
      'tabVakit': 'Vakit',
      'tabAlarm': 'Alarm',
      'tabDays': 'Günler',
      'tabGames': 'Oyun',
      'tabQibla': 'Kıble',
      'tabTasbih': 'Tesbih',
      'pillQuran': "Kur'an",
      'pillKissa': 'Kıssa',
      'favoritesTitle': 'Favori & Hisse Defterim',
      'settingsTitle': 'Ayarlar',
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
      'sukunetMode': 'Sükûnet',
      'fridayMode': 'Cuma Modu',
      'nightRoutine': 'Gece Rutini',
      'charityQuestion': 'Bugün sadaka verdin mi? / Birine iyilik yaptın mı?',
      'charityConfirm': 'Evet, yaptım',
      'charityDoneToday': 'Bugünün iyilik tohumu gönlüne işlendi',
      'charityGentleHint':
          'Her gün yeni bir hayır kapısıdır; dilersen bir tebessümle bile başlayabilirsin.',
      'shareCardTitle': 'Paylaşım Kartı Stüdyosu',
      'sharePng': 'PNG Paylaş',
      'copy': 'Kopyala',
      'save': 'Kaydet',
      'saved': 'Kaydedildi',
      'iftarCountdown': 'İftara Kalan Süre',
      'sahurCountdown': 'Sahura Kalan Süre',
      'nextPrayer': 'Sıradaki Vakit',
      'languageLabel': 'Uygulama Dili',
      'displayNameLabel': 'Hitap İsmi',
      'hijriOffsetLabel': 'Hicri Takvim Ayarı',
      'goodnessGardenSuffix': 'İyilik Bahçesi',
      'myGoodnessGarden': 'İyilik Bahçem',
      'academyTab': 'Öğrenme Akademisi',
      'familyGamesTab': 'Zekâ & Aile Oyunları',
      'calendarTab': 'Yaprak Takvim',
      'religiousDaysTab': 'Dini Günler',
      'adhanAlarmsTab': 'Ezan Alarmları',
      'smartRemindersTab': 'Akıllı Hatırlatmalar',
      'qiblaCompassTab': 'Seccade Kıble',
      'nearbyMosquesTab': 'Yakın Camiler',
      'tasbihBeadsTab': 'Zikir Taşları',
      'voiceTesbihatTab': 'Sesli Tesbihat',
      'esmaTab': '99 Esma',
    },
    'en': <String, String>{
      'appName': 'Kıssadan Öğren',
      'tabVakit': 'Times',
      'tabAlarm': 'Alarm',
      'tabDays': 'Days',
      'tabGames': 'Learn',
      'tabQibla': 'Qibla',
      'tabTasbih': 'Tasbih',
      'pillQuran': 'Quran',
      'pillKissa': 'Stories',
      'favoritesTitle': 'Bookmarks & Reflections',
      'settingsTitle': 'Settings',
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
      'sukunetMode': 'Serenity',
      'fridayMode': 'Friday Mode',
      'nightRoutine': 'Night Routine',
      'charityQuestion': 'Did you give charity or do a good deed today?',
      'charityConfirm': 'Yes, I did',
      'charityDoneToday': 'Today’s seed of goodness has blossomed',
      'charityGentleHint':
          'Every day opens a fresh door of kindness—even a warm smile counts.',
      'shareCardTitle': 'Share Card Studio',
      'sharePng': 'Share PNG',
      'copy': 'Copy',
      'save': 'Save',
      'saved': 'Saved',
      'iftarCountdown': 'Time Until Iftar',
      'sahurCountdown': 'Time Until Suhoor',
      'nextPrayer': 'Next Prayer',
      'languageLabel': 'App Language',
      'displayNameLabel': 'Display Name',
      'hijriOffsetLabel': 'Hijri Date Offset',
      'goodnessGardenSuffix': 'Goodness Garden',
      'myGoodnessGarden': 'My Goodness Garden',
      'academyTab': 'Learning Academy',
      'familyGamesTab': 'Family & Mind Games',
      'calendarTab': 'Wisdom Leaf',
      'religiousDaysTab': 'Holy Days',
      'adhanAlarmsTab': 'Adhan Alarms',
      'smartRemindersTab': 'Smart Reminders',
      'qiblaCompassTab': 'Qibla Rug',
      'nearbyMosquesTab': 'Mosques',
      'tasbihBeadsTab': 'Beads',
      'voiceTesbihatTab': 'Audio Dhikr',
      'esmaTab': '99 Names',
    },
    'de': <String, String>{
      'appName': 'Kıssadan Öğren',
      'tabVakit': 'Zeiten',
      'tabAlarm': 'Wecker',
      'tabDays': 'Tage',
      'tabGames': 'Lernen',
      'tabQibla': 'Qibla',
      'tabTasbih': 'Tasbih',
      'pillQuran': 'Koran',
      'pillKissa': 'Geschichten',
      'favoritesTitle': 'Lesezeichen & Notizen',
      'settingsTitle': 'Einstellungen',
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
      'sukunetMode': 'Ruhemodus',
      'fridayMode': 'Freitagsmodus',
      'nightRoutine': 'Nachtroutine',
      'charityQuestion':
          'Hast du heute Sadaqa gegeben oder jemandem Gutes getan?',
      'charityConfirm': 'Ja, habe ich',
      'charityDoneToday': 'Die heutige gute Tat blüht in deinem Garten',
      'charityGentleHint':
          'Jeder Tag schenkt neue Gelegenheiten für Güte – selbst ein Lächeln zählt.',
      'shareCardTitle': 'Karten-Studio',
      'sharePng': 'PNG teilen',
      'copy': 'Kopieren',
      'save': 'Speichern',
      'saved': 'Gespeichert',
      'iftarCountdown': 'Bis zum Iftar',
      'sahurCountdown': 'Bis zum Sahur',
      'nextPrayer': 'Nächstes Gebet',
      'languageLabel': 'App-Sprache',
      'displayNameLabel': 'Anrede / Name',
      'hijriOffsetLabel': 'Hijri-Korrektur',
      'goodnessGardenSuffix': 'Garten der Güte',
      'myGoodnessGarden': 'Mein Garten der Güte',
      'academyTab': 'Lernakademie',
      'familyGamesTab': 'Wissens- & Familienspiele',
      'calendarTab': 'Kalenderblatt',
      'religiousDaysTab': 'Festtage',
      'adhanAlarmsTab': 'Ezan-Wecker',
      'smartRemindersTab': 'Erinnerungen',
      'qiblaCompassTab': 'Qibla-Teppich',
      'nearbyMosquesTab': 'Moscheen',
      'tasbihBeadsTab': 'Perlen',
      'voiceTesbihatTab': 'Audio-Dhikr',
      'esmaTab': '99 Namen',
    },
    'ar': <String, String>{
      'appName': 'قصّادن أوغرن',
      'tabVakit': 'المواقيت',
      'tabAlarm': 'المنبّه',
      'tabDays': 'الأيام',
      'tabGames': 'تعلّم',
      'tabQibla': 'القبلة',
      'tabTasbih': 'التسبيح',
      'pillQuran': 'القرآن',
      'pillKissa': 'القصص',
      'favoritesTitle': 'المفضلة ودفتر التأمل',
      'settingsTitle': 'الإعدادات',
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
      'sukunetMode': 'سكينة',
      'fridayMode': 'وضع الجمعة',
      'nightRoutine': 'أذكار النوم',
      'charityQuestion': 'هل تصدقت اليوم أو أحسنت إلى أحد؟',
      'charityConfirm': 'نعم، فعلت',
      'charityDoneToday': 'أزهرت بذرة إحسانك لهذا اليوم',
      'charityGentleHint':
          'كل يوم باب جديد للخير؛ وتبسمك في وجه أخيك صدقة.',
      'shareCardTitle': 'استوديو بطاقات المشاركة',
      'sharePng': 'مشاركة PNG',
      'copy': 'نسخ',
      'save': 'حفظ',
      'saved': 'محفوظ',
      'iftarCountdown': 'المتبقي للإفطار',
      'sahurCountdown': 'المتبقي للسحور',
      'nextPrayer': 'الصلاة القادمة',
      'languageLabel': 'لغة التطبيق',
      'displayNameLabel': 'الاسم للترحيب',
      'hijriOffsetLabel': 'تعديل التاريخ الهجري',
      'goodnessGardenSuffix': 'حديقة الإحسان',
      'myGoodnessGarden': 'حديقة الإحسان',
      'academyTab': 'أكاديمية التعلّم',
      'familyGamesTab': 'ألعاب العائلة والذكاء',
      'calendarTab': 'ورقة التقويم',
      'religiousDaysTab': 'المناسبات الدينية',
      'adhanAlarmsTab': 'منبّه الأذان',
      'smartRemindersTab': 'تذكيرات ذكية',
      'qiblaCompassTab': 'سجادة القبلة',
      'nearbyMosquesTab': 'المساجد القريبة',
      'tasbihBeadsTab': 'حبّات التسبيح',
      'voiceTesbihatTab': 'تسبيح صوتي',
      'esmaTab': 'أسماء الله الحسنى',
    },
  };

  String t(String key) {
    return _strings[language.code]?[key] ?? _strings['tr']?[key] ?? key;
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

    // 1) Özel dini gün / Kandil / Bayram / Ramazan tebriği öncelikli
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

    // 2) Cuma günü özel selamlama (Sabah–İkindi arası)
    if (now.weekday == DateTime.friday && now.hour >= 6 && now.hour < 18) {
      return switch (language) {
        AppLanguage.tr => 'Hayırlı Cumalar$suffix',
        AppLanguage.en => 'Jumuah Mubarak$suffix',
        AppLanguage.de => 'Gesegneten Freitag$suffix',
        AppLanguage.ar =>
          cleanName.isEmpty ? 'جمعة مباركة' : 'جمعة مباركة، $cleanName',
      };
    }

    // 3) Namaz vaktine duyarlı canlı selamlama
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
