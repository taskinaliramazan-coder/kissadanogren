// Kıssadan Öğren — Özel Otomatik Kalite, Kaynak & Tasarım Denetim Betiği
// Kullanım:
//   dart run tool/kissadan_denetim.dart
//   dart run tool/kissadan_denetim.dart --skip-flutter   (yalnızca hızlı statik kapılar)

import 'dart:convert';
import 'dart:io';

const String _ansiReset = '\x1B[0m';
const String _ansiRed = '\x1B[31m';
const String _ansiGreen = '\x1B[32m';
const String _ansiYellow = '\x1B[33m';
const String _ansiCyan = '\x1B[36m';
const String _ansiBold = '\x1B[1m';

final bool _useColor = stdout.supportsAnsiEscapes;

String _c(String code, String text) => _useColor ? '$code$text$_ansiReset' : text;

class _GateResult {
  const _GateResult({
    required this.name,
    required this.passed,
    required this.summary,
    required this.elapsedMs,
    this.errors = const <String>[],
    this.warnings = const <String>[],
  });

  final String name;
  final bool passed;
  final String summary;
  final int elapsedMs;
  final List<String> errors;
  final List<String> warnings;
}

Future<void> main(List<String> args) async {
  final bool skipFlutter = args.contains('--skip-flutter');
  final Stopwatch totalSw = Stopwatch()..start();

  stdout.writeln(
    _c(
      '$_ansiBold$_ansiCyan',
      '=== KISSADAN OGREN · OTOMATIK KALITE & DOGRULUK DENETIMI ===',
    ),
  );
  stdout.writeln('');

  final List<_GateResult> results = <_GateResult>[
    _runGate1SourcesAndJson(),
    _runGate2DesignLock(),
    _runGate3L10nParity(),
    _runGate4ZeroAiAndSecurity(),
    _runGate5AdsSdkAndLocks(),
  ];

  if (!skipFlutter) {
    final String flutterBin = _resolveFlutterExecutable();
    results.add(await _runGate6AnalyzeAndTests(flutterBin));
  } else {
    results.add(
      const _GateResult(
        name: '6. Test & Analiz',
        passed: true,
        summary: 'ATLANDI (--skip-flutter)',
        elapsedMs: 0,
      ),
    );
  }

  totalSw.stop();
  _printDetails(results);
  _printSummaryTable(results, totalSw.elapsedMilliseconds);

  final bool allPassed = results.every((_GateResult r) => r.passed);
  exitCode = allPassed ? 0 : 1;
}

