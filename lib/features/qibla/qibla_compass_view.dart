import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/safe_3d_asset.dart';
import 'qibla_provider.dart';

/// Referans görseldeki modern, derece çizgili buzlu cam Kıble Pusulası:
/// - Kadran tam merkezinde mihrap kemerli ve püsküllü SVG Seccade (`assets/icons/seccade.svg`)
/// - Üst 12 yönünde Kâbe simgesi; `±5°` hizalanmada adaçayı parıltısı + `✓ Kıbleye Hizalandı` rozeti + `HapticFeedback.mediumImpact()`
/// - Alt kısımda kalın tabular açı (`163.5° Güney`) ve Kâbe'ye mesafe (`1.905 km`).
class QiblaCompassView extends ConsumerStatefulWidget {
  const QiblaCompassView({super.key});

  @override
  ConsumerState<QiblaCompassView> createState() => _QiblaCompassViewState();
}

class _QiblaCompassViewState extends ConsumerState<QiblaCompassView> {
  double _unwrappedHeading = 0.0;
  bool _hasInitialHeading = false;

  void _updateSmoothHeading(double rawHeading) {
    if (!_hasInitialHeading) {
      _unwrappedHeading = rawHeading;
      _hasInitialHeading = true;
      return;
    }
    final double currentMod = ((_unwrappedHeading % 360.0) + 360.0) % 360.0;
    double delta = rawHeading - currentMod;
    if (delta > 180.0) delta -= 360.0;
    if (delta < -180.0) delta += 360.0;
    _unwrappedHeading += delta;
  }

