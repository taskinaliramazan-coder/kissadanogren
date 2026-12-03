import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'mosque_models.dart';

/// Ücretsiz harita/yol tarifi başlatıcı soyutlaması (`geo:` URI, testte doğrulanabilir).
abstract interface class DirectionsLauncher {
  /// Verilen cami için ücretsiz `geo:` yol tarifi başlatır; başarılı ise `true` döner.
  Future<bool> openDirections(Mosque mosque);
}

/// Cihazın yerleşik harita uygulamasına ücretsiz `geo:` şemasıyla, destek yoksa
/// OpenStreetMap web yol tarifine yönlendiren gerçek uygulama.
class UrlDirectionsLauncher implements DirectionsLauncher {
  const UrlDirectionsLauncher();

  @override
  Future<bool> openDirections(Mosque mosque) async {
    final Uri geoUri = mosque.buildGeoDirectionsUri();
    try {
      if (await canLaunchUrl(geoUri)) {
        final bool opened = await launchUrl(
          geoUri,
          mode: LaunchMode.externalApplication,
        );
        if (opened) return true;
      }
    } catch (_) {
      // `geo:` desteklenmeyen platformlarda ücretsiz OSM web yönlendirmesine düşülür.
    }

    final Uri osmUri = mosque.buildOsmWebDirectionsUri();
    try {
      return await launchUrl(osmUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

final directionsLauncherProvider = Provider<DirectionsLauncher>(
  (ref) => const UrlDirectionsLauncher(),
);