// ---------------------------------------------------------------------------
// Kapı 1: Kaynak & İçerik Doğruluk Denetimi (JSON + source + mükerrer id)
// ---------------------------------------------------------------------------
_GateResult _runGate1SourcesAndJson() {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];
  final List<String> warnings = <String>[];
  int jsonFileCount = 0;
  int sourcedRecordCount = 0;

  final List<File> jsonFiles = <File>[];
  final Directory assetsDataDir = Directory('assets/data');
  if (assetsDataDir.existsSync()) {
    for (final FileSystemEntity e in assetsDataDir.listSync(recursive: true)) {
      if (e is File && e.path.toLowerCase().endsWith('.json')) {
        jsonFiles.add(e);
      }
    }
  } else {
    errors.add('assets/data klasörü bulunamadı.');
  }

  final File docsSocialFeed = File('docs/data/social_feed.json');
  if (docsSocialFeed.existsSync()) {
    jsonFiles.add(docsSocialFeed);
  } else {
    errors.add('docs/data/social_feed.json bulunamadı.');
  }

  jsonFiles.sort((File a, File b) => a.path.compareTo(b.path));

  String pickStr(Object? val) {
    if (val is String) return val.trim();
    if (val is Map) {
      final Object? tr = val['tr'];
      if (tr is String && tr.trim().isNotEmpty) return tr.trim();
      for (final Object? v in val.values) {
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
    }
    return '';
  }

  void checkCollection({
    required String relPath,
    required Object? rawList,
    required String fieldName,
    required List<String> requiredFields,
    bool requireSource = true,
    bool requireUniqueId = true,
    String sourceAltField = '',
    bool allowEmpty = false,
  }) {
    if (rawList is! List<dynamic>) {
      errors.add('$relPath: "$fieldName" listesi eksik veya geçersiz.');
      return;
    }
    if (rawList.isEmpty && !allowEmpty) {
      errors.add('$relPath: "$fieldName" listesi boş olamaz.');
      return;
    }
    final Set<String> seenIds = <String>{};
    for (int i = 0; i < rawList.length; i++) {
      final Object? item = rawList[i];
      if (item is! Map<String, dynamic>) {
        errors.add('$relPath:$fieldName[$i]: nesne (Map) bekleniyor.');
        continue;
      }
      final String id = (item['id'] ?? '').toString().trim();
      final String label = id.isEmpty ? '$fieldName[$i]' : '$fieldName($id)';

      if (requireUniqueId) {
        if (id.isEmpty) {
          errors.add('$relPath:$label: zorunlu "id" alanı boş.');
        } else if (!seenIds.add(id)) {
          errors.add('$relPath:$label: mükerrer "id" tespit edildi ("$id").');
        }
      }

      for (final String req in requiredFields) {
        final Object? v = item[req];
        final bool ok = v is num ||
            v is bool ||
            (v is List && v.isNotEmpty) ||
            pickStr(v).isNotEmpty;
        if (!ok) {
          errors.add('$relPath:$label: zorunlu "$req" alanı eksik veya boş.');
        }
      }

      if (requireSource) {
        String src = pickStr(item['source']);
        if (src.isEmpty && sourceAltField.isNotEmpty) {
          src = pickStr(item[sourceAltField]);
        }
        if (src.isEmpty) {
          errors.add('$relPath:$label: zorunlu "source" (kaynak) alanı boş!');
        } else {
          sourcedRecordCount++;
        }
      }
    }
  }

  const Set<String> allowedSocialHosts = <String>{
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
    'instagram.com',
    'www.instagram.com',
  };

  for (final File file in jsonFiles) {
    final String rel = file.path.replaceAll('\\', '/');
    jsonFileCount++;
    Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } catch (e) {
      errors.add('$rel: geçersiz JSON sözdizimi ($e).');
      continue;
    }
    if (decoded is! Map<String, dynamic>) continue;

    // 1) İlim Kütüphanesi modülleri (%100 zorunlu source + benzersiz id)
    if (rel == 'assets/data/library/yerli_rehber.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['items'],
        fieldName: 'items',
        requiredFields: const <String>[
          'id',
          'brandName',
          'category',
          'cityOrOrigin',
          'summary',
          'websiteOrSource',
          'badge',
        ],
        sourceAltField: 'websiteOrSource',
      );
    } else if (rel == 'assets/data/library/akademi.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['modules'],
        fieldName: 'modules',
        requiredFields: const <String>['id', 'title', 'source', 'cards', 'quiz'],
      );
      final List<dynamic> mods =
          decoded['modules'] as List<dynamic>? ?? const <dynamic>[];
      for (final Object? mod in mods) {
        if (mod is! Map<String, dynamic>) continue;
        final String mid = (mod['id'] ?? '?').toString();
        checkCollection(
          relPath: '$rel#$mid',
          rawList: mod['cards'],
          fieldName: 'cards',
          requiredFields: const <String>['title', 'body', 'source'],
          requireUniqueId: false,
        );
        checkCollection(
          relPath: '$rel#$mid',
          rawList: mod['quiz'],
          fieldName: 'quiz',
          requiredFields: const <String>[
            'question',
            'options',
            'correct_index',
            'source',
          ],
          requireUniqueId: false,
        );
      }
    } else if (rel == 'assets/data/library/klasik_kitaplar.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['books'],
        fieldName: 'books',
        requiredFields: const <String>[
          'id',
          'title',
          'author',
          'summary',
          'source',
          'chapters',
        ],
      );
      final List<dynamic> books =
          decoded['books'] as List<dynamic>? ?? const <dynamic>[];
      for (final Object? b in books) {
        if (b is! Map<String, dynamic>) continue;
        final String bid = (b['id'] ?? '?').toString();
        checkCollection(
          relPath: '$rel#$bid',
          rawList: b['chapters'],
          fieldName: 'chapters',
          requiredFields: const <String>['id', 'title', 'body', 'source'],
        );
      }
    } else if (rel == 'assets/data/library/tarihte_bugun.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['items'],
        fieldName: 'items',
        requiredFields: const <String>[
          'id',
          'month',
          'day',
          'title',
          'summary',
          'body',
          'source',
        ],
      );
    } else if (rel == 'assets/data/library/zammi_sureler.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['items'],
        fieldName: 'items',
        requiredFields: const <String>[
          'id',
          'title',
          'surah_no',
          'arabic',
          'reading',
          'body',
          'source',
        ],
      );
    } else if (rel.startsWith('assets/data/library/')) {
      checkCollection(
        relPath: rel,
        rawList: decoded['items'],
        fieldName: 'items',
        requiredFields: const <String>['id', 'title', 'body', 'source'],
      );
    }

    // 2) Oyun modülleri (%100 zorunlu source + benzersiz id)
    if (rel == 'assets/data/games/kelam_kavram_cards.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['cards'],
        fieldName: 'cards',
        requiredFields: const <String>[
          'id',
          'category',
          'word',
          'forbidden',
          'source',
        ],
      );
      final List<dynamic> cards =
          decoded['cards'] as List<dynamic>? ?? const <dynamic>[];
      final Set<String> seenWords = <String>{};
      for (final Object? c in cards) {
        if (c is! Map<String, dynamic>) continue;
        final String cid = (c['id'] ?? '?').toString();
        final String word = (c['word'] ?? '').toString().trim();
        final List<dynamic> forb =
            c['forbidden'] as List<dynamic>? ?? const <dynamic>[];
        if (forb.length != 5) {
          errors.add('$rel($cid): tam 5 yasaklı kelime olmalı (${forb.length}).');
        }
        if (word.isNotEmpty && !seenWords.add(word.toLowerCase())) {
          errors.add('$rel($cid): mükerrer kavram kelimesi ("$word").');
        }
      }
    } else if (rel == 'assets/data/games/tarih_atlasi_events.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['events'],
        fieldName: 'events',
        requiredFields: const <String>[
          'id',
          'year',
          'era',
          'title',
          'summary',
          'source',
        ],
      );
      checkCollection(
        relPath: rel,
        rawList: decoded['chapters'],
        fieldName: 'chapters',
        requiredFields: const <String>['id', 'title', 'source', 'questions'],
      );
      final List<dynamic> chapters =
          decoded['chapters'] as List<dynamic>? ?? const <dynamic>[];
      for (final Object? ch in chapters) {
        if (ch is! Map<String, dynamic>) continue;
        final String chId = (ch['id'] ?? '?').toString();
        checkCollection(
          relPath: '$rel#$chId',
          rawList: ch['questions'],
          fieldName: 'questions',
          requiredFields: const <String>[
            'question',
            'options',
            'correct_index',
            'source',
          ],
          requireUniqueId: false,
        );
      }
    } else if (rel == 'assets/data/games/minik_masallar.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['stories'],
        fieldName: 'stories',
        requiredFields: const <String>[
          'id',
          'title',
          'moral',
          'story_text',
          'source',
          'questions',
        ],
      );
      final List<dynamic> stories =
          decoded['stories'] as List<dynamic>? ?? const <dynamic>[];
      for (final Object? s in stories) {
        if (s is! Map<String, dynamic>) continue;
        final String sid = (s['id'] ?? '?').toString();
        checkCollection(
          relPath: '$rel#$sid',
          rawList: s['questions'],
          fieldName: 'questions',
          requiredFields: const <String>[
            'question',
            'options',
            'correct_index',
          ],
          requireSource: false,
          requireUniqueId: false,
        );
      }
    } else if (rel == 'assets/data/games/ilim_meclisi_questions.json' ||
        rel == 'assets/data/games/menzil_hikmet_questions.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['questions'],
        fieldName: 'questions',
        requiredFields: const <String>[
          'id',
          'category',
          'question',
          'options',
          'correct_index',
          'explanation',
          'source',
        ],
      );
    } else if (rel == 'assets/data/kissalar.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['stories'],
        fieldName: 'stories',
        requiredFields: const <String>['id', 'category'],
        sourceAltField: 'source_ref',
      );
    } else if (rel == 'assets/data/islamic_taboo_cards.json') {
      checkCollection(
        relPath: rel,
        rawList: decoded['cards'],
        fieldName: 'cards',
        requiredFields: const <String>['id', 'category', 'word', 'forbidden'],
        requireSource: false,
      );
    } else if (rel.endsWith('/social_feed.json')) {
      checkCollection(
        relPath: rel,
        rawList: decoded['items'],
        fieldName: 'items',
        requiredFields: const <String>[
          'id',
          'platform',
          'title',
          'url',
          'published_at',
          'source',
        ],
        allowEmpty: true,
      );
      final List<dynamic> items =
          decoded['items'] as List<dynamic>? ?? const <dynamic>[];
      for (final Object? it in items) {
        if (it is! Map<String, dynamic>) continue;
        final String rawUrl = (it['url'] ?? '').toString().trim();
        final Uri? uri = Uri.tryParse(rawUrl);
        if (uri == null ||
            uri.scheme.toLowerCase() != 'https' ||
            !allowedSocialHosts.contains(uri.host.toLowerCase())) {
          errors.add('$rel(${it['id']}): izin dışı sosyal URL ("$rawUrl").');
        }
      }
    } else if (rel == 'assets/data/daily_feed.json') {
      for (final String f in const <String>['ayetler', 'hadisler', 'dualar']) {
        checkCollection(
          relPath: rel,
          rawList: decoded[f],
          fieldName: f,
          requiredFields: const <String>['id', 'title', 'body'],
          sourceAltField: 'source_ref',
        );
      }
    } else if (rel == 'assets/data/manifest.json') {
      final Object? filesObj = decoded['files'];
      if (filesObj is Map<String, dynamic>) {
        for (final MapEntry<String, dynamic> entry in filesObj.entries) {
          final Object? meta = entry.value;
          if (meta is! Map<String, dynamic>) continue;
          final String subPath =
              (meta['path'] ?? '${entry.key}.json').toString().trim();
          final File target = File('assets/data/$subPath');
          if (!target.existsSync()) {
            errors.add(
              'manifest.json: "${entry.key}" -> assets/data/$subPath bulunamadı.',
            );
          }
        }
      }
    }
  }

  // Tüm yeni Faz 3 SVG dosyaları kontrolü
  const List<String> requiredSvgs = <String>[
    'assets/icons/nav_games.svg',
    'assets/icons/game_menzil.svg',
    'assets/icons/game_kelam.svg',
    'assets/icons/game_atlas.svg',
    'assets/icons/game_meclis.svg',
    'assets/icons/game_cinar.svg',
    'assets/icons/library_hub.svg',
    'assets/icons/lib_siyer.svg',
    'assets/icons/lib_hadis.svg',
    'assets/icons/lib_sahabe.svg',
    'assets/icons/lib_kavram.svg',
    'assets/icons/lib_ilmihal.svg',
    'assets/icons/lib_books.svg',
    'assets/icons/notes.svg',
  ];
  for (final String p in requiredSvgs) {
    if (!File(p).existsSync()) {
      errors.add('Eksik özel SVG ikonu: $p');
    }
  }

  // Minimum içerik hacmi + başlık tekilliği (sıfır mükerrer) kapısı
  void checkMinCountAndUniqueTitles({
    required String path,
    required String field,
    required int minCount,
    int? exactCount,
    String titleKey = 'title',
  }) {
    final File f = File(path);
    if (!f.existsSync()) {
      errors.add('Minimum içerik kapısı: $path bulunamadı.');
      return;
    }
    try {
      final Object? d = jsonDecode(f.readAsStringSync());
      if (d is! Map<String, dynamic>) return;
      final List<dynamic> list = d[field] as List<dynamic>? ?? const <dynamic>[];
      if (exactCount != null && list.length != exactCount) {
        errors.add('$path[$field]: tam $exactCount kayıt olmalı (${list.length}).');
      } else if (list.length < minCount) {
        errors.add('$path[$field]: en az $minCount kayıt olmalı (${list.length}).');
      }
      final Set<String> seenTitles = <String>{};
      for (final Object? item in list) {
        if (item is! Map<String, dynamic>) continue;
        final String rawTitle = (item[titleKey] ?? '').toString().trim();
        if (rawTitle.isEmpty) continue;
        final String norm = rawTitle.toLowerCase();
        if (!seenTitles.add(norm)) {
          errors.add('$path[$field]: mükerrer başlık/metin ("$rawTitle").');
        }
      }
    } catch (e) {
      errors.add('$path minimum içerik kontrol hatası: $e');
    }
  }

  checkMinCountAndUniqueTitles(
    path: 'assets/data/kissalar.json',
    field: 'stories',
    minCount: 40,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/siyer.json',
    field: 'items',
    minCount: 40,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/hadis_40.json',
    field: 'items',
    minCount: 40,
    exactCount: 40,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/sahabe_alimler.json',
    field: 'items',
    minCount: 35,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/kavramlar.json',
    field: 'items',
    minCount: 100,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/ilmihal.json',
    field: 'items',
    minCount: 35,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/akademi.json',
    field: 'modules',
    minCount: 18,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/tarihte_bugun.json',
    field: 'items',
    minCount: 60,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/zammi_sureler.json',
    field: 'items',
    minCount: 12,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/yerli_rehber.json',
    field: 'items',
    minCount: 50,
    titleKey: 'brandName',
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/games/minik_masallar.json',
    field: 'stories',
    minCount: 24,
  );
  checkMinCountAndUniqueTitles(
    path: 'assets/data/library/klasik_kitaplar.json',
    field: 'books',
    minCount: 6,
  );

  // daily_feed.json toplam >= 120 (ayet + hadis + dua) kontrolü
  final File dailyFile = File('assets/data/daily_feed.json');
  if (dailyFile.existsSync()) {
    try {
      final Map<String, dynamic> df =
          jsonDecode(dailyFile.readAsStringSync()) as Map<String, dynamic>;
      final int ayetC = (df['ayetler'] as List<dynamic>? ?? const <dynamic>[]).length;
      final int hadisC = (df['hadisler'] as List<dynamic>? ?? const <dynamic>[]).length;
      final int duaC = (df['dualar'] as List<dynamic>? ?? const <dynamic>[]).length;
      if (ayetC + hadisC + duaC < 120) {
        errors.add(
          'assets/data/daily_feed.json: toplam en az 120 kayıt olmalı (${ayetC + hadisC + duaC}).',
        );
      }
    } catch (_) {}
  }

  // Cuma & Özel Gün mesajları >= 100 ve benzersiz id kontrolü
  final File fridayFile = File(
    'lib/features/friday_messages/friday_messages_data.dart',
  );
  if (!fridayFile.existsSync()) {
    errors.add('lib/features/friday_messages/friday_messages_data.dart bulunamadı.');
  } else {
    final String fSrc = fridayFile.readAsStringSync();
    final List<RegExpMatch> fMatches =
        RegExp(r"_msg\(\s*id:\s*'([^']+)'").allMatches(fSrc).toList();
    if (fMatches.length < 100) {
      errors.add(
        'friday_messages_data.dart: en az 100 Cuma ve Özel Gün mesajı olmalı (${fMatches.length}).',
      );
    }
    final Set<String> seenFridayIds = <String>{};
    for (final RegExpMatch fm in fMatches) {
      final String id = fm.group(1) ?? '';
      if (!seenFridayIds.add(id)) {
        errors.add('friday_messages_data.dart: mükerrer mesaj kimliği "$id".');
      }
    }
  }

  sw.stop();
  return _GateResult(
    name: '1. Kaynak & JSON Dogruluk',
    passed: errors.isEmpty,
    summary: errors.isEmpty
        ? '$jsonFileCount JSON · $sourcedRecordCount kaynakli kayit OK'
        : '${errors.length} ihlal ($jsonFileCount JSON)',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
    warnings: warnings,
  );
}

