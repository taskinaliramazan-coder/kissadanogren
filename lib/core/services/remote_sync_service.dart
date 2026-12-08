import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/remote_urls.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../security/secure_prefs.dart';

/// Modüler uzak veri dosyaları (Şartname Bölüm 2).
enum RemoteModuleKey {
  config(
    key: 'config',
    remoteUrl: RemoteUrls.config,
    assetPath: 'assets/data/config.json',
  ),
  kissalar(
    key: 'kissalar',
    remoteUrl: RemoteUrls.kissalar,
    assetPath: 'assets/data/kissalar.json',
  ),
  elifbaCurriculum(
    key: 'elifba_curriculum',
    remoteUrl: RemoteUrls.elifbaCurriculum,
    assetPath: 'assets/data/elifba_curriculum.json',
  ),
  gamesData(
    key: 'games_data',
    remoteUrl: RemoteUrls.gamesData,
    assetPath: 'assets/data/games_data.json',
  ),
  dailyFeed(
    key: 'daily_feed',
    remoteUrl: RemoteUrls.dailyFeed,
    assetPath: 'assets/data/daily_feed.json',
  ),
  religiousDays(
    key: 'religious_days',
    remoteUrl: RemoteUrls.religiousDays,
    assetPath: 'assets/data/religious_days.json',
  );

  const RemoteModuleKey({
    required this.key,
    required this.remoteUrl,
    required this.assetPath,
  });

  final String key;
  final String remoteUrl;
  final String assetPath;

  String get cachePrefKey => 'remote_mod_json_$key';
  String get versionPrefKey => 'remote_mod_ver_$key';
}

/// Uzak `config.json` dinamik duyuru ve mevsimsel mod ayarları.
class RemoteAppConfig {
  const RemoteAppConfig({
    this.announcementBanner = '',
    this.featuredVideoTitle = '',
    this.featuredVideoUrl = '',
    this.ramadanModeOverride = false,
    this.minAppVersion = '1.0.0',
  });

  final String announcementBanner;
  final String featuredVideoTitle;
  final String featuredVideoUrl;
  final bool ramadanModeOverride;
  final String minAppVersion;

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    return RemoteAppConfig(
      announcementBanner: (json['announcement_banner'] ?? '').toString().trim(),
      featuredVideoTitle: (json['featured_video_title'] ?? '').toString().trim(),
      featuredVideoUrl: (json['featured_video_url'] ?? '').toString().trim(),
      ramadanModeOverride: json['ramadan_mode_override'] == true,
      minAppVersion: (json['min_app_version'] ?? '1.0.0').toString().trim(),
    );
  }
}

/// Çökmez modüler uzaktan içerik eşitleme servisi:
/// 1) Her modülü önce yerel Drift `user_preferences` önbelleğinden veya gömülü
///    `assets/data/` yedeğinden anında okur.
/// 2) Arka planda yalnızca hafif `manifest.json` sürüm tarihlerini kontrol edip
///    değişen dosyaları sessizce indirir.
/// 3) Eksik çeviri, boş ses linki veya kesik bağlantıda asla çökmez.
class RemoteSyncService {
  RemoteSyncService({
    required AppDatabase database,
    required SecureHttpClient httpClient,
    AssetBundle? assetBundle,
  })  : _db = database,
        _http = httpClient,
        _bundle = assetBundle ?? rootBundle;

  final AppDatabase _db;
  final SecureHttpClient _http;
  final AssetBundle _bundle;

  /// Uzak (veya önbellek) sürüm bilgisinin gömülü `assets/data/manifest.json`
  /// sürümünden kesin olarak daha yeni olup olmadığını denetler (eski veri üzerine
  /// yazma / downgrade koruması).
  static bool isStampNewerThanBundled(
    String candidateStamp,
    Map<String, dynamic>? bundledMeta,
  ) {
    if (bundledMeta == null) return true;
    final List<String> parts = candidateStamp.split('|');
    final int candidateVer =
        int.tryParse(parts.isNotEmpty ? parts[0].trim() : '') ?? 0;
    final String candidateIso = parts.length > 1 ? parts[1].trim() : '';

    final int bundledVer = (bundledMeta['version'] as num?)?.toInt() ?? 0;
    final String bundledIso = (bundledMeta['updated_at'] ?? '').toString().trim();

    if (candidateVer != bundledVer) {
      return candidateVer > bundledVer;
    }
    final DateTime? candDate = DateTime.tryParse(candidateIso);
    final DateTime? bundDate = DateTime.tryParse(bundledIso);
    if (candDate != null && bundDate != null) {
      return candDate.isAfter(bundDate);
    }
    return false;
  }

