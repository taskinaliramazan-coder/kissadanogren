# Kıssadan Öğren

%100 ücretsiz, açık kaynak, reklamsız, izlemesiz ve çevrimdışı öncelikli İslami yaşam, ibadet ve günlük ilim uygulaması (`Flutter`).

## Özellikler (Faz 1 – Faz 4)

- **Faz 1 — Çekirdek & Pastel Tasarım:** WCAG AA (`>= 4.5:1`) Aydınlık/Karanlık pastel tema, Plus Jakarta Sans & Inter tipografi (`>= 15sp`), Türkiye 81 il listesi, 3 adımlı ilk açılış, 6 tablolu Drift SQLite veritabanı ve `flutter_secure_storage` (Keychain/Keystore) şifreli tercih deposu.
- **Faz 2 — İbadet Modülleri:** Diyanet (`AlAdhan method=13`) 30 günlük çevrimdışı namaz vakitleri ve canlı geri sayım, Kıble pusulası (`flutter_compass`), Yakındaki Camiler (`flutter_map` + OpenStreetMap Overpass 5 km + `geo:` yol tarifi) ve kalıcı Zikirmatik.
- **Faz 3 — Günlük İçerikler & Kişiselleştirme:** Statik JSON + `assets/data/fallback_content.json` yedeğiyle 14 günlük çevrimdışı Ayet/Hadis/Söz/Kıssa akışı, Cuma/Kandil/Bayram Hazır Mesajları, Favorilerim arşivi ve 3 kademeli yazı boyutu destekli Ayarlar ekranı.
- **Faz 4 — Çevrimdışı Bildirimler & Güvenlik:** `flutter_local_notifications` + `timezone` ile çevrimdışı yerel namaz vakti bildirimleri, ücretsiz Firebase Spark katmanı anonim FCM konu abonelikleri, Android `network_security_config.xml` + iOS ATS `TLSv1.3` zorunluluğu ve sıfır ücretli/izleme SDK garantisi.

## Test ve Derleme

```powershell
flutter analyze
flutter test
flutter build apk --release
```

Ayrıntılı sürüm ve doğrulama bilgileri için [RELEASE_NOTES.md](RELEASE_NOTES.md) dosyasına bakın.
