import 'dart:math' as math;

import '../../features/prayer_times/prayer_times_models.dart';

/// Hicri tarih bileşenleri.
class HijriDateParts {
  const HijriDateParts({
    required this.day,
    required this.month,
    required this.year,
  });

  final int day;
  final int month; // 1..12 (9 = Ramazan)
  final int year;

  bool get isRamadan => month == 9;

  String formattedTurkish() => formatTurkishHijriDate(
        day: day.toString(),
        monthNumber: month,
        year: year.toString(),
      );

  String formattedShortTurkish() => formatTurkishShortHijriDate(
        day: day.toString(),
        monthNumber: month,
      );
}

/// Bölgesel namaz vakti hesaplama yöntemleri (Türkiye varsayılanı: Diyanet).
enum PrayerCalculationMethod {
  diyanet(
    code: 'diyanet',
    label: 'Diyanet İşleri Başkanlığı',
    fajrAngle: -18.0,
    ishaAngle: -17.0,
    useTemkin: true,
  ),
  mwl(
    code: 'mwl',
    label: 'Muslim World League (MWL)',
    fajrAngle: -18.0,
    ishaAngle: -17.0,
    useTemkin: false,
  ),
  ummAlQura(
    code: 'umm_al_qura',
    label: 'Umm al-Qura (Makkah)',
    fajrAngle: -18.5,
    ishaAngle: null,
    ishaFixedMinutesAfterMaghrib: 90,
    useTemkin: false,
  ),
  isna(
    code: 'isna',
    label: 'ISNA (North America)',
    fajrAngle: -15.0,
    ishaAngle: -15.0,
    useTemkin: false,
  );

  const PrayerCalculationMethod({
    required this.code,
    required this.label,
    required this.fajrAngle,
    required this.ishaAngle,
    this.ishaFixedMinutesAfterMaghrib,
    required this.useTemkin,
  });

  final String code;
  final String label;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaFixedMinutesAfterMaghrib;
  final bool useTemkin;

  /// Seçili dile göre bölgesel varsayılan yöntem (`tr` -> daima Diyanet).
  static PrayerCalculationMethod defaultForLanguage(String langCode) {
    return switch (langCode.toLowerCase()) {
      'tr' => PrayerCalculationMethod.diyanet,
      'ar' => PrayerCalculationMethod.ummAlQura,
      'de' => PrayerCalculationMethod.mwl,
      'en' => PrayerCalculationMethod.mwl,
      _ => PrayerCalculationMethod.diyanet,
    };
  }

  static PrayerCalculationMethod fromCode(String? raw) {
    for (final PrayerCalculationMethod m in values) {
      if (m.code == raw) return m;
    }
    return PrayerCalculationMethod.diyanet;
  }
}

/// Çevrimdışı Diyanet (method=13) astronomik namaz vakti ve Hicri takvim hesaplayıcısı.
///
/// Jean Meeus güneş konumu denklemleri + Diyanet İşleri Başkanlığı açıları
/// (İmsak: -18°, Yatsı: -17°, Şafii/Standart İkindi faktörü: 1, temkin düzeltmeleri)
/// ile internet olmadan 30+ günlük vakitleri anında üretir.
abstract final class OfflinePrayerService {
  static const double _deg2rad = math.pi / 180.0;
  static const double _rad2deg = 180.0 / math.pi;

