import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// 1) Zikirmatik oturumları ve anlık sayaç kalıcılığı.
@DataClassName('TasbihSession')
class TasbihSessions extends Table {
  @override
  String get tableName => 'tasbih_sessions';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  IntColumn get targetCount => integer().withDefault(const Constant(33))();
  IntColumn get currentCount => integer().withDefault(const Constant(0))();
  IntColumn get totalCount => integer().withDefault(const Constant(0))();
  TextColumn get feedbackMode =>
      text().withDefault(const Constant('haptic'))(); // sound | haptic | silent
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 2) Çevrimdışı namaz vakitleri önbelleği (AlAdhan method=13 uyumlu).
@DataClassName('PrayerTimeCacheEntry')
class PrayerTimesCache extends Table {
  @override
  String get tableName => 'prayer_times_cache';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get cityName => text()();
  TextColumn get countryName =>
      text().withDefault(const Constant('Turkey'))();
  TextColumn get dateKey => text()(); // YYYY-MM-DD
  TextColumn get hijriDate => text().withDefault(const Constant(''))();
  TextColumn get fajr => text()();
  TextColumn get sunrise => text()();
  TextColumn get dhuhr => text()();
  TextColumn get asr => text()();
  TextColumn get maghrib => text()();
  TextColumn get isha => text()();
  IntColumn get methodId => integer().withDefault(const Constant(13))();
  DateTimeColumn get cachedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {cityName, dateKey},
      ];
}

/// 3) OpenStreetMap Overpass API yakındaki camiler 24 saatlik önbelleği.
@DataClassName('NearbyMosqueCacheEntry')
class NearbyMosquesCache extends Table {
  @override
  String get tableName => 'nearby_mosques_cache';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get osmId => text().unique()();
  TextColumn get name => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get address => text().nullable()();
  RealColumn get distanceMeters => real().withDefault(const Constant(0))();
  RealColumn get queryLat => real()();
  RealColumn get queryLng => real()();
  DateTimeColumn get cachedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 4) Günlük ayet, hadis, ilham verici söz ve Kıssadan Öğren hikâye önbelleği.
@DataClassName('DailyContentEntry')
class DailyContents extends Table {
  @override
  String get tableName => 'daily_contents';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get contentId => text().unique()();
  TextColumn get type => text()(); // ayet | hadis | soz | kissa
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get sourceRef => text()();
  TextColumn get contentDate => text()(); // YYYY-MM-DD
  DateTimeColumn get cachedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 5) Kullanıcının çevrimdışı favori arşivi (ayet, hadis, kıssa, hazır mesaj).
@DataClassName('FavoriteEntry')
class Favorites extends Table {
  @override
  String get tableName => 'favorites';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get itemId => text()();
  TextColumn get itemType => text()(); // ayet | hadis | soz | kissa | mesaj
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get sourceRef => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {itemId, itemType},
      ];
}

/// 6) Genel (hassas olmayan) kullanıcı tercih ve uygulama ayarları.
@DataClassName('UserPreferenceEntry')
class UserPreferences extends Table {
  @override
  String get tableName => 'user_preferences';

  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Kıssadan Öğren yerel SQLite (Drift) veritabanı — Göç sürümü 1.
@DriftDatabase(
  tables: [
    TasbihSessions,
    PrayerTimesCache,
    NearbyMosquesCache,
    DailyContents,
    Favorites,
    UserPreferences,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
      );

  /// Veritabanında oluşturulan tüm kullanıcı tablolarının adlarını döndürür.
  Future<List<String>> listUserTableNames() async {
    final List<QueryRow> rows = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' ORDER BY name ASC",
    ).get();
    return rows.map((row) => row.read<String>('name')).toList();
  }