  Future<void> _openManualCityPicker() async {
    final TurkeyCity currentCity = ref.read(selectedCityProvider);
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: currentCity,
        searchFieldKey: const ValueKey<String>('qibla_city_search_field'),
        itemKeyPrefix: 'qibla_city_item_',
      ),
    );
    if (picked != null && mounted) {
      await ref.read(selectedCityProvider.notifier).selectCity(picked);
      ref.read(qiblaControllerProvider.notifier).clearLocationAlert();
    }
  }

  @override
  Widget build(BuildContext context) {
    final QiblaState state = ref.watch(qiblaControllerProvider);
    final QiblaController controller =
        ref.read(qiblaControllerProvider.notifier);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    final double rawHeading =
        state.sensorAvailable ? (state.deviceHeadingDegrees ?? 0.0) : 0.0;
    _updateSmoothHeading(rawHeading);

    final double bearing = state.qiblaBearingDegrees;
    final String cardinalWord = l10n.cardinalWord(bearing);
    final String formattedDistance =
        l10n.formatGroupedInt(state.distanceToKaabaKm.round());
    final String turnHint = _buildTurnHint(state, l10n);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double dialSize =
            math.min(282.0, constraints.maxWidth - 44).clamp(218.0, 282.0);
        final double rugWidth = (dialSize * 0.275).clamp(58.0, 78.0);
        final double rugHeight = rugWidth * 1.5;

        return ListView(
          key: const ValueKey<String>('qibla_compass_view'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            6,
            AppTheme.pageHorizontalPadding,
            112,
          ),
          children: [
            if (state.locationAlertMessage != null) ...[
              AppStandardCard(
                key: const ValueKey<String>('qibla_location_alert_card'),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_off_rounded,
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.sagePrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.locationAlertMessage!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'qibla_open_settings_button',
                          ),
                          onPressed: controller.openDeviceSettings,
                          icon: const Icon(Icons.settings_outlined, size: 17),
                          label: Text(l10n.t('mosquesOpenSettings')),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'qibla_alert_manual_city_button',
                          ),
                          onPressed: _openManualCityPicker,
                          icon: const Icon(
                            Icons.location_city_rounded,
                            size: 17,
                          ),
                          label: Text(l10n.t('qiblaManualCityBtn')),
                        ),
                        FilledButton.icon(
                          key: const ValueKey<String>('qibla_retry_gps_button'),
                          onPressed: controller.refreshFromGps,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: Text(l10n.t('retry')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 1) Cam Pusula Kadranı + Üst 12 Yönü Kâbe + Merkezde Mihrap Kemerli SVG Seccade
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: _unwrappedHeading),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double smoothHeading, _) {
                  final double effectiveHeading =
                      state.sensorAvailable ? smoothHeading : 0.0;
                  final double compassAngle =
                      -effectiveHeading * math.pi / 180.0;
                  final double rugRotationRad = state.sensorAvailable
                      ? (bearing - effectiveHeading) * math.pi / 180.0
                      : 0.0;
                  final List<String> cardinalLabels = <String>[
                    l10n.t('qiblaCardinalN'),
                    l10n.t('qiblaCardinalE'),
                    l10n.t('qiblaCardinalS'),
                    l10n.t('qiblaCardinalW'),
                  ];
                  final double dialRadius = dialSize / 2 - 4;

                  return SizedBox(
                    width: dialSize,
                    height: dialSize,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Derece çizgili buzlu cam kadran
                        Positioned.fill(
                          child: CustomPaint(
                            key: const ValueKey<String>('qibla_compass_dial'),
                            painter: _GlassCompassDialPainter(
                              headingDegrees: effectiveHeading,
                              isAligned: state.isAligned,
                              isDark: isDark,
                            ),
                          ),
                        ),

                        // Blender 3D iğnesiz kadran halkası (60 FPS sensörle birlikte döner)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: compassAngle,
                              child: Opacity(
                                opacity: isDark ? 0.86 : 0.74,
                                child: Safe3DAsset(
                                  key: const ValueKey<String>(
                                    'qibla_3d_dial_ring',
                                  ),
                                  assetPath: Safe3DAsset.qiblaDial,
                                  width: dialSize,
                                  height: dialSize,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                  fallbackBuilder: (_) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Dönen kadranla birlikte hareket eden, her açıda dik kalan K / D / G / B yön harfleri
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: compassAngle,
                              child: Stack(
                                children: [
                                  for (int i = 0; i < 4; i++)
                                    Builder(
                                      builder: (BuildContext ctx) {
                                        const List<double> angles = <double>[
                                          0,
                                          90,
                                          180,
                                          270,
                                        ];
                                        final double rad =
                                            (angles[i] - 90) * math.pi / 180.0;
                                        final double labelR =
                                            dialRadius - (i == 0 ? 46 : 34);
                                        final double cx = dialSize / 2 +
                                            math.cos(rad) * labelR;
                                        final double cy = dialSize / 2 +
                                            math.sin(rad) * labelR;
                                        final Color letterColor = i == 0
                                            ? (state.isAligned
                                                ? AppColors.sageHighlight
                                                : (isDark
                                                    ? AppColors.mistWhite
                                                    : AppColors.inkText))
                                            : (isDark
                                                    ? AppColors.mistWhite
                                                    : AppColors.inkText)
                                                .withValues(alpha: 0.80);
                                        return Positioned(
                                          left: cx - 14,
                                          top: cy - 14,
                                          width: 28,
                                          height: 28,
                                          child: Center(
                                            child: Transform.rotate(
                                              key: ValueKey<String>(
                                                'qibla_cardinal_$i',
                                              ),
                                              angle: -compassAngle,
                                              child: Text(
                                                cardinalLabels[i],
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppTheme.bodyFontFamily,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: letterColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Üst 12 yönü Kâbe simgesi (±5° hizalanmada adaçayı parıltısı)
                        Positioned(
                          top: 8,
                          child: AnimatedContainer(
                            key: const ValueKey<String>('qibla_kaaba_medallion'),
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: state.isAligned
                                  ? AppColors.sagePrimary
                                      .withValues(alpha: 0.34)
                                  : (isDark
                                      ? AppColors.darkSoftSurface
                                          .withValues(alpha: 0.90)
                                      : AppColors.cardSurface
                                          .withValues(alpha: 0.94)),
                              boxShadow: state.isAligned
                                  ? <BoxShadow>[
                                      BoxShadow(
                                        color: AppColors.sageHighlight
                                            .withValues(alpha: 0.65),
                                        blurRadius: 20,
                                        spreadRadius: 4,
                                      ),
                                    ]
                                  : AppShadows.softCard(brightness),
                            ),
                            alignment: Alignment.center,
                            child: const AppSvgIcon(
                              AppSvgIconName.kaaba,
                              size: 24,
                            ),
                          ),
                        ),

                        // Tam merkezde mihrap kemerli ve püsküllü SVG Seccade
                        Container(
                          key: const ValueKey<String>('qibla_prayer_rug_card'),
                          alignment: Alignment.center,
                          child: AnimatedScale(
                            scale: state.isAligned ? 1.05 : 1.0,
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            child: Transform.rotate(
                              angle: rugRotationRad,
                              child: AppSeccadeSvg(
                                key: const ValueKey<String>(
                                  'qibla_prayer_rug_painter',
                                ),
                                width: rugWidth,
                                height: rugHeight,
                                aligned: state.isAligned,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 18),

            // 2) Kalın Tabular Açı + Yön (`163.5° Güney`)
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${bearing.toStringAsFixed(1)}° $cardinalWord',
                  key: const ValueKey<String>('qibla_bearing_value'),
                  maxLines: 1,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTheme.tabularFigures,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // 3) Hizalanma Rozeti (`✓ Kıbleye Hizalandı` / dönüş yönlendirmesi / sensör bilgisi)
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: state.isAligned
                      ? const LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: AppColors.primaryGradient,
                        )
                      : null,
                  color: state.isAligned
                      ? null
                      : (isDark
                          ? AppColors.darkSoftSurface.withValues(alpha: 0.85)
                          : AppColors.lightSoftSurface),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: state.isAligned
                      ? <BoxShadow>[
                          BoxShadow(
                            color: AppColors.sagePrimary
                                .withValues(alpha: isDark ? 0.34 : 0.24),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      state.isAligned
                          ? Icons.check_rounded
                          : (state.sensorAvailable
                              ? Icons.explore_outlined
                              : Icons.sensors_off_rounded),
                      size: 17,
                      color: state.isAligned
                          ? AppColors.cardSurface
                          : (isDark
                              ? AppColors.sageHighlight
                              : AppColors.sagePrimary),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        turnHint,
                        key: const ValueKey<String>('qibla_alignment_status'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: state.isAligned
                              ? AppColors.cardSurface
                              : (isDark
                                  ? AppColors.darkInkText
                                  : AppColors.inkText),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // 4) Kâbe'ye Mesafe (`Kâbe'ye mesafe: 1.905 km`)
            Center(
              child: Text(
                '${l10n.t('qiblaDistanceToKaaba')}: $formattedDistance km',
                key: const ValueKey<String>('qibla_distance_label'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.darkMutedText
                      : AppColors.lightMutedText,
                  fontFeatures: AppTheme.tabularFigures,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 5) Kompakt GPS yenileme & sensörsüz cihazlar için manuel şehir aksiyonu
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                AppTactileScale(
                  key: const ValueKey<String>('qibla_gps_refresh_button'),
                  borderRadius: 99,
                  onTap: state.isRefreshingLocation
                      ? null
                      : controller.refreshFromGps,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.nightCard
                          : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (state.isRefreshingLocation)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(
                            state.isGpsCoordinate
                                ? Icons.gps_fixed_rounded
                                : Icons.my_location_rounded,
                            size: 15,
                            color: isDark
                                ? AppColors.sageHighlight
                                : AppColors.sagePrimary,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          'GPS',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!state.sensorAvailable)
                  AppTactileScale(
                    key: const ValueKey<String>('qibla_manual_city_button'),
                    borderRadius: 99,
                    onTap: _openManualCityPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.nightCard
                            : AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: AppShadows.softCard(brightness),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_city_rounded,
                            size: 15,
                            color: isDark
                                ? AppColors.sageHighlight
                                : AppColors.sagePrimary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l10n.t('qiblaManualCityBtn'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  String _buildTurnHint(QiblaState state, AppL10n l10n) {
    if (!state.sensorAvailable || state.angleDeltaDegrees == null) {
      return l10n.t('qiblaNoSensor');
    }
    if (state.isAligned) {
      return l10n.t('qiblaAligned');
    }
    final double delta = state.angleDeltaDegrees!;
    final int absDeg = delta.abs().round();
    if (l10n.language == AppLanguage.tr) {
      return delta > 0 ? 'Sağa $absDeg° dönün' : 'Sola $absDeg° dönün';
    }
    final String dir =
        delta > 0 ? l10n.t('qiblaTurnRight') : l10n.t('qiblaTurnLeft');
    return '$dir $absDeg°';
  }
}

/// Derece çizgili, ince haç kılavuzlu buzlu cam pusula kadranı.
class _GlassCompassDialPainter extends CustomPainter {
  const _GlassCompassDialPainter({
    required this.headingDegrees,
    required this.isAligned,
    required this.isDark,
  });

  final double headingDegrees;
  final bool isAligned;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 4;
    final Rect circleRect = Rect.fromCircle(center: center, radius: radius);

    // 1) Dairesel cam zemin (radial derinlik + hizalanmada adaçayı ışığı)
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: isDark
              ? <Color>[
                  isAligned
                      ? const Color(0xFF213C3C)
                      : const Color(0xFF17262C),
                  const Color(0xFF121C22),
                  const Color(0xFF1C2930),
                ]
              : <Color>[
                  isAligned
                      ? const Color(0xFFE1F0EC)
                      : const Color(0xFFFAFBFA),
                  const Color(0xFFEFF3F1),
                  const Color(0xFFE2EAE8),
                ],
          stops: const <double>[0.0, 0.72, 1.0],
        ).createShader(circleRect),
    );

    // Dış yumuşak cam halkası
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = (isAligned
                ? AppColors.sageHighlight
                : (isDark ? AppColors.mistWhite : AppColors.slateBluePrimary))
            .withValues(alpha: isAligned ? 0.55 : (isDark ? 0.22 : 0.16))
        ..style = PaintingStyle.stroke
        ..strokeWidth = isAligned ? 2.0 : 1.2,
    );

    // 2) Yatay ve dikey solan kılavuz eksen çizgileri
    final Paint hCrossPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          Colors.transparent,
          (isDark ? AppColors.sageHighlight : AppColors.sagePrimary)
              .withValues(alpha: isAligned ? 0.42 : 0.22),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromLTRB(
          center.dx - radius * 0.72,
          center.dy - 1,
          center.dx + radius * 0.72,
          center.dy + 1,
        ),
      )
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - radius * 0.72, center.dy),
      Offset(center.dx + radius * 0.72, center.dy),
      hCrossPaint,
    );

    final Paint vCrossPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Colors.transparent,
          (isDark ? AppColors.sageHighlight : AppColors.sagePrimary)
              .withValues(alpha: isAligned ? 0.42 : 0.22),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromLTRB(
          center.dx - 1,
          center.dy - radius * 0.72,
          center.dx + 1,
          center.dy + radius * 0.72,
        ),
      )
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.72),
      Offset(center.dx, center.dy + radius * 0.72),
      vCrossPaint,
    );

    // 3) Dönen derece çizgileri ve K / D / G / B yön harfleri
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-headingDegrees * math.pi / 180.0);

    final Color majorTickColor =
        isDark ? AppColors.mistWhite : AppColors.inkText;
    final Color minorTickColor =
        isDark ? AppColors.darkMutedText : AppColors.lightMutedText;

    for (int deg = 0; deg < 360; deg += 5) {
      final bool isCardinal = deg % 90 == 0;
      final bool isMajor = deg % 30 == 0;
      final double rad = (deg - 90) * math.pi / 180.0;
      final double outer = radius - 10;
      final double inner =
          outer - (isCardinal ? 13 : (isMajor ? 9 : 4.8));
      canvas.drawLine(
        Offset(math.cos(rad) * inner, math.sin(rad) * inner),
        Offset(math.cos(rad) * outer, math.sin(rad) * outer),
        Paint()
          ..color = isCardinal
              ? majorTickColor.withValues(alpha: 0.75)
              : (isMajor
                  ? majorTickColor.withValues(alpha: 0.42)
                  : minorTickColor.withValues(alpha: 0.28))
          ..strokeWidth = isCardinal ? 1.8 : (isMajor ? 1.2 : 0.85)
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassCompassDialPainter oldDelegate) {
    return oldDelegate.headingDegrees != headingDegrees ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.isDark != isDark;
  }
}
