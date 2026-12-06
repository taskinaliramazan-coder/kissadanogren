import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/security/secure_prefs.dart';

/// Üyeliksiz tek tuşla yerel ilerleme JSON Dışa/İçe Aktarım Servisi (Bölüm 7):
/// Hatim, Elif-Ba, İyilik Bahçesi, Kaza Namazı/Orucu, Tefekkür Notları ve profil ayarlarını yedekler.
class LocalBackupService {
  const LocalBackupService({
    required AppDatabase database,
    required SecurePrefs securePrefs,
  })  : _db = database,
        _prefs = securePrefs;

  final AppDatabase _db;
  final SecurePrefs _prefs;

  static const List<String> backedUpPrefKeys = <String>[
    'quran_hatim_v1',
    'quran_last_read_v1',
    'goodness_garden_v1',
    'qada_prayer_counts_v1',
    'kissa_learned_v1',
    'kissa_notes_v1',
    'elifba_progress_v1',
    'games_progress_v1',
    'alarm_center_prefs_v1',
  ];

  Future<String> exportBackupJson() async {
    final Map<String, String> prefsMap = <String, String>{};
    for (final String key in backedUpPrefKeys) {
      final String? val = await _db.getPreference(key);
      if (val != null) prefsMap[key] = val;
    }

    final Map<String, Object?> payload = <String, Object?>{
      'app': 'com.kissadanogren.app',
      'backup_schema': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profile': <String, Object?>{
        'display_name': await _prefs.getUserDisplayName(),
        'language': await _prefs.getLanguageCode(),
        'hijri_offset': await _prefs.getHijriOffsetDays(),
      },
      'preferences': prefsMap,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Geçerli bir yedek JSON'unu doğrular ve cihaza geri yükler; geri yüklenen anahtar sayısını döner.
  Future<int> importBackupJson(String rawJson) async {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Geçersiz yedek JSON biçimi.');
    }
    if (decoded['app'] != 'com.kissadanogren.app') {
      throw const FormatException('Bu yedek Kıssadan Öğren uygulamasına ait değil.');
    }

    int restored = 0;
    final Object? profileObj = decoded['profile'];
    if (profileObj is Map<String, dynamic>) {
      if (profileObj['display_name'] is String) {
        await _prefs
            .setUserDisplayName(profileObj['display_name'] as String);
        restored++;
      }
      if (profileObj['language'] is String) {
        await _prefs.setLanguageCode(
          AppLanguage.fromCode(profileObj['language'] as String).code,
        );
        restored++;
      }
      if (profileObj['hijri_offset'] is num) {
        await _prefs
            .setHijriOffsetDays((profileObj['hijri_offset'] as num).toInt());
        restored++;
      }
    }

    final Object? prefsObj = decoded['preferences'];
    if (prefsObj is Map<String, dynamic>) {
      for (final String key in backedUpPrefKeys) {
        final Object? val = prefsObj[key];
        if (val is String && val.isNotEmpty) {
          await _db.upsertPreference(key, val);
          restored++;
        }
      }
    }
    return restored;
  }
}

final localBackupServiceProvider = Provider<LocalBackupService>((ref) {
  return LocalBackupService(
    database: ref.watch(appDatabaseProvider),
    securePrefs: ref.watch(securePrefsProvider),
  );
});
