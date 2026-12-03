import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Uygulama genelinde paylaşılan yerel Drift SQLite veritabanı sağlayıcısı.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
