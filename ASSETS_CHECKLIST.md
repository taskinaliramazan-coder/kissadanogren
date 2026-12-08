# Kıssadan Öğren v2.0 — 3D Varlık & Widget Kontrol Listesi (`ASSETS_CHECKLIST.md`)

## 1. Blender 5.3 Cycles 3D Şeffaf `.webp` Stüdyo Varlıkları (`assets/images/3d/`)

Tüm 9 varlık yerel **Blender 5.3.0** (Cycles CPU + OpenImageDenoise, `film_transparent=True`) ile üretilip şeffaf köşe doğrulamasından (`alpha == 0`) geçirilerek sıkıştırılmıştır.

| Dosya | Çözünürlük | Boyut | Kullanıldığı Modül |
| --- | :---: | :---: | --- |
| `assets/images/3d/tasbih_bead_1.webp` | `512×512` | `15.0 KB` | Tesbihat — Adaçayı Yeşimi taş |
| `assets/images/3d/tasbih_bead_2.webp` | `512×512` | `15.0 KB` | Tesbihat — Gece Mavisi taş |
| `assets/images/3d/tasbih_bead_3.webp` | `512×512` | `12.5 KB` | Tesbihat — Oltu Siyahı taş |
| `assets/images/3d/tasbih_bead_4.webp` | `512×512` | `17.9 KB` | Tesbihat — Doğal Sedir / Kuka taş |
| `assets/images/3d/quran_level_1.webp` | `512×512` | `14.3 KB` | Elif-Ba İlerleme — Aşama 1 (Kapalı Mushaf) |
| `assets/images/3d/quran_level_2.webp` | `512×512` | `17.3 KB` | Elif-Ba İlerleme — Aşama 2 (Aralanan Mushaf) |
| `assets/images/3d/quran_level_3.webp` | `512×512` | `14.3 KB` | Elif-Ba İlerleme — Aşama 3 (Rahlede Yarı Açık) |
| `assets/images/3d/quran_level_4.webp` | `512×512` | `12.2 KB` | Elif-Ba İlerleme — Aşama 4 (Tam Açık Mushaf) |
| `assets/images/3d/qibla_dial.webp` | `768×768` | `54.1 KB` | Kıble Pusulası — 3D İğnesiz Kadran Halkası |

> **Korunan Mevcut 3D Zeytin Ağacı:** `assets/images/garden/stage_1.webp` .. `stage_7.webp` (7 aşama) bozulmadan korunmuştur.

## 2. Native Android 4'lü Ana Ekran Widget Paketi

| Widget | Boyut | Etkileşim & Canlı Özellik | Deep Link |
| --- | :---: | --- | --- |
| `PrayerHomeWidgetProvider` | `4×2` | Canlı `<Chronometer>` geri sayım, 6 vakit şeridi, aktif vakit vurgusu, Hicri tarih | `kissadanogren://vakit` |
| `PrayerStripWidgetProvider` | `4×1` | Kompakt sıradaki vakit + `<Chronometer>` + Kur'an & Tesbih kısayol butonları | `kissadanogren://vakit`, `quran`, `tasbih` |
| `EditorialDailyWidgetProvider` | `4×2` | Ekranda `Değiştir ↻` (`PendingIntent`) ile `Hisse ↔ Ayet ↔ Hadis` geçişi | `kissadanogren://kissa/today` |
| `QuickTasbihWidgetProvider` | `2×2` | Ekranda `+1 Dokun` (`PendingIntent`) canlı zikir + uygulama ile çift yönlü senkron + Bahçe | `kissadanogren://tasbih`, `garden` |

## 3. Otomatik Yenileme & Stüdyo
- **`WidgetRefreshReceiver.kt`:** `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `DATE_CHANGED` + vakit geçişi ve gece yarısı `AlarmManager` planlaması.
- **`WidgetStudioScreen` (`Ayarlar → Ana Ekran Widget Stüdyosu`):** 4 tema (`Adaçayı`, `Aharlı Kâğıt`, `Gece Koyu`, `Şeffaf Cam`), `%30–%100` saydamlık, 3 köşe stili, Hicri tarih anahtarı, tek dokunuşla tüm widget'lara uygulama ve Android 8+ `requestPinAppWidget`.
