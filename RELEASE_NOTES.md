# Kıssadan Öğren — Sürüm Notları (`v1.0.0+1`)

- **Uygulama:** Kıssadan Öğren (`com.kissadanogren.app`)
- **Sürüm:** `1.0.0+1`
- **Tarih:** 3 Aralık 2026
- **Hedef Mimari:** %100 Ücretsiz, Açık Kaynak, Reklamsız, İzlemesiz, Çevrimdışı Öncelikli İslami Yaşam & Günlük İlim Uygulaması

---

## Faz 4 — Çevrimdışı Bildirimler, Ücretsiz Spark FCM ve HTTPS / TLS 1.3 Güvenlik

### 1. Çevrimdışı Yerel Namaz Vakti Bildirimleri (`flutter_local_notifications` + `timezone`)
- **Tam Çevrimdışı Planlama:** Yerel Drift (`prayer_times_cache`) 30 günlük namaz vakti önbelleğinden internetsiz ortamda otomatik yerel bildirim planlar (`lib/core/notifications/local_prayer_notification_service.dart`).
- **Esnek Kullanıcı Denetimi:** Ayarlar ekranından ana bildirim anahtarı, vakit bazlı seçim (`İmsak`, `Güneş`, `Öğle`, `İkindi`, `Akşam`, `Yatsı`), ön hatırlatma süresi (`Vaktinde`, `10 dk önce`, `15 dk önce`, `30 dk önce`), ses/titreşim tercihi ve anlık **Yerel Test Bildirimi** sunulur.
- **Platform Güvenilirliği:**
  - Deterministik bildirim kimlikleri (`10000–10999`) ve iOS 64 planlı bildirim sınırı için güvenli `60` bildirimlik kayan pencere.
  - Android 13+ `POST_NOTIFICATIONS`, yeniden başlatma sonrası koruma (`RECEIVE_BOOT_COMPLETED`, `ScheduledNotificationBootReceiver`), `SCHEDULE_EXACT_ALARM` + otomatik `inexactAllowWhileIdle` geri dönüşü ve Gradle Java 17 core library desugaring (`desugar_jdk_libs:2.1.4`).
  - Şehir değiştirildiğinde veya önbellek yenilendiğinde bildirimlerin otomatik yeniden planlanması (`NotificationCenterController`).

### 2. Ücretsiz Spark Katmanı Firebase Cloud Messaging Konu Abonelikleri
- **Yalnızca Anonim Konu Yayını:** `firebase_core` ve `firebase_messaging` paketleriyle yalnızca ücretsiz Firebase Spark katmanındaki konu abonelikleri (`subscribeToTopic` / `unsubscribeFromTopic`) kullanılır (`lib/core/notifications/spark_fcm_service.dart`):
  - `kissadan_gunluk_icerik` — Günlük Ayet, Hadis ve Kıssa
  - `kissadan_cuma_mesajlari` — Cuma Hatırlatmaları
  - `kissadan_kandil_bayram` — Kandil ve Bayram Günleri
  - `kissadan_duyurular` — Uygulama Duyuruları
- **Gizlilik ve Çevrimdışı Dayanıklılık:** `firebase_messaging_auto_init_enabled=false` ve `firebase_analytics_collection_deactivated=true` (Android & iOS) ayarlıdır. Firebase yapılandırma dosyası (`google-services.json` / `GoogleService-Info.plist`) bulunmayan FOSS/yerel derlemelerde veya çevrimdışı modda uygulama çökmeden çalışmaya devam eder ve tercihler `flutter_secure_storage` (Keychain/Keystore) üzerinde şifreli saklanır.

### 3. HTTPS / TLS 1.3 Ağ Güvenliği Yapılandırması
- **Android (`android/app/src/main/res/xml/network_security_config.xml` & `AndroidManifest.xml`):**
  - Uygulama genelinde `cleartextTrafficPermitted="false"` ve `android:usesCleartextTraffic="false"` ile şifresiz HTTP trafiği tamamen engellenir.
  - Yalnızca sistem kök sertifikalarına (`<certificates src="system" />`) güvenilir; `android:allowBackup="false"` ile yerel veritabanının şifresiz yedeklenmesi engellenir.
- **iOS (`ios/Runner/Info.plist`):**
  - `NSAppTransportSecurity` altında `NSAllowsArbitraryLoads=false` ve `NSAllowsLocalNetworking=false`.
  - Tüm uygulama uç noktaları (`api.aladhan.com`, `overpass-api.de`, `tile.openstreetmap.org`, `raw.githubusercontent.com`, `fcm.googleapis.com`) için `NSExceptionMinimumTLSVersion=TLSv1.3` ve `NSExceptionRequiresForwardSecrecy=true`.
- **Dart Katmanı (`lib/core/security/tls_security_config.dart` & `secure_prefs.dart`):**
  - `SecureHttpClient` yalnızca `https://` şemasına izin verir (`InsecureHttpException`), `SecurityContext(withTrustedRoots: true)` kullanır ve `badCertificateCallback => false` ile hatalı sertifikaları kesin olarak reddeder.

