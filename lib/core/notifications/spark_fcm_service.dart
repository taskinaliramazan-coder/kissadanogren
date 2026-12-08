import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'local_prayer_notification_service.dart';
import 'notification_deep_link.dart';
import 'notification_models.dart';

/// Arka planda gelen ücretsiz Spark FCM konu duyurularını işleyen üst düzey fonksiyon.
/// Kişisel izleme veya harici ağ çağrısı yapmaz.
@pragma('vm:entry-point')
Future<void> kissadanFcmBackgroundHandler(RemoteMessage message) async {
  // Sistem bildirim tepsisi Android/iOS tarafından otomatik gösterilir;
  // burada hiçbir izleme veya analitik çağrısı yapılmaz.
}

/// Ücretsiz Firebase Spark katmanı FCM bağlantı durumu.
enum SparkFcmStatus {
  /// Henüz başlatılmadı veya tüm konular kullanıcı tarafından kapatıldı.
  disabled,

  /// Firebase yapılandırıldı ve Spark konu abonelikleri senkronize edildi.
  synced,

  /// Yerel/FOSS derlemede `google-services.json` / `GoogleService-Info.plist` henüz eklenmedi;
  /// tercihler cihazda şifreli olarak saklanır, uygulama çevrimdışı çalışmaya devam eder.
  notConfigured,

  /// Cihaz çevrimdışı; tercihler yerel olarak saklandı ve ağ gelince eşitlenecek.
  offlineDeferred,
}

/// Spark FCM senkronizasyon sonucu.
@immutable
class SparkFcmSyncResult {
  const SparkFcmSyncResult({
    required this.status,
    required this.subscribedTopics,
    this.statusMessage,
  });

  final SparkFcmStatus status;
  final Set<SparkFcmTopic> subscribedTopics;
  final String? statusMessage;
}

/// Firebase Cloud Messaging (Spark ücretsiz konu aboneliği) soyutlaması.
abstract interface class SparkFcmGateway {
  /// Firebase çekirdeğini ücretsiz Spark modunda başlatmaya çalışır.
  /// Yapılandırma dosyası yoksa `false` döner (asla uygulamayı çökertmez).
  Future<bool> ensureInitialized();

  /// Otomatik başlatma (auto-init) bayrağını yalnızca kullanıcı onayı varsa açar.
  Future<void> setAutoInitEnabled(bool enabled);

  /// Belirtilen anonim FCM konusuna abone olur.
  Future<void> subscribeToTopic(String topic);

  /// Belirtilen anonim FCM konusundan aboneliği kaldırır.
  Future<void> unsubscribeFromTopic(String topic);

  /// Ön planda gelen konu duyuruları için opsiyonel yerel bildirim köprüsünü bağlar.
  void attachForegroundListener(LocalNotificationGateway localGateway);
}

/// Gerçek cihazda `firebase_core` + `firebase_messaging` (ücretsiz Spark planı) kullanan köprü.
/// Yalnızca konu abonelikleri (`subscribeToTopic` / `unsubscribeFromTopic`) kullanır;
/// analitik, reklam veya ücretli Cloud Functions gerektirmez.
class FirebaseSparkFcmGateway implements SparkFcmGateway {
  FirebaseSparkFcmGateway({this.onMessageOpened});

  final void Function(Map<String, dynamic> data)? onMessageOpened;
  bool _initialized = false;
  bool _available = false;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  bool get _isSupportedMobilePlatform {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  @override
  Future<bool> ensureInitialized() async {
    if (_initialized) return _available;
    _initialized = true;

    if (!_isSupportedMobilePlatform) {
      _available = false;
      return false;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(kissadanFcmBackgroundHandler);
      _available = true;
    } catch (_) {
      // google-services.json / GoogleService-Info.plist eklenmemiş yerel derlemelerde
      // uygulama tam çevrimdışı çalışmaya devam eder.
      _available = false;
    }
    return _available;
  }

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    if (!await ensureInitialized()) return;
    try {
      await FirebaseMessaging.instance.setAutoInitEnabled(enabled);
    } catch (_) {
      // Sessizce geçer.
    }
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    if (!await ensureInitialized()) return;
    await FirebaseMessaging.instance.subscribeToTopic(topic);
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    if (!await ensureInitialized()) return;
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
  }

