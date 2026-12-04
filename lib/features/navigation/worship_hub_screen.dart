import 'package:material_ui/material_ui.dart';

import '../mosques/nearby_mosques_view.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_compass_view.dart';
import '../tasbih/tasbih_screen.dart';

/// İbadet araçlarını (Vakitler · Kıble · Camiler · Zikir) tek yalın çatıda toplayan ekran.
class WorshipHubScreen extends StatefulWidget {
  const WorshipHubScreen({super.key});

  @override
  State<WorshipHubScreen> createState() => _WorshipHubScreenState();
}

class _WorshipHubScreenState extends State<WorshipHubScreen> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey<String>('worship_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('worship_hub_segmented'),
              showSelectedIcon: false,
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: Text(
                    'Vakitler',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text(
                    'Kıble',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment<int>(
                  value: 2,
                  label: Text(
                    'Camiler',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment<int>(
                  value: 3,
                  label: Text(
                    'Zikir',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              selected: <int>{_section},
              onSelectionChanged: (Set<int> s) =>
                  setState(() => _section = s.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_section) {
            0 => const PrayerTimesScreen(
                key: ValueKey<String>('worship_tab_prayer'),
                compactMode: true,
              ),
            1 => const QiblaCompassView(
                key: ValueKey<String>('worship_tab_qibla'),
              ),
            2 => const NearbyMosquesView(
                key: ValueKey<String>('worship_tab_mosques'),
              ),
            _ => const TasbihScreen(
                key: ValueKey<String>('worship_tab_tasbih'),
                embedded: true,
              ),
          },
        ),
      ],
    );
  }
}