---

## Tüm Fazların Özeti (Faz 1 – Faz 4)

| Faz | Kapsam | Öne Çıkanlar |
| --- | --- | --- |
| **Faz 1** | Çekirdek Mimari & Tasarım | Pastel Nane/Adaçayı/Kum teması (WCAG AA `>= 4.5:1`), Plus Jakarta Sans & Inter (`>= 15sp`), 81 il listesi, 3 adımlı ilk açılış, 6 tablolu Drift SQLite (Göç Sürümü 1), Keychain/Keystore şifreli depolama, 4 sekmeli ana kabuk |
| **Faz 2** | İbadet Modülleri | AlAdhan (`method=13` Diyanet) 30 günlük çevrimdışı namaz vakitleri ve canlı geri sayım, Kıble pusulası (`flutter_compass` + haptik hizalama), Yakındaki Camiler (`flutter_map` + OpenStreetMap Overpass 5 km + 24 saat önbellek + ücretsiz `geo:` yol tarifi), Zikirmatik (kalıcı sayaç + ses/titreşim/sessiz mod) |
| **Faz 3** | Günlük İçerikler & Kişiselleştirme | Statik JSON şeması + `assets/data/fallback_content.json` yedeğiyle 14 günlük çevrimdışı Ayet/Hadis/Söz/Kıssa önbelleği, Cuma/Kandil/Bayram Hazır Mesajları (kopyala & paylaş), Favorilerim arşivi, Ayarlar (Aydınlık/Karanlık mod, 3 kademeli yazı boyutu `1.00x / 1.15x / 1.30x`, 81 il şehir seçimi, 360px sıfır taşma) |
| **Faz 4** | Bildirimler, Güvenlik & Yayın | Çevrimdışı yerel namaz vakti bildirimleri (`flutter_local_notifications`), ücretsiz Spark FCM konu abonelikleri, Android `network_security_config.xml` + iOS ATS `TLSv1.3`, sıfır ücretli/izleme SDK denetimi, tüm faz testleri ve release APK derlemesi |

---

## Bağımlılık & Gizlilik Denetimi (`pubspec.yaml` & `pubspec.lock`)

`DependencyPolicy.auditPubspecYaml` ile otomatik doğrulandı:
- **Ücretli servis / abonelik SDK'sı:** `0` (`purchases_flutter`, `in_app_purchase`, `cloud_functions`, `google_maps_flutter`, `mapbox` yok)
- **Reklam ağı SDK'sı:** `0` (`google_mobile_ads`, `admob`, `unity_ads`, `applovin` yok)
- **İzleme / analitik / çökme takip SDK'sı:** `0` (`firebase_analytics`, `firebase_crashlytics`, `firebase_performance`, `mixpanel`, `appsflyer`, `adjust`, `sentry`, `onesignal` yok)

---

## Doğrulama & Test Sonuçları

- **`flutter analyze`:** `No issues found!` (`0` hata, `0` uyarı, `0` bilgi)
- **`flutter test` (Tüm Fazlar — 38 / 38 Başarılı):**
  - `test/phase1_core_test.dart`: `9` test geçti
  - `test/phase2_worship_test.dart`: `10` test geçti
  - `test/phase3_content_test.dart`: `9` test geçti
  - `test/phase4_notifications_security_test.dart`: `10` test geçti
- **Release APK Derlemesi (`flutter build apk --release`):**
  - **Durum:** Başarılı (`assembleRelease`, `compileSdk = 37`, `minSdk = 24`, `targetSdk = 36`, Java 17 + core library desugaring)
  - **Çıktı Dosyası:** `build/app/outputs/flutter-apk/app-release.apk`
  - **Boyut:** `61.49 MB` (`64,474,590` bayt — ikon tree-shaking aktif: `MaterialIcons` %99.3, `CupertinoIcons` %99.7 küçültme)
  - **SHA-256:** `1A4A4750A6779B01791EBEA896437F404068F37CF713BD29BCF5C415D4BA74AD`

---

## Yayın Öncesi Kısa Notlar (Üretim İmzalama & Spark Yapılandırması)

1. **Ücretsiz Firebase Spark Konu Yayını:** Play Store / App Store yayını öncesi kendi ücretsiz Spark Firebase projenizden indirilen `google-services.json` (`android/app/`) ve `GoogleService-Info.plist` (`ios/Runner/`) dosyalarını eklediğinizde Spark FCM konu abonelikleri otomatik etkinleşir; bu dosyalar olmadan da uygulama tam çevrimdışı çalışmaya devam eder.
2. **Release İmzalama:** Mağaza dağıtımı için `android/app/build.gradle.kts` içindeki `buildTypes.release.signingConfig` alanına üretim keystore (`key.properties`) bilgilerinizi tanımlamanız yeterlidir.
