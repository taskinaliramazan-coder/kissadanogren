# Kıssadan Öğren — Sürüm Notları (`v1.1.0+3`)

- **Uygulama:** Kıssadan Öğren (`com.kissadanogren.app`)
- **Sürüm:** `1.1.0+3` (`versionName: 1.1.0`, `versionCode: 3`)
- **Tarih:** 7 Aralık 2026
- **Hedef Mimari:** %100 Ücretsiz, Reklamsız, İzlemesiz, Çevrimdışı Öncelikli İslami Yaşam & Günlük İlim Uygulaması

---

## v1.1.0+3 Yenilikleri

### 1. Yeni Görsel Sistem (`74` Optimize `.webp` Varlık · `1.38 MB`)
- **45 şeffaf `256×256` ikon:** Alt navigasyon, üst bar, İbadet, Keşfet, Kütüphane, Akademi ve *Menzil & Hikmet* mekân ikonları yenilendi.
- **4 Takvim / Bento yüzeyi:** Sıvı cam, Selçuklu gece, klasik kâğıt ve gece sükûneti yüzeyleri.
- **12 Oyun & Bilgi kartı + zarsız Usturlap Çarkı (`wheel_usturlap_6.webp`):** Tüm ilim oyunları özgün kart yüzeyleriyle güncellendi.
- **4 dikişsiz İslami arka plan deseni:** Aydınlık ve karanlık mod uyumlu, göz yormayan tekrarlı geometrik yüzeyler (*Sade Işık* seçeneğiyle).
- **9 yazısız `9:16` paylaşım kartı arka planı:** Cuma, kandil, bayram, Ramazan, tefekkür, ayet/hadis ve şükür paylaşım stüdyosu.

### 2. Çevrimdışı Önbellekli Sesli Anlatım Oynatıcısı
- **Yalnızca Türkçe okuma ekranları:** Kıssalar Arşivi, Minik Çınarlar Masalları, Siyer-i Nebî, 40 Hadis (Türkçe meal/şerh), Sahabe & Âlimler, Telifsiz Klasik Kitaplar ve Tarihte Bugün.
- **Akıllı görünürlük & çevrimdışı önbellek:** Ses kaydı hazır olan içeriklerde `Sesli Dinle` çubuğu otomatik açılır (oynat/duraklat, `-10s / +10s`, `0.85x / 1x / 1.25x` hız, süre çubuğu). İlk dinlemede cihaza `.ogg` (Opus 48 kHz) indirilir, sonrasında internetsiz çalar; kaydı olmayan içeriklerde tamamen gizlenir.
- **Depolama yönetimi:** *Ayarlar → İndirilen Sesli Anlatımları Temizle (X MB)* ile önbellek tek dokunuşla temizlenebilir.
- **Tam izolasyon:** Kur’an-ı Kerim sûreleri, Zamm-ı Sûreler ve 4 gerçek Arapça namaz kaydı kişisel anlatım oynatıcısından tamamen ayrı tutulur; cihazın eski robotik okuma motoru kaldırılmıştır.

### 3. 5 Sekme Mimarisi, 5 Tema, 5 İlim Oyunu & 4 Dil (`TR / EN / DE / AR`)
- **Sıfır tekrar 5 sekme:** `Vakit`, `Keşfet`, `Kıble`, `Oyunlar`, `İbadet`.
- **İlim Kütüphanesi & Akademi:** 7 modül (Kıssalar, Siyer, 40 Hadis, Sahabe & Âlimler, İslami Sözlük, İlmihal, Telifsiz Klasik Kitaplar), `Elif-Ba` ve `Dinimi Öğreniyorum`, Tarihte Bugün, Yerli & Milli Üretim Rehberi.
- **5 İlim Oyunu:** *Menzil & Hikmet* (zarsız Usturlap Çarkı), *Kelâm & Kavram*, *Tarih-i İslâm Atlası* (sürükle-bırak kronoloji), *İlim Meclisi* ve *Minik Çınarlar* (ayrı masal okuma ve test aşaması, sürükle-bırak abdest sırası, hafıza kartları).
- **4 Dil + Tam RTL:** `TR / EN / DE / AR` dillerinde `830` eşit çeviri anahtarı, Arapça tam sağdan sola (`Directionality.rtl`) düzeni.
- **Yeni İçerik Bildirimleri:** YouTube & Instagram yeni yayın beslemesi ve `yeni_icerikler` FCM konu tercihi.