  /// Genel tercih kaydı ekler veya günceller.
  Future<void> upsertPreference(String key, String value) async {
    await into(userPreferences).insertOnConflictUpdate(
      UserPreferencesCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Genel tercih değerini okur.
  Future<String?> getPreference(String key) async {
    final UserPreferenceEntry? row = await (select(userPreferences)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  /// Yeni zikir oturumu ekler.
  Future<int> insertTasbihSession(TasbihSessionsCompanion entry) {
    return into(tasbihSessions).insert(entry);
  }

  /// Tüm zikir oturumlarını döndürür.
  Future<List<TasbihSession>> getAllTasbihSessions() {
    return (select(tasbihSessions)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// Aktif zikir oturumunu döndürür (yoksa ilk kaydı).
  Future<TasbihSession?> getActiveTasbihSession() async {
    final TasbihSession? active = await (select(tasbihSessions)
          ..where((t) => t.isActive.equals(true))
          ..limit(1))
        .getSingleOrNull();
    if (active != null) return active;
    final List<TasbihSession> all = await getAllTasbihSessions();
    return all.isEmpty ? null : all.first;
  }

  /// Belirli bir zikir oturumunu aktif yapar (diğerlerini pasifler).
  Future<void> setActiveTasbihSession(int id) async {
    await transaction(() async {
      await update(tasbihSessions).write(
        const TasbihSessionsCompanion(isActive: Value(false)),
      );
      await (update(tasbihSessions)..where((t) => t.id.equals(id))).write(
        TasbihSessionsCompanion(
          isActive: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  /// Zikir oturumu alanlarını günceller.
  Future<int> updateTasbihSessionById(
    int id,
    TasbihSessionsCompanion companion,
  ) {
    return (update(tasbihSessions)..where((t) => t.id.equals(id)))
        .write(companion);
  }

  /// Zikir oturumunu siler.
  Future<int> deleteTasbihSessionById(int id) {
    return (delete(tasbihSessions)..where((t) => t.id.equals(id))).go();
  }

  /// Namaz vakti önbellek satırı ekler/günceller.
  Future<int> upsertPrayerTime(PrayerTimesCacheCompanion entry) {
    return into(prayerTimesCache).insertOnConflictUpdate(entry);
  }

  /// 30 günlük namaz vakti önbelleğini tek işlemde toplu kaydeder.
  Future<void> upsertPrayerTimesBatch(
    List<PrayerTimesCacheCompanion> entries,
  ) async {
    if (entries.isEmpty) return;
    await batch((Batch b) {
      b.insertAllOnConflictUpdate(prayerTimesCache, entries);
    });
  }

  /// Şehir ve tarih anahtarına (`YYYY-MM-DD`) göre namaz vaktini okur.
  Future<PrayerTimeCacheEntry?> getPrayerTimeForCityAndDate(
    String cityName,
    String dateKey,
  ) {
    return (select(prayerTimesCache)
          ..where(
            (t) => t.cityName.equals(cityName) & t.dateKey.equals(dateKey),
          )
          ..limit(1))
        .getSingleOrNull();
  }

  /// Belirli şehrin verilen tarihten itibaren önbellekteki günlerini sırayla döndürür.
  Future<List<PrayerTimeCacheEntry>> getPrayerTimesForCityFromDate(
    String cityName,
    String fromDateKey, {
    int limit = 30,
  }) {
    return (select(prayerTimesCache)
          ..where(
            (t) =>
                t.cityName.equals(cityName) &
                t.dateKey.isBiggerOrEqualValue(fromDateKey),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.dateKey)])
          ..limit(limit))
        .get();
  }

  /// Verilen tarihten eski namaz vakti önbellek satırlarını temizler.
  Future<int> deletePrayerTimesBefore(String cutoffDateKey) {
    return (delete(prayerTimesCache)
          ..where((t) => t.dateKey.isSmallerThanValue(cutoffDateKey)))
        .go();
  }

  /// Yakındaki cami önbellek satırı ekler/günceller.
  Future<int> upsertNearbyMosque(NearbyMosquesCacheCompanion entry) {
    return into(nearbyMosquesCache).insertOnConflictUpdate(entry);
  }

  /// Önbellekteki yakındaki camileri mesafeye göre artan sırada döndürür.
  Future<List<NearbyMosqueCacheEntry>> getCachedNearbyMosques() {
    return (select(nearbyMosquesCache)
          ..orderBy([(t) => OrderingTerm.asc(t.distanceMeters)]))
        .get();
  }

  /// Yakındaki camiler önbelleğini yeni sorgu sonuçlarıyla atomik olarak yeniler.
  Future<void> replaceNearbyMosquesCache(
    List<NearbyMosquesCacheCompanion> entries,
  ) async {
    await transaction(() async {
      await delete(nearbyMosquesCache).go();
      if (entries.isNotEmpty) {
        await batch((Batch b) {
          b.insertAllOnConflictUpdate(nearbyMosquesCache, entries);
        });
      }
    });
  }

  /// Günlük içerik önbellek satırı ekler/günceller.
  Future<int> upsertDailyContent(DailyContentsCompanion entry) {
    return into(dailyContents).insertOnConflictUpdate(entry);
  }

  /// 14 günlük içerik önbelleğini tek işlemde toplu kaydeder.
  Future<void> upsertDailyContentsBatch(
    List<DailyContentsCompanion> entries,
  ) async {
    if (entries.isEmpty) return;
    await batch((Batch b) {
      b.insertAllOnConflictUpdate(dailyContents, entries);
    });
  }

  /// Belirli bir tarih (`YYYY-MM-DD`) için önbellekteki günlük içerikleri getirir.
  Future<List<DailyContentEntry>> getDailyContentsForDate(String dateKey) {
    return (select(dailyContents)
          ..where((t) => t.contentDate.equals(dateKey))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// Tarih aralığındaki (`fromDateKey <= contentDate <= toDateKey`) günlük içerikleri döndürür.
  Future<List<DailyContentEntry>> getDailyContentsInRange(
    String fromDateKey,
    String toDateKey,
  ) {
    return (select(dailyContents)
          ..where(
            (t) =>
                t.contentDate.isBiggerOrEqualValue(fromDateKey) &
                t.contentDate.isSmallerOrEqualValue(toDateKey),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.contentDate),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Önbellekteki tüm günlük içerikleri tarihe göre artan sırada döndürür.
  Future<List<DailyContentEntry>> getAllDailyContents() {
    return (select(dailyContents)
          ..orderBy([
            (t) => OrderingTerm.asc(t.contentDate),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Verilen tarihten eski günlük içerik önbellek kayıtlarını temizler (14 gün politikası).
  Future<int> deleteDailyContentsBefore(String cutoffDateKey) {
    return (delete(dailyContents)
          ..where((t) => t.contentDate.isSmallerThanValue(cutoffDateKey)))
        .go();
  }

  /// Favori ekler/günceller.
  Future<int> upsertFavorite(FavoritesCompanion entry) {
    return into(favorites).insertOnConflictUpdate(entry);
  }

  /// Tüm favorileri en yeniden eskiye döndürür.
  Future<List<FavoriteEntry>> getAllFavorites() {
    return (select(favorites)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  /// Belirli bir öğenin favorilerde olup olmadığını kontrol eder.
  Future<bool> isFavorite(String itemId, String itemType) async {
    final FavoriteEntry? entry = await (select(favorites)
          ..where(
            (t) => t.itemId.equals(itemId) & t.itemType.equals(itemType),
          )
          ..limit(1))
        .getSingleOrNull();
    return entry != null;
  }

  /// Belirli bir favoriyi kalıcı olarak siler.
  Future<int> deleteFavorite(String itemId, String itemType) {
    return (delete(favorites)
          ..where(
            (t) => t.itemId.equals(itemId) & t.itemType.equals(itemType),
          ))
        .go();
  }

  /// KVKK ve kullanıcı gizliliği gereği tüm yerel veritabanı tablolarını atomik olarak temizler.
  Future<void> clearAllLocalData() async {
    await transaction(() async {
      await delete(tasbihSessions).go();
      await delete(prayerTimesCache).go();
      await delete(nearbyMosquesCache).go();
      await delete(dailyContents).go();
      await delete(favorites).go();
      await delete(userPreferences).go();
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final Directory dbFolder = await getApplicationDocumentsDirectory();
    final File file = File(p.join(dbFolder.path, 'kissadan_ogren.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
