import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/turkey_cities.dart';
import '../../core/database/app_database.dart';
import '../../core/security/secure_prefs.dart';
import '../../core/services/prayer_service.dart';
import 'prayer_times_models.dart';

/// Namaz vakitleri veri deposu hatası.
class PrayerTimesRepositoryException implements Exception {
  const PrayerTimesRepositoryException(this.message);

  final String message;

  @override
  String toString() => 'PrayerTimesRepositoryException: $message';
}

/// AlAdhan API (`method=13` — Diyanet İşleri Başkanlığı) ve 30 günlük Drift
/// önbelleği (`prayer_times_cache`) ile çevrimdışı öncelikli namaz vakitleri deposu.
class PrayerTimesRepository {
  PrayerTimesRepository({
    required AppDatabase database,
    required this.httpClient,
    DateTime Function()? clock,
  })  : _db = database,
        _clock = clock ?? DateTime.now;

  static const int diyanetMethodId = 13;
  static const int cacheWindowDays = 30;
  static const Duration cacheMaxAge = Duration(days: 30);

  final AppDatabase _db;
  final SecureHttpClient httpClient;
  final DateTime Function() _clock;

  /// AlAdhan aylık şehir takvimi HTTPS URL'sini (`method=13`) üretir.
  static Uri buildCalendarByCityUri({
    required String cityName,
    String countryName = 'Turkey',
    required int year,
    required int month,
    int method = diyanetMethodId,
  }) {
    return Uri.https(
      'api.aladhan.com',
      '/v1/calendarByCity/$year/$month',
      <String, String>{
        'city': cityName,
        'country': countryName,
        'method': method.toString(),
      },
    );
  }

