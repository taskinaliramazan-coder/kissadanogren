import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'notification_models.dart';
import 'spark_fcm_service.dart';

/// YouTube & Instagram resmi yayın akışı bildirim servisi (`yeni_icerikler`).
///
/// - Sıfır scraping: yalnızca resmi YouTube RSS ve manuel/resmi `social_feed.json`
///   üzerinden tetiklenen konu bildirimlerini yönetir.
/// - `google-services.json` bulunmayan yerel/açık kaynak derlemelerde
///   `Firebase.initializeApp()` çağrılarını `try/catch` ile güvenle yutar;
///   uygulama asla çökmez.
class SocialNotificationService {
  const SocialNotificationService(this._gateway);

  static const String newReleasesTopic = 'yeni_icerikler';

  final SparkFcmGateway _gateway;

  /// Firebase başlatmayı güvenli biçimde dener; yapılandırma yoksa `false` döner.
  Future<bool> safeInitialize() async {
    try {
      return await _gateway.ensureInitialized();
    } catch (e) {
      debugPrint('SocialNotificationService init skipped: $e');
      return false;
    }
  }

  /// Kullanıcının tercihine göre `yeni_icerikler` FCM konusuna abone olur veya çıkar.
  Future<SparkFcmStatus> syncNewReleasesTopic({required bool enabled}) async {
    try {
      final bool ready = await safeInitialize();
      if (!ready) return SparkFcmStatus.notConfigured;
      await _gateway.setAutoInitEnabled(enabled);
      if (enabled) {
        await _gateway.subscribeToTopic(SparkFcmTopic.newReleases.topicKey);
      } else {
        await _gateway.unsubscribeFromTopic(SparkFcmTopic.newReleases.topicKey);
      }
      return enabled ? SparkFcmStatus.synced : SparkFcmStatus.disabled;
    } catch (e) {
      debugPrint('SocialNotificationService topic sync deferred: $e');
      return SparkFcmStatus.offlineDeferred;
    }
  }
}

final socialNotificationServiceProvider =
    Provider<SocialNotificationService>((ref) {
  return SocialNotificationService(FirebaseSparkFcmGateway());
});
