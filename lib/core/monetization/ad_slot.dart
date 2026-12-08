import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/ad_config.dart';
import '../database/database_provider.dart';

/// Uzak yapılandırma (`remote_config.json` / `config.json`) reklam anahtarı.
/// İlk sürümde `pubspec.yaml` içinde hiçbir reklam SDK'sı bulunmaz ve
/// `ads_enabled` varsayılan olarak `false` kilitlidir.
@immutable
class RemoteAdConfig {
  const RemoteAdConfig({
    this.adsEnabled = false,
    this.isSupporter = false,
  });

  final bool adsEnabled;
  final bool isSupporter;

  /// Tüm koruma katmanları geçilmeden asla `true` dönemez.
  bool allowsSlot({
    required AdPolicyZone zone,
    required bool screenAllowsAds,
  }) {
    if (!AdConfig.adsEnabled) return false; // Derleme zamanı SDK'sız kilit
    if (!adsEnabled || isSupporter) return false;
    if (!screenAllowsAds) return false;
    if (zone.isKidsOrWorshipProtected || !zone.allowed) return false;
    return true;
  }

  factory RemoteAdConfig.fromJson(
    Map<String, dynamic> json, {
    bool isSupporter = false,
  }) {
    return RemoteAdConfig(
      adsEnabled: json['ads_enabled'] == true,
      isSupporter: isSupporter,
    );
  }
}

class SupporterStatusController extends Notifier<bool> {
  static const String prefKey = 'is_supporter_v1';

  @override
  bool build() {
    Future<void>.microtask(_hydrate);
    return false;
  }

  Future<void> _hydrate() async {
    try {
      final String? raw =
          await ref.read(appDatabaseProvider).getPreference(prefKey);
      if (!ref.mounted) return;
      state = raw == 'true' || raw == '1';
    } catch (_) {}
  }

  Future<void> setSupporter(bool value) async {
    state = value;
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(prefKey, value ? 'true' : 'false');
    } catch (_) {}
  }
}

final isSupporterProvider =
    NotifierProvider<SupporterStatusController, bool>(
  SupporterStatusController.new,
);

/// `assets/data/config.json` (`ads_enabled: false`) ve destekçi bayrağını okur.
final remoteAdConfigProvider = FutureProvider<RemoteAdConfig>((ref) async {
  final bool supporter = ref.watch(isSupporterProvider);
  try {
    final String raw = await rootBundle.loadString('assets/data/config.json');
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return RemoteAdConfig.fromJson(decoded, isSupporter: supporter);
    }
  } catch (_) {}
  return RemoteAdConfig(adsEnabled: false, isSupporter: supporter);
});

/// SDK'sız sıfır-maliyetli reklam yer tutucusu.
///
/// İbadet ve aile ekranlarında (`KuranScreen`, `NamazRukunlariScreen`,
/// `QiblaScreen`, `TesbihScreen`, `BesmeleDefteriScreen`, `MinikCinarlarScreen`)
/// `static const bool allowAds = false;` kilidiyle birlikte çift korumalıdır;
/// ilk sürümde daima `SizedBox.shrink()` döndürür.
class AdSlot extends ConsumerWidget {
  const AdSlot({
    super.key,
    required this.zone,
    this.screenAllowsAds = false,
    this.builder,
  });

  final AdPolicyZone zone;
  final bool screenAllowsAds;
  final WidgetBuilder? builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RemoteAdConfig> cfg = ref.watch(remoteAdConfigProvider);
    final RemoteAdConfig resolved =
        cfg.asData?.value ?? const RemoteAdConfig(adsEnabled: false);

    if (!resolved.allowsSlot(zone: zone, screenAllowsAds: screenAllowsAds)) {
      return const SizedBox.shrink();
    }
    return builder?.call(context) ?? const SizedBox.shrink();
  }
}
