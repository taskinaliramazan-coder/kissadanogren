import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bildirim tıklandığında tetiklenen yönlendirme türü.
enum NotificationDeepLinkKind {
  none,
  externalSocial,
  libraryNewReleases,
  fridayMessages,
  prayerTimes,
}

/// Yerel test bildirimi türleri (Gizli Yönetici & Denetim Paneli için).
enum TestNotificationKind {
  prayer,
  friday,
  newRelease,
}

/// Bildirimden gelen güvenli deep-link verisi.
@immutable
class NotificationDeepLink {
  const NotificationDeepLink({
    required this.kind,
    this.url = '',
    this.platform = '',
    this.title = '',
    this.thumbnailUrl = '',
    this.itemId = '',
  });

  final NotificationDeepLinkKind kind;
  final String url;
  final String platform;
  final String title;
  final String thumbnailUrl;
  final String itemId;

  static const NotificationDeepLink empty = NotificationDeepLink(
    kind: NotificationDeepLinkKind.none,
  );

  /// İzin verilen resmi YouTube & Instagram HTTPS alan adları.
  static const Set<String> allowedSocialHosts = <String>{
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
    'instagram.com',
    'www.instagram.com',
  };

  /// Verilen URL yalnızca güvenilir HTTPS YouTube/Instagram alan adlarındaysa `Uri` döner.
  static Uri? parseAllowedSocialUri(String rawUrl) {
    final String clean = rawUrl.trim();
    if (clean.isEmpty) return null;
    final Uri? uri = Uri.tryParse(clean);
    if (uri == null || uri.scheme.toLowerCase() != 'https') return null;
    final String host = uri.host.toLowerCase();
    if (!allowedSocialHosts.contains(host)) return null;
    return uri;
  }

  bool get hasSafeExternalUrl => parseAllowedSocialUri(url) != null;

  /// Yerel bildirim `payload` dizesi olarak kodlar.
  String encodePayload() {
    return jsonEncode(<String, Object?>{
      'kind': kind.name,
      if (url.isNotEmpty) 'url': url,
      if (platform.isNotEmpty) 'platform': platform,
      if (title.isNotEmpty) 'title': title,
      if (thumbnailUrl.isNotEmpty) 'thumbnail_url': thumbnailUrl,
      if (itemId.isNotEmpty) 'id': itemId,
    });
  }

  /// FCM `RemoteMessage.data` haritasından deep-link çözümler.
  factory NotificationDeepLink.fromFcmData(Map<String, dynamic> data) {
    final String route = (data['route'] ?? '').toString().trim().toLowerCase();
    final String url =
        (data['url'] ?? data['deep_link'] ?? data['link'] ?? '').toString().trim();
    final String platform =
        (data['platform'] ?? '').toString().trim().toLowerCase();
    final String title = (data['title'] ?? '').toString().trim();
    final String thumb =
        (data['thumbnail_url'] ?? data['image'] ?? '').toString().trim();
    final String itemId = (data['id'] ?? data['video_id'] ?? '').toString().trim();

    if (route == 'library_new_releases' || route == 'yeni_yayinlar') {
      return NotificationDeepLink(
        kind: parseAllowedSocialUri(url) != null
            ? NotificationDeepLinkKind.externalSocial
            : NotificationDeepLinkKind.libraryNewReleases,
        url: url,
        platform: platform,
        title: title,
        thumbnailUrl: thumb,
        itemId: itemId,
      );
    }
    if (route == 'friday_messages' || route == 'cuma_mesajlari') {
      return NotificationDeepLink(
        kind: NotificationDeepLinkKind.fridayMessages,
        title: title,
      );
    }
    if (route == 'prayer_times' || route == 'vakit') {
      return NotificationDeepLink(
        kind: NotificationDeepLinkKind.prayerTimes,
        title: title,
      );
    }
    if (parseAllowedSocialUri(url) != null) {
      return NotificationDeepLink(
        kind: NotificationDeepLinkKind.externalSocial,
        url: url,
        platform: platform,
        title: title,
        thumbnailUrl: thumb,
        itemId: itemId,
      );
    }
    if (platform == 'youtube' || platform == 'instagram') {
      return NotificationDeepLink(
        kind: NotificationDeepLinkKind.libraryNewReleases,
        platform: platform,
        title: title,
        thumbnailUrl: thumb,
        itemId: itemId,
      );
    }
    return empty;
  }

