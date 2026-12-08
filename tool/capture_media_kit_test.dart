import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kissadan_ogren/core/audio/narration_audio_service.dart';
import 'package:kissadan_ogren/core/config/remote_urls.dart';
import 'package:kissadan_ogren/core/database/app_database.dart';
import 'package:kissadan_ogren/core/database/database_provider.dart';
import 'package:kissadan_ogren/core/l10n/app_l10n.dart';
import 'package:kissadan_ogren/core/security/secure_prefs.dart';
import 'package:kissadan_ogren/core/services/content_repository.dart';
import 'package:kissadan_ogren/core/theme/app_theme.dart';
import 'package:kissadan_ogren/core/theme/appearance_provider.dart';
import 'package:kissadan_ogren/core/theme/theme_provider.dart';
import 'package:kissadan_ogren/core/time/clock_provider.dart';
import 'package:kissadan_ogren/core/widgets/app_svg_icons.dart';
import 'package:kissadan_ogren/features/friday_messages/friday_messages_screen.dart';
import 'package:kissadan_ogren/features/games/cocuk_oyunlari/kids_corner_screen.dart';
import 'package:kissadan_ogren/features/games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import 'package:kissadan_ogren/features/games/elifba/elifba_screen.dart';
import 'package:kissadan_ogren/features/games/ludo/ludo_game_screen.dart';
import 'package:kissadan_ogren/features/games/namaz_ogren/namaz_ogren_screen.dart';
import 'package:kissadan_ogren/features/games/quiz_tabu/quiz_tabu_hub_screen.dart';
import 'package:kissadan_ogren/features/games/tarih_oyunu/history_journey_screen.dart';
import 'package:kissadan_ogren/features/home_vakit/vakit_appearance_sheet.dart';
import 'package:kissadan_ogren/features/kissa/kissa_library_screen.dart';
import 'package:kissadan_ogren/features/library/ilim_kutuphanesi_screen.dart';
import 'package:kissadan_ogren/features/library/klasik_kitaplar_screen.dart';
import 'package:kissadan_ogren/features/library/yerli_rehber_screen.dart';
import 'package:kissadan_ogren/features/navigation/main_shell.dart';
import 'package:kissadan_ogren/features/notes/besmele_defteri_screen.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_controller.dart';
import 'package:kissadan_ogren/features/onboarding/onboarding_screen.dart';
import 'package:kissadan_ogren/features/quran/surah_reader_screen.dart';
import 'package:kissadan_ogren/features/settings/settings_screen.dart';
import 'package:kissadan_ogren/features/surahs/surah_list_screen.dart';
import 'package:kissadan_ogren/features/taboo/taboo_game_screen.dart';
import 'package:kissadan_ogren/features/tasbih/tasbih_hub_screen.dart';
import 'package:kissadan_ogren/features/tools/goodness_garden_screen.dart';

const Size _kLogicalPhone = Size(390, 844); // 19.5:9 modern telefon oranı
const double _kShotPixelRatio = 1080 / 390; // -> ~1080 x 2337 -> net 1080x2340
const double _kVideoPixelRatio = 540 / 390; // -> ~540 x 1168 (hızlı Skia + ffmpeg lanczos -> 1080x2340)

GlobalKey _kCaptureKey = GlobalKey();
final Directory _kShotsDir = Directory('media_kit/01_ekran_goruntuleri');
final Directory _kVideosDir = Directory('media_kit/02_ekran_kayitlari_mp4');

