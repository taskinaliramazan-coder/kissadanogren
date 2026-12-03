import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import 'qibla_calculator.dart';
import 'qibla_provider.dart';

/// Gerçek zamanlı (veya sensörsüz cihazlarda statik açılı) pastel Kıble Pusulası görünümü.
class QiblaCompassView extends ConsumerWidget {
  const QiblaCompassView({super.key});

  Future<void> _openManualCityPicker(BuildContext context, WidgetRef ref) async {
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
    if (picked != null && context.mounted) {
      await ref.read(selectedCityProvider.notifier).selectCity(picked);
      ref.read(qiblaControllerProvider.notifier).clearLocationAlert();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final QiblaState state = ref.watch(qiblaControllerProvider);
    final QiblaController controller =
        ref.read(qiblaControllerProvider.notifier);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final double heading = state.deviceHeadingDegrees ?? 0.0;
    final double bearing = state.qiblaBearingDegrees;
    final String cardinal = QiblaCalculator.cardinalDirectionTr(bearing);
    final String turnHint = _buildTurnHint(state);

    return ListView(
      key: const ValueKey<String>('qibla_compass_view'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        // Konum ve GPS yenileme kartı
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.mintGreen.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    state.isGpsCoordinate
                        ? Icons.gps_fixed_rounded
                        : Icons.location_city_rounded,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.locationLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Kâbe’ye mesafe: ${state.distanceToKaabaKm.round()} km • $cardinal',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  key: const ValueKey<String>('qibla_gps_refresh_button'),
                  onPressed: state.isRefreshingLocation
                      ? null
                      : controller.refreshFromGps,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 42),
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
        ),
        const SizedBox(height: 16),

        if (state.locationAlertMessage != null) ...[
          Card(
            key: const ValueKey<String>('qibla_location_alert_card'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_off_rounded, color: scheme.primary),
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
                        label: const Text('Ayarlara Git'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>(
                          'qibla_alert_manual_city_button',
                        ),
                        onPressed: () => _openManualCityPicker(context, ref),
                        icon: const Icon(Icons.location_city_rounded, size: 18),
                        label: const Text('Manuel Şehir Seç'),
                      ),
                      FilledButton.icon(
                        key: const ValueKey<String>('qibla_retry_gps_button'),
                        onPressed: controller.refreshFromGps,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Tekrar Dene'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Hizalanma durum çubuğu
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: state.isAligned
                ? scheme.primary
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: state.isAligned ? scheme.primary : scheme.outline,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                state.isAligned
                    ? Icons.check_circle_rounded
                    : Icons.explore_outlined,
                color: state.isAligned ? scheme.onPrimary : scheme.primary,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  turnHint,
                  key: const ValueKey<String>('qibla_alignment_status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color:
                        state.isAligned ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Pastel Pusula Kadranı
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              children: [
                SizedBox(
                  width: 268,
                  height: 268,
                  child: CustomPaint(
                    key: const ValueKey<String>('qibla_compass_dial'),
                    painter: _QiblaDialPainter(
                      headingDegrees: state.sensorAvailable ? heading : 0.0,
                      qiblaBearingDegrees: bearing,
                      isAligned: state.isAligned,
                      surfaceColor: scheme.surfaceContainerHigh,
                      borderColor: scheme.outline,
                      primaryColor: scheme.primary,
                      textColor: scheme.onSurface,
                      mutedColor: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _AngleStatTile(
                        label: 'Kıble Açısı',
                        value: '${bearing.toStringAsFixed(1)}°',
                        valueKey: const ValueKey<String>('qibla_bearing_value'),
                      ),
                    ),
                    Container(width: 1, height: 34, color: scheme.outline),
                    Expanded(
                      child: _AngleStatTile(
                        label: 'Cihaz Yönü',
                        value: state.sensorAvailable
                            ? '${heading.toStringAsFixed(0)}°'
                            : 'Sensör yok',
                        valueKey: const ValueKey<String>('qibla_heading_value'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Kalibrasyon rehberi / Sensörsüz cihaz yönlendirmesi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        state.sensorAvailable
                            ? 'En yüksek doğruluk için telefonunuzu metal nesnelerden uzak tutun ve havada sekiz (∞) çizerek kalibre edin.'
                            : 'Cihazınızda manyetometre (pusula) sensörü algılanmadı. Kadran gerçek kuzeye göre ${bearing.toStringAsFixed(1)}° ($cardinal) Kıble açısını göstermektedir.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                if (!state.sensorAvailable) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey<String>('qibla_manual_city_button'),
                        onPressed: () => _openManualCityPicker(context, ref),
                        icon: const Icon(Icons.location_city_rounded, size: 18),
                        label: const Text('Manuel Şehir Seç'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _buildTurnHint(QiblaState state) {
    if (!state.sensorAvailable || state.angleDeltaDegrees == null) {
      return 'Kıble Açısı: ${state.qiblaBearingDegrees.toStringAsFixed(1)}° (${QiblaCalculator.cardinalDirectionTr(state.qiblaBearingDegrees)})';
    }
    if (state.isAligned) {
      return 'Kıble Yönündesiniz';
    }
    final double delta = state.angleDeltaDegrees!;
    final int absDeg = delta.abs().round();
    if (delta > 0) {
      return 'Sağa $absDeg° dönün';
    }
    return 'Sola $absDeg° dönün';
  }
}

class _AngleStatTile extends StatelessWidget {
  const _AngleStatTile({
    required this.label,
    required this.value,
    this.valueKey,
  });

  final String label;
  final String value;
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
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  const _QiblaDialPainter({
    required this.headingDegrees,
    required this.qiblaBearingDegrees,
    required this.isAligned,
    required this.surfaceColor,
    required this.borderColor,
    required this.primaryColor,
    required this.textColor,
    required this.mutedColor,
  });

  final double headingDegrees;
  final double qiblaBearingDegrees;
  final bool isAligned;
  final Color surfaceColor;
  final Color borderColor;
  final Color primaryColor;
  final Color textColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 10;

    // Dış zemin halkası
    final Paint bgPaint = Paint()
      ..color = isAligned
          ? AppColors.mintGreen.withValues(alpha: 0.24)
          : surfaceColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final Paint ringPaint = Paint()
      ..color = isAligned ? primaryColor : borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 3.0 : 1.5;
    canvas.drawCircle(center, radius, ringPaint);

    // Dönen pusula kadranı (-heading kadar döner)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-headingDegrees * math.pi / 180.0);

    // 72 derece çentiği (5° aralıklarla)
    for (int deg = 0; deg < 360; deg += 5) {
      final bool major = deg % 30 == 0;
      final bool cardinal = deg % 90 == 0;
      final double rad = (deg - 90) * math.pi / 180.0;
      final double inner = radius - (cardinal ? 16 : (major ? 12 : 6));
      final double outer = radius - 2;
      final Paint tickPaint = Paint()
        ..color = cardinal
            ? primaryColor
            : (major ? textColor.withValues(alpha: 0.65) : mutedColor.withValues(alpha: 0.45))
        ..strokeWidth = cardinal ? 2.2 : (major ? 1.4 : 1.0)
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(math.cos(rad) * inner, math.sin(rad) * inner),
        Offset(math.cos(rad) * outer, math.sin(rad) * outer),
        tickPaint,
      );
    }

    // K / D / G / B yön harfleri
    const List<(String, double)> cardinals = <(String, double)>[
      ('K', 0),
      ('D', 90),
      ('G', 180),
      ('B', 270),
    ];
    for (final (String label, double deg) in cardinals) {
      final double rad = (deg - 90) * math.pi / 180.0;
      final double labelRadius = radius - 30;
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: AppTheme.displayFontFamily,
            fontSize: 15,
            fontWeight: deg == 0 ? FontWeight.w700 : FontWeight.w600,
            color: deg == 0 ? primaryColor : textColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final Offset pos = Offset(
        math.cos(rad) * labelRadius - tp.width / 2,
        math.sin(rad) * labelRadius - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }

    // Seccade şeklinde Kıble ibresi (kadrana göre qiblaBearingDegrees yönünde)
    canvas.save();
    canvas.rotate(qiblaBearingDegrees * math.pi / 180.0);

    final double rugW = radius * 0.62;
    final double rugH = radius * 1.02;
    final Rect rugRect = Rect.fromCenter(
      center: const Offset(0, 6),
      width: rugW,
      height: rugH,
    );

    // Seccade gövdesi
    final RRect rugRRect =
        RRect.fromRectAndRadius(rugRect, const Radius.circular(12));
    final Paint rugFill = Paint()
      ..color = isAligned
          ? primaryColor
          : primaryColor.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rugRRect, rugFill);

    final Paint rugBorder = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 2.4 : 1.8;
    canvas.drawRRect(rugRRect, rugBorder);

    // Üst ve alt ince seccade püskülleri
    final Paint fringePaint = Paint()
      ..color = primaryColor.withValues(alpha: isAligned ? 0.95 : 0.65)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const int fringeCount = 7;
    for (int i = 0; i < fringeCount; i++) {
      final double fx = rugRect.left +
          8 +
          (i * (rugRect.width - 16) / (fringeCount - 1));
      canvas.drawLine(
        Offset(fx, rugRect.top - 1),
        Offset(fx, rugRect.top - 7),
        fringePaint,
      );
      canvas.drawLine(
        Offset(fx, rugRect.bottom + 1),
        Offset(fx, rugRect.bottom + 7),
        fringePaint,
      );
    }

    // Seccade içi zarif mihrap kemeri (Kâbe yönünü işaret eder)
    final double innerPad = 8.0;
    final double mihrabTop = rugRect.top + 12;
    final double mihrabMidY = rugRect.top + rugRect.height * 0.36;
    final double mihrabBottom = rugRect.bottom - innerPad;
    final double mihrabLeft = rugRect.left + innerPad;
    final double mihrabRight = rugRect.right - innerPad;

    final Path mihrabPath = Path()
      ..moveTo(mihrabLeft, mihrabBottom)
      ..lineTo(mihrabLeft, mihrabMidY)
      ..quadraticBezierTo(mihrabLeft, mihrabTop + 10, 0, mihrabTop)
      ..quadraticBezierTo(mihrabRight, mihrabTop + 10, mihrabRight, mihrabMidY)
      ..lineTo(mihrabRight, mihrabBottom)
      ..close();

    final Paint mihrabPaint = Paint()
      ..color = isAligned ? AppColors.lightCream : primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(mihrabPath, mihrabPaint);

    // Mihrabın tepe noktasında zarif Kâbe & Kıble ucu simgesi
    final Rect kaabaRect = Rect.fromCenter(
      center: Offset(0, mihrabTop + 20),
      width: 14,
      height: 14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = isAligned ? AppColors.lightCream : primaryColor,
    );
    canvas.drawLine(
      Offset(kaabaRect.left + 2, kaabaRect.top + 4),
      Offset(kaabaRect.right - 2, kaabaRect.top + 4),
      Paint()
        ..color = isAligned ? AppColors.deepSage : AppColors.mintGreen
        ..strokeWidth = 2.0,
    );

    // Mihrap üstü yön oku (Kıble ucunu netleştirir)
    final Path arrowTip = Path()
      ..moveTo(0, -(radius - 36))
      ..lineTo(7, -(radius - 49))
      ..lineTo(-7, -(radius - 49))
      ..close();
    canvas.drawPath(arrowTip, Paint()..color = primaryColor);

    canvas.restore();

    canvas.restore();

    // Sabit üst referans çizgisi (telefonun üst ucu)
    final Paint topPointerPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;
    final Path topPointer = Path()
      ..moveTo(center.dx, center.dy - radius - 6)
      ..lineTo(center.dx - 7, center.dy - radius + 5)
      ..lineTo(center.dx + 7, center.dy - radius + 5)
      ..close();
    canvas.drawPath(topPointer, topPointerPaint);
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.headingDegrees != headingDegrees ||
        oldDelegate.qiblaBearingDegrees != qiblaBearingDegrees ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.primaryColor != primaryColor;
  }
}