  /// Yerel bildirim `payload` dizesinden deep-link çözümler.
  factory NotificationDeepLink.fromPayload(String? rawPayload) {
    final String clean = (rawPayload ?? '').trim();
    if (clean.isEmpty) return empty;

    if (clean.startsWith('{')) {
      try {
        final Object? decoded = jsonDecode(clean);
        if (decoded is Map<String, dynamic>) {
          final String kindName = (decoded['kind'] ?? '').toString().trim();
          for (final NotificationDeepLinkKind k
              in NotificationDeepLinkKind.values) {
            if (k.name == kindName && k != NotificationDeepLinkKind.none) {
              return NotificationDeepLink(
                kind: k,
                url: (decoded['url'] ?? '').toString().trim(),
                platform: (decoded['platform'] ?? '').toString().trim(),
                title: (decoded['title'] ?? '').toString().trim(),
                thumbnailUrl:
                    (decoded['thumbnail_url'] ?? '').toString().trim(),
                itemId: (decoded['id'] ?? '').toString().trim(),
              );
            }
          }
          return NotificationDeepLink.fromFcmData(decoded);
        }
      } catch (_) {
        return empty;
      }
    }

    if (clean.startsWith('social:')) {
      final String url = clean.substring('social:'.length).trim();
      return NotificationDeepLink(
        kind: parseAllowedSocialUri(url) != null
            ? NotificationDeepLinkKind.externalSocial
            : NotificationDeepLinkKind.libraryNewReleases,
        url: url,
      );
    }
    if (clean == 'route:library_new_releases' ||
        clean == 'fcm:/topics/yeni_icerikler' ||
        clean == 'fcm:yeni_icerikler') {
      return const NotificationDeepLink(
        kind: NotificationDeepLinkKind.libraryNewReleases,
      );
    }
    if (clean == 'route:friday_messages' ||
        clean.contains('cuma_mesajlari')) {
      return const NotificationDeepLink(
        kind: NotificationDeepLinkKind.fridayMessages,
      );
    }
    if (clean.startsWith('prayer:') || clean == 'route:prayer_times') {
      return const NotificationDeepLink(
        kind: NotificationDeepLinkKind.prayerTimes,
      );
    }
    if (parseAllowedSocialUri(clean) != null) {
      return NotificationDeepLink(
        kind: NotificationDeepLinkKind.externalSocial,
        url: clean,
      );
    }
    return empty;
  }

  /// İzin verilen dış YouTube/Instagram bağlantısını sistem uygulamasında açar.
  Future<bool> launchExternalIfSafe() async {
    final Uri? uri = parseAllowedSocialUri(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

/// YouTube & Instagram `social_feed.json` kaydı.
@immutable
class SocialFeedItem {
  const SocialFeedItem({
    required this.id,
    required this.platform,
    required this.title,
    required this.url,
    required this.publishedAt,
    required this.source,
    this.thumbnailUrl = '',
    this.kind = 'video',
  });

  final String id;
  final String platform; // youtube | instagram
  final String title;
  final String url;
  final String publishedAt;
  final String source;
  final String thumbnailUrl;
  final String kind; // video | shorts | reel | post

  bool get isYouTube => platform.toLowerCase() == 'youtube';
  bool get isInstagram => platform.toLowerCase() == 'instagram';

  factory SocialFeedItem.fromJson(Map<String, dynamic> json) {
    return SocialFeedItem(
      id: (json['id'] ?? '').toString().trim(),
      platform: (json['platform'] ?? 'youtube').toString().trim().toLowerCase(),
      title: (json['title'] ?? '').toString().trim(),
      url: (json['url'] ?? '').toString().trim(),
      publishedAt: (json['published_at'] ?? '').toString().trim(),
      source: (json['source'] ?? '').toString().trim(),
      thumbnailUrl: (json['thumbnail_url'] ?? '').toString().trim(),
      kind: (json['kind'] ?? 'video').toString().trim().toLowerCase(),
    );
  }
}

/// Bekleyen bildirim deep-link'ini tutan ve `MainShell` tarafından tüketilen Notifier.
class NotificationDeepLinkNotifier extends Notifier<NotificationDeepLink?> {
  @override
  NotificationDeepLink? build() => null;

  void dispatchPayload(String? rawPayload) {
    final NotificationDeepLink parsed =
        NotificationDeepLink.fromPayload(rawPayload);
    if (parsed.kind == NotificationDeepLinkKind.none) return;
    state = parsed;
  }

  void dispatchFcmData(Map<String, dynamic> data) {
    final NotificationDeepLink parsed = NotificationDeepLink.fromFcmData(data);
    if (parsed.kind == NotificationDeepLinkKind.none) return;
    state = parsed;
  }

  void dispatch(NotificationDeepLink link) {
    if (link.kind == NotificationDeepLinkKind.none) return;
    state = link;
  }

  void consume() {
    state = null;
  }
}

final notificationDeepLinkProvider =
    NotifierProvider<NotificationDeepLinkNotifier, NotificationDeepLink?>(
  NotificationDeepLinkNotifier.new,
);
