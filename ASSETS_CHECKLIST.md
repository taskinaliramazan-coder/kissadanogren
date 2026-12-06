# Kıssadan Öğren — İçerik, Font ve Varlık Kontrol Listesi (`v1.1.0+3`)

Bu liste, **Kıssadan Öğren** (`com.kissadanogren.app`) uygulamasının tüm yerel ve uzak JSON veri modüllerini, Google Fonts tipografi lisanslarını, telifsiz gerçek insan ses varlıklarını ve yayın güvenlik doğrulamasını özetler.

---

## 1. Tipografi & Google Fonts Varlıkları (`assets/fonts/`)

| Aile | Kullanım Alanı | Türkçe / Arapça Kapsam | Lisans |
| --- | --- | --- | --- |
| **Fraunces** (`400–700`) | Sıcak editoryal başlıklar, marka adı, kıssa metinleri ve ayet/hadis kartları | Türkçe `ğĞüÜşŞıİöÖçÇ` tam doğrulandı | SIL OFL 1.1 |
| **Plus Jakarta Sans** (`400–700`) | Gövde metinleri, düğmeler, alt menü, sayaçlar (`tabularFigures`) | Türkçe `ğĞüÜşŞıİöÖçÇ` tam doğrulandı | SIL OFL 1.1 |
| **Amiri** (`400`, `700`) | Kur'an ayetleri, Elif-Ba harfleri, Arapça dualar ve tesbihat | Arapça harekeli Osmanî metin tam destekli | SIL OFL 1.1 |

---

## 2. Telifsiz Gerçek İnsan Ses Varlıkları (`assets/audio/` — Sıfır Yapay/TTS Ses)

| Klasör / Dosya | İçerik | Kaynak / Okuyucu | Lisans |
| --- | --- | --- | --- |
| `adhan/adhan_sabah.mp3` | Sabah Ezanı (Fajr) | Mişâri Râşid el-Afâsî (`archive.org/details/adhan.notifications`) | Public Domain Mark 1.0 |
| `adhan/adhan_hicaz.mp3` | Hicaz Makamı Ezan | Ahmed el-İmâdî (`archive.org/details/adhan.notifications`) | Public Domain Mark 1.0 |
| `adhan/adhan_mekke.mp3` | Mekke Ezanı | Mâcid el-Hamesânî (`archive.org/details/adhan.notifications`) | Public Domain Mark 1.0 |
| `adhan/adhan_kisa.mp3` | Kısa Ezan | Muhtar Hâc Süleyman (`archive.org/details/adhan.notifications`) | Public Domain Mark 1.0 |
| `adhan/adhan_soft_chime.mp3` | Yumuşak Akustik Uyarı Tonu | Özgün sentezlenmiş harmonik çınlama | CC0 1.0 |
| `tesbihat/ayetel_kursi.mp3` | Âyetü'l-Kürsî (Bakara 2:255) | Mişâri Râşid el-Afâsî (`cdn.islamic.network`) | Kamu / Açık Tilavet |
| `tesbihat/subhanallah.mp3` | Sübhânallâhi ammâ yesifûn (Sâffât 159) | Mişâri Râşid el-Afâsî (`cdn.islamic.network`) | Kamu / Açık Tilavet |
| `tesbihat/elhamdulillah.mp3` | Elhamdülillah | Wikimedia Commons (`File:Ar-الحمد لله.ogg`) | CC BY-SA 3.0 |
| `tesbihat/allahu_ekber.mp3` | Allahu Ekber | Wikimedia Commons (`File:Allahuakbar.opus`) | CC0 1.0 |
| `tesbihat/tevhid.mp3` | Kelime-i Şehadet / Tevhid | Wikimedia Commons (`File:Shahadah.ogg`) | CC BY-SA 3.0 |
| `tesbihat/subhane_rabbike.mp3` | Sübhâne Rabbike (Sâffât 180-182) | Mişâri Râşid el-Afâsî (`cdn.islamic.network`) | Kamu / Açık Tilavet |
| `surahs/*.mp3` (5 dosya) | Besmele, Fâtiha, İhlâs, Kevser, Rabbenâ Âtinâ | Mişâri Râşid el-Afâsî (`cdn.islamic.network`) | Kamu / Açık Tilavet |
| `elifba/*.mp3` (28 harf) | 28 Arapça Kur'an harfi tek tek insan telaffuzu | Wikimedia Commons Lingua Libre (`LL-Q13955 (ara)`) | CC BY-SA 4.0 |

- **Robotik TTS Kaldırıldı:** `PlatformContentAudioService` içinde Android `TextToSpeech` (`speakText`) yedeklemesi tamamen kaldırılmıştır.
- **Akustik Etkileşim Sesleri:** Tesbih taşı tıkı (`playBeadClick`), kağıt yaprak sesi (`playPaperTear`) ve oyun/iyilik çiçeği başarı tınısı (`playSuccessChime`) native Android PCM ses sentezidir; konuşma/yapay ses içermez.

---

## 3. Modüler JSON Veri Dosyaları (`assets/data/` & `docs/`)

- `manifest.json`, `config.json`, `kissalar.json`, `elifba_curriculum.json`, `games_data.json`, `daily_feed.json`, `religious_days.json`, `fallback_content.json`, `semantic_index.json`, `islamic_taboo_cards.json` (105 benzersiz kart).

---

## 4. Yayın & Politika Doğrulaması (`v1.1.0+3`)

- **Drift Veritabanı:** `schemaVersion = 1` (mevcut 6 tablo korunmuştur).
- **Yakın Camiler:** 4 katmanlı ücretsiz OpenStreetMap motoru (Overpass → Nominatim → Photon → Yedek Overpass + 24 saatlik yerel önbellek).
- **Reklam & `AD_ID`:** `AdConfig.adsEnabled = false`; `pubspec.yaml` içinde reklam SDK'sı yoktur; `AndroidManifest.xml` içinde `AD_ID` izni bulunmaz.
- **Sıfır Yapay Zeka İbaresi:** Uygulama genelinde yapay zeka etiketi bulunmaz (Ludo'da yalnızca "Bot" terimi kullanılır).
