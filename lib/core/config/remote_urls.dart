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

  /// Geriye dönük uyumluluk için mevcut günlük akış adresi.
  static const String legacyContent = '$baseUrl/content.json';

  /// Kur'an-ı Kerim ayet metni ve meali için açık HTTPS kaynağı (uygulama içi önbellekli).
  static const String alQuranApiBase = 'https://api.alquran.cloud/v1';

  /// Kur'an-ı Kerim güvenilir kâri ses CDN tabanı.
  static const String quranAudioCdnBase =
      'https://cdn.islamic.network/quran/audio/128';
}