  /// Verilen tarih ve Hicri ±1 gün ayarı için Hicri tarihi (Kuwaiti/tabular algoritma) hesaplar.
  static HijriDateParts gregorianToHijri(
    DateTime date, {
    int offsetDays = 0,
  }) {
    final DateTime shifted =
        DateTime(date.year, date.month, date.day).add(Duration(days: offsetDays));
    final int jd = _gregorianToJulianDay(
      shifted.year,
      shifted.month,
      shifted.day,
    );
    int l = jd - 1948440 + 10632;
    final int n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final int j = (((10985 - l) / 5316).floor()) *
            (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l = l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final int month = ((24 * l) / 709).floor().clamp(1, 12);
    final int day = (l - ((709 * month) / 24).floor()).clamp(1, 30);
    final int year = 30 * n + j - 30;
    return HijriDateParts(day: day, month: month, year: year);
  }

  /// Verilen koordinat, gün ve hesaplama yöntemine göre çevrimdışı namaz vakti üretir.
  /// Türkiye için varsayılan yöntem daima **Diyanet İşleri Başkanlığı**dır.
  static DailyPrayerTimes calculateDay({
    required String cityName,
    required double latitude,
    required double longitude,
    required DateTime date,
    int hijriOffsetDays = 0,
    double? utcOffsetHours,
    DateTime? calculatedAt,
    PrayerCalculationMethod method = PrayerCalculationMethod.diyanet,
  }) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    final double tz = utcOffsetHours ?? 3.0; // Türkiye sabit UTC+3
    final double jd = _gregorianToJulianDay(day.year, day.month, day.day) -
        0.5 -
        longitude / 360.0;

    // Güneş deklinasyonu ve zaman denklemi (Jean Meeus)
    final ({double decl, double eqTime}) solar = _solarPosition(jd + 0.5);
    final double noon = 12.0 + tz - longitude / 15.0 - solar.eqTime;

    double? hourAngle(double altitudeDeg) {
      final double latRad = latitude * _deg2rad;
      final double declRad = solar.decl * _deg2rad;
      final double cosH = (math.sin(altitudeDeg * _deg2rad) -
              math.sin(latRad) * math.sin(declRad)) /
          (math.cos(latRad) * math.cos(declRad));
      if (cosH < -1.0 || cosH > 1.0) return null;
      return math.acos(cosH) * _rad2deg / 15.0;
    }

    final double fajrHa = hourAngle(method.fajrAngle) ?? 6.5;
    final double sunriseHa = hourAngle(-0.833) ?? 5.5;
    final double? ishaHa =
        method.ishaAngle != null ? (hourAngle(method.ishaAngle!) ?? 6.5) : null;

    // İkindi (Standart / Diyanet gölge faktörü = 1)
    final double asrAlt = math.atan(
          1.0 / (1.0 + math.tan((latitude - solar.decl).abs() * _deg2rad)),
        ) *
        _rad2deg;
    final double asrHa = hourAngle(asrAlt) ?? 3.0;

    // Diyanet temkin dakika düzeltmeleri (diğer bölgesel yöntemlerde saf astronomik açı)
    final double fajrH = noon - fajrHa;
    final double sunriseH =
        noon - sunriseHa - (method.useTemkin ? 7.0 / 60.0 : 0.0);
    final double dhuhrH = noon + (method.useTemkin ? 5.0 / 60.0 : 0.0);
    final double asrH = noon + asrHa + (method.useTemkin ? 4.0 / 60.0 : 0.0);
    final double maghribH =
        noon + sunriseHa + (method.useTemkin ? 7.0 / 60.0 : 0.0);
    final double ishaH = method.ishaFixedMinutesAfterMaghrib != null
        ? maghribH + (method.ishaFixedMinutesAfterMaghrib! / 60.0)
        : noon + (ishaHa ?? 6.5);

    final HijriDateParts hijri =
        gregorianToHijri(day, offsetDays: hijriOffsetDays);

    return DailyPrayerTimes(
      cityName: cityName,
      countryName: 'Turkey',
      dateKey: formatDateKey(day),
      hijriDate: hijri.formattedTurkish(),
      fajr: _formatHours(fajrH),
      sunrise: _formatHours(sunriseH),
      dhuhr: _formatHours(dhuhrH),
      asr: _formatHours(asrH),
      maghrib: _formatHours(maghribH),
      isha: _formatHours(ishaH),
      methodId: 13,
      cachedAt: calculatedAt ?? DateTime.now(),
    );
  }

  /// Bugünden itibaren [days] günlük (varsayılan 30 gün) çevrimdışı imsakiye üretir.
  static List<DailyPrayerTimes> calculateRange({
    required String cityName,
    required double latitude,
    required double longitude,
    required DateTime startDate,
    int days = 30,
    int hijriOffsetDays = 0,
    double? utcOffsetHours,
  }) {
    final DateTime base =
        DateTime(startDate.year, startDate.month, startDate.day);
    return List<DailyPrayerTimes>.generate(days, (int i) {
      return calculateDay(
        cityName: cityName,
        latitude: latitude,
        longitude: longitude,
        date: base.add(Duration(days: i)),
        hijriOffsetDays: hijriOffsetDays,
        utcOffsetHours: utcOffsetHours,
        calculatedAt: startDate,
      );
    });
  }

  static ({double decl, double eqTime}) _solarPosition(double jd) {
    final double d = jd - 2451545.0;
    final double g = _fixAngle(357.529 + 0.98560028 * d);
    final double q = _fixAngle(280.459 + 0.98564736 * d);
    final double l = _fixAngle(
      q + 1.915 * math.sin(g * _deg2rad) + 0.020 * math.sin(2 * g * _deg2rad),
    );
    final double e = 23.439 - 0.00000036 * d;
    final double ra = math.atan2(
          math.cos(e * _deg2rad) * math.sin(l * _deg2rad),
          math.cos(l * _deg2rad),
        ) *
        _rad2deg /
        15.0;
    final double decl =
        math.asin(math.sin(e * _deg2rad) * math.sin(l * _deg2rad)) * _rad2deg;
    final double eqTime = q / 15.0 - _fixHours(ra);
    return (decl: decl, eqTime: eqTime);
  }

  static int _gregorianToJulianDay(int year, int month, int day) {
    int y = year;
    int m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final int a = (y / 100).floor();
    final int b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524;
  }

  static double _fixAngle(double a) {
    double r = a % 360.0;
    if (r < 0) r += 360.0;
    return r;
  }

  static double _fixHours(double h) {
    double r = h % 24.0;
    if (r < 0) r += 24.0;
    return r;
  }

  static String _formatHours(double hours) {
    final double fixed = _fixHours(hours);
    int totalMinutes = (fixed * 60.0).round();
    if (totalMinutes >= 24 * 60) totalMinutes %= 24 * 60;
    final int h = totalMinutes ~/ 60;
    final int m = totalMinutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}
