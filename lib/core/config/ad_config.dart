import 'package:flutter/foundation.dart';

/// Reklam politikası bölgeleri (Google Play Families Policy + İbadet Saygısı Kilidi).
enum AdPolicyZone {
  // İzin verilen güvenli alanlar (adsEnabled=true olduğunda)
  kissaListFooter(allowed: true, isKidsOrWorshipProtected: false),
  religiousDaysListFooter(allowed: true, isKidsOrWorshipProtected: false),
  gamesHubFooter(allowed: true, isKidsOrWorshipProtected: false),
  adultGameRoundEnd(allowed: true, isKidsOrWorshipProtected: false),
  adultGameRewardedHint(allowed: true, isKidsOrWorshipProtected: false),

  // Kesin Reklamsız (Kodla Korumalı) Bölgeler — ASLA reklam gösterilmez
  kidsCorner(allowed: false, isKidsOrWorshipProtected: true),
  elifbaActiveLesson(allowed: false, isKidsOrWorshipProtected: true),
  quranReadingOrAudio(allowed: false, isKidsOrWorshipProtected: true),
  kissaReadingOrAudio(allowed: false, isKidsOrWorshipProtected: true),
  tasbihAndTesbihat(allowed: false, isKidsOrWorshipProtected: true),
  sukunetMode(allowed: false, isKidsOrWorshipProtected: true),
  alarmScreen(allowed: false, isKidsOrWorshipProtected: true);

  const AdPolicyZone({
    required this.allowed,
    required this.isKidsOrWorshipProtected,
  });

  final bool allowed;
  final bool isKidsOrWorshipProtected;
}

/// Etik AdMob + UMP yapılandırması.
///
/// Play Console Kapalı Test - Alpha aşamasında `adsEnabled = false` kilitlidir;
/// AndroidManifest'e `AD_ID` izni eklenmez. İlk üretim onayından sonra tek bayrakla açılır.
@immutable
abstract final class AdConfig {
  /// Kapalı Test Alpha beyanı (Reklamlar=Hayır, AD_ID=Hayır) gereği kapalıdır.
  static const bool adsEnabled = false;

  /// Google UMP (GDPR/EEA) rıza formu desteği hazır bayrağı.
  static const bool umpConsentRequiredWhenEnabled = true;

  /// Geçiş reklamları arasında zorunlu en az bekleme süresi (5 dakika = 300 sn).
  static const Duration interstitialMinInterval = Duration(seconds: 300);

  /// Google resmi Test ID'leri (yayın öncesi güvenli başlangıç).
  static const String androidBannerTestId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String androidInterstitialTestId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedTestId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String iosBannerTestId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitialTestId =
      'ca-app-pub-3940256099942544/4411468910';
  static const String iosRewardedTestId =
      'ca-app-pub-3940256099942544/1712485313';

  static bool canShowBannerIn(AdPolicyZone zone) {
    if (!adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected || !zone.allowed) return false;
    return zone == AdPolicyZone.kissaListFooter ||
        zone == AdPolicyZone.religiousDaysListFooter ||
        zone == AdPolicyZone.gamesHubFooter;
  }

  static bool canShowInterstitialIn(
    AdPolicyZone zone, {
    required DateTime now,
    DateTime? lastShownAt,
  }) {
    if (!adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected || zone != AdPolicyZone.adultGameRoundEnd) {
      return false;
    }
    if (lastShownAt == null) return true;
    return now.difference(lastShownAt) >= interstitialMinInterval;
  }

  static bool canShowRewardedIn(AdPolicyZone zone) {
    if (!adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected ||
        zone != AdPolicyZone.adultGameRewardedHint) {
      return false;
    }
    return true;
  }
}
