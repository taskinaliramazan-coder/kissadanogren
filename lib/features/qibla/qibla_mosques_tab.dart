import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../mosques/nearby_mosques_view.dart';
import 'qibla_compass_view.dart';

enum _QiblaMosquesSection {
  qibla,
  mosques,
}

/// Kıble Pusulası ve OpenStreetMap Yakındaki Camiler haritasını tek sekmede sunan ekran.
class QiblaMosquesTab extends ConsumerStatefulWidget {
  const QiblaMosquesTab({super.key});

  @override
  ConsumerState<QiblaMosquesTab> createState() => _QiblaMosquesTabState();
}

class _QiblaMosquesTabState extends ConsumerState<QiblaMosquesTab> {
  _QiblaMosquesSection _section = _QiblaMosquesSection.qibla;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            10,
            AppTheme.pageHorizontalPadding,
            6,
          ),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_QiblaMosquesSection>(
              key: const ValueKey<String>('qibla_mosques_segmented'),
              showSelectedIcon: false,
              segments: <ButtonSegment<_QiblaMosquesSection>>[
                ButtonSegment<_QiblaMosquesSection>(
                  value: _QiblaMosquesSection.qibla,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('qiblaCompassTab'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  icon: const Icon(Icons.explore_outlined, size: 18),
                ),
                ButtonSegment<_QiblaMosquesSection>(
                  value: _QiblaMosquesSection.mosques,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('nearbyMosquesTab'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  icon: const Icon(Icons.mosque_outlined, size: 18),
                ),
              ],
              selected: <_QiblaMosquesSection>{_section},
              onSelectionChanged: (Set<_QiblaMosquesSection> selected) {
                setState(() {
                  _section = selected.first;
                });
              },
            ),
          ),
        ),
        Expanded(
          child: _section == _QiblaMosquesSection.qibla
              ? const QiblaCompassView()
              : const NearbyMosquesView(),
        ),
      ],
    );
  }
}
