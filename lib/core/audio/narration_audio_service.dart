import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../config/remote_urls.dart';
import '../l10n/app_l10n.dart';
import '../theme/app_theme.dart';
import '../theme/app_visual_kit.dart';

/// Kişisel Türkçe sesli anlatım kapsamındaki kategoriler.
/// Kur'an-ı Kerim, Zamm-ı Sûre ve Namaz kayıtları bu kapsamda KESİNLİKLE yer almaz.
const Set<String> kNarrationAllowedCategories = <String>{
  'kissalar',
  'minik_masallar',
  'siyer',
  'hadis_40',
  'sahabe_alimler',
  'klasik_kitaplar',
  'tarihte_bugun',
};

/// Kişisel anlatım oynatıcısının reddettiği kutsal Arapça / namaz kayıt desenleri.
final RegExp _kRestrictedNarrationPattern = RegExp(
  r'(namaz|zammi|surah|sure|kuran|quran|tilavet|ezan|fatiha|ihlas|felak|'
  r'subhaneke|tahiyyat|salli|barik|kunut|rabbena)',
  caseSensitive: false,
);

/// İzin verilen güvenli ses CDN sunucuları.
const Set<String> _kAllowedAudioHosts = <String>{
  'taskinaliramazan-coder.github.io',
};

/// Tek bir Türkçe sesli anlatım kaydı (`docs/audio/tr/audio_manifest.json`).
@immutable
class NarrationManifestItem {
  const NarrationManifestItem({
    required this.id,
    required this.category,
    required this.relativePath,
    required this.url,
    required this.durationSec,
    required this.sizeBytes,
    this.sha256,
  });

  final String id;
  final String category;
  final String relativePath;
  final String url;
  final double durationSec;
  final int sizeBytes;
  final String? sha256;

  String get resolvedUrl {
    if (url.startsWith('https://')) return url;
    final String cleanRel =
        relativePath.startsWith('/') ? relativePath.substring(1) : relativePath;
    return '${RemoteUrls.narrationBaseUrl}/$cleanRel';
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'category': category,
        'path': relativePath,
        'url': url,
        'duration_sec': durationSec,
        'size_bytes': sizeBytes,
        if (sha256 != null) 'sha256': sha256,
      };

  static NarrationManifestItem? fromJson(
    String id,
    Map<String, dynamic> map, {
    String baseUrl = RemoteUrls.narrationBaseUrl,
  }) {
    final String cleanId = id.trim();
    final String category = (map['category'] ?? '').toString().trim();
    final String relPath = (map['path'] ?? '').toString().trim();
    if (cleanId.isEmpty ||
        !kNarrationAllowedCategories.contains(category) ||
        NarrationAudioService.isRestrictedAudioId(cleanId) ||
        NarrationAudioService.isRestrictedAudioId(relPath)) {
      return null;
    }

    final String rawUrl = (map['url'] ?? '').toString().trim();
    final String resolved = rawUrl.isNotEmpty
        ? rawUrl
        : (relPath.isNotEmpty ? '$baseUrl/$relPath' : '');
    if (!NarrationAudioService.isTrustedNarrationUrl(resolved)) {
      return null;
    }

    final num rawDuration =
        map['duration_sec'] is num ? map['duration_sec'] as num : 0;
    final num rawSize = map['size_bytes'] is num ? map['size_bytes'] as num : 0;
    final String? sha = map['sha256']?.toString().trim();

    return NarrationManifestItem(
      id: cleanId,
      category: category,
      relativePath: relPath.isEmpty ? '$category/$cleanId.ogg' : relPath,
      url: resolved,
      durationSec: rawDuration.toDouble().clamp(0, 86400),
      sizeBytes: rawSize.toInt().clamp(0, 100 * 1024 * 1024),
      sha256: (sha == null || sha.isEmpty) ? null : sha,
    );
  }
}

/// Uzak ve önbellekli `audio_manifest.json` modeli.
@immutable
class NarrationManifest {
  const NarrationManifest({
    required this.items,
    this.updatedAt,
  });

  static const NarrationManifest empty = NarrationManifest(
    items: <String, NarrationManifestItem>{},
  );

