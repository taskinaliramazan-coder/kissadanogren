import 'package:flutter/services.dart';

/// Telefon Ana Ekran Widget'ı (Android AppWidgetProvider) güncelleme köprüsü.
/// Çini Petrolü (#163C40) + Mat Pirinç (#C7A258) çerçeveli ana ekran widget'ına
/// sıradaki namaz vaktini, saatini ve şehir adını iletir.
abstract final class HomeWidgetService {
  static const MethodChannel _channel =
      MethodChannel('com.kissadanogren/home_widget');

  static Future<bool> updatePrayerWidget({
    required String cityName,
    required String nextPrayerName,
    required String nextPrayerTime,
    required String hijriDate,
  }) async {
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'updateWidget',
        <String, String>{
          'cityName': cityName,
          'nextPrayerName': nextPrayerName,
          'nextPrayerTime': nextPrayerTime,
          'hijriDate': hijriDate,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
