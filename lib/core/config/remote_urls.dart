/// Kıssadan Öğren GitHub Pages modüler uzak içerik ve açık Kur'an veri adresleri.
abstract final class RemoteUrls {
  static const String baseUrl =
      'https://taskinaliramazan-coder.github.io/kissadanogren';

  static const String manifest = '$baseUrl/manifest.json';
  static const String config = '$baseUrl/config.json';
  static const String kissalar = '$baseUrl/kissalar.json';
  static const String elifbaCurriculum = '$baseUrl/elifba_curriculum.json';
  static const String gamesData = '$baseUrl/games_data.json';
  static const String dailyFeed = '$baseUrl/daily_feed.json';
  static const String religiousDays = '$baseUrl/religious_days.json';

  /// Faz 3 — Modüler İlim Kütüphanesi (GitHub Pages canlı senkron).
  static const String librarySiyer = '$baseUrl/library/siyer.json';
  static const String libraryHadis40 = '$baseUrl/library/hadis_40.json';
  static const String librarySahabeAlimler =
      '$baseUrl/library/sahabe_alimler.json';
  static const String libraryKavramlar = '$baseUrl/library/kavramlar.json';
  static const String libraryIlmihalFikih =
      '$baseUrl/library/ilmihal.json';
  static const String libraryKlasikKitaplar =
      '$baseUrl/library/klasik_kitaplar.json';
  static const String libraryYerliRehber =
      '$baseUrl/library/yerli_rehber.json';

  /// Faz 3 — Modüler İlim Oyunları (GitHub Pages canlı senkron).
  static const String gameKelamKavram =
      '$baseUrl/games/kelam_kavram_cards.json';
  static const String gameTarihAtlasi =
      '$baseUrl/games/tarih_atlasi_events.json';
  static const String gameIlimMeclisi =
      '$baseUrl/games/ilim_meclisi_questions.json';
  static const String gameMenzilHikmet =
      '$baseUrl/games/menzil_hikmet_questions.json';

  /// YouTube & Instagram resmi yeni yayınlar beslemesi (GitHub Actions üretir).
  static const String socialFeed = '$baseUrl/data/social_feed.json';

  /// Kişisel Türkçe sesli anlatım (`.ogg` Opus) manifest ve kök adresi.
  /// Kur'an-ı Kerim, Zamm-ı Sûre ve Namaz kayıtları bu kapsamda DEĞİLDİR.
  static const String narrationBaseUrl = '$baseUrl/audio/tr';
  static const String narrationManifest = '$narrationBaseUrl/audio_manifest.json';

  /// Geriye dönük uyumluluk için mevcut günlük akış adresi.
  static const String legacyContent = '$baseUrl/content.json';

  /// Kur'an-ı Kerim ayet metni ve meali için açık HTTPS kaynağı (uygulama içi önbellekli).
  static const String alQuranApiBase = 'https://api.alquran.cloud/v1';

  /// Kur'an-ı Kerim güvenilir kâri ses CDN tabanı.
  static const String quranAudioCdnBase =
      'https://cdn.islamic.network/quran/audio/128';
}