  final Map<String, NarrationManifestItem> items;
  final String? updatedAt;

  bool contains(String itemId) => items.containsKey(itemId.trim().toLowerCase());

  NarrationManifestItem? operator [](String itemId) =>
      items[itemId.trim().toLowerCase()];

  Map<String, Object?> toJson() => <String, Object?>{
        'schema_version': 1,
        'language': 'tr',
        'format': 'ogg/opus',
        'base_url': RemoteUrls.narrationBaseUrl,
        if (updatedAt != null) 'updated_at': updatedAt,
        'total_items': items.length,
        'items': <String, Object?>{
          for (final MapEntry<String, NarrationManifestItem> e in items.entries)
            e.key: e.value.toJson(),
        },
      };

  static NarrationManifest parse(String rawJson) {
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return empty;
      final String baseUrl =
          (decoded['base_url'] ?? RemoteUrls.narrationBaseUrl)
              .toString()
              .trim();
      final Object? rawItems = decoded['items'];
      if (rawItems is! Map<String, dynamic>) {
        return NarrationManifest(
          items: const <String, NarrationManifestItem>{},
          updatedAt: decoded['updated_at']?.toString(),
        );
      }
      final Map<String, NarrationManifestItem> parsed =
          <String, NarrationManifestItem>{};
      for (final MapEntry<String, dynamic> entry in rawItems.entries) {
        if (entry.value is! Map<String, dynamic>) continue;
        final NarrationManifestItem? item = NarrationManifestItem.fromJson(
          entry.key,
          entry.value as Map<String, dynamic>,
          baseUrl: baseUrl,
        );
        if (item != null) {
          parsed[item.id.toLowerCase()] = item;
        }
      }
      return NarrationManifest(
        items: Map<String, NarrationManifestItem>.unmodifiable(parsed),
        updatedAt: decoded['updated_at']?.toString(),
      );
    } catch (_) {
      return empty;
    }
  }
}

/// Yerel oynatıcı motorunun anlık konum/süre özeti.
@immutable
class NarrationEngineSnapshot {
  const NarrationEngineSnapshot({
    required this.positionMs,
    required this.durationMs,
    required this.isPlaying,
  });

  static const NarrationEngineSnapshot idle = NarrationEngineSnapshot(
    positionMs: 0,
    durationMs: 0,
    isPlaying: false,
  );

  final int positionMs;
  final int durationMs;
  final bool isPlaying;
}

/// Değiştirilebilir oynatıcı motoru sözleşmesi (yerel Android `MediaPlayer` veya test dublörü).
abstract interface class NarrationPlaybackEngine {
  void setOnCompleted(VoidCallback? callback);

  /// Yerel `.ogg` dosyasını oynatır; başarılıysa toplam süreyi milisaniye olarak döndürür (`-1` hata).
  Future<int> playFile(String filePath, {double speed = 1.0});

  Future<bool> pause();
  Future<bool> resume();
  Future<bool> seekTo(int positionMs);
  Future<bool> setSpeed(double speed);
  Future<void> stop();
  Future<NarrationEngineSnapshot> getPlaybackState();
}

