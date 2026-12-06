import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import 'qibla_calculator.dart';
import 'qibla_provider.dart';

/// Modern, minimalist, pürüzsüz dönen Kıble Pusulası.
/// - En kısa açı yoluyla sarsıntısız dönüş (`359° ↔ 0°` ters dönmez)
/// - `±3°` hizalanmada `HapticFeedback.mediumImpact()` (`QiblaController`) +
///   Ege Petrol (`#1B6B68`) & Mat Pirinç (`#C69749`) çift onay halkası.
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
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    final double rawHeading =
        state.sensorAvailable ? (state.deviceHeadingDegrees ?? 0.0) : 0.0;
    _updateSmoothHeading(rawHeading);

    final double bearing = state.qiblaBearingDegrees;
    final String cardinal = QiblaCalculator.cardinalDirectionTr(bearing);
    final String turnHint = _buildTurnHint(state, l10n);
    final Color petrol =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;
    final Color brass =
        isDark ? AppColors.matteBrassDark : AppColors.matteBrass;

    return ListView(
      key: const ValueKey<String>('qibla_compass_view'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        12,
        AppTheme.pageHorizontalPadding,
        28,
      ),
      children: [
        // Konum ve GPS kartı
        AppStandardCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentQibla.tint(theme.brightness),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  state.isGpsCoordinate
                      ? Icons.gps_fixed_rounded
                      : Icons.location_city_outlined,
                  color: AppColors.accentQibla.foreground(theme.brightness),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.locationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${l10n.t('qiblaDistancePrefix')}: ${state.distanceToKaabaKm.round()} km • $cardinal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const ValueKey<String>('qibla_gps_refresh_button'),
                onPressed: state.isRefreshingLocation
                    ? null
                    : controller.refreshFromGps,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(52, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: state.isRefreshingLocation
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('GPS'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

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
                    Icon(Icons.location_off_rounded, color: petrol),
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
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: Text(l10n.t('mosquesOpenSettings')),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>(
                        'qibla_alert_manual_city_button',
                      ),
                      onPressed: _openManualCityPicker,
                      icon: const Icon(Icons.location_city_rounded, size: 18),
                      label: const Text('Manuel Şehir Seç'),
                    ),
                    FilledButton.icon(
                      key: const ValueKey<String>('qibla_retry_gps_button'),
                      onPressed: controller.refreshFromGps,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(l10n.t('retry')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Hizalanma durum kapsülü (±3° kilitlendiğinde Ege Petrol + Mat Pirinç halka)
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: state.isAligned
                ? petrol
                : (isDark ? AppColors.nightCard : AppColors.cardSurface),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: state.isAligned ? brass : scheme.outline,
              width: state.isAligned ? 1.8 : 1,
            ),
            boxShadow: state.isAligned
                ? <BoxShadow>[
                    BoxShadow(
                      color: petrol.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : AppShadows.softCard(theme.brightness),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                state.isAligned
                    ? Icons.check_circle_rounded
                    : Icons.explore_outlined,
                color: state.isAligned ? brass : petrol,
                size: 20,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  turnHint,
                  key: const ValueKey<String>('qibla_alignment_status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: state.isAligned ? Colors.white : scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Modern Minimalist Pürüzsüz Dönen Pusula Kadranı
        AppStandardCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          borderColor: state.isAligned ? petrol : null,
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: _unwrappedHeading),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double smoothHeading, _) {
                  return SizedBox(
                    width: 276,
                    height: 276,
                    child: CustomPaint(
                      key: const ValueKey<String>('qibla_compass_dial'),
                      painter: _ModernQiblaDialPainter(
                        headingDegrees:
                            state.sensorAvailable ? smoothHeading : 0.0,
                        qiblaBearingDegrees: bearing,
                        isAligned: state.isAligned,
                        isDark: isDark,
                        petrolColor: petrol,
                        brassColor: brass,
                        lapisColor: isDark
                            ? AppColors.darkInkText
                            : AppColors.lapisPrimary,
                        surfaceColor: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                        cardColor: isDark
                            ? AppColors.nightCard
                            : AppColors.cardSurface,
                        borderColor: scheme.outline,
                        mutedColor: scheme.onSurfaceVariant,
                        cardinalLabels: <String>[
                          l10n.t('qiblaCardinalN'),
                          l10n.t('qiblaCardinalE'),
                          l10n.t('qiblaCardinalS'),
                          l10n.t('qiblaCardinalW'),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _AngleStatTile(
                      label: l10n.t('qiblaBearingLabel'),
                      value: '${bearing.toStringAsFixed(1)}°',
                      accentColor: petrol,
                      valueKey: const ValueKey<String>('qibla_bearing_value'),
                    ),
                  ),
                  Container(width: 1, height: 36, color: scheme.outline),
                  Expanded(
                    child: _AngleStatTile(
                      label: l10n.t('qiblaHeadingLabel'),
                      value: state.sensorAvailable
                          ? '${rawHeading.toStringAsFixed(0)}°'
                          : l10n.t('qiblaNoSensor'),
                      accentColor: state.isAligned ? brass : scheme.onSurface,
                      valueKey: const ValueKey<String>('qibla_heading_value'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kalibrasyon rehberi
        AppStandardCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: petrol, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.sensorAvailable
                          ? l10n.t('qiblaCalibrationTip')
                          : 'Cihazınızda manyetometre (pusula) sensörü algılanmadı. Kadran gerçek kuzeye göre ${bearing.toStringAsFixed(1)}° ($cardinal) Kıble açısını göstermektedir.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              if (!state.sensorAvailable) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey<String>('qibla_manual_city_button'),
                  onPressed: _openManualCityPicker,
                  icon: const Icon(Icons.location_city_rounded, size: 18),
                  label: const Text('Manuel Şehir Seç'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _buildTurnHint(QiblaState state, AppL10n l10n) {
    if (!state.sensorAvailable || state.angleDeltaDegrees == null) {
      return '${l10n.t('qiblaBearingLabel')}: ${state.qiblaBearingDegrees.toStringAsFixed(1)}° (${QiblaCalculator.cardinalDirectionTr(state.qiblaBearingDegrees)})';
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

class _AngleStatTile extends StatelessWidget {
  const _AngleStatTile({
    required this.label,
    required this.value,
    required this.accentColor,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color accentColor;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            key: valueKey,
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFamily: AppTheme.bodyFontFamily,
              fontWeight: FontWeight.w800,
              color: accentColor,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

/// Minimalist, zarif, kaba telefon çizimi içermeyen modern pusula kadranı.
class _ModernQiblaDialPainter extends CustomPainter {
  const _ModernQiblaDialPainter({
    required this.headingDegrees,
    required this.qiblaBearingDegrees,
    required this.isAligned,
    required this.isDark,
    required this.petrolColor,
    required this.brassColor,
    required this.lapisColor,
    required this.surfaceColor,
    required this.cardColor,
    required this.borderColor,
    required this.mutedColor,
    required this.cardinalLabels,
  });

  final double headingDegrees;
  final double qiblaBearingDegrees;
  final bool isAligned;
  final bool isDark;
  final Color petrolColor;
  final Color brassColor;
  final Color lapisColor;
  final Color surfaceColor;
  final Color cardColor;
  final Color borderColor;
  final Color mutedColor;
  final List<String> cardinalLabels;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 14;

    // 1) ±3° hizalanmada petrol yeşili / mat pirinç dış onay halesi
    if (isAligned) {
      canvas.drawCircle(
        center,
        radius + 9,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              petrolColor.withValues(alpha: 0.24),
              brassColor.withValues(alpha: 0.16),
              Colors.transparent,
            ],
            stops: const <double>[0.65, 0.88, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius + 12)),
      );
      canvas.drawCircle(
        center,
        radius + 5,
        Paint()
          ..color = brassColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // 2) Temiz dairesel kadran yüzeyi + iç mimari halka
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isAligned
            ? petrolColor.withValues(alpha: isDark ? 0.22 : 0.08)
            : surfaceColor.withValues(alpha: isDark ? 0.65 : 0.72),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isAligned ? petrolColor : borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isAligned ? 3.2 : 1.4,
    );
    canvas.drawCircle(
      center,
      radius * 0.66,
      Paint()
        ..color = (isAligned ? brassColor : borderColor).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // 3) Üstte sabit yön üçgeni (cihazın baktığı yön)
    final Path topPointer = Path()
      ..moveTo(center.dx, center.dy - radius - 11)
      ..lineTo(center.dx - 6.5, center.dy - radius - 2)
      ..lineTo(center.dx + 6.5, center.dy - radius - 2)
      ..close();
    canvas.drawPath(
      topPointer,
      Paint()..color = isAligned ? brassColor : petrolColor,
    );

    // 4) Dönen kadran (-headingDegrees)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-headingDegrees * math.pi / 180.0);

    // 72 hassas derece çentiği (5° aralık)
    for (int deg = 0; deg < 360; deg += 5) {
      final bool isCardinal = deg % 90 == 0;
      final bool isMajor = deg % 30 == 0;
      final double rad = (deg - 90) * math.pi / 180.0;
      final double inner = radius - (isCardinal ? 14 : (isMajor ? 10 : 5));
      final double outer = radius - 2.5;
      canvas.drawLine(
        Offset(math.cos(rad) * inner, math.sin(rad) * inner),
        Offset(math.cos(rad) * outer, math.sin(rad) * outer),
        Paint()
          ..color = isCardinal
              ? (deg == 0 ? brassColor : lapisColor)
              : (isMajor
                  ? lapisColor.withValues(alpha: 0.55)
                  : mutedColor.withValues(alpha: 0.35))
          ..strokeWidth = isCardinal ? 2.2 : (isMajor ? 1.3 : 0.9)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Ana yön harfleri (aktif dile göre)
    const List<double> cardinalAngles = <double>[0, 90, 180, 270];
    for (int i = 0; i < 4; i++) {
      final double rad = (cardinalAngles[i] - 90) * math.pi / 180.0;
      final double rLabel = radius - 28;
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: cardinalLabels[i],
          style: TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: i == 0 ? 14 : 12.5,
            fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w600,
            color: i == 0 ? brassColor : mutedColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          math.cos(rad) * rLabel - tp.width / 2,
          math.sin(rad) * rLabel - tp.height / 2,
        ),
      );
    }

    // 5) Zarif minimalist Kıble ibresi (kadranda qiblaBearingDegrees yönünde)
    canvas.save();
    canvas.rotate(qiblaBearingDegrees * math.pi / 180.0);

    // Kuzey/Kıble ön uç (ince elmas ibre — petrol + pirinç vurgusu)
    final double tipY = -(radius * 0.62);
    final double tailY = radius * 0.42;
    final Path frontLeft = Path()
      ..moveTo(0, tipY)
      ..lineTo(-9, 0)
      ..lineTo(0, 0)
      ..close();
    final Path frontRight = Path()
      ..moveTo(0, tipY)
      ..lineTo(9, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(frontLeft, Paint()..color = petrolColor);
    canvas.drawPath(frontRight, Paint()..color = brassColor);

    // Arka kuyruk (denge kolu)
    final Path tail = Path()
      ..moveTo(0, tailY)
      ..lineTo(-6, 0)
      ..lineTo(6, 0)
      ..close();
    canvas.drawPath(
      tail,
      Paint()..color = mutedColor.withValues(alpha: 0.30),
    );

    // Kâbe yön rozeti (kıble çemberi üzerinde)
    final Offset kaabaCenter = Offset(0, -(radius - 2));
    canvas.drawCircle(
      kaabaCenter,
      11.5,
      Paint()..color = isAligned ? petrolColor : cardColor,
    );
    canvas.drawCircle(
      kaabaCenter,
      11.5,
      Paint()
        ..color = isAligned ? brassColor : petrolColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final Rect kaabaBox =
        Rect.fromCenter(center: kaabaCenter, width: 10.5, height: 10.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaBox, const Radius.circular(2.2)),
      Paint()..color = isAligned ? Colors.white : AppColors.lapisPrimary,
    );
    canvas.drawLine(
      Offset(kaabaBox.left + 1.5, kaabaBox.top + 3.5),
      Offset(kaabaBox.right - 1.5, kaabaBox.top + 3.5),
      Paint()
        ..color = brassColor
        ..strokeWidth = 1.6,
    );

    canvas.restore();
    canvas.restore();

    // 6) Merkez pirinç pivot halkası
    canvas.drawCircle(center, 8.5, Paint()..color = cardColor);
    canvas.drawCircle(
      center,
      8.5,
      Paint()
        ..color = isAligned ? petrolColor : brassColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(
      center,
      3.5,
      Paint()..color = isAligned ? brassColor : petrolColor,
    );
  }

  @override
  bool shouldRepaint(covariant _ModernQiblaDialPainter oldDelegate) {
    return oldDelegate.headingDegrees != headingDegrees ||
        oldDelegate.qiblaBearingDegrees != qiblaBearingDegrees ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.isDark != isDark ||
        oldDelegate.petrolColor != petrolColor;
  }
}
