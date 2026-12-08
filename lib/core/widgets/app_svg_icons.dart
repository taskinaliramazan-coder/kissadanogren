import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_visual_kit.dart';

/// Referans görsellerdeki iki tonlu (adaçayı `#4F948A` + sis beyazı `#E4ECEA`)
/// tutarlı ikon kimlikleri — merkezi 45'li şeffaf `.webp` `PremiumIcon` sistemine bağlıdır.
enum AppSvgIconName {
  quran('assets/icons/quran.svg'),
  tasbih('assets/icons/tasbih.svg'),
  mosques('assets/icons/mosques.svg'),
  imsakiye('assets/icons/imsakiye.svg'),
  kissa('assets/icons/kissa.svg'),
  garden('assets/icons/garden.svg'),
  qibla('assets/icons/qibla.svg'),
  notifications('assets/icons/notifications.svg'),
  settings('assets/icons/settings.svg'),
  share('assets/icons/share.svg'),
  navVakit('assets/icons/nav_vakit.svg'),
  navExplore('assets/icons/nav_explore.svg'),
  navQibla('assets/icons/nav_qibla.svg'),
  navGames('assets/icons/nav_games.svg'),
  navWorship('assets/icons/nav_worship.svg'),
  fridayCards('assets/icons/friday_cards.svg'),
  lantern('assets/icons/lantern.svg'),
  bookStar('assets/icons/book_star.svg'),
  elifbaScroll('assets/icons/elifba_scroll.svg'),
  wuduPrayer('assets/icons/wudu_prayer.svg'),
  qadaCheck('assets/icons/qada_check.svg'),
  zakatScale('assets/icons/zakat_scale.svg'),
  alarmBell('assets/icons/alarm_bell.svg'),
  kaaba('assets/icons/kaaba.svg'),
  gameMenzil('assets/icons/game_menzil.svg'),
  gameKelam('assets/icons/game_kelam.svg'),
  gameAtlas('assets/icons/game_atlas.svg'),
  gameMeclis('assets/icons/game_meclis.svg'),
  gameCinar('assets/icons/game_cinar.svg'),
  libraryHub('assets/icons/library_hub.svg'),
  libSiyer('assets/icons/lib_siyer.svg'),
  libHadis('assets/icons/lib_hadis.svg'),
  libSahabe('assets/icons/lib_sahabe.svg'),
  libKavram('assets/icons/lib_kavram.svg'),
  libIlmihal('assets/icons/lib_ilmihal.svg'),
  libBooks('assets/icons/lib_books.svg'),
  notes('assets/icons/notes.svg');

  const AppSvgIconName(this.assetPath);

  final String assetPath;

  /// 45'li özgün şeffaf `.webp` premium ikon sistemindeki birebir karşılık.
  PremiumIconId get premiumIcon => switch (this) {
        AppSvgIconName.quran => PremiumIconId.kuran,
        AppSvgIconName.tasbih => PremiumIconId.tesbih,
        AppSvgIconName.mosques => PremiumIconId.camiler,
        AppSvgIconName.imsakiye => PremiumIconId.imsakiye,
        AppSvgIconName.kissa => PremiumIconId.kissalar,
        AppSvgIconName.garden => PremiumIconId.iyilikBahcesi,
        AppSvgIconName.qibla => PremiumIconId.navKible,
        AppSvgIconName.notifications => PremiumIconId.bildirim,
        AppSvgIconName.settings => PremiumIconId.ayarlar,
        AppSvgIconName.share => PremiumIconId.paylas,
        AppSvgIconName.navVakit => PremiumIconId.navVakit,
        AppSvgIconName.navExplore => PremiumIconId.navKesfet,
        AppSvgIconName.navQibla => PremiumIconId.navKible,
        AppSvgIconName.navGames => PremiumIconId.navOyunlar,
        AppSvgIconName.navWorship => PremiumIconId.navIbadet,
        AppSvgIconName.fridayCards => PremiumIconId.cumaKartlari,
        AppSvgIconName.lantern => PremiumIconId.tefekkurHal,
        AppSvgIconName.bookStar => PremiumIconId.dinimiOgreniyorum,
        AppSvgIconName.elifbaScroll => PremiumIconId.akademiTest,
        AppSvgIconName.wuduPrayer => PremiumIconId.namaz,
        AppSvgIconName.qadaCheck => PremiumIconId.kaza,
        AppSvgIconName.zakatScale => PremiumIconId.zekat,
        AppSvgIconName.alarmBell => PremiumIconId.bildirim,
        AppSvgIconName.kaaba => PremiumIconId.navKible,
        AppSvgIconName.gameMenzil => PremiumIconId.navOyunlar,
        AppSvgIconName.gameKelam => PremiumIconId.tabuKavram,
        AppSvgIconName.gameAtlas => PremiumIconId.usturlapAtlas,
        AppSvgIconName.gameMeclis => PremiumIconId.ilimMeclisi,
        AppSvgIconName.gameCinar => PremiumIconId.minikCinarlar,
        AppSvgIconName.libraryHub => PremiumIconId.klasikKitaplar,
        AppSvgIconName.libSiyer => PremiumIconId.siyer,
        AppSvgIconName.libHadis => PremiumIconId.sahabeAlimler,
        AppSvgIconName.libSahabe => PremiumIconId.sahabeAlimler,
        AppSvgIconName.libKavram => PremiumIconId.sozlukArama,
        AppSvgIconName.libIlmihal => PremiumIconId.ilmihal,
        AppSvgIconName.libBooks => PremiumIconId.klasikKitaplar,
        AppSvgIconName.notes => PremiumIconId.notlar,
      };
}