/// Android `MediaPlayer` tabanlı yerel `.ogg` (Opus 48 kHz) oynatıcı motoru.
/// Kur'an/Namaz kanalı (`com.kissadanogren/audio`) ile çakışmaması için ayrı kanal kullanır.
class PlatformNarrationPlaybackEngine implements NarrationPlaybackEngine {
  PlatformNarrationPlaybackEngine() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onNarrationCompleted') {
        _onCompleted?.call();
      }
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'com.kissadanogren/narration_audio',
  );
  VoidCallback? _onCompleted;

  @override
  void setOnCompleted(VoidCallback? callback) {
    _onCompleted = callback;
  }

  @override
  Future<int> playFile(String filePath, {double speed = 1.0}) async {
    try {
      final int? durationMs = await _channel.invokeMethod<int>(
        'playFile',
        <String, Object?>{
          'filePath': filePath,
          'speed': speed.clamp(0.75, 1.5),
        },
      );
      return durationMs ?? -1;
    } catch (_) {
      return -1;
    }
  }

  @override
  Future<bool> pause() async {
    try {
      return await _channel.invokeMethod<bool>('pause') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> resume() async {
    try {
      return await _channel.invokeMethod<bool>('resume') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> seekTo(int positionMs) async {
    try {
      return await _channel.invokeMethod<bool>(
            'seekTo',
            <String, Object?>{'positionMs': positionMs.clamp(0, 86400000)},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> setSpeed(double speed) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setSpeed',
            <String, Object?>{'speed': speed.clamp(0.75, 1.5)},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (_) {}
  }

  @override
  Future<NarrationEngineSnapshot> getPlaybackState() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMapMethod<Object?, Object?>('getPlaybackState');
      if (raw == null) return NarrationEngineSnapshot.idle;
      return NarrationEngineSnapshot(
        positionMs: (raw['positionMs'] is int) ? raw['positionMs'] as int : 0,
        durationMs: (raw['durationMs'] is int) ? raw['durationMs'] as int : 0,
        isPlaying: raw['isPlaying'] == true,
      );
    } catch (_) {
      return NarrationEngineSnapshot.idle;
    }
  }
}

/// Türkçe kişisel sesli anlatım manifest ve çevrimdışı disk önbellek servisi.
class NarrationAudioService {
  NarrationAudioService({
    http.Client? httpClient,
    Future<Directory> Function()? cacheRootResolver,
    this.manifestUrl = RemoteUrls.narrationManifest,
  })  : _httpClient = httpClient ?? http.Client(),
        _cacheRootResolver = cacheRootResolver ?? _defaultCacheRoot;

  final http.Client _httpClient;
  final Future<Directory> Function() _cacheRootResolver;
  final String manifestUrl;

  static const String _cacheFolderName = 'narration_audio_cache';
  static const String _manifestFileName = 'audio_manifest.json';

  static Future<Directory> _defaultCacheRoot() async {
    final Directory base = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${base.path}/$_cacheFolderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Kutsal Arapça tilavet, Zamm-ı Sûre ve Namaz kayıtlarını kesin olarak ayırır.
  static bool isRestrictedAudioId(String value) {
    final String clean = value.trim();
    if (clean.isEmpty) return true;
    return _kRestrictedNarrationPattern.hasMatch(clean);
  }

  /// İndirilecek ses adresinin yalnızca güvenli HTTPS ve izinli sunucuda olduğunu doğrular.
  static bool isTrustedNarrationUrl(String url) {
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https') return false;
    if (!_kAllowedAudioHosts.contains(uri.host.toLowerCase())) return false;
    final String lowerPath = uri.path.toLowerCase();
    return lowerPath.endsWith('.ogg') || lowerPath.endsWith('.json');
  }

  /// Ogg kapsayıcı başlık imzasını (`OggS`) doğrular; hatalı HTML 404 kaydını engeller.
  static bool isValidOggBytes(List<int> bytes) {
    return bytes.length >= 64 &&
        bytes[0] == 0x4F && // O
        bytes[1] == 0x67 && // g
        bytes[2] == 0x67 && // g
        bytes[3] == 0x53; // S
  }

  static String _sanitizeSegment(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_\-]'), '_');
  }

  Future<Directory> _ensureCacheRoot() async {
    final Directory dir = await _cacheRootResolver();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _localManifestFile() async {
    final Directory root = await _ensureCacheRoot();
    return File('${root.path}/$_manifestFileName');
  }

  Future<File> localAudioFileFor({
    required String category,
    required String itemId,
  }) async {
    final Directory root = await _ensureCacheRoot();
    final String safeCat = _sanitizeSegment(category);
    final String safeId = _sanitizeSegment(itemId);
    final Directory catDir = Directory('${root.path}/$safeCat');
    if (!await catDir.exists()) {
      await catDir.create(recursive: true);
    }
    return File('${catDir.path}/$safeId.ogg');
  }

  /// Önbellekteki manifest'i okur (çevrimdışı ilk açılış).
  Future<NarrationManifest> loadCachedManifest() async {
    try {
      final File file = await _localManifestFile();
      if (!await file.exists()) return NarrationManifest.empty;
      final String raw = await file.readAsString();
      return NarrationManifest.parse(raw);
    } catch (_) {
      return NarrationManifest.empty;
    }
  }

  /// Uzak `audio_manifest.json` dosyasını sessizce indirip yerel önbelleğe yazar.
  Future<NarrationManifest?> fetchRemoteManifest() async {
    if (!isTrustedNarrationUrl(manifestUrl)) return null;
    try {
      final http.Response response = await _httpClient
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return null;
      }
      final NarrationManifest parsed = NarrationManifest.parse(response.body);
      final File target = await _localManifestFile();
      await target.writeAsString(jsonEncode(parsed.toJson()), flush: true);
      return parsed;
    } catch (_) {
      return null;
    }
  }

  /// Diskte zaten indirili tüm `.ogg` kayıt kimliklerini tarar (çevrimdışı görünürlük için).
  Future<Set<String>> listCachedItemIds() async {
    try {
      final Directory root = await _ensureCacheRoot();
      final Set<String> ids = <String>{};
      await for (final FileSystemEntity entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final String name = entity.uri.pathSegments.last;
        if (!name.toLowerCase().endsWith('.ogg')) continue;
        final int size = await entity.length();
        if (size < 64) continue;
        final String id = name.substring(0, name.length - 4).toLowerCase();
        if (!isRestrictedAudioId(id)) {
          ids.add(id);
        }
      }
      return ids;
    } catch (_) {
      return const <String>{};
    }
  }

  /// İlgili kayıt önbellekte varsa doğrudan döner; yoksa sessizce indirip önbelleğe kaydeder.
  Future<File?> ensureLocalAudioFile({
    required String itemId,
    required String category,
    NarrationManifestItem? manifestItem,
  }) async {
    if (isRestrictedAudioId(itemId) ||
        !kNarrationAllowedCategories.contains(category)) {
      return null;
    }

    final String effectiveCategory = manifestItem?.category ?? category;
    final File localFile = await localAudioFileFor(
      category: effectiveCategory,
      itemId: itemId,
    );
    if (await localFile.exists() && await localFile.length() >= 64) {
      return localFile;
    }

    if (manifestItem == null) return null;
    final String url = manifestItem.resolvedUrl;
    if (!isTrustedNarrationUrl(url)) return null;

    try {
      final http.Response response = await _httpClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200) return null;
      final List<int> bytes = response.bodyBytes;
      if (!isValidOggBytes(bytes)) return null;

      final File tmp = File('${localFile.path}.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      if (await localFile.exists()) {
        await localFile.delete();
      }
      await tmp.rename(localFile.path);
      return localFile;
    } catch (_) {
      return null;
    }
  }

  /// Önbellekteki indirili `.ogg` anlatım dosyalarının toplam bayt boyutunu döndürür.
  Future<int> getCachedBytes() async {
    try {
      final Directory root = await _ensureCacheRoot();
      if (!await root.exists()) return 0;
      int total = 0;
      await for (final FileSystemEntity entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        if (!entity.path.toLowerCase().endsWith('.ogg')) continue;
        total += await entity.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  /// İndirilen tüm `.ogg` sesli anlatım önbelleğini temizler.
  Future<int> clearCache() async {
    int deletedFiles = 0;
    try {
      final Directory root = await _ensureCacheRoot();
      if (!await root.exists()) return 0;
      await for (final FileSystemEntity entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final String lower = entity.path.toLowerCase();
        if (lower.endsWith('.ogg') || lower.endsWith('.ogg.tmp')) {
          try {
            await entity.delete();
            deletedFiles++;
          } catch (_) {}
        }
      }
    } catch (_) {}
    return deletedFiles;
  }

  /// Bayt boyutunu okunaklı MB biçimine (`0.0`, `4.2` vb.) çevirir.
  static String formatMegabytes(int bytes) {
    final double mb = bytes <= 0 ? 0.0 : bytes / (1024 * 1024);
    return mb.toStringAsFixed(1);
  }
}

/// Kişisel sesli anlatım oynatıcı durumu.
@immutable
class NarrationPlaybackState {
  const NarrationPlaybackState({
    this.manifest = NarrationManifest.empty,
    this.cachedItemIds = const <String>{},
    this.cachedBytes = 0,
    this.activeItemId,
    this.activeTitle,
    this.isPlaying = false,
    this.isDownloading = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.hasInitialized = false,
  });

  static const List<double> supportedSpeeds = <double>[0.85, 1.0, 1.25];

  final NarrationManifest manifest;
  final Set<String> cachedItemIds;
  final int cachedBytes;
  final String? activeItemId;
  final String? activeTitle;
  final bool isPlaying;
  final bool isDownloading;
  final Duration position;
  final Duration duration;
  final double speed;
  final bool hasInitialized;

  /// Yalnızca uzak manifest'te kayıtlı veya yerel önbellekte mevcut içerikler için `true`.
  bool isAvailable(String itemId, {String? category}) {
    final String clean = itemId.trim().toLowerCase();
    if (clean.isEmpty || NarrationAudioService.isRestrictedAudioId(clean)) {
      return false;
    }
    if (category != null && !kNarrationAllowedCategories.contains(category)) {
      return false;
    }
    return manifest.contains(clean) || cachedItemIds.contains(clean);
  }

  bool isCachedLocally(String itemId) =>
      cachedItemIds.contains(itemId.trim().toLowerCase());

  bool isActive(String itemId) => activeItemId == itemId.trim().toLowerCase();

  NarrationPlaybackState copyWith({
    NarrationManifest? manifest,
    Set<String>? cachedItemIds,
    int? cachedBytes,
    String? activeItemId,
    bool clearActiveItem = false,
    String? activeTitle,
    bool? isPlaying,
    bool? isDownloading,
    Duration? position,
    Duration? duration,
    double? speed,
    bool? hasInitialized,
  }) {
    return NarrationPlaybackState(
      manifest: manifest ?? this.manifest,
      cachedItemIds: cachedItemIds ?? this.cachedItemIds,
      cachedBytes: cachedBytes ?? this.cachedBytes,
      activeItemId:
          clearActiveItem ? null : (activeItemId ?? this.activeItemId),
      activeTitle: clearActiveItem ? null : (activeTitle ?? this.activeTitle),
      isPlaying: isPlaying ?? this.isPlaying,
      isDownloading: isDownloading ?? this.isDownloading,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      hasInitialized: hasInitialized ?? this.hasInitialized,
    );
  }
}

final Provider<NarrationAudioService> narrationAudioServiceProvider =
    Provider<NarrationAudioService>((Ref ref) => NarrationAudioService());

final Provider<NarrationPlaybackEngine> narrationPlaybackEngineProvider =
    Provider<NarrationPlaybackEngine>(
  (Ref ref) => PlatformNarrationPlaybackEngine(),
);

final NotifierProvider<NarrationAudioController, NarrationPlaybackState>
    narrationAudioControllerProvider =
    NotifierProvider<NarrationAudioController, NarrationPlaybackState>(
  NarrationAudioController.new,
);

/// Kişisel Türkçe sesli anlatım oynatıcısı & önbellek denetleyicisi.
class NarrationAudioController extends Notifier<NarrationPlaybackState> {
  Timer? _pollTimer;
  bool _bootstrapped = false;
  bool _disposed = false;

  NarrationAudioService get _service => ref.read(narrationAudioServiceProvider);
  NarrationPlaybackEngine get _engine =>
      ref.read(narrationPlaybackEngineProvider);

  @override
  NarrationPlaybackState build() {
    _disposed = false;
    final NarrationPlaybackEngine engine = _engine;
    engine.setOnCompleted(_handleCompleted);
    ref.onDispose(() {
      _disposed = true;
      _pollTimer?.cancel();
      _pollTimer = null;
      engine.setOnCompleted(null);
    });
    if (!_bootstrapped) {
      _bootstrapped = true;
      Future<void>.microtask(() {
        if (!_disposed) {
          unawaited(initialize());
        }
      });
    }
    return const NarrationPlaybackState();
  }

  Future<void> initialize({bool refreshRemote = true}) async {
    if (_disposed) return;
    final NarrationAudioService service = _service;
    final NarrationManifest cachedManifest =
        await service.loadCachedManifest();
    if (_disposed) return;
    final Set<String> cachedIds = await service.listCachedItemIds();
    if (_disposed) return;
    final int cachedBytes = await service.getCachedBytes();
    if (_disposed) return;
    state = state.copyWith(
      manifest: cachedManifest,
      cachedItemIds: cachedIds,
      cachedBytes: cachedBytes,
      hasInitialized: true,
    );

    if (refreshRemote) {
      final NarrationManifest? remote = await service.fetchRemoteManifest();
      if (_disposed) return;
      if (remote != null) {
        state = state.copyWith(manifest: remote);
      }
    }
  }

  Future<void> refreshCacheStats() async {
    if (_disposed) return;
    final NarrationAudioService service = _service;
    final Set<String> cachedIds = await service.listCachedItemIds();
    if (_disposed) return;
    final int bytes = await service.getCachedBytes();
    if (_disposed) return;
    state = state.copyWith(cachedItemIds: cachedIds, cachedBytes: bytes);
  }

  Future<void> togglePlay({
    required String itemId,
    required String category,
    required String title,
  }) async {
    final String cleanId = itemId.trim().toLowerCase();
    if (!state.isAvailable(cleanId, category: category)) return;

    if (state.activeItemId == cleanId && !state.isDownloading) {
      if (state.isPlaying) {
        await pause();
      } else {
        await resume();
      }
      return;
    }

    await playItem(itemId: cleanId, category: category, title: title);
  }

  Future<void> playItem({
    required String itemId,
    required String category,
    required String title,
  }) async {
    final String cleanId = itemId.trim().toLowerCase();
    if (!state.isAvailable(cleanId, category: category)) return;

    _stopPolling();
    await _engine.stop();

    final NarrationManifestItem? manifestItem = state.manifest[cleanId];
    final Duration estimatedDuration = manifestItem != null &&
            manifestItem.durationSec > 0
        ? Duration(milliseconds: (manifestItem.durationSec * 1000).round())
        : Duration.zero;

    state = state.copyWith(
      activeItemId: cleanId,
      activeTitle: title,
      isPlaying: false,
      isDownloading: !state.isCachedLocally(cleanId),
      position: Duration.zero,
      duration: estimatedDuration,
    );

    final File? localFile = await _service.ensureLocalAudioFile(
      itemId: cleanId,
      category: category,
      manifestItem: manifestItem,
    );
    if (_disposed) return;
    if (localFile == null) {
      state = state.copyWith(
        isDownloading: false,
        isPlaying: false,
        clearActiveItem: true,
        position: Duration.zero,
      );
      return;
    }

    await refreshCacheStats();
    if (_disposed) return;
    final int durationMs = await _engine.playFile(
      localFile.path,
      speed: state.speed,
    );
    if (_disposed) return;
    if (durationMs < 0) {
      state = state.copyWith(
        isDownloading: false,
        isPlaying: false,
        clearActiveItem: true,
        position: Duration.zero,
      );
      return;
    }

    state = state.copyWith(
      activeItemId: cleanId,
      activeTitle: title,
      isDownloading: false,
      isPlaying: true,
      position: Duration.zero,
      duration: durationMs > 0
          ? Duration(milliseconds: durationMs)
          : estimatedDuration,
    );
    _startPolling();
  }

  Future<void> pause() async {
    if (!state.isPlaying) return;
    await _engine.pause();
    _stopPolling();
    state = state.copyWith(isPlaying: false);
  }

  Future<void> resume() async {
    if (state.activeItemId == null || state.isPlaying) return;
    final bool ok = await _engine.resume();
    if (ok) {
      state = state.copyWith(isPlaying: true);
      _startPolling();
    }
  }

  Future<void> seekBy(Duration delta) async {
    if (state.activeItemId == null) return;
    final int totalMs = state.duration.inMilliseconds;
    final int targetMs = (state.position.inMilliseconds + delta.inMilliseconds)
        .clamp(0, totalMs > 0 ? totalMs : 86400000);
    await seekTo(Duration(milliseconds: targetMs));
  }

  Future<void> seekTo(Duration target) async {
    if (state.activeItemId == null) return;
    final int maxMs = state.duration.inMilliseconds;
    final int clampedMs =
        maxMs > 0 ? target.inMilliseconds.clamp(0, maxMs) : 0;
    final bool ok = await _engine.seekTo(clampedMs);
    if (ok) {
      state = state.copyWith(position: Duration(milliseconds: clampedMs));
    }
  }

  Future<void> cycleSpeed() async {
    const List<double> speeds = NarrationPlaybackState.supportedSpeeds;
    final int idx = speeds.indexWhere((double s) => (s - state.speed).abs() < 0.01);
    final double next = speeds[(idx + 1) % speeds.length];
    await setSpeed(next);
  }

  Future<void> setSpeed(double speed) async {
    final double safe = speed.clamp(0.75, 1.5);
    await _engine.setSpeed(safe);
    state = state.copyWith(speed: safe);
  }

  Future<void> stop() async {
    _stopPolling();
    await _engine.stop();
    state = state.copyWith(
      clearActiveItem: true,
      isPlaying: false,
      isDownloading: false,
      position: Duration.zero,
      duration: Duration.zero,
    );
  }

  /// Ayarlar → Depolama: indirilen tüm `.ogg` sesli anlatımları temizler.
  Future<int> clearDownloadedCache() async {
    await stop();
    final int deleted = await _service.clearCache();
    await refreshCacheStats();
    return deleted;
  }

  void _startPolling() {
    _stopPolling();
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => unawaited(_syncPosition()),
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _syncPosition() async {
    if (_disposed || state.activeItemId == null) {
      _stopPolling();
      return;
    }
    final NarrationEngineSnapshot snap = await _engine.getPlaybackState();
    if (_disposed) return;
    final Duration nextDuration = snap.durationMs > 0
        ? Duration(milliseconds: snap.durationMs)
        : state.duration;
    state = state.copyWith(
      position: Duration(milliseconds: snap.positionMs),
      duration: nextDuration,
      isPlaying: snap.isPlaying,
    );
    if (!snap.isPlaying) {
      _stopPolling();
    }
  }

  void _handleCompleted() {
    _stopPolling();
    if (_disposed) return;
    state = state.copyWith(
      isPlaying: false,
      position: state.duration,
    );
  }
}

/// Türkçe okuma ekranlarına yerleşen zarif kişisel sesli anlatım oynatıcı çubuğu.
///
/// İlgili içerik manifest'te veya yerel önbellekte yoksa **tamamen gizlenir**
/// (`SizedBox.shrink()`) — asla çalışmayan veya kırık buton göstermez.
class NarrationPlayerBar extends ConsumerWidget {
  const NarrationPlayerBar({
    super.key,
    required this.itemId,
    required this.category,
    required this.title,
    this.compact = false,
    this.margin = EdgeInsets.zero,
  });

  final String itemId;
  final String category;
  final String title;
  final bool compact;
  final EdgeInsetsGeometry margin;

  static String _formatClock(Duration d) {
    final int totalSeconds = d.inSeconds.clamp(0, 86400);
    final int mins = totalSeconds ~/ 60;
    final int secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  static String _formatSpeed(double speed) {
    if ((speed - 1.0).abs() < 0.01) return '1x';
    if ((speed - 0.85).abs() < 0.01) return '0.85x';
    if ((speed - 1.25).abs() < 0.01) return '1.25x';
    return '${speed.toStringAsFixed(2)}x';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NarrationPlaybackState playback =
        ref.watch(narrationAudioControllerProvider);

    if (!playback.isAvailable(itemId, category: category)) {
      return const SizedBox.shrink();
    }

    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final NarrationAudioController controller =
        ref.read(narrationAudioControllerProvider.notifier);
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final bool isThisItem = playback.isActive(itemId);
    final bool isPlaying = isThisItem && playback.isPlaying;
    final bool isDownloading = isThisItem && playback.isDownloading;
    final bool isOfflineReady = playback.isCachedLocally(itemId);

    final NarrationManifestItem? manifestItem = playback.manifest[itemId];
    final Duration totalDuration = isThisItem && playback.duration > Duration.zero
        ? playback.duration
        : (manifestItem != null && manifestItem.durationSec > 0
            ? Duration(milliseconds: (manifestItem.durationSec * 1000).round())
            : Duration.zero);
    final Duration position = isThisItem ? playback.position : Duration.zero;
    final double maxMs = totalDuration.inMilliseconds > 0
        ? totalDuration.inMilliseconds.toDouble()
        : 1.0;
    final double sliderValue =
        position.inMilliseconds.toDouble().clamp(0.0, maxMs);

    final Color surfaceColor = isDark
        ? Color.lerp(AppColors.nightCard, AppColors.sagePrimary, 0.09)!
        : Color.lerp(AppColors.cardSurface, AppColors.sagePrimary, 0.06)!;
    final Color accentColor =
        isDark ? AppColors.sageHighlight : AppColors.sagePrimary;
    final Color primaryText =
        isDark ? AppColors.darkInkText : AppColors.inkText;
    final Color mutedText =
        isDark ? AppColors.darkMutedText : AppColors.lightMutedText;

    final String subtitle = isDownloading
        ? l10n.t('narrationDownloading')
        : (isOfflineReady
            ? l10n.t('narrationOfflineReady')
            : l10n.t('narrationSubtitle'));

    return Container(
      key: ValueKey<String>('narration_player_bar_$itemId'),
      margin: margin,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              PremiumIcon(
                PremiumIconId.sesliTilavet,
                size: compact ? 32 : 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.t('narrationListenTitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isThisItem) ...<Widget>[
                IconButton(
                  key: ValueKey<String>('narration_rewind_$itemId'),
                  tooltip: '-10s',
                  visualDensity: VisualDensity.compact,
                  onPressed: isDownloading
                      ? null
                      : () => controller.seekBy(const Duration(seconds: -10)),
                  icon: Icon(
                    Icons.replay_10_rounded,
                    size: 20,
                    color: primaryText,
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('narration_forward_$itemId'),
                  tooltip: '+10s',
                  visualDensity: VisualDensity.compact,
                  onPressed: isDownloading
                      ? null
                      : () => controller.seekBy(const Duration(seconds: 10)),
                  icon: Icon(
                    Icons.forward_10_rounded,
                    size: 20,
                    color: primaryText,
                  ),
                ),
              ],
              Material(
                color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: ValueKey<String>('narration_speed_$itemId'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => controller.cycleSpeed(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    child: Text(
                      _formatSpeed(playback.speed),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: accentColor,
                shape: const CircleBorder(),
                child: InkWell(
                  key: ValueKey<String>('narration_play_btn_$itemId'),
                  customBorder: const CircleBorder(),
                  onTap: isDownloading
                      ? null
                      : () => controller.togglePlay(
                            itemId: itemId,
                            category: category,
                            title: title,
                          ),
                  child: SizedBox(
                    width: compact ? 38 : 42,
                    height: compact ? 38 : 42,
                    child: Center(
                      child: isDownloading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: isDark
                                    ? AppColors.nightGround
                                    : Colors.white,
                              ),
                            )
                          : Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 22,
                              color: isDark
                                  ? AppColors.nightGround
                                  : Colors.white,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (isThisItem || totalDuration > Duration.zero) ...<Widget>[
            const SizedBox(height: 6),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: <Widget>[
                  Text(
                    _formatClock(position),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedText,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: theme.sliderTheme.copyWith(
                        trackHeight: 3.2,
                        activeTrackColor: accentColor,
                        inactiveTrackColor:
                            accentColor.withValues(alpha: isDark ? 0.22 : 0.16),
                        thumbColor: accentColor,
                        overlayColor: accentColor.withValues(alpha: 0.14),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                      ),
                      child: Slider(
                        key: ValueKey<String>('narration_slider_$itemId'),
                        value: sliderValue,
                        max: maxMs,
                        onChanged: isThisItem && !isDownloading && maxMs > 1.0
                            ? (double v) => controller.seekTo(
                                  Duration(milliseconds: v.round()),
                                )
                            : null,
                      ),
                    ),
                  ),
                  Text(
                    _formatClock(totalDuration),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedText,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
