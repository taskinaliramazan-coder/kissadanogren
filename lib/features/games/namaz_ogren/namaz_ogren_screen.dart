import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../../core/widgets/pattern_painters.dart';

enum _NamazPosture { qiyam, ruku, sujud, qada }

/// Şartname Bölüm 5.4 — Namaz Öğren (4 Alt Sekme + Erkek/Kadın Vektör Duruş + 2 Mini Oyun).
class NamazOgrenScreen extends ConsumerStatefulWidget {
  const NamazOgrenScreen({super.key});

  @override
  ConsumerState<NamazOgrenScreen> createState() => _NamazOgrenScreenState();
}

class _NamazOgrenScreenState extends ConsumerState<NamazOgrenScreen> {
  int _pillIndex = 0; // 0: Abdest, 1: 5 Vakit, 2: Sure & Dualar, 3: Mini Oyunlar
  bool _isFemaleGuide = false;
  _NamazPosture _selectedPosture = _NamazPosture.qiyam;

  // Mini Oyun 1: Sırayı Doğru Diz
  static const List<String> _orderedRukunler = <String>[
    'İftitah Tekbiri',
    'Kıyam (Ayakta Duruş)',
    'Kıraat (Sure Okuma)',
    'Rükû (Eğilme)',
    'Secde (İki Secde)',
    'Ka’de ve Selam',
  ];
  final List<int> _shuffledRukunler = <int>[3, 0, 5, 1, 4, 2];
  int _nextRukunStep = 0;

  // Mini Oyun 2: Hangi Rükünde Ne Okunur?
  int _matchQuestionIndex = 0;
  int? _selectedMatchOption;
  int _matchScore = 0;

  static const List<({String prompt, List<String> options, int answer, String note})>
      _ruknQuestions =
      <({String prompt, List<String> options, int answer, String note})>[
    (
      prompt: '"Sübhâne Rabbiye’l-Azîm" zikri hangi rükünde okunur?',
      options: <String>['Rükû', 'Secde', 'Ka’de'],
      answer: 0,
      note: 'Rükûda en az üç defa "Sübhâne Rabbiye’l-Azîm" okunur.',
    ),
    (
      prompt: '"Sübhâne Rabbiye’l-A’lâ" tesbihi hangi rükünde okunur?',
      options: <String>['Kıyam', 'Secde', 'İftitah Tekbiri'],
      answer: 1,
      note: 'Secdede en az üç defa "Sübhâne Rabbiye’l-A’lâ" denir.',
    ),
    (
      prompt: '"Ettehiyyâtü" duası namazın hangi bölümünde okunur?',
      options: <String>['Rükû', 'Oturuş (Ka’de)', 'Kamet'],
      answer: 1,
      note: 'İlk ve son oturuşta (Ka’de) Ettehiyyâtü duası okunur.',
    ),
  ];

