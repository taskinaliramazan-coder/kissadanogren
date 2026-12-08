# Kıssadan Öğren v2.0 — İlerleme Kaydı (`PROGRESS.md`)

Bu dosya, mevcut amiral gemisi **Kıssadan Öğren** (`com.kissadanogren.app`, `1.1.0+3`) mimarisi korunarak uygulanan **v2.0 3D Stüdyo & Gelişmiş Widget Paketi** yükseltmesinin aşamalı durumunu takip eder.

## Korunan Çekirdek Kilitler
- **5 Yüzen Buzlu Cam Sekme:** `Vakit · Keşfet · Kıble (merkez) · Oyunlar · İbadet`
- **0px Kenarlıksız Modern Kartlar & Serif-Free Arayüz** (`AppTheme.arabicFontFamily` yalnız Arapça hat alanlarında)
- **%100 Reklamsız & Üyeliksiz KVKK Dostu Yerel Mimari** (`0` AdMob SDK, `0` yapay zeka ibaresi, `0` zar)
- **Mevcut 7 Aşamalı 3D Zeytin Ağacı** (`assets/images/garden/stage_1..7.webp`) korundu
- **Genişletilmiş Sahih İçerik:** `160` İslami Sözlük kavramı · `90` Yerli Rehber (9 sektör) · `126` Zaman Aynası (6 kategori + Günün İbreti) · `40` Tarih Atlası olayı (`6` kronoloji turu) · `5` Cuma kartı tipografi stili · `8` stüdyo oyun sesi

## Aşamalar

- [x] **Aşama 1 — Blender 5.3 Cycles 3D WebP Stüdyo Varlıkları & `Safe3DAsset` Entegrasyonu**
  - `tool/render_blender_3d_studio.py` + `tool/convert_blender_3d_webp.py` ile 9 adet şeffaf stüdyo ışıklı `.webp` (`12.2–54.1 KB`, toplam `~173 KB`) üretildi ve 3×3 görsel QA sayfası doğrulandı.
  - `lib/core/widgets/safe_3d_asset.dart` oluşturuldu; `TasbihHubScreen`, `ElifbaScreen` (`_MushafGrowthProgressBar`) ve `QiblaCompassView` ekranlarına vektör yedekli entegre edildi.
- [x] **Aşama 2 — 4'lü Native Android Ana Ekran Widget Paketi & Cold/Warm Deep Link Motoru**
  - `WidgetDataStore.kt`, `PrayerHomeWidgetProvider.kt` (`4×2` canlı `<Chronometer>` + 6 vakit), `PrayerStripWidgetProvider.kt` (`4×1` Kur'an & Tesbih kısayolları), `EditorialDailyWidgetProvider.kt` (`4×2` ekranda `Hisse ↔ Ayet ↔ Hadis` değiştirme), `QuickTasbihWidgetProvider.kt` (`2×2` `+1` etkileşimli zikir + İyilik Bahçesi) ve `WidgetRefreshReceiver.kt` (`BOOT_COMPLETED` / gece yarısı / vakit geçişi) eklendi.
  - `MainActivity.kt` & `AndroidManifest.xml` `kissadanogren://` Cold/Warm-Start Deep Link köprüsü kuruldu; `DeepLinkRouter` `MainShell` içine bağlandı; Hızlı Tesbih `+1` dokunuşları `TasbihController` ile çift yönlü senkronize edildi.
- [x] **Aşama 3 — Uygulama İçi `Widget Stüdyosu` & 4 Dil (`tr/en/de/ar`) Çevirileri**
  - `lib/features/widgets_studio/widget_studio_screen.dart` oluşturuldu (4 widget canlı önizleme, 4 tema, `%30–%100` saydamlık, 3 köşe stili, Hicri tarih anahtarı, tüm widget'lara tek dokunuşla uygulama + Android 8+ `Ana Ekrana Ekle`).
  - `SettingsScreen` içine `Ana Ekran Widget Stüdyosu` giriş kartı eklendi; 26 yeni anahtar 4 dilde eşit olarak tanımlandı.
- [x] **Aşama 4 — 6 Kapı QA Denetimi, Test Paketi & İmzalı Release `.aab` / `.apk`**
  - `dart run tool/kissadan_denetim.dart --skip-flutter`: `5/5 GECTI` (`27 JSON · 1176 kaynaklı kayıt`, `4 dil × 873 eşit anahtar`, `0 AI / 0 sır / 0 reklam SDK`).
  - `flutter analyze --no-pub`: `No issues found!`.
  - `flutter test --no-pub`: `163/163` test yeşil (`v2_blender_and_widgets_test.dart` dâhil 360px 1.30x AR RTL sıfır taşma).
  - İmzalı `app-release.aab` (`86.27 MB`, `jar verified`, `9/9` 3D WebP, `0` sızıntı) ve `app-release.apk` (`90.36 MB`, `apksigner` `SHA-1: 75936d8ecafbef52126c11cba4c479c78c660ef6`) doğrulandı.
- [x] **Aşama 5 — `v2-upgrade` Dalına Güvenli Commit, Push & Draft PR**
  - Hassas imzalama/gizli dosyalar (`key.properties`, `*.jks`, `kaggle.json`, `media_kit/`, `mockups/`, `assets/raw_imports/`) `.gitignore` ile korundu ve `main` dalına dokunmadan `v2-upgrade` dalına gönderildi.