  /// Gömülü `assets/data/manifest.json` içindeki `files` haritasını okur.
  static Future<Map<String, dynamic>> loadBundledManifestFiles(
    AssetBundle bundle,
  ) async {
    try {
      final ByteData bytes = await bundle.load('assets/data/manifest.json');
      final String raw = utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        allowMalformed: true,
      );
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final Object? files = decoded['files'];
        if (files is Map<String, dynamic>) return files;
      }
    } catch (_) {}
    return const <String, dynamic>{};
  }

  /// Belirli bir modülün JSON haritasını (güncel yerel önbellek → gömülü asset sırasıyla) çökmeden döndürür.
  Future<Map<String, dynamic>> loadModuleJson(RemoteModuleKey module) async {
    try {
      final String? cached = await _db.getPreference(module.cachePrefKey);
      if (cached != null && cached.trim().isNotEmpty) {
        final String? cachedStamp =
            await _db.getPreference(module.versionPrefKey);
        final Map<String, dynamic> bundledFiles =
            await loadBundledManifestFiles(_bundle);
        final Object? bundledMetaObj = bundledFiles[module.key];
        final Map<String, dynamic>? bundledMeta =
            bundledMetaObj is Map<String, dynamic> ? bundledMetaObj : null;
        // Uygulama güncellemesiyle gelen daha yeni gömülü veriyi eski önbellek asla ezmesin.
        final bool cacheIsFresh = cachedStamp == null ||
            cachedStamp.trim().isEmpty ||
            bundledMeta == null ||
            isStampNewerThanBundled(cachedStamp, bundledMeta);
        if (cacheIsFresh) {
          final Object? decoded = jsonDecode(cached);
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        }
      }
    } catch (_) {
      // Bozuk yerel önbellek veya kısıtlı test ortamında gömülü asset yedeğine düşer.
    }

    try {
      final ByteData bytes = await _bundle.load(module.assetPath);
      final String rawAsset = utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        allowMalformed: true,
      );
      final Object? decoded = jsonDecode(rawAsset);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Asset eksikse boş harita döner, uygulama kilitlenmez.
    }

    return const <String, dynamic>{};
  }

  /// `manifest.json` sürüm tarihlerini kontrol edip yalnızca gömülü sürümden
  /// kesin olarak daha yeni olan modülleri indirir.
  /// Güncellenen modül sayısını döndürür; ağ hatasında sessizce `0` döner.
  Future<int> syncChangedModules() async {
    try {
      final http.Response manifestRes =
          await _http.get(Uri.parse(RemoteUrls.manifest));
      if (manifestRes.statusCode != 200) return 0;

      final Object? decoded =
          jsonDecode(utf8.decode(manifestRes.bodyBytes, allowMalformed: true));
      if (decoded is! Map<String, dynamic>) return 0;
      final Object? filesObj = decoded['files'];
      if (filesObj is! Map<String, dynamic>) return 0;

      final Map<String, dynamic> bundledFiles =
          await loadBundledManifestFiles(_bundle);

      int updatedCount = 0;
      for (final RemoteModuleKey module in RemoteModuleKey.values) {
        final Object? metaObj = filesObj[module.key];
        if (metaObj is! Map<String, dynamic>) continue;
        final String remoteStamp =
            '${metaObj['version'] ?? ''}|${metaObj['updated_at'] ?? ''}';
        if (remoteStamp == '|') continue;

        final Object? bundledMetaObj = bundledFiles[module.key];
        final Map<String, dynamic>? bundledMeta =
            bundledMetaObj is Map<String, dynamic> ? bundledMetaObj : null;
        if (!isStampNewerThanBundled(remoteStamp, bundledMeta)) {
          continue;
        }

        final String? localStamp = await _db.getPreference(module.versionPrefKey);
        if (localStamp == remoteStamp) continue;

        final http.Response modRes =
            await _http.get(Uri.parse(module.remoteUrl));
        if (modRes.statusCode != 200) continue;

        final String body =
            utf8.decode(modRes.bodyBytes, allowMalformed: true);
        final Object? parsed = jsonDecode(body);
        if (parsed is Map<String, dynamic>) {
          await _db.upsertPreference(module.cachePrefKey, body);
          await _db.upsertPreference(module.versionPrefKey, remoteStamp);
          updatedCount++;
        }
      }
      return updatedCount;
    } catch (_) {
      return 0;
    }
  }

  /// 4 dilli bir JSON haritasından (tr/en/de/ar) istenen dili güvenli biçimde okur.
  static String pickLocalized(
    Object? value,
    String langCode, {
    String fallback = '',
  }) {
    if (value is String) return value;
    if (value is Map) {
      final Object? direct = value[langCode];
      if (direct is String && direct.trim().isNotEmpty) return direct.trim();
      final Object? tr = value['tr'];
      if (tr is String && tr.trim().isNotEmpty) return tr.trim();
      for (final Object? entry in value.values) {
        if (entry is String && entry.trim().isNotEmpty) return entry.trim();
      }
    }
    return fallback;
  }
}

final remoteSyncServiceProvider = Provider<RemoteSyncService>((ref) {
  return RemoteSyncService(
    database: ref.watch(appDatabaseProvider),
    httpClient: ref.watch(secureHttpClientProvider),
  );
});

final remoteConfigProvider = FutureProvider<RemoteAppConfig>((ref) async {
  final RemoteSyncService sync = ref.watch(remoteSyncServiceProvider);
  final Map<String, dynamic> raw =
      await sync.loadModuleJson(RemoteModuleKey.config);
  return RemoteAppConfig.fromJson(raw);
});
