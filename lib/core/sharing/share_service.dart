import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Paylaşım işleminin sonucunu belirtir.
enum ShareOutcome {
  /// Sistem paylaşım menüsü veya harici mesajlaşma/e-posta uygulaması açıldı.
  shared,

  /// Harici paylaşım kanalı bulunamadığından metin güvenle panoya kopyalandı.
  copiedFallback,

  /// Paylaşım başarısız oldu.
  failed,
}

/// Metin ve görsel kopyalama/paylaşma servisi soyutlaması (testte deterministik olarak mocklanabilir).
abstract class ContentShareService {
  Future<void> copyText(String text);

  Future<ShareOutcome> shareText({
    required String text,
    String? subject,
  });

  /// Hazır mesaj görselini (JPEG/PNG) sistem paylaşım menüsüne gönderir.
  /// Görsel paylaşımı desteklenmiyorsa metin paylaşımına güvenli düşüş yapar.
  Future<ShareOutcome> shareImage({
    required Uint8List bytes,
    required String fileName,
    String? text,
    String? subject,
  }) {
    if (text != null && text.trim().isNotEmpty) {
      return shareText(text: text, subject: subject);
    }
    return Future<ShareOutcome>.value(ShareOutcome.failed);
  }
}

/// Gerçek cihazda panoya kopyalama ve ücretsiz sistem/mesajlaşma paylaşımı sunan servis.
class PlatformContentShareService extends ContentShareService {
  PlatformContentShareService();

  static const MethodChannel _nativeShareChannel =
      MethodChannel('com.kissadanogren/share');

  @override
  Future<void> copyText(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Future<ShareOutcome> shareImage({
    required Uint8List bytes,
    required String fileName,
    String? text,
    String? subject,
  }) async {
    try {
      final bool? handled = await _nativeShareChannel.invokeMethod<bool>(
        'shareImage',
        <String, Object?>{
          'bytes': bytes,
          'fileName': fileName,
          'text': text,
          'subject': subject,
        },
      );
      if (handled == true) {
        return ShareOutcome.shared;
      }
    } catch (_) {
      // Yerel görsel paylaşımı yoksa metin paylaşımına güvenli düşüş.
    }
    if (text != null && text.trim().isNotEmpty) {
      return shareText(text: text, subject: subject);
    }
    return ShareOutcome.failed;
  }

  @override
  Future<ShareOutcome> shareText({
    required String text,
    String? subject,
  }) async {
    // 1) Yerel platform kanalı tanımlıysa öncelikle sistem paylaşım menüsünü dene.
    try {
      final bool? handled = await _nativeShareChannel.invokeMethod<bool>(
        'shareText',
        <String, Object?>{
          'text': text,
          'subject': subject,
        },
      );
      if (handled == true) {
        return ShareOutcome.shared;
      }
    } catch (_) {
      // Kanal yoksa ücretsiz URI şemasına geçilir.
    }

    // 2) Harici SMS/mesajlaşma veya e-posta paylaşım URI'sini dene.
    final List<Uri> candidateUris = <Uri>[
      Uri(
        scheme: 'sms',
        queryParameters: <String, String>{'body': text},
      ),
      Uri(
        scheme: 'mailto',
        queryParameters: <String, String>{
          if (subject != null && subject.trim().isNotEmpty) 'subject': subject,
          'body': text,
        },
      ),
    ];

    for (final Uri uri in candidateUris) {
      try {
        if (await canLaunchUrl(uri)) {
          final bool launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) {
            return ShareOutcome.shared;
          }
        }
      } catch (_) {
        // Sıradaki kanala geç.
      }
    }

    // 3) Hiçbir harici paylaşım uygulaması yoksa kullanıcıyı yarıda bırakma: panoya kopyala.
    try {
      await copyText(text);
      return ShareOutcome.copiedFallback;
    } catch (_) {
      return ShareOutcome.failed;
    }
  }
}

final contentShareServiceProvider = Provider<ContentShareService>(
  (ref) => PlatformContentShareService(),
);