// ---------------------------------------------------------------------------
// Kapı 2: Tasarım Kilidi Denetimi (Serif font, parlak çerçeve, yasaklı ikon)
// ---------------------------------------------------------------------------
_GateResult _runGate2DesignLock() {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];
  final Directory libDir = Directory('lib');
  int dartFileCount = 0;

  final List<({String label, RegExp pattern})> rules =
      <({String label, RegExp pattern})>[
    (
      label: 'Yasaklı tırnaklı (serif) font',
      pattern: RegExp(
        r'''['"](Newsreader|Fraunces|Lora|Amiri|Georgia|Times New Roman|serif)['"]''',
        caseSensitive: false,
      ),
    ),
    (
      label: 'Yasaklı standart oyun/AI ikonu',
      pattern: RegExp(
        r'\bIcons\.(sports_esports|sports_esports_outlined|sports_esports_rounded|gamepad|gamepad_outlined|gamepad_rounded|auto_awesome|auto_awesome_outlined|tune_rounded)\b',
      ),
    ),
    (
      label: 'Eski parlak mavi/neon/altın renk kodu',
      pattern: RegExp(
        r'Color\(0xFF(00BFFF|3B82F6|2196F3|00E5FF|00FF00|FFD700|FFC107)\)',
        caseSensitive: false,
      ),
    ),
    (
      label: 'Deprecated .withOpacity() kullanımı',
      pattern: RegExp(r'\.withOpacity\('),
    ),
    (
      label: 'Doğrudan print() çağrısı',
      pattern: RegExp(r'(^|[^.\w])print\('),
    ),
    (
      label: 'Parlak 1px renkli Border.all',
      pattern: RegExp(
        r'Border\.all\([^)]*Colors\.(blue|cyan|lightBlue|amber|yellow|lime|purple|pink)\b',
      ),
    ),
  ];

  if (libDir.existsSync()) {
    for (final FileSystemEntity e in libDir.listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      if (e.path.endsWith('.g.dart') || e.path.endsWith('.freezed.dart')) {
        continue;
      }
      dartFileCount++;
      final String rel = e.path.replaceAll('\\', '/');
      final List<String> lines = e.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String trimmed = lines[i].trim();
        if (trimmed.startsWith('//') ||
            trimmed.startsWith('/*') ||
            trimmed.startsWith('*')) {
          continue;
        }
        // Satır içi `//` yorumunu çıkar
        final String codeOnly = _stripInlineComment(lines[i]);
        for (final rule in rules) {
          if (rule.pattern.hasMatch(codeOnly)) {
            errors.add('$rel:${i + 1}: ${rule.label} -> ${trimmed.trim()}');
          }
        }
      }
    }
  } else {
    errors.add('lib/ klasörü bulunamadı.');
  }

  // nav_games.svg içinde gamepad olmamalı (Selçuklu yıldızı kilidi)
  final File navGamesSvg = File('assets/icons/nav_games.svg');
  if (navGamesSvg.existsSync()) {
    final String svg = navGamesSvg.readAsStringSync().toLowerCase();
    if (svg.contains('gamepad') || svg.contains('joystick')) {
      errors.add('assets/icons/nav_games.svg: yasaklı gamepad motifi tespit edildi.');
    }
  }

  // 3D şeffaf WebP varlık kilidi (7 zeytin ağacı + 5 erkek + 5 kadın namaz pozu = 17 WebP)
  final List<String> requiredWebps = <String>[
    for (int i = 1; i <= 7; i++) 'assets/images/garden/stage_$i.webp',
    for (int i = 1; i <= 5; i++) 'assets/images/namaz/erkek/pose_$i.webp',
    for (int i = 1; i <= 5; i++) 'assets/images/namaz/kadin/pose_$i.webp',
  ];
  int okWebp = 0;
  for (final String path in requiredWebps) {
    final File wf = File(path);
    if (!wf.existsSync() || wf.lengthSync() < 512) {
      errors.add('$path: eksik veya bozuk 3D WebP dosyası.');
      continue;
    }
    final RandomAccessFile raf = wf.openSync();
    late final List<int> hdr;
    try {
      hdr = raf.readSync(12);
    } finally {
      raf.closeSync();
    }
    final bool isRiffWebp = hdr.length == 12 &&
        hdr[0] == 0x52 &&
        hdr[1] == 0x49 &&
        hdr[2] == 0x46 &&
        hdr[3] == 0x46 &&
        hdr[8] == 0x57 &&
        hdr[9] == 0x45 &&
        hdr[10] == 0x42 &&
        hdr[11] == 0x50;
    if (!isRiffWebp) {
      errors.add('$path: geçerli RIFF/WEBP başlığı yok.');
    } else {
      okWebp++;
    }
  }

  // Opsiyonel Pillow köşe şeffaflık doğrulaması (alpha == 0)
  if (okWebp == requiredWebps.length) {
    try {
      final ProcessResult py = Process.runSync(
        'python',
        <String>[
          '-c',
          'from PIL import Image; import sys; '
              'bad=[p for p in sys.argv[1:] if any(Image.open(p).convert("RGBA").getpixel(c)[3]!=0 '
              'for c in ((0,0),(Image.open(p).width-1,0),(0,Image.open(p).height-1),(Image.open(p).width-1,Image.open(p).height-1)))]; '
              'print(",".join(bad)); sys.exit(1 if bad else 0)',
          ...requiredWebps,
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      if (py.exitCode != 0 && py.stdout.toString().trim().isNotEmpty) {
        errors.add('Şeffaf olmayan köşe (alpha!=0): ${py.stdout.toString().trim()}');
      }
    } catch (_) {
      // Python/Pillow yoksa RIFF/WEBP kontrolüyle devam edilir.
    }
  }

  // 74 optimize Görsel Sistem WebP varlık kilidi (45 ikon + 4 yüzey + 12 oyun kartı/çark + 4 desen + 9 paylaşım arka planı)
  const List<String> requiredVisualKitWebps = <String>[
    // 45 şeffaf 256×256 premium ikon
    'assets/icons/premium/nav_vakit.webp',
    'assets/icons/premium/nav_kesfet.webp',
    'assets/icons/premium/nav_kible.webp',
    'assets/icons/premium/nav_oyunlar.webp',
    'assets/icons/premium/nav_ibadet.webp',
    'assets/icons/premium/ic_notlar.webp',
    'assets/icons/premium/ic_bildirim.webp',
    'assets/icons/premium/ic_ayarlar.webp',
    'assets/icons/premium/ic_kaydedilenler.webp',
    'assets/icons/premium/ic_kuran.webp',
    'assets/icons/premium/ic_tesbih.webp',
    'assets/icons/premium/ic_camiler.webp',
    'assets/icons/premium/ic_imsakiye.webp',
    'assets/icons/premium/ic_namaz.webp',
    'assets/icons/premium/ic_kaza.webp',
    'assets/icons/premium/ic_zekat.webp',
    'assets/icons/premium/ic_iyilik_bahcesi.webp',
    'assets/icons/premium/ic_cuma_kartlari.webp',
    'assets/icons/premium/ic_kissalar.webp',
    'assets/icons/premium/ic_siyer.webp',
    'assets/icons/premium/ic_klasik_kitaplar.webp',
    'assets/icons/premium/ic_sahabe_alimler.webp',
    'assets/icons/premium/ic_ilim_meclisi.webp',
    'assets/icons/premium/ic_ilmihal.webp',
    'assets/icons/premium/ic_usturlap_atlas.webp',
    'assets/icons/premium/ic_tabu_kavram.webp',
    'assets/icons/premium/ic_yerli_rehber.webp',
    'assets/icons/premium/ic_akademi_test.webp',
    'assets/icons/premium/ic_dinimi_ogreniyorum.webp',
    'assets/icons/premium/ic_tefekkur_hal.webp',
    'assets/icons/premium/ic_tarihte_bugun.webp',
    'assets/icons/premium/ic_sesli_tilavet.webp',
    'assets/icons/premium/ic_minik_cinarlar.webp',
    'assets/icons/premium/ic_basari_rozet.webp',
    'assets/icons/premium/ic_paylas.webp',
    'assets/icons/premium/ic_sozluk_arama.webp',
    'assets/icons/premium/ic_mekan_sebil.webp',
    'assets/icons/premium/ic_mekan_medrese.webp',
    'assets/icons/premium/ic_mekan_kervansaray.webp',
    'assets/icons/premium/ic_mekan_sifahane.webp',
    'assets/icons/premium/ic_mekan_kutuphane.webp',
    'assets/icons/premium/ic_mekan_carsi.webp',
    'assets/icons/premium/ic_ilim_kalkani.webp',
    'assets/icons/premium/ic_vakif_muhru.webp',
    'assets/icons/premium/ic_hayir_fidan.webp',
    // 4 takvim/bento yüzeyi
    'assets/surfaces/surface_liquid_glass.webp',
    'assets/surfaces/surface_selcuklu_dark.webp',
    'assets/surfaces/surface_classic_paper.webp',
    'assets/surfaces/surface_night_serenity.webp',
    // 12 oyun/bilgi kartı + zarsız usturlap çarkı
    'assets/game_cards/card_tabu_front.webp',
    'assets/game_cards/card_meclis_question.webp',
    'assets/game_cards/card_kissa_hikmet.webp',
    'assets/game_cards/card_atlas_dark.webp',
    'assets/game_cards/card_game_back.webp',
    'assets/game_cards/card_minik_front.webp',
    'assets/game_cards/wheel_usturlap_6.webp',
    'assets/game_cards/card_ilim_kalkani.webp',
    'assets/game_cards/card_vakif_waqf.webp',
    'assets/game_cards/card_ahlak_imtihan.webp',
    'assets/game_cards/card_atlas_light.webp',
    'assets/game_cards/card_minik_story.webp',
    // 4 dikişsiz desen
    'assets/patterns/pattern_selcuklu_dark.webp',
    'assets/patterns/pattern_iznik_light.webp',
    'assets/patterns/pattern_endulus_dark.webp',
    'assets/patterns/pattern_mihrab_light.webp',
    // 9 paylaşım arka planı
    'assets/share_backgrounds/share_bg_cuma_mihrab.webp',
    'assets/share_backgrounds/share_bg_kandil_dark.webp',
    'assets/share_backgrounds/share_bg_bayram_light.webp',
    'assets/share_backgrounds/share_bg_cuma_hat_mihrab.webp',
    'assets/share_backgrounds/share_bg_ramazan_hilal.webp',
    'assets/share_backgrounds/share_bg_tefekkur_light.webp',
    'assets/share_backgrounds/share_bg_mukarnas_dark.webp',
    'assets/share_backgrounds/share_bg_ayet_hadis_dark.webp',
    'assets/share_backgrounds/share_bg_sukur_dua_light.webp',
  ];
  for (final String vkPath in requiredVisualKitWebps) {
    final File wf = File(vkPath);
    if (!wf.existsSync() || wf.lengthSync() < 512) {
      errors.add('$vkPath: eksik veya bozuk Görsel Kit WebP varlığı.');
      continue;
    }
    final RandomAccessFile raf = wf.openSync();
    late final List<int> hdr;
    try {
      hdr = raf.readSync(12);
    } finally {
      raf.closeSync();
    }
    final bool isRiffWebp = hdr.length == 12 &&
        hdr[0] == 0x52 &&
        hdr[1] == 0x49 &&
        hdr[2] == 0x46 &&
        hdr[3] == 0x46 &&
        hdr[8] == 0x57 &&
        hdr[9] == 0x45 &&
        hdr[10] == 0x42 &&
        hdr[11] == 0x50;
    if (!isRiffWebp) {
      errors.add('$vkPath: geçerli RIFF/WEBP başlığı yok.');
    } else {
      okWebp++;
    }
  }

  // 4 gerçek namaz sesi kilidi (assets/audio/namaz/)
  final Directory namazAudioDir = Directory('assets/audio/namaz');
  int namazAudioCount = 0;
  if (!namazAudioDir.existsSync()) {
    errors.add('assets/audio/namaz klasörü bulunamadı.');
  } else {
    final List<File> audioFiles = namazAudioDir
        .listSync()
        .whereType<File>()
        .where((File f) {
          final String low = f.path.toLowerCase();
          return (low.endsWith('.mp3') ||
                  low.endsWith('.ogg') ||
                  low.endsWith('.m4a') ||
                  low.endsWith('.wav')) &&
              f.lengthSync() > 1024;
        })
        .toList();
    namazAudioCount = audioFiles.length;
    if (namazAudioCount < 4) {
      errors.add(
        'assets/audio/namaz içinde en az 4 geçerli namaz sesi bulunmalı ($namazAudioCount bulundu).',
      );
    }
  }

  // 4 gerçek Tesbih tık/tını WAV dosyası kilidi (assets/audio/tesbih/)
  const List<String> requiredTesbihWavs = <String>[
    'assets/audio/tesbih/kuka_ahsap.wav',
    'assets/audio/tesbih/kehribar.wav',
    'assets/audio/tesbih/yumusak_tik.wav',
    'assets/audio/tesbih/hedef_tinisi.wav',
  ];
  for (final String wavPath in requiredTesbihWavs) {
    final File f = File(wavPath);
    if (!f.existsSync() || f.lengthSync() < 1024) {
      errors.add('Eksik veya geçersiz Tesbih ses dosyası: $wavPath');
    }
  }

  // 5 Oyun Ses Efekti WAV kilidi (assets/audio/games/)
  const List<String> requiredGameWavs = <String>[
    'assets/audio/games/tabu_dogru.wav',
    'assets/audio/games/tabu_yanlis.wav',
    'assets/audio/games/tabu_pas.wav',
    'assets/audio/games/tabu_sure_bitti.wav',
    'assets/audio/games/usturlap_tik.wav',
  ];
  for (final String wavPath in requiredGameWavs) {
    final File f = File(wavPath);
    if (!f.existsSync() || f.lengthSync() < 1024) {
      errors.add('Eksik veya geçersiz Oyun ses dosyası: $wavPath');
    }
  }

  // Caveat el yazısı imza fontu kilidi (yalnızca Cuma & Özel Gün kartlarında)
  const List<String> requiredCaveatFonts = <String>[
    'assets/fonts/Caveat-400.ttf',
    'assets/fonts/Caveat-600.ttf',
    'assets/fonts/Caveat-700.ttf',
  ];
  for (final String fontPath in requiredCaveatFonts) {
    final File f = File(fontPath);
    if (!f.existsSync() || f.lengthSync() < 8000) {
      errors.add('Eksik veya geçersiz Caveat font dosyası: $fontPath');
    }
  }
  if (libDir.existsSync()) {
    for (final FileSystemEntity e in libDir.listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final String rel = e.path.replaceAll('\\', '/');
      if (rel == 'lib/features/friday_messages/friday_messages_screen.dart') {
        continue;
      }
      if (RegExp(r'''['"]Caveat['"]''').hasMatch(e.readAsStringSync())) {
        errors.add(
          '$rel: Caveat el yazısı fontu yalnızca friday_messages_screen.dart imza satırında kullanılabilir.',
        );
      }
    }
  }

  // %100 Zarsız Menzil & Hikmet kilidi (Usturlap Adım Çarkı zorunlu, zar yasak)
  final File ludoFile = File('lib/features/games/ludo/ludo_game_screen.dart');
  if (!ludoFile.existsSync()) {
    errors.add('lib/features/games/ludo/ludo_game_screen.dart bulunamadı.');
  } else {
    final List<String> ludoLines = ludoFile.readAsLinesSync();
    final RegExp forbiddenDiceRx = RegExp(
      r'(\bdice\b|zar\s+at|\bzar\b)',
      caseSensitive: false,
    );
    bool hasAstrolabe = false;
    for (int i = 0; i < ludoLines.length; i++) {
      final String trimmed = ludoLines[i].trim();
      if (trimmed.startsWith('//') ||
          trimmed.startsWith('/*') ||
          trimmed.startsWith('*')) {
        continue;
      }
      final String codeOnly = _stripInlineComment(ludoLines[i]);
      if (codeOnly.contains('menzil_astrolabe_wheel')) {
        hasAstrolabe = true;
      }
      if (forbiddenDiceRx.hasMatch(codeOnly)) {
        errors.add(
          'ludo_game_screen.dart:${i + 1}: Menzil & Hikmet %100 zarsız olmalıdır -> $trimmed',
        );
      }
    }
    if (!hasAstrolabe) {
      errors.add(
        'ludo_game_screen.dart: menzil_astrolabe_wheel (Usturlap Adım Çarkı) eksik!',
      );
    }
  }

  // Merkezi QuizShuffleEngine kilidi
  final File shuffleEngineFile = File('lib/core/games/quiz_shuffle_engine.dart');
  if (!shuffleEngineFile.existsSync()) {
    errors.add('lib/core/games/quiz_shuffle_engine.dart bulunamadı.');
  } else {
    const List<String> requiredQuizConsumers = <String>[
      'lib/features/games/quiz_tabu/quiz_tabu_hub_screen.dart',
      'lib/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart',
      'lib/features/games/ludo/ludo_game_screen.dart',
      'lib/features/kissa/kissa_library_screen.dart',
      'lib/features/games/cocuk_oyunlari/kids_corner_screen.dart',
      'lib/features/games/tarih_oyunu/history_journey_screen.dart',
    ];
    for (final String p in requiredQuizConsumers) {
      final File cf = File(p);
      if (!cf.existsSync() ||
          !cf.readAsStringSync().contains('quiz_shuffle_engine.dart')) {
        errors.add('$p: merkezi QuizShuffleEngine entegrasyonu eksik!');
      }
    }
  }

  // Gerçek Sürükle-Bırak (ReorderableListView) & Kesintisiz Kur'an Oynatıcı kilidi
  for (final String p in const <String>[
    'lib/features/games/tarih_oyunu/history_journey_screen.dart',
    'lib/features/games/cocuk_oyunlari/kids_corner_screen.dart',
  ]) {
    final File f = File(p);
    if (!f.existsSync() || !f.readAsStringSync().contains('ReorderableListView')) {
      errors.add('$p: gerçek sürükle-bırak (ReorderableListView) eksik!');
    }
  }
  final File kuranCtrlFile = File('lib/features/quran/kuran_audio_controller.dart');
  final File surahReaderFile = File('lib/features/quran/surah_reader_screen.dart');
  if (!kuranCtrlFile.existsSync() ||
      !surahReaderFile.existsSync() ||
      !surahReaderFile.readAsStringSync().contains('kuran_mini_player_bar')) {
    errors.add(
      'Kur\'an kesintisiz oynatıcı (kuran_audio_controller.dart / kuran_mini_player_bar) eksik!',
    );
  }

  // 6 modüler arka plan deseni SVG kilidi (assets/patterns/)
  const List<String> requiredPatterns = <String>[
    'assets/patterns/geometrik_yildiz.svg',
    'assets/patterns/hat_esintisi.svg',
    'assets/patterns/mihrab_kemeri.svg',
    'assets/patterns/iznik_cini.svg',
    'assets/patterns/endulus_elhamra.svg',
    'assets/patterns/sade_isik.svg',
  ];
  for (final String p in requiredPatterns) {
    final File f = File(p);
    if (!f.existsSync() || f.lengthSync() < 80) {
      errors.add('Eksik veya boş arka plan desen SVG dosyası: $p');
    }
  }

  // 5 Tema Paleti + 5 Sekme Tekilleştirme (Anti-Duplication) Kilidi
  final File tokensFile = File('lib/core/theme/app_color_tokens.dart');
  if (!tokensFile.existsSync()) {
    errors.add('lib/core/theme/app_color_tokens.dart bulunamadı.');
  } else {
    final String tSrc = tokensFile.readAsStringSync();
    for (final String palette in const <String>[
      'sageSlate',
      'madinahGreen',
      'qudsSand',
      'nightSapphire',
      'minimalPaper',
    ]) {
      if (!tSrc.contains(palette)) {
        errors.add('AppThemePalette içinde "$palette" eksik.');
      }
    }
  }

  final File gamesHub = File('lib/features/games/games_hub_screen.dart');
  if (gamesHub.existsSync()) {
    final String gSrc = gamesHub.readAsStringSync();
    for (final String forbidden in const <String>[
      'elifba_screen.dart',
      'dinimi_ogreniyorum_screen.dart',
      'namaz_ogren_screen.dart',
    ]) {
      if (gSrc.contains(forbidden)) {
        errors.add(
          'games_hub_screen.dart: sekme tekrarı ihlali ("$forbidden" yalnızca Keşfet/İbadet\'te olmalı).',
        );
      }
    }
  }

  final File exploreHub = File('lib/features/explore/explore_hub_screen.dart');
  if (exploreHub.existsSync()) {
    final String eSrc = exploreHub.readAsStringSync();
    if (eSrc.contains('besmele_defteri_screen.dart')) {
      errors.add(
        'explore_hub_screen.dart: sekme tekrarı ihlali (Besmele Defteri Keşfet\'te tekrarlanamaz).',
      );
    }
  }

  sw.stop();
  return _GateResult(
    name: '2. Tasarim, 3D & Ses',
    passed: errors.isEmpty,
    summary: errors.isEmpty
        ? '$dartFileCount dosya · $okWebp WebP · $namazAudioCount ses'
        : '${errors.length} ihlal ($dartFileCount dosya)',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

String _stripInlineComment(String line) {
  bool inSingle = false;
  bool inDouble = false;
  for (int i = 0; i < line.length - 1; i++) {
    final String ch = line[i];
    if (ch == r'\') {
      i++;
      continue;
    }
    if (!inDouble && ch == "'") {
      inSingle = !inSingle;
    } else if (!inSingle && ch == '"') {
      inDouble = !inDouble;
    } else if (!inSingle && !inDouble && ch == '/' && line[i + 1] == '/') {
      return line.substring(0, i);
    }
  }
  return line;
}

// ---------------------------------------------------------------------------
// Kapı 3: Çoklu Dil (TR / EN / DE / AR) Eşitlik & Boş Çeviri Denetimi
// ---------------------------------------------------------------------------
_GateResult _runGate3L10nParity() {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];
  final File file = File('lib/core/l10n/app_l10n.dart');
  if (!file.existsSync()) {
    sw.stop();
    return _GateResult(
      name: '3. Coklu Dil (TR/EN/DE/AR)',
      passed: false,
      summary: 'app_l10n.dart bulunamadi',
      elapsedMs: sw.elapsedMilliseconds,
      errors: const <String>['lib/core/l10n/app_l10n.dart dosyası bulunamadı.'],
    );
  }

  final String src = file.readAsStringSync();
  const List<String> langs = <String>['tr', 'en', 'de', 'ar'];
  final Map<String, Map<String, String>> parsed =
      <String, Map<String, String>>{};

  for (final String lang in langs) {
    final RegExp header = RegExp(
      "'$lang'\\s*:\\s*(?:const\\s*)?<\\s*String\\s*,\\s*String\\s*>\\s*\\{",
    );
    final RegExpMatch? m = header.firstMatch(src);
    if (m == null) {
      errors.add('app_l10n.dart: "$lang" dil haritası başlığı bulunamadı.');
      continue;
    }
    final String? block = _extractBraceBlock(src, m.end - 1);
    if (block == null) {
      errors.add('app_l10n.dart: "$lang" dil haritası kapanışı bulunamadı.');
      continue;
    }
    final ({Map<String, String> entries, List<String> duplicates}) mapRes =
        _parseDartStringMap(block);
    for (final String dup in mapRes.duplicates) {
      errors.add('app_l10n.dart [$lang]: mükerrer anahtar "$dup".');
    }
    for (final MapEntry<String, String> e in mapRes.entries.entries) {
      if (e.value.trim().isEmpty) {
        errors.add('app_l10n.dart [$lang]: boş çeviri değeri -> "${e.key}".');
      }
    }
    parsed[lang] = mapRes.entries;
  }

  if (parsed.length == langs.length) {
    final Set<String> baseKeys = parsed['tr']!.keys.toSet();
    for (final String lang in const <String>['en', 'de', 'ar']) {
      final Set<String> keys = parsed[lang]!.keys.toSet();
      final List<String> missing = baseKeys.difference(keys).toList()..sort();
      final List<String> extra = keys.difference(baseKeys).toList()..sort();
      for (final String k in missing) {
        errors.add('app_l10n.dart [$lang]: eksik anahtar "$k".');
      }
      for (final String k in extra) {
        errors.add('app_l10n.dart [$lang]: TR\'de olmayan fazla anahtar "$k".');
      }
    }

    // Tüm lib/ içindeki l10n.t('...') çağrılarında ham/eksik anahtar taraması
    final Directory libDir = Directory('lib');
    if (libDir.existsSync()) {
      final RegExp tCallRe = RegExp(r"\bl10n\.t\(\s*'([A-Za-z0-9_]+)'\s*\)");
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final String rel = entity.path.replaceAll('\\', '/');
        final String content = entity.readAsStringSync();
        for (final RegExpMatch match in tCallRe.allMatches(content)) {
          final String usedKey = match.group(1) ?? '';
          if (usedKey.isNotEmpty && !baseKeys.contains(usedKey)) {
            errors.add('$rel: tanımsız ham çeviri anahtarı l10n.t(\'$usedKey\').');
          }
        }
      }
    }
  }

  final int trCount = parsed['tr']?.length ?? 0;
  sw.stop();
  return _GateResult(
    name: '3. Coklu Dil (TR/EN/DE/AR)',
    passed: errors.isEmpty,
    summary: errors.isEmpty
        ? '4 dil x $trCount anahtar esit'
        : '${errors.length} uyumsuzluk (TR=$trCount)',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

String? _extractBraceBlock(String src, int openBraceIdx) {
  int depth = 0;
  bool inSingle = false;
  bool inDouble = false;
  bool inLineComment = false;
  bool inBlockComment = false;

  for (int i = openBraceIdx; i < src.length; i++) {
    final String ch = src[i];
    final String next = i + 1 < src.length ? src[i + 1] : '';

    if (inLineComment) {
      if (ch == '\n') inLineComment = false;
      continue;
    }
    if (inBlockComment) {
      if (ch == '*' && next == '/') {
        inBlockComment = false;
        i++;
      }
      continue;
    }
    if (inSingle) {
      if (ch == r'\') {
        i++;
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      if (ch == r'\') {
        i++;
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }

    if (ch == '/' && next == '/') {
      inLineComment = true;
      i++;
      continue;
    }
    if (ch == '/' && next == '*') {
      inBlockComment = true;
      i++;
      continue;
    }
    if (ch == "'") {
      inSingle = true;
      continue;
    }
    if (ch == '"') {
      inDouble = true;
      continue;
    }
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
      if (depth == 0) {
        return src.substring(openBraceIdx + 1, i);
      }
    }
  }
  return null;
}

({Map<String, String> entries, List<String> duplicates}) _parseDartStringMap(
  String body,
) {
  final Map<String, String> entries = <String, String>{};
  final List<String> duplicates = <String>[];
  int i = 0;

  void skipWsAndComments() {
    while (i < body.length) {
      final String ch = body[i];
      final String next = i + 1 < body.length ? body[i + 1] : '';
      if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n') {
        i++;
      } else if (ch == '/' && next == '/') {
        i += 2;
        while (i < body.length && body[i] != '\n') {
          i++;
        }
      } else if (ch == '/' && next == '*') {
        i += 2;
        while (i + 1 < body.length && !(body[i] == '*' && body[i + 1] == '/')) {
          i++;
        }
        i += 2;
      } else {
        break;
      }
    }
  }

  String? readStringLiteral() {
    skipWsAndComments();
    if (i >= body.length) return null;
    final String quote = body[i];
    if (quote != "'" && quote != '"') return null;
    i++;
    final StringBuffer sb = StringBuffer();
    while (i < body.length) {
      final String ch = body[i];
      if (ch == r'\' && i + 1 < body.length) {
        final String esc = body[i + 1];
        switch (esc) {
          case 'n':
            sb.write('\n');
          case 't':
            sb.write('\t');
          case 'r':
            sb.write('\r');
          default:
            sb.write(esc);
        }
        i += 2;
      } else if (ch == quote) {
        i++;
        return sb.toString();
      } else {
        sb.write(ch);
        i++;
      }
    }
    return sb.toString();
  }

  while (i < body.length) {
    skipWsAndComments();
    if (i >= body.length) break;
    final String? key = readStringLiteral();
    if (key == null) {
      i++;
      continue;
    }
    skipWsAndComments();
    if (i >= body.length || body[i] != ':') continue;
    i++; // ':'

    final StringBuffer valBuf = StringBuffer();
    bool gotAny = false;
    while (true) {
      skipWsAndComments();
      final String? part = readStringLiteral();
      if (part == null) break;
      valBuf.write(part);
      gotAny = true;
    }
    skipWsAndComments();
    if (i < body.length && body[i] == ',') i++;

    if (gotAny) {
      if (entries.containsKey(key)) {
        duplicates.add(key);
      }
      entries[key] = valBuf.toString();
    }
  }

  return (entries: entries, duplicates: duplicates);
}

// ---------------------------------------------------------------------------
// Kapı 4: Sıfır "AI" / Boykot / Gizli Anahtar Güvenlik Denetimi
// ---------------------------------------------------------------------------
_GateResult _runGate4ZeroAiAndSecurity() {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];
  int scannedFiles = 0;

  // 1) Kullanıcıya görünen dil metinlerinde AI / Yapay Zekâ / Klon / TTS yasaktır
  final File l10nFile = File('lib/core/l10n/app_l10n.dart');
  final RegExp forbiddenUiTerm = RegExp(
    r'(yapay\s*zek[aâ]|\btts\b|\bai\b|\bklon\b|\bclone\b|voice\s*clon|artificial\s+intelligence|künstliche\s+intelligenz|الذكاء\s+الاصطناعي)',
    caseSensitive: false,
  );
  if (l10nFile.existsSync()) {
    final String l10nSrc = l10nFile.readAsStringSync();
    for (final String lang in const <String>['tr', 'en', 'de', 'ar']) {
      final RegExp header = RegExp(
        "'$lang'\\s*:\\s*(?:const\\s*)?<\\s*String\\s*,\\s*String\\s*>\\s*\\{",
      );
      final RegExpMatch? m = header.firstMatch(l10nSrc);
      if (m == null) continue;
      final String? block = _extractBraceBlock(l10nSrc, m.end - 1);
      if (block == null) continue;
      final parsed = _parseDartStringMap(block);
      for (final MapEntry<String, String> e in parsed.entries.entries) {
        if (forbiddenUiTerm.hasMatch(e.value)) {
          errors.add('app_l10n [$lang.${e.key}]: yasaklı AI/TTS ifadesi -> "${e.value}"');
        }
      }
    }
  }

  // 2) Boykot / kara liste, ses klonlama API anahtarı, flutter_tts ve gömülü sunucu sırrı taraması
  final RegExp secretRx = RegExp(
    r'(AIza[0-9A-Za-z_-]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ELEVENLABS_API_KEY|xi-api-key|api\.elevenlabs\.io|OPENAI_API_KEY|DEEPGRAM_API_KEY|AZURE_SPEECH_KEY)',
  );
  final RegExp boycottRx = RegExp(r'\b(boykot|boycott|kara\s*liste)\b', caseSensitive: false);
  final RegExp flutterTtsRx = RegExp(r'\bflutter_tts\b|android\.speech\.tts\.TextToSpeech');
  final RegExp uiTextAiRx = RegExp(
    r'''Text\(\s*['"]([^'"]*(yapay\s*zek[aâ]|\bTTS\b|\bAI\b|\bklon\b|\bclone\b)[^'"]*)['"]''',
    caseSensitive: false,
  );

  for (final String dirPath in const <String>['lib', 'assets/data', 'android/app/src']) {
    final Directory dir = Directory(dirPath);
    if (!dir.existsSync()) continue;
    for (final FileSystemEntity e in dir.listSync(recursive: true)) {
      if (e is! File) continue;
      final String low = e.path.toLowerCase();
      if (!low.endsWith('.dart') &&
          !low.endsWith('.json') &&
          !low.endsWith('.kt') &&
          !low.endsWith('.xml')) {
        continue;
      }
      scannedFiles++;
      final String rel = e.path.replaceAll('\\', '/');
      final String content = e.readAsStringSync();
      if (secretRx.hasMatch(content)) {
        errors.add('$rel: gömülü API anahtarı veya private_key tespit edildi!');
      }
      if (boycottRx.hasMatch(content)) {
        errors.add('$rel: yasaklı boykot/kara liste terimi tespit edildi!');
      }
      if ((low.endsWith('.dart') || low.endsWith('.kt')) &&
          flutterTtsRx.hasMatch(content)) {
        errors.add('$rel: yasaklı robotik TTS (flutter_tts / Android TextToSpeech) kullanımı!');
      }
      if (low.endsWith('.dart')) {
        final RegExpMatch? uiHit = uiTextAiRx.firstMatch(content);
        if (uiHit != null) {
          errors.add('$rel: kullanıcıya görünen AI/TTS metni -> ${uiHit.group(1)}');
        }
      }
    }
  }

  sw.stop();
  return _GateResult(
    name: '4. Sifir AI & Guvenlik',
    passed: errors.isEmpty,
    summary: errors.isEmpty
        ? '$scannedFiles dosya · 0 sir · 0 AI'
        : '${errors.length} guvenlik ihlali',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

// ---------------------------------------------------------------------------
// Kapı 5: Reklam SDK Temizliği, 6 Ekran allowAds Kilidi & Manifest İzinleri
// ---------------------------------------------------------------------------
_GateResult _runGate5AdsSdkAndLocks() {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];

  final File pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) {
    errors.add('pubspec.yaml bulunamadı.');
  } else {
    final String yml = pubspec.readAsStringSync();
    for (final String bannedPkg in const <String>[
      'google_mobile_ads',
      'unity_ads',
      'applovin_max',
      'ironsource',
      'facebook_audience_network',
      'model_viewer_plus',
      'flutter_tts',
    ]) {
      if (RegExp('^\\s*$bannedPkg\\s*:', multiLine: true).hasMatch(yml)) {
        errors.add('pubspec.yaml: yasaklı paket tespit edildi -> $bannedPkg');
      }
    }
    // Ham raw_imports klasörü kesinlikle APK varlık listesine eklenemez
    if (yml.contains('assets/raw_imports')) {
      errors.add(
        'pubspec.yaml: assets/raw_imports/ ham klasörü APK paketine dahil edilemez!',
      );
    }
  }

  // config.json içinde ads_enabled == false doğrulaması
  final File cfgFile = File('assets/data/config.json');
  if (cfgFile.existsSync()) {
    try {
      final Object? dec = jsonDecode(cfgFile.readAsStringSync());
      if (dec is Map<String, dynamic> && dec['ads_enabled'] != false) {
        errors.add('assets/data/config.json: "ads_enabled" false olmalıdır.');
      }
    } catch (_) {
      errors.add('assets/data/config.json okunamadı.');
    }
  }

  // 6 kutsal/aile ekranında `static const bool allowAds = false;` kilidi
  const List<String> lockedScreens = <String>[
    'lib/features/surahs/surah_list_screen.dart',
    'lib/features/games/namaz_ogren/namaz_ogren_screen.dart',
    'lib/features/qibla/qibla_mosques_tab.dart',
    'lib/features/tasbih/tasbih_hub_screen.dart',
    'lib/features/notes/besmele_defteri_screen.dart',
    'lib/features/games/cocuk_oyunlari/kids_corner_screen.dart',
  ];
  int lockedOk = 0;
  for (final String path in lockedScreens) {
    final File f = File(path);
    if (!f.existsSync()) {
      errors.add('$path: bulunamadı.');
      continue;
    }
    if (!f.readAsStringSync().contains('static const bool allowAds = false;')) {
      errors.add('$path: "static const bool allowAds = false;" kilidi eksik!');
    } else {
      lockedOk++;
    }
  }

  // AndroidManifest gereksiz izin ve AD_ID kontrolü
  final File manifest = File('android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    final String xml = manifest.readAsStringSync();
    for (final String perm in const <String>[
      'AD_ID',
      'android.permission.CAMERA',
      'android.permission.READ_CONTACTS',
      'android.permission.ACCESS_BACKGROUND_LOCATION',
    ]) {
      if (xml.contains(perm)) {
        errors.add('AndroidManifest.xml: gereksiz/yasaklı izin -> $perm');
      }
    }
  }

  // Kişisel sesli anlatım altyapısı ve Kur'an/Zamm-ı Sûre/Namaz tam izolasyon kilidi
  for (final String reqPath in const <String>[
    'lib/core/audio/narration_audio_service.dart',
    'tool/generate_personal_voice_audio.py',
    'assets/raw_imports/referans_sesim.wav',
  ]) {
    if (!File(reqPath).existsSync()) {
      errors.add('Kişisel sesli anlatım altyapı dosyası eksik: $reqPath');
    }
  }
  for (final String isolatedPath in const <String>[
    'lib/features/quran/surah_reader_screen.dart',
    'lib/features/surahs/surah_list_screen.dart',
    'lib/features/quran/kuran_audio_controller.dart',
    'lib/features/games/namaz_ogren/namaz_ogren_screen.dart',
  ]) {
    final File f = File(isolatedPath);
    if (!f.existsSync()) continue;
    final String s = f.readAsStringSync();
    if (s.contains('narration_audio_service.dart') ||
        s.contains('NarrationPlayerBar')) {
      errors.add(
        '$isolatedPath: Kur\'an/Namaz ekranına kişisel sesli anlatım bağlanamaz!',
      );
    }
  }

  sw.stop();
  return _GateResult(
    name: '5. Reklam SDK & Kilit',
    passed: errors.isEmpty,
    summary: errors.isEmpty
        ? '0 SDK · $lockedOk/6 ekran kilitli'
        : '${errors.length} ihlal',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

// ---------------------------------------------------------------------------
// Kapı 6: Flutter Analyze & Flutter Test
// ---------------------------------------------------------------------------
Future<_GateResult> _runGate6AnalyzeAndTests(String flutterBin) async {
  final Stopwatch sw = Stopwatch()..start();
  final _GateResult analyzeRes = await _runFlutterAnalyzeGate(flutterBin);
  final _GateResult testRes = await _runFlutterTestGate(flutterBin);
  sw.stop();
  final bool ok = analyzeRes.passed && testRes.passed;
  return _GateResult(
    name: '6. Test & Analiz',
    passed: ok,
    summary: ok
        ? '0 uyari · ${testRes.summary}'
        : '${analyzeRes.passed ? "Analyze OK" : "Analyze HATA"} · ${testRes.summary}',
    elapsedMs: sw.elapsedMilliseconds,
    errors: <String>[...analyzeRes.errors, ...testRes.errors],
  );
}

String _resolveFlutterExecutable() {
  final File dartExe = File(Platform.resolvedExecutable);
  // .../flutter/bin/cache/dart-sdk/bin/dart.exe -> .../flutter/bin/flutter.bat
  final Directory candidateBin = dartExe.parent.parent.parent.parent;
  final String ext = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final File candidate = File('${candidateBin.path}${Platform.pathSeparator}$ext');
  if (candidate.existsSync()) {
    return candidate.path;
  }
  return ext;
}

Future<_GateResult> _runFlutterAnalyzeGate(String flutterBin) async {
  final Stopwatch sw = Stopwatch()..start();
  final ProcessResult proc = await Process.run(
    flutterBin,
    const <String>['analyze', '--no-pub'],
    runInShell: Platform.isWindows,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  sw.stop();
  final String combined =
      '${proc.stdout}\n${proc.stderr}'.trim();
  final bool ok = proc.exitCode == 0;
  final List<String> errors = ok
      ? const <String>[]
      : combined
          .split('\n')
          .map((String s) => s.trim())
          .where((String s) => s.isNotEmpty)
          .take(25)
          .toList();
  return _GateResult(
    name: '4. Flutter Analyze',
    passed: ok,
    summary: ok ? 'No issues found!' : 'Hata/uyari bulundu',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

Future<_GateResult> _runFlutterTestGate(String flutterBin) async {
  final Stopwatch sw = Stopwatch()..start();
  final List<String> errors = <String>[];

  final File auditSuite = File('test/kissadan_denetim_suite_test.dart');
  if (!auditSuite.existsSync()) {
    errors.add('test/kissadan_denetim_suite_test.dart bulunamadı.');
  }

  final ProcessResult proc = await Process.run(
    flutterBin,
    const <String>['test', '--no-pub', '-r', 'compact'],
    runInShell: Platform.isWindows,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  sw.stop();

  final String out = proc.stdout.toString();
  final String err = proc.stderr.toString();
  final RegExp passCountRx = RegExp(r'\+(\d+)(?:\s*-\d+)?:\s*All tests passed!');
  final Iterable<RegExpMatch> matches = passCountRx.allMatches(out);
  final String passedLabel =
      matches.isNotEmpty ? '${matches.last.group(1)} test gecti' : 'Testler gecti';

  final bool ok = proc.exitCode == 0 && errors.isEmpty;
  if (proc.exitCode != 0) {
    final List<String> allLines = '$out\n$err'
        .split('\n')
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();
    final List<String> failLines = allLines
        .where(
          (String l) =>
              l.contains('[E]') ||
              l.contains('Error:') ||
              l.contains('EXCEPTION') ||
              l.contains('Expected:') ||
              l.contains('Actual:') ||
              l.contains('Some tests failed'),
        )
        .take(25)
        .toList();
    errors.addAll(
      failLines.isNotEmpty
          ? failLines
          : (allLines.length > 25
              ? allLines.sublist(allLines.length - 25)
              : allLines),
    );
  }

  return _GateResult(
    name: '5. Birim & Widget Testleri',
    passed: ok,
    summary: ok ? passedLabel : 'Basarisiz test var',
    elapsedMs: sw.elapsedMilliseconds,
    errors: errors,
  );
}

void _printDetails(List<_GateResult> results) {
  for (final _GateResult r in results) {
    if (r.errors.isEmpty && r.warnings.isEmpty) continue;
    stdout.writeln(_c('$_ansiBold$_ansiRed', '[HATA] ${r.name}:'));
    for (final String e in r.errors.take(40)) {
      stdout.writeln(_c(_ansiRed, '  - $e'));
    }
    if (r.errors.length > 40) {
      stdout.writeln(_c(_ansiRed, '  ... ve ${r.errors.length - 40} hata daha.'));
    }
    for (final String w in r.warnings.take(15)) {
      stdout.writeln(_c(_ansiYellow, '  ! $w'));
    }
    stdout.writeln('');
  }
}

void _printSummaryTable(List<_GateResult> results, int totalMs) {
  const int wName = 28;
  const int wStatus = 8;
  const int wTime = 9;
  const int wSummary = 38;

  String pad(String s, int width) {
    if (s.length >= width) return '${s.substring(0, width - 1)}…';
    return s.padRight(width);
  }

  final String sep =
      '+${'-' * (wName + 2)}+${'-' * (wStatus + 2)}+${'-' * (wTime + 2)}+${'-' * (wSummary + 2)}+';

  stdout.writeln(sep);
  stdout.writeln(
    '| ${pad('DENETIM KAPISI', wName)} | ${pad('DURUM', wStatus)} | ${pad('SURE', wTime)} | ${pad('OZET', wSummary)} |',
  );
  stdout.writeln(sep);
  for (final _GateResult r in results) {
    final String rawStatus = r.passed ? 'GECTI' : 'KALDI';
    final String coloredStatus = r.passed
        ? _c('$_ansiBold$_ansiGreen', pad(rawStatus, wStatus))
        : _c('$_ansiBold$_ansiRed', pad(rawStatus, wStatus));
    final String timeStr = r.elapsedMs >= 1000
        ? '${(r.elapsedMs / 1000).toStringAsFixed(1)}s'
        : '${r.elapsedMs}ms';
    stdout.writeln(
      '| ${pad(r.name, wName)} | $coloredStatus | ${pad(timeStr, wTime)} | ${pad(r.summary, wSummary)} |',
    );
  }
  stdout.writeln(sep);

  final bool allOk = results.every((_GateResult r) => r.passed);
  final String totalLabel = '${(totalMs / 1000).toStringAsFixed(1)}s';
  final String footer = allOk
      ? _c(
          '$_ansiBold$_ansiGreen',
          'SONUC: TUM KAPILAR GECTI ($totalLabel) — Yayina hazir.',
        )
      : _c(
          '$_ansiBold$_ansiRed',
          'SONUC: DENETIM BASARISIZ ($totalLabel) — Yukaridaki hatalari duzeltin.',
        );
  stdout.writeln(footer);
}