  @override
  void attachForegroundListener(LocalNotificationGateway localGateway) {
    if (!_available || _foregroundSubscription != null) return;
    try {
      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final RemoteNotification? notif = message.notification;
        final String title =
            notif?.title ?? (message.data['title']?.toString() ?? '');
        final String body =
            notif?.body ?? (message.data['body']?.toString() ?? '');
        if (title.isEmpty && body.isEmpty) return;

        final bool isNewRelease =
            (message.from ?? '').contains('yeni_icerikler') ||
                message.data['route'] == 'library_new_releases' ||
                message.data['platform'] == 'youtube' ||
                message.data['platform'] == 'instagram';

        final NotificationDeepLink deepLink =
            NotificationDeepLink.fromFcmData(message.data);
        final String payload = deepLink.kind != NotificationDeepLinkKind.none
            ? deepLink.encodePayload()
            : (isNewRelease
                ? 'route:library_new_releases'
                : 'fcm:${message.from ?? 'topic'}');

        await localGateway.showImmediateNotification(
          id: 20000 + (DateTime.now().millisecondsSinceEpoch % 8000),
          title: title.isEmpty ? 'Kıssadan Öğren' : title,
          body: body,
          channelId: isNewRelease
              ? NotificationChannelIds.newReleases
              : NotificationChannelIds.announcements,
          channelName: isNewRelease
              ? NotificationChannelIds.newReleasesName
              : NotificationChannelIds.announcementsName,
          payload: payload,
        );
      });

      _openedAppSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
        (RemoteMessage message) {
          final Map<String, dynamic> data =
              Map<String, dynamic>.from(message.data);
          if ((message.from ?? '').contains('yeni_icerikler') &&
              !data.containsKey('route')) {
            data['route'] = 'library_new_releases';
          }
          onMessageOpened?.call(data);
        },
      );

      FirebaseMessaging.instance.getInitialMessage().then(
        (RemoteMessage? initial) {
          if (initial == null) return;
          final Map<String, dynamic> data =
              Map<String, dynamic>.from(initial.data);
          if ((initial.from ?? '').contains('yeni_icerikler') &&
              !data.containsKey('route')) {
            data['route'] = 'library_new_releases';
          }
          onMessageOpened?.call(data);
        },
        onError: (_) {},
      );
    } catch (_) {
      // Sessizce geçer.
    }
  }
}

/// Ücretsiz Spark katmanı FCM konu aboneliklerini yöneten servis.
class SparkFcmTopicManager {
  SparkFcmTopicManager({
    required this.gateway,
    required this.localGateway,
  });

  final SparkFcmGateway gateway;
  final LocalNotificationGateway localGateway;

  /// Kullanıcı tercihlerine göre tüm Spark FCM konu aboneliklerini senkronize eder.
  Future<SparkFcmSyncResult> syncTopics(
    PrayerNotificationPreferences preferences,
  ) async {
    final Set<SparkFcmTopic> desired = preferences.effectiveFcmTopics;

    if (!preferences.masterEnabled || desired.isEmpty) {
      final bool ready = await gateway.ensureInitialized();
      if (ready) {
        try {
          for (final SparkFcmTopic topic in SparkFcmTopic.values) {
            await gateway.unsubscribeFromTopic(topic.topicKey);
          }
          await gateway.setAutoInitEnabled(false);
        } catch (_) {
          // Çevrimdışı durumda yerel tercih korunur.
        }
      }
      return const SparkFcmSyncResult(
        status: SparkFcmStatus.disabled,
        subscribedTopics: <SparkFcmTopic>{},
        statusMessage: 'Spark FCM konu abonelikleri kapalı.',
      );
    }

    final bool ready = await gateway.ensureInitialized();
    if (!ready) {
      return SparkFcmSyncResult(
        status: SparkFcmStatus.notConfigured,
        subscribedTopics: desired,
        statusMessage:
            'Tercihler cihazda şifreli saklandı. Firebase yapılandırma dosyası eklendiğinde ücretsiz Spark konuları otomatik eşitlenir.',
      );
    }

    try {
      await gateway.setAutoInitEnabled(true);
      gateway.attachForegroundListener(localGateway);

      for (final SparkFcmTopic topic in SparkFcmTopic.values) {
        if (desired.contains(topic)) {
          await gateway.subscribeToTopic(topic.topicKey);
        } else {
          await gateway.unsubscribeFromTopic(topic.topicKey);
        }
      }

      return SparkFcmSyncResult(
        status: SparkFcmStatus.synced,
        subscribedTopics: desired,
        statusMessage:
            '${desired.length} ücretsiz Spark FCM konusu eşitlendi.',
      );
    } catch (_) {
      return SparkFcmSyncResult(
        status: SparkFcmStatus.offlineDeferred,
        subscribedTopics: desired,
        statusMessage:
            'Çevrimdışı mod: Spark konu tercihleri yerel kaydedildi, bağlantı gelince eşitlenecek.',
      );
    }
  }
}
