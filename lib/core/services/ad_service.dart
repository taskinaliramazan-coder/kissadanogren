import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/ad_config.dart';

/// Google UMP (GDPR/EEA) rıza akışı durumu.
enum UmpConsentStatus {
  disabled,
  notRequired,
  obtained,
}

/// Etik AdMob + UMP altyapı servisi.
///
/// Kapalı Test - Alpha aşamasında (`AdConfig.adsEnabled == false`) tüm reklam
/// çağrıları sıfır ağ ve sıfır SDK çağrısıyla kapalı döner; `AndroidManifest.xml`
/// dosyasına `AD_ID` izni eklenmez.
///
/// İleride üretim onayından sonra `AdConfig.adsEnabled = true` yapılsa dahi
/// `AdPolicyZone.isKidsOrWorshipProtected` bölgelerinde (Çocuk Oyunları, Elif-Ba,
/// Kur'an, Kıssa okuma/dinleme, Tesbih, Sükûnet Modu, Alarm) kod kilidiyle
/// reklam göstermeyi kalıcı olarak reddeder.
class AdService {
  AdService({bool? adsEnabledOverride})
      : _adsEnabled = adsEnabledOverride ?? AdConfig.adsEnabled;

  final bool _adsEnabled;
  DateTime? _lastInterstitialShownAt;
  UmpConsentStatus _umpStatus = UmpConsentStatus.disabled;

  bool get isEnabled => _adsEnabled;
  UmpConsentStatus get umpStatus => _umpStatus;
  DateTime? get lastInterstitialShownAt => _lastInterstitialShownAt;

  /// İlk üretim onayından sonra EEA/GDPR rıza formu denetimi için hazır nokta.
  Future<UmpConsentStatus> requestUmpConsentIfRequired() async {
    if (!_adsEnabled) {
      _umpStatus = UmpConsentStatus.disabled;
      return _umpStatus;
    }
    _umpStatus = AdConfig.umpConsentRequiredWhenEnabled
        ? UmpConsentStatus.obtained
        : UmpConsentStatus.notRequired;
    return _umpStatus;
  }

  /// Verilen bölgede banner gösterilmesine politika izni olup olmadığını döner.
  bool canShowBanner(AdPolicyZone zone) {
    if (!_adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected || !zone.allowed) return false;
    return zone == AdPolicyZone.kissaListFooter ||
        zone == AdPolicyZone.religiousDaysListFooter ||
        zone == AdPolicyZone.gamesHubFooter;
  }

  /// Geçiş reklamı için 5 dakikalık (300 sn) soğuma süresi ve bölge kilidini doğrular.
  bool canShowInterstitial(AdPolicyZone zone, {DateTime? now}) {
    if (!_adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected || zone != AdPolicyZone.adultGameRoundEnd) {
      return false;
    }
    final DateTime current = now ?? DateTime.now();
    if (_lastInterstitialShownAt == null) return true;
    return current.difference(_lastInterstitialShownAt!) >=
        AdConfig.interstitialMinInterval;
  }

  /// Ödüllü ipucu reklamı politikasını doğrular (yalnızca yetişkin oyunları).
  bool canShowRewarded(AdPolicyZone zone) {
    if (!_adsEnabled) return false;
    if (zone.isKidsOrWorshipProtected ||
        zone != AdPolicyZone.adultGameRewardedHint) {
      return false;
    }
    return true;
  }

  /// Geçiş reklamı gösterimi isteği — kapalı bayrak veya korumalı bölgede `false` döner.
  Future<bool> showInterstitialIfAllowed(
    AdPolicyZone zone, {
    DateTime? now,
  }) async {
    final DateTime current = now ?? DateTime.now();
    if (!canShowInterstitial(zone, now: current)) {
      return false;
    }
    _lastInterstitialShownAt = current;
    return true;
  }

  /// Ödüllü reklam isteği — kapalı bayrak veya korumalı bölgede `false` döner.
  Future<bool> showRewardedHintIfAllowed(AdPolicyZone zone) async {
    if (!canShowRewarded(zone)) {
      return false;
    }
    return true;
  }
}

final adServiceProvider = Provider<AdService>((ref) => AdService());

/// Politika korumalı banner yer tutucusu.
///
/// `AdConfig.adsEnabled == false` veya bölge çocuk/ibadet korumalıysa tamamen
/// sıfır boyutlu `SizedBox.shrink()` döner.
class SafeBannerAdSlot extends ConsumerWidget {
  const SafeBannerAdSlot({
    super.key,
    required this.zone,
  });

  final AdPolicyZone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdService service = ref.watch(adServiceProvider);
    if (!service.canShowBanner(zone)) {
      return const SizedBox.shrink();
    }
    // Üretimde AdMob SDK etkinleştirildiğinde 50px uyarlanabilir banner yerleşir.
    return const SizedBox.shrink();
  }
}
