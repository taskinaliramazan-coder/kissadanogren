import 'package:material_ui/material_ui.dart';

import '../mosques/nearby_mosques_view.dart';
import 'qibla_compass_view.dart';

enum _QiblaMosquesSection {
  qibla,
  mosques,
}

/// Kıble Pusulası ve OpenStreetMap Yakındaki Camiler haritasını tek sekmede sunan ekran.
class QiblaMosquesTab extends StatefulWidget {
  const QiblaMosquesTab({super.key});

  @override
  State<QiblaMosquesTab> createState() => _QiblaMosquesTabState();
}

class _QiblaMosquesTabState extends State<QiblaMosquesTab> {
  _QiblaMosquesSection _section = _QiblaMosquesSection.qibla;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_QiblaMosquesSection>(
              key: const ValueKey<String>('qibla_mosques_segmented'),
              segments: const <ButtonSegment<_QiblaMosquesSection>>[
                ButtonSegment<_QiblaMosquesSection>(
                  value: _QiblaMosquesSection.qibla,
                  label: Text('Kıble Pusulası'),
                  icon: Icon(Icons.explore_outlined),
                ),
                ButtonSegment<_QiblaMosquesSection>(
                  value: _QiblaMosquesSection.mosques,
                  label: Text('Yakındaki Camiler'),
                  icon: Icon(Icons.mosque_outlined),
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
