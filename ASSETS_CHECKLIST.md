# Kıssadan Öğren — İçerik, Font ve Varlık Kontrol Listesi (`v1.1.0+3`)

Bu liste, **Kıssadan Öğren** (`com.kissadanogren.app`) uygulamasının tüm yerel ve uzak JSON veri modüllerini, font lisanslarını, ses varlıklarını ve sahihlik doğrulama durumunu özetler.

---

## 1. Modüler JSON Veri Dosyaları (`assets/data/` & `docs/`)

| Dosya | Konum (Yerel + GitHub Pages) | İçerik ve Sahihlik Kaynağı | Durum |
| --- | --- | --- | --- |
| `manifest.json` | `assets/data/manifest.json` · `docs/manifest.json` | 6 veri modülü için sürüm & tarih indeks dosyası | Hazır |
| `config.json` | `assets/data/config.json` · `docs/config.json` | Uzak duyuru bandı, öne çıkan video, Ramazan modu anahtarı | Hazır |
| `kissalar.json` | `assets/data/kissalar.json` · `docs/kissalar.json` | 6 kategori, 6 konu etiketi, `Sahih Kaynak` / `Hikmet ve Temsil` ayrımı, 3 Hisse, 2 sorulu mini test | Hazır |
| `elifba_curriculum.json` | `assets/data/elifba_curriculum.json` · `docs/elifba_curriculum.json` | 28 harf + mahreç tarifleri + Başta/Ortada/Sonda + Harekeler + Kısa Sureler (Diyanet Elif-Ba) | Hazır |
| `games_data.json` | `assets/data/games_data.json` · `docs/games_data.json` | 5 Diyanet İlmihal ünitesi, 8 Ludo Hikmet sorusu, 4 Dini Tarih bölümü, Bilgi Yarışması soruları | Hazır |
| `daily_feed.json` | `assets/data/daily_feed.json` · `docs/daily_feed.json` | 4 dilli (`TR/EN/DE/AR`) Ayet, Hadis (Buhârî/Müslim), Dua ve 6 ruh hâli Hâl Rehberi | Hazır |
| `religious_days.json` | `assets/data/religious_days.json` · `docs/religious_days.json` | 2026–2030+ Diyanet Dini Günler ve Geceler + hazır tebrik metinleri | Hazır |
| `fallback_content.json` | `assets/data/fallback_content.json` | 14 günlük çevrimdışı günlük akış yedeği (geriye dönük uyumluluk) | Hazır |
| `semantic_index.json` | `assets/data/semantic_index.json` | Çevrimdışı Türkçe anlamsal arama indeksi | Hazır |
| `islamic_taboo_cards.json` | `assets/data/islamic_taboo_cards.json` | 105 benzersiz kart, 5 kategori Kıssa Tabu destesi | Hazır |

---

## 2. Tipografi & Google Fonts Varlıkları (`assets/fonts/`)

| Aile | Kullanım Alanı | Türkçe / Arapça Kapsam | Lisans |
| --- | --- | --- | --- |
| **Lora** (`400–700`) | Editoryal başlıklar, selamlama ve kıssa başlıkları | Türkçe `ğĞüÜşŞıİöÖçÇ` tam destekli | SIL OFL 1.1 |
| **Montserrat** (`400–700`) | Gövde metinleri, düğmeler, sayaç (`tabularFigures`) | Türkçe `ğĞüÜşŞıİöÖçÇ` tam destekli | SIL OFL 1.1 |
| **Amiri** (`400`, `700`) | Kur'an ayetleri, Elif-Ba harfleri, Arapça dualar | Arapça harekeli Osmanî metin tam destekli | SIL OFL 1.1 |

---

## 3. Ses & Medya Varlıkları

- **Stüdyo Kıssa & Tesbihat Sesleri:** `assets/audio/kissa/` (yerel MP3 + cihaz Türkçe TTS otomatik yedekleme + hız `0.75x–1.5x` + uyku zamanlayıcısı).
- **Kur'an-ı Kerim Okuyucuları:** 3 çevrimiçi tilavet (Mişâri Râşid el-Afâsî, Mahmûd Halîl el-Husarî, Abdülbâsit Abdüssamed — `cdn.islamic.network` üzerinden HTTPS), çevrimdışı modda yerleşik/önbellekli Arapça metin ve meal desteği.
- **Taşlı Tesbih Sesi:** Native Android sentezlenmiş ahşap tık sesi (`MainActivity.playBeadClick`) + titreşim, sıfır harici bağımlılık.
- **Paylaşım Görselleri:** `assets/images/messages/` + 3 kurumsal temalı (`9:16` / `1:1`) `ShareCardStudioSheet` canlı PNG üretici.

---

## 4. Yayın & Politika Doğrulaması (Kapalı Test - Alpha `v1.1.0+3`)

- **Drift Veritabanı:** `schemaVersion = 1` (mevcut 6 tablo korunmuştur, veri kaybı riski yoktur).
- **Reklam & `AD_ID`:** `AdConfig.adsEnabled = false` kilitlidir; `pubspec.yaml` içinde reklam SDK'sı yoktur; `AndroidManifest.xml` içinde `com.google.android.gms.permission.AD_ID` izni **bulunmaz**.
- **Çocuk & İbadet Koruması:** `kidsCorner`, `elifbaActiveLesson`, `quranReadingOrAudio`, `kissaReadingOrAudio`, `tasbihAndTesbihat`, `sukunetMode` ve `alarmScreen` bölgeleri kod düzeyinde kalıcı reklamsız kilitlidir.
- **Sıfır Yapay Zeka İbaresi:** Uygulama arayüzünde yapay zeka / robotik terim bulunmaz (Ludo oyununda yalnızca "Bot" terimi kullanılır).