---

## Google Play Console — Kısa Sürüm Notları (`<= 500` karakter)

**Türkçe (`tr-TR`):**
> • Yeni görsel tasarım: 45 özgün ikon, 4 takvim yaprağı yüzeyi, 4 geometrik desen ve 9 paylaşım kartı arka planı.
> • Türkçe kıssa, masal, siyer, 40 hadis, sahabe, klasik kitap ve tarihte bugün ekranlarına çevrimdışı önbellekli Sesli Dinle oynatıcısı eklendi (hız ayarı ve ±10 sn sarma).
> • Ayarlar’a indirilen sesli anlatım önbelleğini temizleme seçeneği eklendi.
> • 5 sekme düzeni, 5 ilim oyunu (zarsız Usturlap Çarkı), 4 dil (TR/EN/DE/AR) ve performans iyileştirmeleri.

**English (`en-US`):**
> • Refreshed visual kit: 45 custom icons, 4 calendar leaf surfaces, 4 seamless geometric patterns, and 9 share card backgrounds.
> • Added offline-cached audio narration player (speed control & ±10s seek) for Turkish reading screens.
> • Added one-tap storage cleanup for downloaded audio narrations in Settings.
> • Refined 5-tab layout, 5 educational games, full 4-language (TR/EN/DE/AR + RTL) parity, and stability improvements.

---

## Kalite, Gizlilik & Denetim Özeti (`dart run tool/kissadan_denetim.dart`)
- **Kapı 1 — Kaynak & JSON Doğruluk:** `27 JSON · 1040` kaynaklı kayıt doğrulandı.
- **Kapı 2 — Tasarım, 3D & Ses:** `119` dosya · `91` WebP · `4` gerçek namaz sesi (`0px` kart çerçevesi, tırnaksız UI fontu).
- **Kapı 3 — Çoklu Dil:** `4 dil × 830` anahtar eşit.
- **Kapı 4 — Güvenlik:** `167` dosya · `0` gömülü sır/API anahtarı · `0` boykot listesi · `0` robotik okuma motoru.
- **Kapı 5 — Reklam SDK & Kilitler:** `0` reklam SDK’sı (`ads_enabled: false`), `6/6` hassas ekran kilitli, Kur’an/Namaz tam izole.
- **Kapı 6 — Analiz & Test:** `0` uyarı · `149 / 149` test geçti.

---

## Derleme Çıktıları (`v1.1.0+3` — İmzalı Release)
- **Play Console AAB:** `build/app/outputs/bundle/release/app-release.aab` — `83.31 MB` (`87,359,721` bayt)
  - **SHA-256:** `AA259C8820D45561BE6E5A0C150C63B236F3D8297D2F0979333590EEFE33406C`
- **Cihaz Test APK:** `build/app/outputs/flutter-apk/app-release.apk` — `87.34 MB` (`91,579,175` bayt)
  - **SHA-256:** `A6258642E25A2B94A427C4C66D6B94D8E46D0751358AC4E5AC79A1AD79B91C85`
- **İkon Tree-Shaking:** `MaterialIcons` %98.0 (`32.7 KB`), `CupertinoIcons` %99.7 (`844 B`) küçültme; R8 + resource shrinking aktif.

---

## Önceki Sürüm Özeti (`v1.0.0+1` — 3 Aralık 2026)
- Diyanet (`method=13`) 30 günlük çevrimdışı namaz vakitleri, Kıble pusulası, Yakındaki Camiler (OpenStreetMap), Zikirmatik, çevrimdışı yerel vakit bildirimleri, ücretsiz Firebase Spark konu abonelikleri ve HTTPS / TLS 1.3 güvenlik yapılandırması.
