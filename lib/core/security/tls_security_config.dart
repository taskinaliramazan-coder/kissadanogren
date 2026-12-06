import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Faz 4 — HTTPS / TLS 1.3 ağ güvenliği politikası ve doğrulama yardımcıları.
abstract final class TlsSecurityPolicy {
  /// Hedeflenen minimum TLS sürümü (Android network_security_config + iOS ATS).
  static const String minimumTlsVersion = 'TLSv1.3';

  /// Uygulama genelinde şifresiz (cleartext) HTTP kesinlikle yasaktır.
  static const bool allowCleartextTraffic = false;

  /// Uygulamanın yalnızca HTTPS üzerinden iletişim kurduğu ücretsiz açık kaynak uç noktaları.
  static const List<String> allowedHttpsHosts = <String>[
    'api.aladhan.com',
    'api.alquran.cloud',
    'cdn.islamic.network',
    'overpass-api.de',
    'overpass.kumi.systems',
    'maps.mail.ru',
    'nominatim.openstreetmap.org',
    'photon.komoot.io',
    'tile.openstreetmap.org',
    'basemaps.cartocdn.com',
    'raw.githubusercontent.com',
    'github.io',
    'fcm.googleapis.com',
    'firebaseinstallations.googleapis.com',
  ];

  /// URI'nin HTTPS zorunluluğunu sağlayıp sağlamadığını kontrol eder.
  static bool isSecureUri(Uri uri) => uri.scheme.toLowerCase() == 'https';

  /// Sistem kök sertifikalarını zorunlu kılan ve hatalı sertifikaları kesin olarak
  /// reddeden sertleştirilmiş [http.Client] üretir.
  static http.Client createHardenedHttpClient({
    Duration connectionTimeout = const Duration(seconds: 15),
  }) {
    if (kIsWeb) {
      return http.Client();
    }
    final SecurityContext context = SecurityContext(withTrustedRoots: true);
    final HttpClient ioHttpClient = HttpClient(context: context)
      ..connectionTimeout = connectionTimeout
      ..autoUncompress = true
      // Hatalı veya yetkisiz sertifikalara (MITM / self-signed) asla izin verilmez.
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => false;
    return IOClient(ioHttpClient);
  }
}

/// Ücretli servis, reklam ağı veya kullanıcı izleme (analytics/tracker) SDK'larının
/// projeye sızmasını engelleyen bağımlılık denetim sonucu.
@immutable
class DependencyAuditResult {
  const DependencyAuditResult({
    required this.declaredPackages,
    required this.forbiddenMatches,
    required this.missingRequiredPackages,
  });

  final Set<String> declaredPackages;
  final List<String> forbiddenMatches;
  final List<String> missingRequiredPackages;

  bool get isClean =>
      forbiddenMatches.isEmpty && missingRequiredPackages.isEmpty;
}

/// Kıssadan Öğren'de kesinlikle yasaklı ücretli servis, reklam ve izleme SDK'ları.
abstract final class DependencyPolicy {
  static const Set<String> forbiddenPackages = <String>{
    // İzleme & analitik SDK'ları
    'firebase_analytics',
    'firebase_crashlytics',
    'firebase_performance',
    'firebase_app_check',
    'google_analytics',
    'amplitude_flutter',
    'mixpanel_flutter',
    'appsflyer_sdk',
    'adjust_sdk',
    'facebook_app_events',
    'flurry',
    'clevertap_plugin',
    'flutter_branch_sdk',
    'sentry',
    'sentry_flutter',
    'datadog_flutter_plugin',
    'posthog_flutter',
    'segment',
    // Reklam ağları
    'google_mobile_ads',
    'admob_flutter',
    'unity_ads_plugin',
    'applovin_max',
    'facebook_audience_network',
    'ironsource_mediation',
    // Ücretli / abonelik / kapalı harita SDK'ları
    'purchases_flutter',
    'in_app_purchase',
    'stripe_flutter',
    'flutter_stripe',
    'onesignal_flutter',
    'google_maps_flutter',
    'mapbox_maps_flutter',
    'mapbox_gl',
    'cloud_functions',
  };

  static const Set<String> requiredPhase4Packages = <String>{
    'flutter_local_notifications',
    'timezone',
    'firebase_core',
    'firebase_messaging',
    'flutter_secure_storage',
    'drift',
    'flutter_riverpod',
  };

  /// `pubspec.yaml` metnindeki tüm `dependencies` ve `dev_dependencies` paket adlarını
  /// çıkararak yasaklı ücretli/izleme SDK'sı olmadığını doğrular.
  static DependencyAuditResult auditPubspecYaml(String pubspecContent) {
    final Set<String> packages = extractDeclaredPackages(pubspecContent);
    final List<String> forbidden = packages
        .where((String pkg) => forbiddenPackages.contains(pkg.toLowerCase()))
        .toList()
      ..sort();
    final List<String> missing = requiredPhase4Packages
        .where((String req) => !packages.contains(req))
        .toList()
      ..sort();
    return DependencyAuditResult(
      declaredPackages: packages,
      forbiddenMatches: forbidden,
      missingRequiredPackages: missing,
    );
  }

  /// `pubspec.yaml` içindeki `dependencies:` ve `dev_dependencies:` bloklarından
  /// üst düzey paket adlarını hafif ve bağımlılıksız olarak ayıklar.
  static Set<String> extractDeclaredPackages(String pubspecContent) {
    final Set<String> result = <String>{};
    bool inDepsSection = false;
    final RegExp pkgLine = RegExp(r'^  ([a-zA-Z0-9_]+)\s*:');
    for (final String rawLine in pubspecContent.split('\n')) {
      final String line = rawLine.replaceAll('\r', '');
      final String trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      if (!line.startsWith(' ')) {
        inDepsSection = trimmed == 'dependencies:' ||
            trimmed == 'dev_dependencies:' ||
            trimmed == 'dependency_overrides:';
        continue;
      }

      if (inDepsSection) {
        final Match? match = pkgLine.firstMatch(line);
        if (match != null) {
          final String name = match.group(1)!;
          if (name != 'sdk') {
            result.add(name);
          }
        }
      }
    }
    return result;
  }
}
