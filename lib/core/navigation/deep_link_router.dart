import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kıssadan Öğren ana ekran widget'ları için desteklenen Cold/Warm Deep Link hedefleri.
enum AppDeepLinkTarget {
  vakit,
  quran,
  kissaToday,
  tasbih,
  garden,
  qibla,
  unknown,
}

@immutable
class AppDeepLinkRoute {
  const AppDeepLinkRoute({
    required this.target,
    required this.rawUri,
    this.parameter,
  });

  final AppDeepLinkTarget target;
  final String rawUri;
  final String? parameter;

  bool get isValid => target != AppDeepLinkTarget.unknown;

  /// `kissadanogren://...` URI'lerini güvenli biçimde ayrıştırır.
  /// Hatalı veya bilinmeyen URI'lerde çökmez, [AppDeepLinkTarget.unknown] döndürür.
  static AppDeepLinkRoute parse(String? raw) {
    final String trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) {
      return const AppDeepLinkRoute(
        target: AppDeepLinkTarget.unknown,
        rawUri: '',
      );
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'kissadanogren') {
      return AppDeepLinkRoute(
        target: AppDeepLinkTarget.unknown,
        rawUri: trimmed,
      );
    }

    final String host = uri.host.toLowerCase();
    final List<String> segments = uri.pathSegments
        .map((String s) => s.toLowerCase())
        .where((String s) => s.isNotEmpty)
        .toList();

    return switch (host) {
      'vakit' || 'prayer' || 'home' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.vakit,
          rawUri: trimmed,
        ),
      'quran' || 'kuran' || 'surah' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.quran,
          rawUri: trimmed,
          parameter: segments.isNotEmpty ? segments.first : null,
        ),
      'kissa' || 'hikaye' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.kissaToday,
          rawUri: trimmed,
          parameter: segments.isNotEmpty ? segments.first : 'today',
        ),
      'tasbih' || 'tesbih' || 'zikir' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.tasbih,
          rawUri: trimmed,
        ),
      'garden' || 'bahce' || 'iyilik' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.garden,
          rawUri: trimmed,
        ),
      'qibla' || 'kible' => AppDeepLinkRoute(
          target: AppDeepLinkTarget.qibla,
          rawUri: trimmed,
        ),
      _ => AppDeepLinkRoute(
          target: AppDeepLinkTarget.unknown,
          rawUri: trimmed,
        ),
    };
  }
}

/// Native Android `com.kissadanogren/deep_link` kanalını dinleyip
/// Cold-Start ve Warm-Start derin bağlantılarını Riverpod durumuna aktarır.
class AppDeepLinkController extends Notifier<AppDeepLinkRoute?> {
  static const MethodChannel _channel =
      MethodChannel('com.kissadanogren/deep_link');

  bool _initialized = false;

  @override
  AppDeepLinkRoute? build() {
    Future<void>.microtask(_initBridge);
    return null;
  }

  Future<void> _initBridge() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _channel.setMethodCallHandler((MethodCall call) async {
        if (call.method == 'onDeepLink') {
          final String? raw = call.arguments as String?;
          dispatchRawUri(raw);
        }
      });
      final String? initial =
          await _channel.invokeMethod<String>('getInitialLink');
      if (initial != null && initial.isNotEmpty) {
        dispatchRawUri(initial);
      }
    } catch (_) {
      // Test veya masaüstü platformlarda kanal bulunmayabilir; sessizce geç.
    }
  }

  void dispatchRawUri(String? raw) {
    final AppDeepLinkRoute parsed = AppDeepLinkRoute.parse(raw);
    if (parsed.isValid && ref.mounted) {
      state = parsed;
    }
  }

  void consume() {
    if (ref.mounted) {
      state = null;
    }
  }
}

final appDeepLinkProvider =
    NotifierProvider<AppDeepLinkController, AppDeepLinkRoute?>(
  AppDeepLinkController.new,
);