  /// AlAdhan `calendarByCity` JSON yanıtını gün listesine dönüştürür.
  static List<DailyPrayerTimes> parseAlAdhanCalendarJson(
    String rawJson, {
    required String cityName,
    String countryName = 'Turkey',
    int methodId = diyanetMethodId,
    required DateTime cachedAt,
  }) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const PrayerTimesRepositoryException(
        'AlAdhan yanıt biçimi beklenenden farklı.',
      );
    }
    final Object? data = decoded['data'];
    if (data is! List<dynamic>) {
      throw const PrayerTimesRepositoryException(
        'AlAdhan yanıtında vakit listesi bulunamadı.',
      );
    }

    final List<DailyPrayerTimes> parsed = <DailyPrayerTimes>[];
    for (final Object? item in data) {
      if (item is! Map<String, dynamic>) continue;
      final Map<String, dynamic>? timings =
          item['timings'] as Map<String, dynamic>?;
      final Map<String, dynamic>? dateObj =
          item['date'] as Map<String, dynamic>?;
      if (timings == null || dateObj == null) continue;

      final Map<String, dynamic>? gregorian =
          dateObj['gregorian'] as Map<String, dynamic>?;
      final String? gregorianDateRaw = gregorian?['date'] as String?;
      if (gregorianDateRaw == null) continue;

      final String? dateKey = _convertDdMmYyyyToDateKey(gregorianDateRaw);
      if (dateKey == null) continue;

      String hijriFormatted = '';
      final Map<String, dynamic>? hijri =
          dateObj['hijri'] as Map<String, dynamic>?;
      if (hijri != null) {
        final String day = (hijri['day'] ?? '').toString();
        final String year = (hijri['year'] ?? '').toString();
        final Map<String, dynamic>? hijriMonth =
            hijri['month'] as Map<String, dynamic>?;
        final int monthNumber =
            int.tryParse((hijriMonth?['number'] ?? '1').toString()) ?? 1;
        if (day.isNotEmpty && year.isNotEmpty) {
          hijriFormatted = formatTurkishHijriDate(
            day: day,
            monthNumber: monthNumber,
            year: year,
          );
        }
      }

      parsed.add(
        DailyPrayerTimes(
          cityName: cityName,
          countryName: countryName,
          dateKey: dateKey,
          hijriDate: hijriFormatted,
          fajr: sanitizePrayerTime((timings['Fajr'] ?? '').toString()),
          sunrise: sanitizePrayerTime((timings['Sunrise'] ?? '').toString()),
          dhuhr: sanitizePrayerTime((timings['Dhuhr'] ?? '').toString()),
          asr: sanitizePrayerTime((timings['Asr'] ?? '').toString()),
          maghrib: sanitizePrayerTime((timings['Maghrib'] ?? '').toString()),
          isha: sanitizePrayerTime((timings['Isha'] ?? '').toString()),
          methodId: methodId,
          cachedAt: cachedAt,
        ),
      );
    }

    parsed.sort((DailyPrayerTimes a, DailyPrayerTimes b) =>
        a.dateKey.compareTo(b.dateKey));
    return parsed;
  }

  /// Çevrimdışı öncelikli 30 günlük namaz vakitlerini getirir.
  ///
  /// 1) Yerel `prayer_times_cache` tablosunda bugünden itibaren 30 gün taze kayıt
  ///    varsa ve [forceRefresh] false ise hiç ağ isteği yapmadan önbellekten döner.
  /// 2) Önbellek eksik/eski ise veya [forceRefresh] true ise AlAdhan API'den
  ///    (`method=13`) bu ay ve gelecek ayı çekip 30 günü veritabanına yazar.
  /// 3) İnternet yoksa yerel önbellekteki mevcut kayıtları güvenli şekilde döndürür.
  Future<PrayerTimesBundle> loadPrayerTimes({
    required String cityName,
    String countryName = 'Turkey',
    bool forceRefresh = false,
  }) async {
    final DateTime now = _clock();
    final String todayKey = formatDateKey(now);

    final List<PrayerTimeCacheEntry> cachedEntries = await _db
        .getPrayerTimesForCityFromDate(
      cityName,
      todayKey,
      limit: cacheWindowDays,
    );
    final List<DailyPrayerTimes> cachedDays =
        cachedEntries.map(DailyPrayerTimes.fromCacheEntry).toList();

    final bool hasToday =
        cachedDays.isNotEmpty && cachedDays.first.dateKey == todayKey;
    final bool hasFull30DayWindow = cachedDays.length >= cacheWindowDays;
    final bool isFresh = hasToday &&
        now.difference(cachedDays.first.cachedAt).abs() < cacheMaxAge;

    if (!forceRefresh && hasToday && hasFull30DayWindow && isFresh) {
      return PrayerTimesBundle(
        today: cachedDays.first,
        upcomingDays: cachedDays,
        isFromCache: true,
        isOfflineFallback: false,
        statusMessage: '30 günlük çevrimdışı önbellekten yüklendi',
      );
    }

    try {
      final List<DailyPrayerTimes> fetchedDays =
          await _fetch30DayWindowFromAlAdhan(
        cityName: cityName,
        countryName: countryName,
        now: now,
      );

      final List<DailyPrayerTimes> upcoming = fetchedDays
          .where((DailyPrayerTimes d) => d.dateKey.compareTo(todayKey) >= 0)
          .take(cacheWindowDays)
          .toList();

      if (upcoming.isEmpty) {
        throw const PrayerTimesRepositoryException(
          'Seçili şehir için güncel namaz vakitleri ayrıştırılamadı.',
        );
      }

      await _db.upsertPrayerTimesBatch(
        upcoming.map((DailyPrayerTimes d) => d.toCacheCompanion()).toList(),
      );

      final String pruneCutoff =
          formatDateKey(now.subtract(const Duration(days: 7)));
      await _db.deletePrayerTimesBefore(pruneCutoff);

      final DailyPrayerTimes todayRecord = upcoming.firstWhere(
        (DailyPrayerTimes d) => d.dateKey == todayKey,
        orElse: () => upcoming.first,
      );

      return PrayerTimesBundle(
        today: todayRecord,
        upcomingDays: upcoming,
        isFromCache: false,
        isOfflineFallback: false,
        statusMessage:
            'Diyanet (method=13) • ${upcoming.length} gün önbelleğe alındı',
      );
    } catch (_) {
      if (hasToday) {
        return PrayerTimesBundle(
          today: cachedDays.first,
          upcomingDays: cachedDays,
          isFromCache: true,
          isOfflineFallback: true,
          statusMessage:
              'Çevrimdışı mod — yerel önbellekteki vakitler gösteriliyor',
        );
      }
      // İnternet yoksa ve önbellek boşsa doğrudan çevrimdışı Diyanet (method=13) hesabı çalışır.
      final TurkeyCity resolvedCity = kTurkeyCities.firstWhere(
        (TurkeyCity c) => c.name == cityName,
        orElse: () => kTurkeyCities.firstWhere(
          (TurkeyCity c) => c.plateCode == 34,
          orElse: () => kTurkeyCities.first,
        ),
      );
      final List<DailyPrayerTimes> calculated =
          OfflinePrayerService.calculateRange(
        cityName: cityName,
        latitude: resolvedCity.latitude,
        longitude: resolvedCity.longitude,
        startDate: now,
        days: cacheWindowDays,
      );
      return PrayerTimesBundle(
        today: calculated.first,
        upcomingDays: calculated,
        isFromCache: true,
        isOfflineFallback: true,
        statusMessage: 'Çevrimdışı Diyanet astronomik hesabı (30 gün)',
      );
    }
  }

  Future<List<DailyPrayerTimes>> _fetch30DayWindowFromAlAdhan({
    required String cityName,
    required String countryName,
    required DateTime now,
  }) async {
    final DateTime firstMonth = DateTime(now.year, now.month, 1);
    final DateTime nextMonth = DateTime(now.year, now.month + 1, 1);

    final List<DailyPrayerTimes> month1 = await _fetchSingleMonth(
      cityName: cityName,
      countryName: countryName,
      year: firstMonth.year,
      month: firstMonth.month,
      fetchedAt: now,
    );

    final String todayKey = formatDateKey(now);
    final int remainingInMonth1 =
        month1.where((DailyPrayerTimes d) => d.dateKey.compareTo(todayKey) >= 0).length;

    if (remainingInMonth1 >= cacheWindowDays) {
      return month1;
    }

    final List<DailyPrayerTimes> month2 = await _fetchSingleMonth(
      cityName: cityName,
      countryName: countryName,
      year: nextMonth.year,
      month: nextMonth.month,
      fetchedAt: now,
    );

    final Map<String, DailyPrayerTimes> merged = <String, DailyPrayerTimes>{};
    for (final DailyPrayerTimes d in <DailyPrayerTimes>[...month1, ...month2]) {
      merged[d.dateKey] = d;
    }
    final List<DailyPrayerTimes> sorted = merged.values.toList()
      ..sort((DailyPrayerTimes a, DailyPrayerTimes b) =>
          a.dateKey.compareTo(b.dateKey));
    return sorted;
  }

  Future<List<DailyPrayerTimes>> _fetchSingleMonth({
    required String cityName,
    required String countryName,
    required int year,
    required int month,
    required DateTime fetchedAt,
  }) async {
    final Uri uri = buildCalendarByCityUri(
      cityName: cityName,
      countryName: countryName,
      year: year,
      month: month,
      method: diyanetMethodId,
    );
    final http.Response response = await httpClient.get(uri);
    if (response.statusCode != 200) {
      throw PrayerTimesRepositoryException(
        'AlAdhan API hata kodu: ${response.statusCode}',
      );
    }
    return parseAlAdhanCalendarJson(
      utf8.decode(response.bodyBytes),
      cityName: cityName,
      countryName: countryName,
      methodId: diyanetMethodId,
      cachedAt: fetchedAt,
    );
  }

  static String? _convertDdMmYyyyToDateKey(String ddMmYyyy) {
    final List<String> parts = ddMmYyyy.trim().split('-');
    if (parts.length != 3) return null;
    final String day = parts[0].padLeft(2, '0');
    final String month = parts[1].padLeft(2, '0');
    final String year = parts[2].padLeft(4, '0');
    return '$year-$month-$day';
  }
}
