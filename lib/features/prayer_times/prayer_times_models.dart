import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';

/// Altı temel vakit (Diyanet / AlAdhan method=13 sıralaması).
enum PrayerName {
  fajr('İmsak'),
  sunrise('Güneş'),
  dhuhr('Öğle'),
  asr('İkindi'),
  maghrib('Akşam'),
  isha('Yatsı');

  const PrayerName(this.turkishLabel);

  final String turkishLabel;
}

/// YYYY-MM-DD biçiminde yerel tarih anahtarı üretir.
String formatDateKey(DateTime date) {
  final String y = date.year.toString().padLeft(4, '0');
  final String m = date.month.toString().padLeft(2, '0');
  final String d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// YYYY-MM-DD tarih anahtarını yerel `DateTime` nesnesine çevirir.
DateTime parseDateKey(String dateKey) {
  final List<String> parts = dateKey.split('-');
  if (parts.length != 3) {
    throw FormatException('Geçersiz dateKey biçimi: $dateKey');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// AlAdhan saat metnindeki saat dilimi eklerini (`06:34 (+03)`) temizler -> `06:34`.
String sanitizePrayerTime(String raw) {
  final Match? match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw.trim());
  if (match == null) return raw.trim();
  final String hour = match.group(1)!.padLeft(2, '0');
  final String minute = match.group(2)!.padLeft(2, '0');
  return '$hour:$minute';
}

const List<String> _kTurkishMonths = <String>[
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

const List<String> _kTurkishWeekdays = <String>[
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

const List<String> _kTurkishHijriMonths = <String>[
  'Muharrem',
  'Safer',
  'Rebîülevvel',
  'Rebîülâhir',
  'Cemâziyelevvel',
  'Cemâziyelâhir',
  'Recep',
  'Şaban',
  'Ramazan',
  'Şevval',
  'Zilkade',
  'Zilhicce',
];

/// Miladi tarihi Türkçe biçimler (ör. `3 Aralık 2026, Perşembe`).
String formatTurkishGregorianDate(DateTime date) {
  final String month = _kTurkishMonths[date.month - 1];
  final String weekday = _kTurkishWeekdays[date.weekday - 1];
  return '${date.day} $month ${date.year}, $weekday';
}

/// Kısa Miladi tarih (ör. `3 Ara`).
String formatShortTurkishDate(DateTime date) {
  final String month = _kTurkishMonths[date.month - 1];
  final String shortMonth = month.length > 3 ? month.substring(0, 3) : month;
  return '${date.day} $shortMonth';
}

/// Hicri ay numarasından (1–12) Türkçe Hicri tarih metni oluşturur.
String formatTurkishHijriDate({
  required String day,
  required int monthNumber,
  required String year,
}) {
  final int safeIndex = (monthNumber - 1).clamp(0, 11);
  final String cleanDay = int.tryParse(day)?.toString() ?? day.trim();
  return '$cleanDay ${_kTurkishHijriMonths[safeIndex]} ${year.trim()}';
}

/// Kısa Hicri tarih metni (`26 Cemâziyelâhir`).
String formatTurkishShortHijriDate({
  required String day,
  required int monthNumber,
}) {
  final int safeIndex = (monthNumber - 1).clamp(0, 11);
  final String cleanDay = int.tryParse(day)?.toString() ?? day.trim();
  return '$cleanDay ${_kTurkishHijriMonths[safeIndex]}';
}

/// Bir güne ait 6 vakitlik namaz vakti modeli.
@immutable
class DailyPrayerTimes {
  const DailyPrayerTimes({
    required this.cityName,
    this.countryName = 'Turkey',
    required this.dateKey,
    this.hijriDate = '',
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    this.methodId = 13,
    required this.cachedAt,
  });

  final String cityName;
  final String countryName;
  final String dateKey; // YYYY-MM-DD
  final String hijriDate;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final int methodId;
  final DateTime cachedAt;

  factory DailyPrayerTimes.fromCacheEntry(PrayerTimeCacheEntry entry) {
    return DailyPrayerTimes(
      cityName: entry.cityName,
      countryName: entry.countryName,
      dateKey: entry.dateKey,
      hijriDate: entry.hijriDate,
      fajr: entry.fajr,
      sunrise: entry.sunrise,
      dhuhr: entry.dhuhr,
      asr: entry.asr,
      maghrib: entry.maghrib,
      isha: entry.isha,
      methodId: entry.methodId,
      cachedAt: entry.cachedAt,
    );
  }

  PrayerTimesCacheCompanion toCacheCompanion() {
    return PrayerTimesCacheCompanion.insert(
      cityName: cityName,
      countryName: Value(countryName),
      dateKey: dateKey,
      hijriDate: Value(hijriDate),
      fajr: fajr,
      sunrise: sunrise,
      dhuhr: dhuhr,
      asr: asr,
      maghrib: maghrib,
      isha: isha,
      methodId: Value(methodId),
      cachedAt: Value(cachedAt),
    );
  }

  String timeFor(PrayerName prayer) {
    return switch (prayer) {
      PrayerName.fajr => fajr,
      PrayerName.sunrise => sunrise,
      PrayerName.dhuhr => dhuhr,
      PrayerName.asr => asr,
      PrayerName.maghrib => maghrib,
      PrayerName.isha => isha,
    };
  }

  DateTime dateTimeFor(PrayerName prayer) {
    final DateTime baseDate = parseDateKey(dateKey);
    final List<String> hm = sanitizePrayerTime(timeFor(prayer)).split(':');
    final int hour = hm.length == 2 ? int.parse(hm[0]) : 0;
    final int minute = hm.length == 2 ? int.parse(hm[1]) : 0;
    return DateTime(baseDate.year, baseDate.month, baseDate.day, hour, minute);
  }
}

/// Sıradaki vakit ve canlı geri sayım bilgisi.
@immutable
class NextPrayerInfo {
  const NextPrayerInfo({
    required this.currentPrayer,
    required this.nextPrayer,
    required this.nextPrayerDateTime,
    required this.remaining,
    required this.intervalProgress,
    this.isTomorrow = false,
  });

  final PrayerName currentPrayer;
  final PrayerName nextPrayer;
  final DateTime nextPrayerDateTime;
  final Duration remaining;
  final double intervalProgress;
  final bool isTomorrow;

  /// `HH:MM:SS` biçiminde kalan süre.
  String get formattedRemaining {
    final int totalSeconds = remaining.inSeconds < 0 ? 0 : remaining.inSeconds;
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}

/// Verilen an (`now`) için mevcut vakti, sıradaki vakti ve kalan süreyi hesaplar.
NextPrayerInfo calculateNextPrayerInfo({
  required DailyPrayerTimes today,
  required DateTime now,
  DailyPrayerTimes? tomorrow,
}) {
  final List<(PrayerName, DateTime)> schedule = PrayerName.values
      .map((PrayerName p) => (p, today.dateTimeFor(p)))
      .toList();

  for (int i = 0; i < schedule.length; i++) {
    final (PrayerName nextPrayer, DateTime nextTime) = schedule[i];
    if (now.isBefore(nextTime)) {
      final PrayerName currentPrayer =
          i == 0 ? PrayerName.isha : schedule[i - 1].$1;
      final DateTime previousTime = i == 0
          ? today.dateTimeFor(PrayerName.isha).subtract(const Duration(days: 1))
          : schedule[i - 1].$2;
      final int totalSpan = nextTime.difference(previousTime).inSeconds;
      final int elapsed = now.difference(previousTime).inSeconds;
      final double progress =
          totalSpan <= 0 ? 0.0 : (elapsed / totalSpan).clamp(0.0, 1.0);
      return NextPrayerInfo(
        currentPrayer: currentPrayer,
        nextPrayer: nextPrayer,
        nextPrayerDateTime: nextTime,
        remaining: nextTime.difference(now),
        intervalProgress: progress,
        isTomorrow: false,
      );
    }
  }

  // Yatsı geçtiyse yarının İmsak vaktine geri sayım yapılır.
  final DateTime tomorrowFajr = tomorrow != null
      ? tomorrow.dateTimeFor(PrayerName.fajr)
      : today.dateTimeFor(PrayerName.fajr).add(const Duration(days: 1));
  final DateTime todayIsha = today.dateTimeFor(PrayerName.isha);
  final int totalSpan = tomorrowFajr.difference(todayIsha).inSeconds;
  final int elapsed = now.difference(todayIsha).inSeconds;
  final double progress =
      totalSpan <= 0 ? 0.0 : (elapsed / totalSpan).clamp(0.0, 1.0);

  return NextPrayerInfo(
    currentPrayer: PrayerName.isha,
    nextPrayer: PrayerName.fajr,
    nextPrayerDateTime: tomorrowFajr,
    remaining: tomorrowFajr.difference(now),
    intervalProgress: progress,
    isTomorrow: true,
  );
}

/// Namaz vakitleri yükleme sonucu (önbellek ve çevrimdışı durum bayraklarıyla).
@immutable
class PrayerTimesBundle {
  const PrayerTimesBundle({
    required this.today,
    required this.upcomingDays,
    required this.isFromCache,
    this.isOfflineFallback = false,
    this.statusMessage,
  });

  final DailyPrayerTimes today;
  final List<DailyPrayerTimes> upcomingDays;
  final bool isFromCache;
  final bool isOfflineFallback;
  final String? statusMessage;

  DailyPrayerTimes? get tomorrow {
    if (upcomingDays.length < 2) return null;
    return upcomingDays[1];
  }
}