/// Gerçek uygulama fontlarını ve MaterialIcons-Regular.otf'yi test rasterizer'ına yükler
/// (Sıfır Ahem siyah kutusu, %100 gerçek Türkçe & Arapça tipografi).
Future<void> _loadAllRealFonts() async {
  Future<void> loadFamily(String family, List<String> files) async {
    final FontLoader loader = FontLoader(family);
    int loaded = 0;
    for (final String path in files) {
      final File f = File(path);
      if (f.existsSync()) {
        final Uint8List bytes = f.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        loaded++;
      }
    }
    if (loaded > 0) {
      await loader.load();
    }
  }

  await loadFamily('Plus Jakarta Sans', <String>[
    'assets/fonts/PlusJakartaSans-400.ttf',
    'assets/fonts/PlusJakartaSans-500.ttf',
    'assets/fonts/PlusJakartaSans-600.ttf',
    'assets/fonts/PlusJakartaSans-700.ttf',
    'assets/fonts/PlusJakartaSans-800.ttf',
  ]);
  await loadFamily('DM Sans', <String>[
    'assets/fonts/DMSans-400.ttf',
    'assets/fonts/DMSans-500.ttf',
    'assets/fonts/DMSans-600.ttf',
    'assets/fonts/DMSans-700.ttf',
    'assets/fonts/DMSans-800.ttf',
  ]);
  await loadFamily('Inter', <String>[
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await loadFamily('Montserrat', <String>[
    'assets/fonts/Montserrat-400.ttf',
    'assets/fonts/Montserrat-500.ttf',
    'assets/fonts/Montserrat-600.ttf',
    'assets/fonts/Montserrat-700.ttf',
    'assets/fonts/Montserrat-800.ttf',
  ]);
  await loadFamily('IBM Plex Sans Arabic', <String>[
    'assets/fonts/IBMPlexSansArabic-400.ttf',
    'assets/fonts/IBMPlexSansArabic-500.ttf',
    'assets/fonts/IBMPlexSansArabic-600.ttf',
    'assets/fonts/IBMPlexSansArabic-700.ttf',
  ]);
  await loadFamily('Amiri', <String>[
    'assets/fonts/Amiri-400.ttf',
    'assets/fonts/Amiri-700.ttf',
  ]);
  await loadFamily('Caveat', <String>[
    'assets/fonts/Caveat-400.ttf',
    'assets/fonts/Caveat-600.ttf',
    'assets/fonts/Caveat-700.ttf',
  ]);
  await loadFamily('Bricolage Grotesque', <String>[
    'assets/fonts/BricolageGrotesque-500.ttf',
    'assets/fonts/BricolageGrotesque-700.ttf',
  ]);
  await loadFamily('Comfortaa', <String>[
    'assets/fonts/Comfortaa-500.ttf',
    'assets/fonts/Comfortaa-700.ttf',
  ]);
  await loadFamily('Sora', <String>[
    'assets/fonts/Sora-400.ttf',
    'assets/fonts/Sora-600.ttf',
  ]);
  await loadFamily('MaterialIcons', <String>[
    r'D:\dev\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
  ]);
  await loadFamily('Roboto', <String>[
    r'D:\dev\flutter\bin\cache\artifacts\material_fonts\roboto-regular.ttf',
    r'D:\dev\flutter\bin\cache\artifacts\material_fonts\roboto-medium.ttf',
    r'D:\dev\flutter\bin\cache\artifacts\material_fonts\roboto-bold.ttf',
  ]);
}

/// Ekran görüntülerinde ve videolarda `Sesli Dinle` (NarrationPlayerBar) çubuğunun
/// canlı ve gerçek sürelerle görünmesini sağlayan sahte oynatıcı motoru.
class _ShowcaseNarrationEngine implements NarrationPlaybackEngine {
  int posMs = 19000;
  int durMs = 56400;
  bool playing = false;
  double speed = 1.0;

  @override
  void setOnCompleted(VoidCallback? callback) {}

  @override
  Future<int> playFile(String filePath, {double speed = 1.0}) async {
    this.speed = speed;
    playing = true;
    posMs = 18000;
    return durMs;
  }

  @override
  Future<bool> pause() async {
    playing = false;
    return true;
  }

  @override
  Future<bool> resume() async {
    playing = true;
    return true;
  }

  @override
  Future<bool> seekTo(int positionMs) async {
    posMs = positionMs.clamp(0, durMs);
    return true;
  }

  @override
  Future<bool> setSpeed(double s) async {
    speed = s;
    return true;
  }

  @override
  Future<void> stop() async {
    playing = false;
    posMs = 0;
  }

  @override
  Future<NarrationEngineSnapshot> getPlaybackState() async {
    if (playing) {
      posMs = (posMs + (320 * speed).round()).clamp(0, durMs);
    }
    return NarrationEngineSnapshot(
      positionMs: posMs,
      durationMs: durMs,
      isPlaying: playing,
    );
  }
}

Uint8List _fakeOggBytes({int size = 356385}) {
  final Uint8List out = Uint8List(size);
  out[0] = 0x4F;
  out[1] = 0x67;
  out[2] = 0x67;
  out[3] = 0x53;
  return out;
}

/// Tüm 7 Türkçe kategorideki ilk kayıtları içeren vitrin manifest servisi.
Future<({NarrationAudioService service, Directory tempDir})>
    _buildShowcaseNarrationService() async {
  final Directory tmp =
      Directory.systemTemp.createTempSync('kissadan_media_kit_cache_');
  final Map<String, Object?> items = <String, Object?>{};

  void addItem(String id, String cat, double durSec, int size) {
    items[id] = <String, Object?>{
      'id': id,
      'category': cat,
      'path': '$cat/$id.ogg',
      'url': '${RemoteUrls.narrationBaseUrl}/$cat/$id.ogg',
      'duration_sec': durSec,
      'size_bytes': size,
    };
  }

  // Kıssalar, Hadis, Siyer, Sahabe, Klasik Kitaplar, Minik Masallar, Tarihte Bugün
  addItem('kissa_01', 'kissalar', 56.4, 356385);
  addItem('kissa_02', 'kissalar', 48.1, 294499);
  addItem('kissa_03', 'kissalar', 47.7, 295989);
  addItem('kissa_04', 'kissalar', 45.2, 280000);
  addItem('kissa_05', 'kissalar', 44.8, 275000);

  // JSON'lardan ilk ID'leri dinamik olarak ekle (tüm ekranlarda Sesli Dinle görünsün!)
  void seedFirstIds(String filePath, String listKey, String cat, double dur) {
    final File f = File(filePath);
    if (!f.existsSync()) return;
    final Map<String, dynamic> decoded =
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final List<dynamic> list =
        decoded[listKey] as List<dynamic>? ?? const <dynamic>[];
    for (final Object? row in list.take(10)) {
      if (row is Map<String, dynamic> && row['id'] != null) {
        addItem(row['id'].toString(), cat, dur, 260000);
      }
    }
  }

  seedFirstIds(
      'assets/data/games/minik_masallar.json', 'stories', 'minik_masallar', 62.0);
  seedFirstIds('assets/data/library/siyer.json', 'items', 'siyer', 74.0);
  seedFirstIds('assets/data/library/hadis_40.json', 'items', 'hadis_40', 51.0);
  seedFirstIds(
      'assets/data/library/sahabe_alimler.json', 'items', 'sahabe_alimler', 68.0);
  seedFirstIds(
      'assets/data/library/tarihte_bugun.json', 'items', 'tarihte_bugun', 44.0);

  // Klasik kitap bölümleri
  final File booksFile = File('assets/data/library/klasik_kitaplar.json');
  if (booksFile.existsSync()) {
    final Map<String, dynamic> decoded =
        jsonDecode(booksFile.readAsStringSync()) as Map<String, dynamic>;
    for (final Object? b in (decoded['books'] as List<dynamic>? ?? const [])) {
      if (b is Map<String, dynamic>) {
        for (final Object? ch
            in (b['chapters'] as List<dynamic>? ?? const []).take(3)) {
          if (ch is Map<String, dynamic> && ch['id'] != null) {
            addItem(ch['id'].toString(), 'klasik_kitaplar', 86.0, 390000);
          }
        }
      }
    }
  }

  // Tarihte bugün tüm ID'ler (günün tarihi hangisiyse görünsün)
  final File tbFile = File('assets/data/library/tarihte_bugun.json');
  if (tbFile.existsSync()) {
    final Map<String, dynamic> decoded =
        jsonDecode(tbFile.readAsStringSync()) as Map<String, dynamic>;
    for (final Object? it in (decoded['items'] as List<dynamic>? ?? const [])) {
      if (it is Map<String, dynamic> && it['id'] != null) {
        addItem(it['id'].toString(), 'tarihte_bugun', 44.0, 240000);
      }
    }
  }

  // Yerel önbellekte 4 örnek .ogg hazır olsun ki Ayarlar -> "(1.4 MB)" ve "Çevrimdışı hazır" görünsün!
  final Directory kissaCache = Directory('${tmp.path}/kissalar')
    ..createSync(recursive: true);
  final Uint8List sampleOgg = _fakeOggBytes(size: 356385);
  File('${kissaCache.path}/kissa_01.ogg').writeAsBytesSync(sampleOgg);
  File('${kissaCache.path}/kissa_02.ogg').writeAsBytesSync(_fakeOggBytes(size: 310000));
  File('${kissaCache.path}/kissa_03.ogg').writeAsBytesSync(_fakeOggBytes(size: 315000));
  File('${kissaCache.path}/kissa_04.ogg').writeAsBytesSync(_fakeOggBytes(size: 460000));

  final String manifestJson = jsonEncode(<String, Object?>{
    'schema_version': 1,
    'language': 'tr',
    'base_url': RemoteUrls.narrationBaseUrl,
    'total_items': items.length,
    'items': items,
  });
  File('${tmp.path}/audio_manifest.json').writeAsStringSync(manifestJson);

  final MockClient mockHttp = MockClient((http.Request req) async {
    if (req.url.toString().endsWith('audio_manifest.json')) {
      return http.Response(manifestJson, 200);
    }
    return http.Response.bytes(sampleOgg, 200);
  });

  return (
    service: NarrationAudioService(
      httpClient: mockHttp,
      cacheRootResolver: () async => tmp,
    ),
    tempDir: tmp,
  );
}

Future<void> _precacheVisibleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final Element el in find.byType(Image).evaluate()) {
      final Image img = el.widget as Image;
      try {
        await precacheImage(img.image, el);
      } catch (_) {}
    }
    for (final Element el in find.byType(DecoratedBox).evaluate()) {
      final Decoration dec = (el.widget as DecoratedBox).decoration;
      if (dec is BoxDecoration && dec.image != null) {
        try {
          await precacheImage(dec.image!.image, el);
        } catch (_) {}
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

Future<void> _pumpAndLoad(WidgetTester tester, {int rounds = 4}) async {
  for (int i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
  await _precacheVisibleImages(tester);
}

Future<void> _savePng(WidgetTester tester, String fileName) async {
  await _precacheVisibleImages(tester);
  final RenderRepaintBoundary boundary =
      _kCaptureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final Uint8List? pngBytes = await tester.runAsync<Uint8List?>(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: _kShotPixelRatio);
    final ByteData? data =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  });
  if (pngBytes == null) {
    throw StateError('PNG yakalanamadı: $fileName');
  }
  final File out = File('${_kShotsDir.path}/$fileName');
  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(pngBytes);
  // ignore: avoid_print
  print('  [SHOT] $fileName (${(pngBytes.length / 1024).toStringAsFixed(0)} KB)');
}

/// Windows'ta pipe kilitlenmesi yapmayan geçici rawRgba + `ffmpeg` video kaydedicisi.
class _FfmpegFrameRecorder {
  _FfmpegFrameRecorder._(
    this._rawFile,
    this._raf,
    this.width,
    this.height,
    this.outPath,
    this.fps,
  );

  final File _rawFile;
  final RandomAccessFile _raf;
  final int width;
  final int height;
  final String outPath;
  final int fps;
  int frames = 0;

  static Future<_FfmpegFrameRecorder> start(
    String outPath,
    int width,
    int height, {
    int fps = 24,
  }) async {
    File(outPath).parent.createSync(recursive: true);
    final File rawFile = File(
      '${Directory.systemTemp.path}/ko_raw_${DateTime.now().microsecondsSinceEpoch}.rgba',
    );
    final RandomAccessFile raf = rawFile.openSync(mode: FileMode.write);
    return _FfmpegFrameRecorder._(rawFile, raf, width, height, outPath, fps);
  }

  Future<void> captureFrame(WidgetTester tester, {int repeat = 1}) async {
    final RenderRepaintBoundary boundary =
        _kCaptureKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final Uint8List bytes = (await tester.runAsync<Uint8List>(() async {
      final ui.Image img =
          await boundary.toImage(pixelRatio: _kVideoPixelRatio);
      final ByteData? bd =
          await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      return bd!.buffer.asUint8List();
    }))!;
    for (int i = 0; i < repeat; i++) {
      _raf.writeFromSync(bytes);
      frames++;
    }
  }

  Future<void> finish(WidgetTester tester) async {
    _raf.closeSync();
    await tester.runAsync<void>(() async {
      final ProcessResult res = Process.runSync('ffmpeg', <String>[
        '-y',
        '-hide_banner',
        '-loglevel',
        'error',
        '-f',
        'rawvideo',
        '-pix_fmt',
        'rgba',
        '-s',
        '${width}x$height',
        '-r',
        '$fps',
        '-i',
        _rawFile.path,
        '-vf',
        'fps=30,scale=1080:2340:flags=lanczos:force_original_aspect_ratio=decrease,pad=1080:2340:(ow-iw)/2:(oh-ih)/2:color=#0D1317',
        '-c:v',
        'libx264',
        '-preset',
        'fast',
        '-crf',
        '18',
        '-pix_fmt',
        'yuv420p',
        '-movflags',
        '+faststart',
        outPath,
      ]);
      try {
        if (_rawFile.existsSync()) _rawFile.deleteSync();
      } catch (_) {}
      if (res.exitCode != 0) {
        throw StateError('FFmpeg çıkış kodu ${res.exitCode} ($outPath): ${res.stderr}');
      }
    });
    final File f = File(outPath);
    // ignore: avoid_print
    print(
      '  [VIDEO] ${f.uri.pathSegments.last} -> $frames ham kare '
      '(${(frames / fps).toStringAsFixed(1)}s @ 30fps, '
      '${(f.lengthSync() / (1024 * 1024)).toStringAsFixed(2)} MB)',
    );
  }
}

/// Verilen ekranı tam telefon çözünürlüğünde (status bar güvenli alanıyla) sarmalar.
Future<ProviderContainer> _mountScreen(
  WidgetTester tester, {
  required Widget child,
  required AppDatabase db,
  required NarrationAudioService narrationService,
  required _ShowcaseNarrationEngine narrationEngine,
  ThemeMode themeMode = ThemeMode.light,
  AppLanguage language = AppLanguage.tr,
  AppThemePalette palette = AppThemePalette.sageSlate,
  double pixelRatio = _kShotPixelRatio,
  int initialMainTab = 0,
}) async {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = Size(
    _kLogicalPhone.width * pixelRatio,
    _kLogicalPhone.height * pixelRatio,
  );
  // Gerçekçi modern telefon üst çentik / alt hareket çubuğu güvenli alanı
  tester.view.viewPadding = FakeViewPadding(
    top: 38 * pixelRatio,
    bottom: 20 * pixelRatio,
  );
  tester.view.padding = FakeViewPadding(
    top: 38 * pixelRatio,
    bottom: 20 * pixelRatio,
  );

  // Önceki ekranın overlay/modal/bottomSheet ağacını tamamen temizle
  _kCaptureKey = GlobalKey();
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();

  final InMemorySecureStore store = InMemorySecureStore();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        appDatabaseProvider.overrideWithValue(db),
        initialOnboardingCompletedProvider.overrideWithValue(true),
        initialAppLanguageProvider.overrideWithValue(language),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 14, 28)),
        narrationAudioServiceProvider.overrideWithValue(narrationService),
        narrationPlaybackEngineProvider.overrideWithValue(narrationEngine),
      ],
      child: RepaintBoundary(
        key: _kCaptureKey,
        child: Consumer(
          builder: (BuildContext ctx, WidgetRef ref, _) {
            final ThemeMode activeMode = ref.watch(themeModeProvider);
            final AppLanguage activeLang = ref.watch(appLanguageProvider);
            final AppAppearanceState appState =
                ref.watch(appAppearanceProvider);
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: activeLang.locale,
              supportedLocales: const <Locale>[
                Locale('tr', 'TR'),
                Locale('en', 'US'),
                Locale('de', 'DE'),
                Locale('ar', 'SA'),
              ],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              themeMode: activeMode,
              theme: AppTheme.buildLightTheme(
                palette: appState.themePalette,
                isArabicUi: activeLang.isRtl,
              ),
              darkTheme: AppTheme.buildDarkTheme(
                palette: appState.themePalette,
                isArabicUi: activeLang.isRtl,
              ),
              builder: (BuildContext bCtx, Widget? w) {
                return Directionality(
                  textDirection: activeLang.textDirection,
                  child: w ?? const SizedBox.shrink(),
                );
              },
              home: child,
            );
          },
        ),
      ),
    ),
  );

  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  await tester.runAsync(() async {
    await container
        .read(narrationAudioControllerProvider.notifier)
        .initialize(refreshRemote: false);
  });
  await container.read(themeModeProvider.notifier).setThemeMode(themeMode);
  await container.read(appAppearanceProvider.notifier).setThemePalette(palette);
  if (initialMainTab != 0) {
    container.read(selectedTabProvider.notifier).select(initialMainTab);
  }
  await _pumpAndLoad(tester, rounds: 4);
  return container;
}