  static const List<
      ({
        String title,
        String arabic,
        String reading,
        String meal,
        String? audioAsset,
      })> _prayerDuas =
      <({
        String title,
        String arabic,
        String reading,
        String meal,
        String? audioAsset,
      })>[
    (
      title: 'Fâtiha Suresi',
      arabic:
          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
      reading:
          'Elhamdü lillâhi rabbil âlemîn. Errahmânirrahîm. Mâliki yevmiddîn. İyyâke na’büdü ve iyyâke nesta’în. İhdinessırâtal müstakîm...',
      meal:
          'Hamd, âlemlerin Rabbi, Rahmân, Rahîm, hesap ve ceza gününün sahibi Allah’a mahsustur. Yalnız sana ibadet eder ve yalnız senden yardım dileriz...',
      audioAsset: 'assets/audio/surahs/fatiha.mp3',
    ),
    (
      title: 'İhlâs Suresi',
      arabic:
          'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
      reading:
          'Kul hüvallâhü ehad. Allâhüssamed. Lem yelid ve lem yûled. Ve lem yekün lehû küfüven ehad.',
      meal:
          'De ki: O Allah birdir. Allah sameddir. O doğurmamış ve doğmamıştır. Hiçbir şey O’na denk değildir.',
      audioAsset: 'assets/audio/surahs/ihlas.mp3',
    ),
    (
      title: 'Kevser Suresi',
      arabic:
          'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ ۝ فَصَلِّ لِرَبِّكَ وَانْحَرْ ۝ إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ',
      reading:
          'İnnâ a’taynâkel-kevser. Fesalli lirabbike venhar. İnne şânieke hüvel-ebter.',
      meal:
          'Şüphesiz biz sana Kevser’i verdik. O hâlde Rabbin için namaz kıl, kurban kes. Doğrusu sana buğzeden, soyu kesik olanın ta kendisidir.',
      audioAsset: 'assets/audio/surahs/kevser.mp3',
    ),
    (
      title: 'Rabbenâ Âtinâ',
      arabic:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      reading:
          'Rabbenâ âtinâ fiddünyâ haseneten ve fil-âhirati haseneten ve kınâ azâbennâr.',
      meal:
          'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru. (Bakara, 201)',
      audioAsset: 'assets/audio/surahs/rabbena.mp3',
    ),
    (
      title: 'Sübhâneke',
      arabic:
          'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
      reading:
          'Sübhânekellâhümme ve bi-hamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe ğayruk.',
      meal:
          'Allah’ım! Seni eksik sıfatlardan tenzih eder, hamdinle överim. Senin adın mübarektir, şanın yücedir. Senden başka ilah yoktur.',
      audioAsset: null,
    ),
    (
      title: 'Ettehiyyâtü (Tahiyyat)',
      arabic:
          'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
      reading:
          'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühennebiyyü ve rahmetullâhi ve berekâtüh...',
      meal:
          'Dil, beden ve mal ile yapılan bütün ibadetler Allah’a mahsustur. Ey Peygamber! Allah’ın selamı, rahmeti ve bereketi senin üzerine olsun...',
      audioAsset: null,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;
    final Color brass = isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('moduleAbdestNamazTitle'))),
      body: SafeArea(
        child: ListView(
        key: const ValueKey<String>('namaz_ogren_screen'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          // 4 Sade Üst Hap
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (int i, String label) in const <(int, String)>[
                (0, 'Abdest & Gusül'),
                (1, '5 Vakit Namaz'),
                (2, 'Sure & Dualar'),
                (3, 'Mini Oyunlar'),
              ])
                ChoiceChip(
                  key: ValueKey<String>('namaz_pill_$i'),
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _pillIndex == i,
                  onSelected: (_) => setState(() => _pillIndex = i),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (_pillIndex == 0) ...[
            const SemseBrassHeader(
              title: 'Abdest, Gusül ve Teyemmüm',
              subtitle: 'Diyanet İşleri Başkanlığı ilmihal esasları',
            ),
            const SizedBox(height: 10),
            const TezhipFrameBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Abdestin 4 Farzı (Mâide, 6)',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 6),
                  Text('1. Yüzü saç bitiminden çene altına kadar yıkamak.'),
                  Text('2. Kolları dirseklerle beraber yıkamak.'),
                  Text('3. Başın en az dörtte birini ıslak elle meshetmek.'),
                  Text('4. Ayakları topuklarla beraber yıkamak.'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Guslün 3 Farzı',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text('1. Ağıza bol su verip boğaza kadar çalkalamak (Mazmaza).'),
                    Text('2. Burna genze kadar su çekip temizlemek (İstinşak).'),
                    Text('3. Bütün bedeni iğne ucu kadar kuru yer kalmadan yıkamak.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Teyemmümün 2 Farzı',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text('1. Teyemmüm için kalben niyet etmek.'),
                    Text(
                        '2. İki eli temiz toprağa vurup önce yüzü, ikinci vuruşta kolları meshetmek.'),
                  ],
                ),
              ),
            ),
          ] else if (_pillIndex == 1) ...[
            SemseBrassHeader(
              title: 'Adım Adım Namaz Duruşları',
              subtitle: _isFemaleGuide
                  ? 'Hanımlar için Diyanet namaz duruşu rehberi'
                  : 'Erkekler için Diyanet namaz duruşu rehberi',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    key: const ValueKey<String>('namaz_gender_toggle'),
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: false, label: Text('Erkek')),
                      ButtonSegment<bool>(value: true, label: Text('Kadın')),
                    ],
                    selected: <bool>{_isFemaleGuide},
                    onSelectionChanged: (Set<bool> s) =>
                        setState(() => _isFemaleGuide = s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TezhipFrameBox(
              child: Column(
                children: [
                  SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _PrayerPosturePainter(
                        posture: _selectedPosture,
                        isFemale: _isFemaleGuide,
                        primary: scheme.primary,
                        copper: copper,
                        brass: brass,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final (_NamazPosture p, String lbl)
                          in const <(_NamazPosture, String)>[
                        (_NamazPosture.qiyam, 'Kıyam'),
                        (_NamazPosture.ruku, 'Rükû'),
                        (_NamazPosture.sujud, 'Secde'),
                        (_NamazPosture.qada, 'Oturuş'),
                      ])
                        ChoiceChip(
                          key: ValueKey<String>('posture_${p.name}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(lbl),
                          selected: _selectedPosture == p,
                          onSelected: (_) =>
                              setState(() => _selectedPosture = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _postureDescription(_selectedPosture, _isFemaleGuide),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('5 Vakit Namaz Rekât Cetveli',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('• Sabah: 2 Sünnet + 2 Farz = 4 Rekât'),
                    Text('• Öğle: 4 İlk Sünnet + 4 Farz + 2 Son Sünnet = 10 Rekât'),
                    Text('• İkindi: 4 Sünnet + 4 Farz = 8 Rekât'),
                    Text('• Akşam: 3 Farz + 2 Sünnet = 5 Rekât'),
                    Text('• Yatsı: 4 İlk Sünnet + 4 Farz + 2 Son Sünnet + 3 Vitir = 13 Rekât'),
                  ],
                ),
              ),
            ),
          ] else if (_pillIndex == 2) ...[
            const SemseBrassHeader(
              title: 'Namaz Sure ve Duaları',
              subtitle: 'Arapça metin, okunuş, Diyanet meali ve sesli tekrar',
            ),
            const SizedBox(height: 10),
            for (final item in _prayerDuas)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontFamily: AppTheme.displayFontFamily,
                              ),
                            ),
                          ),
                          if (item.audioAsset != null)
                            IconButton(
                              tooltip: 'Gerçek Tilaveti Dinle',
                              icon: Icon(
                                Icons.play_circle_fill_rounded,
                                color: AppColors.accentQuran
                                    .foreground(theme.brightness),
                                size: 28,
                              ),
                              onPressed: () => ref
                                  .read(audioPlayerControllerProvider.notifier)
                                  .togglePlay(
                                    contentId: 'namaz_dua_${item.title}',
                                    audioAsset: item.audioAsset,
                                    fallbackText: '',
                                    title: item.title,
                                    subtitle: 'Kâri: Mişâri Râşid el-Afâsî',
                                    sourceTag: 'namaz',
                                  ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.arabicFontFamily,
                          fontSize: 22,
                          height: 1.75,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.reading,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(item.meal, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
          ] else ...[
            // Mini Oyun 1: Sırayı Doğru Diz
            SemseBrassHeader(
              title: 'Oyun 1 · Sırayı Doğru Diz',
              subtitle:
                  'Namaz rükünlerini sırayla seç ($_nextRukunStep / ${_orderedRukunler.length})',
              trailing: TextButton(
                onPressed: () => setState(() => _nextRukunStep = 0),
                child: const Text('Sıfırla'),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final int idx in _shuffledRukunler)
                  FilledButton.tonal(
                    key: ValueKey<String>('namaz_order_$idx'),
                    onPressed: idx < _nextRukunStep
                        ? null
                        : () {
                            if (idx == _nextRukunStep) {
                              PlatformContentAudioService.playSuccessChimeSound();
                              setState(() => _nextRukunStep++);
                            }
                          },
                    child: Text(
                      idx < _nextRukunStep
                          ? '${idx + 1}. ${_orderedRukunler[idx]} ✓'
                          : _orderedRukunler[idx],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // Mini Oyun 2: Hangi Rükünde Ne Okunur?
            SemseBrassHeader(
              title: 'Oyun 2 · Hangi Rükünde Ne Okunur?',
              subtitle: 'Doğru cevap: $_matchScore',
            ),
            const SizedBox(height: 10),
            Builder(
              builder: (BuildContext context) {
                final q = _ruknQuestions[_matchQuestionIndex % _ruknQuestions.length];
                return TezhipFrameBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(q.prompt, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (int i = 0; i < q.options.length; i++)
                            ChoiceChip(
                              key: ValueKey<String>('namaz_match_opt_$i'),
                              label: Text(q.options[i]),
                              selected: _selectedMatchOption == i,
                              onSelected: (_) {
                                setState(() {
                                  if (_selectedMatchOption == null &&
                                      i == q.answer) {
                                    PlatformContentAudioService
                                        .playSuccessChimeSound();
                                    _matchScore++;
                                  }
                                  _selectedMatchOption = i;
                                });
                              },
                            ),
                        ],
                      ),
                      if (_selectedMatchOption != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _selectedMatchOption == q.answer
                              ? 'Doğru! ${q.note}'
                              : 'Bilgi Notu: ${q.note}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _selectedMatchOption == q.answer
                                ? scheme.primary
                                : copper,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => setState(() {
                              _matchQuestionIndex =
                                  (_matchQuestionIndex + 1) % _ruknQuestions.length;
                              _selectedMatchOption = null;
                            }),
                            child: const Text('Sonraki Soru'),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ],
        ),
      ),
    );
  }

  String _postureDescription(_NamazPosture p, bool female) {
    return switch (p) {
      _NamazPosture.qiyam => female
          ? 'Kıyam: Tekbirde eller omuz hizasına kaldırılır, ardından sağ el sol elin üstünde göğüs üzerine bağlanır.'
          : 'Kıyam: Tekbirde başparmaklar kulak yumuşağına değdirilir, ardından eller göbek altında bağlanır.',
      _NamazPosture.ruku => female
          ? 'Rükû: Dizler hafifçe kırılır, eller dizlerin üzerine konur ve üç defa "Sübhâne Rabbiye’l-Azîm" okunur.'
          : 'Rükû: Sırt düz olacak şekilde eğilinir, parmaklar açıkça dizleri kavrar ve "Sübhâne Rabbiye’l-Azîm" okunur.',
      _NamazPosture.sujud => female
          ? 'Secde: Kollar yanlara bitiştirilip toplu bir duruşla alın ve burun yere konur; "Sübhâne Rabbiye’l-A’lâ" okunur.'
          : 'Secde: Alın, burun, eller, dizler ve ayak parmakları yere değdirilir; dirsekler yerden yüksek tutulur.',
      _NamazPosture.qada => female
          ? 'Oturuş (Ka’de): Ayaklar sağ tarafa çıkarılarak oturulur, eller uyluklar üzerinde dizlere doğru uzatılır.'
          : 'Oturuş (Ka’de): Sol ayak yere yayılıp üzerine oturulur, sağ ayak parmakları kıbleye dönük dik tutulur.',
    };
  }
}

class _PrayerPosturePainter extends CustomPainter {
  const _PrayerPosturePainter({
    required this.posture,
    required this.isFemale,
    required this.primary,
    required this.copper,
    required this.brass,
  });

  final _NamazPosture posture;
  final bool isFemale;
  final Color primary;
  final Color copper;
  final Color brass;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width * 0.5;
    final double floorY = size.height * 0.86;

    // Seccade zemini çizgisi
    canvas.drawLine(
      Offset(cx - 88, floorY),
      Offset(cx + 88, floorY),
      Paint()
        ..color = brass
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    final Paint bodyPaint = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint headPaint = Paint()
      ..color = copper
      ..style = PaintingStyle.fill;

    switch (posture) {
      case _NamazPosture.qiyam:
        // Ayakta dik figür
        canvas.drawCircle(Offset(cx, floorY - 96), 10, headPaint);
        canvas.drawLine(Offset(cx, floorY - 84), Offset(cx, floorY - 38), bodyPaint);
        canvas.drawLine(Offset(cx, floorY - 38), Offset(cx - 8, floorY), bodyPaint);
        canvas.drawLine(Offset(cx, floorY - 38), Offset(cx + 8, floorY), bodyPaint);
        // Kollar (kadın göğüs üstü, erkek göbek altı)
        final double armY = isFemale ? floorY - 68 : floorY - 52;
        canvas.drawLine(Offset(cx, floorY - 76), Offset(cx + 14, armY), bodyPaint);
      case _NamazPosture.ruku:
        // Eğilme duruşu
        final double bendY = isFemale ? floorY - 58 : floorY - 46;
        canvas.drawCircle(Offset(cx + 42, bendY - 4), 10, headPaint);
        canvas.drawLine(Offset(cx - 12, floorY - 46), Offset(cx + 30, bendY), bodyPaint);
        canvas.drawLine(Offset(cx - 12, floorY - 46), Offset(cx - 12, floorY), bodyPaint);
        canvas.drawLine(Offset(cx + 14, bendY + 2), Offset(cx - 4, floorY - 22), bodyPaint);
      case _NamazPosture.sujud:
        // Secde duruşu
        canvas.drawCircle(Offset(cx + 42, floorY - 10), 9.5, headPaint);
        final Path back = Path()
          ..moveTo(cx - 34, floorY - 4)
          ..lineTo(cx - 10, floorY - 30)
          ..quadraticBezierTo(cx + 12, floorY - 36, cx + 32, floorY - 12);
        canvas.drawPath(back, bodyPaint);
      case _NamazPosture.qada:
        // Oturuş duruşu
        canvas.drawCircle(Offset(cx - 12, floorY - 64), 10, headPaint);
        canvas.drawLine(Offset(cx - 12, floorY - 52), Offset(cx - 12, floorY - 14), bodyPaint);
        canvas.drawLine(Offset(cx - 12, floorY - 14), Offset(cx + 22, floorY - 8), bodyPaint);
        canvas.drawLine(Offset(cx + 22, floorY - 8), Offset(cx - 26, floorY - 2), bodyPaint);
        canvas.drawLine(Offset(cx - 12, floorY - 42), Offset(cx + 14, floorY - 16), bodyPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PrayerPosturePainter oldDelegate) {
    return oldDelegate.posture != posture ||
        oldDelegate.isFemale != isFemale ||
        oldDelegate.primary != primary;
  }
}