/// 45'li şeffaf `.webp` premium ikon sistemine (`PremiumIcon`) doğrudan bağlı
/// merkezi ikon bileşeni (`AppSvgIconName` geriye dönük uyumluluğunu korur).
class AppSvgIcon extends StatelessWidget {
  const AppSvgIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.sageColor,
    this.mistColor,
    this.onGradient = false,
    this.muted = false,
  });

  final AppSvgIconName icon;
  final double size;
  final Color? sageColor;
  final Color? mistColor;
  final bool onGradient;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return PremiumIcon(
      icon.premiumIcon,
      size: size,
      muted: muted,
    );
  }
}

/// Kıble Pusulası merkezindeki mihrap kemerli, püsküllü ve hizalanma parıltılı
/// şık seccade vektörü (`qibla_compass_view.dart`).
class AppSeccadeSvg extends StatelessWidget {
  const AppSeccadeSvg({
    super.key,
    this.width = 128,
    this.height = 178,
    this.aligned = false,
  });

  final double width;
  final double height;
  final bool aligned;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SeccadeRugPainter(
          isDark: isDark,
          aligned: aligned,
        ),
      ),
    );
  }
}

class _SeccadeRugPainter extends CustomPainter {
  const _SeccadeRugPainter({
    required this.isDark,
    required this.aligned,
  });

  final bool isDark;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double tasselH = h * 0.065;
    final Rect rugRect = Rect.fromLTWH(
      w * 0.08,
      tasselH,
      w * 0.84,
      h - tasselH * 2,
    );

    final Color topColor = aligned
        ? AppColors.sagePrimary
        : (isDark ? const Color(0xFF2B4D54) : const Color(0xFF4F948A));
    final Color botColor = aligned
        ? AppColors.slateBluePrimary
        : (isDark ? const Color(0xFF1E3342) : const Color(0xFF3E698C));
    final Color lineColor = aligned
        ? const Color(0xFFF3FAF8)
        : const Color(0xFFE4ECEA).withValues(alpha: 0.86);

    // Üst & alt ince ipek püsküller
    final Paint tasselPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const int tasselCount = 11;
    for (int i = 0; i < tasselCount; i++) {
      final double tx = rugRect.left +
          rugRect.width * ((i + 0.5) / tasselCount);
      canvas.drawLine(
        Offset(tx, rugRect.top),
        Offset(tx, rugRect.top - tasselH * 0.85),
        tasselPaint,
      );
      canvas.drawLine(
        Offset(tx, rugRect.bottom),
        Offset(tx, rugRect.bottom + tasselH * 0.85),
        tasselPaint,
      );
    }

    // Seccade gövdesi
    final RRect rugRRect = RRect.fromRectAndRadius(
      rugRect,
      Radius.circular(w * 0.09),
    );
    canvas.drawRRect(
      rugRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[topColor, botColor],
        ).createShader(rugRect),
    );

    // İç bordür
    final Rect inner = rugRect.deflate(w * 0.065);
    final Paint strokePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner, Radius.circular(w * 0.055)),
      strokePaint,
    );

    // Mihrap kemeri (Kıble yönünü gösteren üst sivri tepe)
    final double cx = inner.center.dx;
    final double archBottom = inner.bottom - inner.height * 0.07;
    final double archLeft = inner.left + inner.width * 0.12;
    final double archRight = inner.right - inner.width * 0.12;
    final double shoulderY = inner.top + inner.height * 0.36;
    final double apexY = inner.top + inner.height * 0.11;

    final Path mihrab = Path()
      ..moveTo(archLeft, archBottom)
      ..lineTo(archLeft, shoulderY)
      ..cubicTo(
        archLeft,
        inner.top + inner.height * 0.21,
        cx - inner.width * 0.12,
        inner.top + inner.height * 0.15,
        cx,
        apexY,
      )
      ..cubicTo(
        cx + inner.width * 0.12,
        inner.top + inner.height * 0.15,
        archRight,
        inner.top + inner.height * 0.21,
        archRight,
        shoulderY,
      )
      ..lineTo(archRight, archBottom)
      ..close();

    canvas.drawPath(
      mihrab,
      Paint()
        ..color = Colors.white.withValues(alpha: aligned ? 0.16 : 0.09)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      mihrab,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.65
        ..strokeJoin = StrokeJoin.round,
    );

    // Mihrap içi zarif kandil + tepe yön oku
    canvas.drawLine(
      Offset(cx, apexY + 2),
      Offset(cx, inner.top + inner.height * 0.34),
      Paint()
        ..color = lineColor.withValues(alpha: 0.80)
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      Offset(cx, inner.top + inner.height * 0.39),
      w * 0.055,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(cx, inner.top + inner.height * 0.39),
      w * 0.022,
      Paint()..color = lineColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SeccadeRugPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.aligned != aligned;
}