Future<void> _smoothScroll(
  WidgetTester tester,
  _FfmpegFrameRecorder rec,
  Finder scrollable,
  double totalDy,
  int frames,
) async {
  final double step = totalDy / frames;
  final Offset center = tester.getCenter(scrollable.first);
  for (int i = 0; i < frames; i++) {
    await tester.dragFrom(center, Offset(0, step));
    await tester.pump(const Duration(milliseconds: 33));
    await rec.captureFrame(tester);
  }
}

void main() {
  final String mode =
      (Platform.environment['CAPTURE_MODE'] ?? 'all').trim().toLowerCase();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Test ortamında pusula stream kanalını sessizce karşıla
    const MethodChannel compassCh = MethodChannel('hemanthraj/flutter_compass');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(compassCh, (_) async => null);
    await ensureIntlDateFormattingInitialized();
    await _loadAllRealFonts();
    _kShotsDir.createSync(recursive: true);
    _kVideosDir.createSync(recursive: true);
  });

  testWidgets('01 — Gerçek 1080x2340 Uygulama Ekran Görüntüleri (Mockup Paketi)',
      (WidgetTester tester) async {
    if (mode == 'videos') return;

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final ({NarrationAudioService service, Directory tempDir}) narr =
        await _buildShowcaseNarrationService();
    final _ShowcaseNarrationEngine engine = _ShowcaseNarrationEngine();
    addTearDown(() async {
      await db.close();
      try {
        if (narr.tempDir.existsSync()) {
          await narr.tempDir.delete(recursive: true);
        }
      } catch (_) {}
    });

    // 00. Karşılama (Onboarding)
    await _mountScreen(
      tester,
      child: const OnboardingScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '01_karsilama_onboarding.png');

    // 02. Vakit Ana Ekran (Aydınlık)
    final ProviderContainer cMain = await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '02_vakit_ana_aydinlik.png');

    // 03. Vakit Ana Ekran (Aşağı Kaydırılmış — Ayet/Hadis, Tarihte Bugün, Cuma & Bahçe)
    final Finder vakitScroll = find.byType(Scrollable);
    if (vakitScroll.evaluate().isNotEmpty) {
      await tester.drag(vakitScroll.first, const Offset(0, -480));
      await _pumpAndLoad(tester, rounds: 2);
      await _savePng(tester, '03_vakit_ana_alt_kartlar.png');
    }

    // 04. Vakit Ana Ekran (Karanlık Mod — Gece Huzuru)
    await cMain.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
    if (vakitScroll.evaluate().isNotEmpty) {
      await tester.drag(vakitScroll.first, const Offset(0, 520));
    }
    await _pumpAndLoad(tester, rounds: 3);
    await _savePng(tester, '04_vakit_ana_karanlik.png');

    // 05. Vakit Medine Yeşili Tema Paleti
    await cMain.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
    await cMain
        .read(appAppearanceProvider.notifier)
        .setThemePalette(AppThemePalette.madinahGreen);
    await _pumpAndLoad(tester, rounds: 2);
    await _savePng(tester, '05_vakit_tema_medine_yesili.png');

    // 06. Vakit Kudüs Kumu Tema Paleti
    await cMain
        .read(appAppearanceProvider.notifier)
        .setThemePalette(AppThemePalette.qudsSand);
    await _pumpAndLoad(tester, rounds: 2);
    await _savePng(tester, '06_vakit_tema_kudus_kumu.png');

    // 07. Görünüm & Aa Tema Paneli
    await cMain
        .read(appAppearanceProvider.notifier)
        .setThemePalette(AppThemePalette.sageSlate);
    await _pumpAndLoad(tester, rounds: 2);
    unawaited(
      showVakitAppearanceSheet(tester.element(find.byType(MainShell))),
    );
    await _pumpAndLoad(tester, rounds: 3);
    await _savePng(tester, '07_gorunum_ve_tema_paneli.png');
    final Finder closeSheetBtn = find.byIcon(Icons.close_rounded);
    if (closeSheetBtn.evaluate().isNotEmpty) {
      await tester.tap(closeSheetBtn.last);
      await tester.pumpAndSettle();
    }

    // 08. Arapça (AR) Tam RTL Ana Ekran Vitrini
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      language: AppLanguage.ar,
    );
    await _savePng(tester, '08_vakit_arapca_rtl.png');

    // 09. Keşfet Hub (Aydınlık)
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      initialMainTab: 1,
    );
    await _savePng(tester, '09_kesfet_hub_aydinlik.png');

    // 10. Keşfet Hub (Karanlık)
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      themeMode: ThemeMode.dark,
      initialMainTab: 1,
    );
    await _savePng(tester, '10_kesfet_hub_karanlik.png');

    // 11. İlim Kütüphanesi (7 Modül + Yeni Yayınlar)
    await _mountScreen(
      tester,
      child: const IlimKutuphanesiScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '11_ilim_kutuphanesi_hub.png');

    // 12. Kıssalar Arşivi (Scaffold içinde gerçek görünüm)
    await _mountScreen(
      tester,
      child: const Scaffold(
        backgroundColor: AppColors.marbleScaffold,
        body: SafeArea(child: KissaLibraryScreen()),
      ),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '12_kissalar_arsivi.png');

    // 13. Kıssa Okuyucu — Aktif "Sesli Dinle" Oynatıcı (Aydınlık)
    final Map<String, dynamic> kissalarRaw = jsonDecode(
      File('assets/data/kissalar.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final KissaStory firstStory = KissaStory.fromJson(
      (kissalarRaw['stories'] as List<dynamic>).first as Map<String, dynamic>,
      'tr',
    );
    final ProviderContainer cKissa = await _mountScreen(
      tester,
      child: KissaReaderScreen(story: firstStory),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await tester.runAsync(() async {
      await cKissa
          .read(narrationAudioControllerProvider.notifier)
          .playItem(
            itemId: firstStory.id,
            category: 'kissalar',
            title: firstStory.title,
          );
      await cKissa
          .read(narrationAudioControllerProvider.notifier)
          .seekTo(const Duration(seconds: 19));
      await cKissa.read(narrationAudioControllerProvider.notifier).pause();
    });
    await _pumpAndLoad(tester, rounds: 2);
    await _savePng(tester, '13_kissa_okuyucu_sesli_dinle.png');

    // 14. Kıssa Okuyucu — Sepya Okuma Modu + Hisseler
    final Finder sepiaChip = find.byKey(const ValueKey<String>('reader_mode_sepia'));
    if (sepiaChip.evaluate().isNotEmpty) {
      await tester.tap(sepiaChip);
      await _pumpAndLoad(tester, rounds: 2);
    }
    final Finder kissaList = find.byKey(const ValueKey<String>('kissa_reader_list'));
    if (kissaList.evaluate().isNotEmpty) {
      await tester.drag(kissaList, const Offset(0, -340));
      await _pumpAndLoad(tester, rounds: 2);
    }
    await _savePng(tester, '14_kissa_okuyucu_sepya_hisseler.png');

    // 15. 40 Hadis Okuyucu (Arapça Harekeli + Meal + Sesli Dinle)
    await _mountScreen(
      tester,
      child: const LibraryModuleReaderScreen(
        title: '40 Hadis-i Şerif',
        subtitle: 'Sahih kaynaklı kırk seçkin hadis ve şerhi',
        icon: AppSvgIconName.libHadis,
        moduleKey: ContentModuleKey.libraryHadis40,
      ),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '15_kirk_hadis_sesli_dinle.png');

    // 16. Siyer-i Nebî Okuyucu
    await _mountScreen(
      tester,
      child: const LibraryModuleReaderScreen(
        title: 'Siyer-i Nebî',
        subtitle: 'Kronolojik Nebevî hayat ve ibretler',
        icon: AppSvgIconName.libSiyer,
        moduleKey: ContentModuleKey.librarySiyer,
      ),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '16_siyer_i_nebi.png');

    // 17. İslami Kavramlar Sözlüğü (A–Z)
    await _mountScreen(
      tester,
      child: const LibraryModuleReaderScreen(
        title: 'İslami Sözlük',
        subtitle: 'Kök, ıstılah ve ayet-hadis dayanaklı kavramlar',
        icon: AppSvgIconName.libKavram,
        moduleKey: ContentModuleKey.libraryKavramlar,
      ),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '17_islami_sozluk_kavramlar.png');

    // 18. Telifsiz Klasik Kitaplar Rafı
    await _mountScreen(
      tester,
      child: const KlasikKitaplarScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '18_klasik_kitaplar_rafi.png');

    // 19. Cuma Mesajları 9:16 Kart Stüdyosu (Mihrab WebP)
    await _mountScreen(
      tester,
      child: const FridayMessagesScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '19_cuma_mesajlari_studyo.png');

    // 20. Cuma Mesajları — İkinci Şablon (Kandil/Karanlık)
    final Finder shuffleBtn =
        find.byKey(const ValueKey<String>('friday_shuffle_template_btn'));
    if (shuffleBtn.evaluate().isNotEmpty) {
      await tester.tap(shuffleBtn);
      await _pumpAndLoad(tester, rounds: 2);
      await _savePng(tester, '20_cuma_mesajlari_sablon_2.png');
    }

    // 21. Kıble Pusulası (Aydınlık)
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      initialMainTab: 2,
    );
    await _savePng(tester, '21_kible_pusulasi_aydinlik.png');

    // 22. Kıble Pusulası (Karanlık)
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      themeMode: ThemeMode.dark,
      initialMainTab: 2,
    );
    await _savePng(tester, '22_kible_pusulasi_karanlik.png');

    // 23. Oyunlar Hub (5 İlim Oyunu)
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      initialMainTab: 3,
    );
    await _savePng(tester, '23_oyunlar_hub.png');

    // 24. Menzil & Hikmet (Zarsız Usturlap Çarkı + Tahta)
    await _mountScreen(
      tester,
      child: const LudoGameScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '24_oyun_menzil_usturlap.png');

    // 25. Kelâm & Kavram (Tabu)
    await _mountScreen(
      tester,
      child: const TabooGameScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '25_oyun_kelam_tabu.png');

    // 26. Tarih-i İslâm Atlası
    await _mountScreen(
      tester,
      child: const HistoryJourneyScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    final Finder histScroll =
        find.byKey(const ValueKey<String>('history_journey_screen'));
    if (histScroll.evaluate().isNotEmpty) {
      await tester.drag(histScroll.first, const Offset(0, -640));
      await _pumpAndLoad(tester, rounds: 2);
    }
    await _savePng(tester, '26_oyun_tarih_atlasi.png');

    // 27. İlim Meclisi Bilgi Yarışması
    await _mountScreen(
      tester,
      child: const QuizTabuHubScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '27_oyun_ilim_meclisi.png');

    // 28. Minik Çınarlar (3D Hafıza Kartları)
    await _mountScreen(
      tester,
      child: const KidsCornerScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '28_minik_cinarlar_hafiza.png');

    // 29. İbadet Hub
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      initialMainTab: 4,
    );
    await _savePng(tester, '29_ibadet_hub.png');

    // 30. Kur'an-ı Kerim Sûre Listesi & Okuyucu
    await _mountScreen(
      tester,
      child: const Scaffold(
        backgroundColor: AppColors.marbleScaffold,
        body: SafeArea(child: SurahListScreen()),
      ),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '30_kuran_sure_listesi.png');

    await _mountScreen(
      tester,
      child: SurahReaderScreen(surah: kAllSurahs.first),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '31_kuran_fatiha_okuyucu.png');

    // 32. Tesbihat & Zikir Taşları
    await _mountScreen(
      tester,
      child: const TasbihHubScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '32_tesbih_zikir_taslari.png');

    // 33. İyilik Bahçesi (3D Zeytin Ağacı + Aktif Anlık Niyet)
    await _mountScreen(
      tester,
      child: const GoodnessGardenScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    final Finder firstDeed =
        find.byKey(const ValueKey<String>('garden_deed_family_0'));
    if (firstDeed.evaluate().isNotEmpty) {
      await tester.tap(firstDeed.first, warnIfMissed: false);
      await _pumpAndLoad(tester, rounds: 2);
    }
    await _savePng(tester, '33_iyilik_bahcesi_3d_zeytin.png');

    // 34. Namaz Rehberi (3D Rükün Görselleri + 4 Gerçek Ses)
    await _mountScreen(
      tester,
      child: const NamazOgrenScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '34_namaz_rehberi_3d.png');

    // 35. Akademi — Elif-Ba & Dinimi Öğreniyorum
    await _mountScreen(
      tester,
      child: const ElifbaScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '35_akademi_elifba.png');

    await _mountScreen(
      tester,
      child: const DinimiOgreniyorumScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '36_akademi_dinimi_ogreniyorum.png');

    // 37. Besmele Defteri & Yerli Rehber
    await _mountScreen(
      tester,
      child: const BesmeleDefteriScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '37_besmele_defteri_notlar.png');

    await _mountScreen(
      tester,
      child: const YerliRehberScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '38_yerli_uretim_rehberi.png');

    // 39. Ayarlar (Üst + Depolama "İndirilen Sesli Anlatımları Temizle")
    await _mountScreen(
      tester,
      child: const SettingsScreen(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
    );
    await _savePng(tester, '39_ayarlar_ust.png');
    final Finder settingsScroll = find.byType(Scrollable);
    if (settingsScroll.evaluate().isNotEmpty) {
      await tester.drag(settingsScroll.first, const Offset(0, -1400));
      await _pumpAndLoad(tester, rounds: 1);
      await tester.drag(settingsScroll.first, const Offset(0, -1400));
      await _pumpAndLoad(tester, rounds: 2);
      await _savePng(tester, '40_ayarlar_depolama_temizlik.png');
    }
  });

  testWidgets('02 — Akıcı 30fps MP4 Ekran Kayıtları (5 B-Roll Klip)',
      (WidgetTester tester) async {
    if (mode == 'shots') return;

    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    final ({NarrationAudioService service, Directory tempDir}) narr =
        await _buildShowcaseNarrationService();
    final _ShowcaseNarrationEngine engine = _ShowcaseNarrationEngine();
    addTearDown(() async {
      await db.close();
      try {
        if (narr.tempDir.existsSync()) {
          await narr.tempDir.delete(recursive: true);
        }
      } catch (_) {}
    });

    // Gerçek video piksel boyutunu ölç
    await _mountScreen(
      tester,
      child: const MainShell(),
      db: db,
      narrationService: narr.service,
      narrationEngine: engine,
      pixelRatio: _kVideoPixelRatio,
    );
    final RenderRepaintBoundary probe =
        _kCaptureKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ({int w, int h}) dims = (await tester.runAsync(() async {
      final ui.Image im = await probe.toImage(pixelRatio: _kVideoPixelRatio);
      final int w = im.width;
      final int h = im.height;
      im.dispose();
      return (w: w, h: h);
    }))!;

    // ── KLİP 1: Vakit + Takvim Yaprağı Yırtma + Kaydırma + Karanlık Mod (~8s) ──
    {
      final _FfmpegFrameRecorder rec = await _FfmpegFrameRecorder.start(
        '${_kVideosDir.path}/clip_01_vakit_takvim_ve_tema.mp4',
        dims.w,
        dims.h,
      );
      final ProviderContainer c = await _mountScreen(
        tester,
        child: const MainShell(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 28); // ~0.9s açılış
      // Takvim yaprağını sürükleyip yırt (ertesi güne geçiş)
      final Finder tear = find.byKey(const ValueKey<String>('vakit_tear_gesture'));
      if (tear.evaluate().isNotEmpty) {
        final TestGesture g = await tester.startGesture(tester.getCenter(tear));
        for (int i = 0; i < 16; i++) {
          await g.moveBy(const Offset(-14, 0));
          await tester.pump(const Duration(milliseconds: 33));
          await rec.captureFrame(tester);
        }
        await g.up();
        for (int i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 33));
          await rec.captureFrame(tester);
        }
      }
      await rec.captureFrame(tester, repeat: 18);
      // Aşağı yumuşak kaydırma
      final Finder sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        await _smoothScroll(tester, rec, sc, -440, 48);
        await rec.captureFrame(tester, repeat: 24);
        await _smoothScroll(tester, rec, sc, 440, 32);
      }
      // Karanlık moda yumuşak geçiş
      await c.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      await _precacheVisibleImages(tester);
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 33));
        await rec.captureFrame(tester);
      }
      await rec.captureFrame(tester, repeat: 40);
      await rec.finish(tester);
    }

    // ── KLİP 2: Keşfet + Kıssa Okuyucu + Canlı Sesli Dinle Çubuğu (~8.5s) ──
    {
      final _FfmpegFrameRecorder rec = await _FfmpegFrameRecorder.start(
        '${_kVideosDir.path}/clip_02_kesfet_ve_sesli_kissa.mp4',
        dims.w,
        dims.h,
      );
      await _mountScreen(
        tester,
        child: const MainShell(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
        initialMainTab: 1,
      );
      await rec.captureFrame(tester, repeat: 30);
      final Finder scExp = find.byType(Scrollable);
      if (scExp.evaluate().isNotEmpty) {
        await _smoothScroll(tester, rec, scExp, -280, 36);
        await rec.captureFrame(tester, repeat: 15);
      }
      // Kıssa okuyucuya geç & canlı Sesli Dinle ilerlemesini göster
      final Map<String, dynamic> kissalarRaw = jsonDecode(
        File('assets/data/kissalar.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final KissaStory story = KissaStory.fromJson(
        (kissalarRaw['stories'] as List<dynamic>).first as Map<String, dynamic>,
        'tr',
      );
      final ProviderContainer ck = await _mountScreen(
        tester,
        child: KissaReaderScreen(story: story),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 20);
      // Oynat ve ilerleme çubuğunu akıcı ilerlet
      await tester.runAsync(() async {
        await ck.read(narrationAudioControllerProvider.notifier).playItem(
              itemId: story.id,
              category: 'kissalar',
              title: story.title,
            );
      });
      for (int sec = 4; sec <= 24; sec++) {
        await tester.runAsync(() async {
          await ck
              .read(narrationAudioControllerProvider.notifier)
              .seekTo(Duration(seconds: sec));
        });
        if (sec == 14) {
          await tester.runAsync(() async {
            await ck
                .read(narrationAudioControllerProvider.notifier)
                .setSpeed(1.25);
          });
        }
        await tester.pump(const Duration(milliseconds: 33));
        await rec.captureFrame(tester, repeat: 3);
      }
      await tester.runAsync(() async {
        await ck.read(narrationAudioControllerProvider.notifier).pause();
      });
      // Metni aşağı kaydırıp hisseleri göster
      final Finder kList = find.byKey(const ValueKey<String>('kissa_reader_list'));
      if (kList.evaluate().isNotEmpty) {
        await _smoothScroll(tester, rec, kList, -360, 46);
      }
      await rec.captureFrame(tester, repeat: 28);
      await rec.finish(tester);
    }

    // ── KLİP 3: 5 İlim Oyunu + Dönen Zarsız Usturlap Çarkı + Tabu (~8.5s) ──
    {
      final _FfmpegFrameRecorder rec = await _FfmpegFrameRecorder.start(
        '${_kVideosDir.path}/clip_03_oyunlar_ve_usturlap.mp4',
        dims.w,
        dims.h,
      );
      await _mountScreen(
        tester,
        child: const MainShell(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
        initialMainTab: 3,
      );
      await rec.captureFrame(tester, repeat: 30);
      final Finder scG = find.byType(Scrollable);
      if (scG.evaluate().isNotEmpty) {
        await _smoothScroll(tester, rec, scG, -260, 32);
        await rec.captureFrame(tester, repeat: 15);
      }
      // Menzil & Hikmet + Usturlap Çarkını Çevir!
      await _mountScreen(
        tester,
        child: const LudoGameScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 24);
      final Finder spinBtn =
          find.byKey(const ValueKey<String>('menzil_spin_button'));
      if (spinBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(spinBtn);
        await tester.pump(const Duration(milliseconds: 33));
        await tester.tap(spinBtn);
        for (int i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 33));
          await rec.captureFrame(tester);
        }
      }
      await rec.captureFrame(tester, repeat: 25);
      // Kelâm & Kavram Tabu kartı
      await _mountScreen(
        tester,
        child: const TabooGameScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 48);
      await rec.finish(tester);
    }

    // ── KLİP 4: İbadet + Zikir Taşları + 3D Zeytin Bahçesi + 3D Namaz (~8.5s) ──
    {
      final _FfmpegFrameRecorder rec = await _FfmpegFrameRecorder.start(
        '${_kVideosDir.path}/clip_04_ibadet_tesbih_ve_bahce.mp4',
        dims.w,
        dims.h,
      );
      await _mountScreen(
        tester,
        child: const MainShell(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
        initialMainTab: 4,
      );
      await rec.captureFrame(tester, repeat: 40);
      await _mountScreen(
        tester,
        child: const TasbihHubScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 24);
      // Zikir taşına birkaç kez dokunarak canlı sayaç + animasyon çek
      final Offset beadTap = Offset(_kLogicalPhone.width / 2, 470);
      for (int k = 0; k < 5; k++) {
        await tester.tapAt(beadTap);
        for (int f = 0; f < 10; f++) {
          await tester.pump(const Duration(milliseconds: 33));
          await rec.captureFrame(tester);
        }
      }
      // 3D Zeytin İyilik Bahçesi
      await _mountScreen(
        tester,
        child: const GoodnessGardenScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 55);
      // 3D Namaz Rehberi
      await _mountScreen(
        tester,
        child: const NamazOgrenScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 60);
      await rec.finish(tester);
    }

    // ── KLİP 5: Cuma Kart Stüdyosu Şablon Geçişleri + Kıble Pusulası (~8s) ──
    {
      final _FfmpegFrameRecorder rec = await _FfmpegFrameRecorder.start(
        '${_kVideosDir.path}/clip_05_cuma_kartlari_ve_kible.mp4',
        dims.w,
        dims.h,
      );
      await _mountScreen(
        tester,
        child: const FridayMessagesScreen(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
      );
      await rec.captureFrame(tester, repeat: 38);
      final Finder shuf =
          find.byKey(const ValueKey<String>('friday_shuffle_template_btn'));
      for (int s = 0; s < 3; s++) {
        if (shuf.evaluate().isNotEmpty) {
          await tester.tap(shuf);
          await _precacheVisibleImages(tester);
          for (int f = 0; f < 8; f++) {
            await tester.pump(const Duration(milliseconds: 33));
            await rec.captureFrame(tester);
          }
          await rec.captureFrame(tester, repeat: 28);
        }
      }
      // Kıble Pusulası Aydınlık -> Karanlık
      final ProviderContainer cq = await _mountScreen(
        tester,
        child: const MainShell(),
        db: db,
        narrationService: narr.service,
        narrationEngine: engine,
        pixelRatio: _kVideoPixelRatio,
        initialMainTab: 2,
      );
      await rec.captureFrame(tester, repeat: 38);
      await cq.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      await _precacheVisibleImages(tester);
      await rec.captureFrame(tester, repeat: 48);
      await rec.finish(tester);
    }
  });
}
