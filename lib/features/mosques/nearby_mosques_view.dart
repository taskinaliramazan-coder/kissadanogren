import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import 'mosque_models.dart';
import 'mosques_provider.dart';
import 'mosques_repository.dart';

/// Harita döşeme sağlayıcısı (üretimde özel User-Agent'lı OpenStreetMap, testte çevrimdışı bellek sağlayıcısı).
final osmTileProviderProvider = Provider<TileProvider>((ref) {
  return NetworkTileProvider(
    headers: const <String, String>{
      'User-Agent': MosquesRepository.osmUserAgent,
    },
  );
});

/// OpenStreetMap (`flutter_map`) + Overpass API (5 km yarıçap) tabanlı
/// ücretsiz Yakındaki Camiler haritası ve liste görünümü.
class NearbyMosquesView extends ConsumerStatefulWidget {
  const NearbyMosquesView({super.key});

  @override
  ConsumerState<NearbyMosquesView> createState() => _NearbyMosquesViewState();
}

class _NearbyMosquesViewState extends ConsumerState<NearbyMosquesView> {
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _focusMosque(Mosque mosque) {
    ref.read(mosquesControllerProvider.notifier).selectMosque(mosque);
    try {
      _mapController.move(LatLng(mosque.latitude, mosque.longitude), 15.0);
    } catch (_) {
      // Harita henüz ilk kez yerleşmeden çağrılırsa sessizce geçer.
    }
  }

  Future<void> _openManualCityPicker() async {
    final TurkeyCity currentCity = ref.read(selectedCityProvider);
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: currentCity,
        searchFieldKey: const ValueKey<String>('mosques_city_search_field'),
        itemKeyPrefix: 'mosques_city_item_',
      ),
    );
    if (picked != null && mounted) {
      await ref.read(selectedCityProvider.notifier).selectCity(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MosquesState>(
      mosquesControllerProvider,
      (MosquesState? previous, MosquesState next) {
        if (previous == null ||
            previous.centerLat != next.centerLat ||
            previous.centerLng != next.centerLng) {
          try {
            _mapController.move(LatLng(next.centerLat, next.centerLng), 13.5);
          } catch (_) {
            // Harita henüz yerleşmediyse sessizce geçer.
          }
        }
      },
    );
    final MosquesState state = ref.watch(mosquesControllerProvider);
    final MosquesController controller =
        ref.read(mosquesControllerProvider.notifier);
    final TileProvider tileProvider = ref.watch(osmTileProviderProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final LatLng center = LatLng(state.centerLat, state.centerLng);

    return ListView(
      key: const ValueKey<String>('nearby_mosques_view'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        // Üst konum & yenileme şeridi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.mosque_outlined, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.locationLabel,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '5 km yarıçap • ${state.mosques.length} cami (OpenStreetMap)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('mosques_gps_button'),
                  tooltip: 'GPS Konumumu Kullan',
                  onPressed: state.isLoading ? null : controller.locateViaGps,
                  icon: const Icon(Icons.my_location_rounded),
                ),
                IconButton(
                  key: const ValueKey<String>('mosques_refresh_button'),
                  tooltip: 'Camileri Yenile',
                  onPressed: state.isLoading ? null : controller.refresh,
                  icon: Icon(
                    state.isLoading ? Icons.sync_rounded : Icons.refresh_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Ücretsiz OpenStreetMap Harita Kartı (flutter_map)
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 280,
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outline),
              borderRadius: BorderRadius.circular(20),
            ),
            child: FlutterMap(
              key: const ValueKey<String>('mosques_flutter_map'),
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 13.5,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.kissadanogren.app',
                  tileProvider: tileProvider,
                ),
                CircleLayer(
                  circles: <CircleMarker>[
                    CircleMarker(
                      point: center,
                      radius: MosquesRepository.defaultRadiusMeters.toDouble(),
                      useRadiusInMeter: true,
                      color: AppColors.mintGreen.withValues(alpha: 0.14),
                      borderColor: AppColors.sage.withValues(alpha: 0.55),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: <Marker>[
                    // Merkez / Kullanıcı Konumu
                    Marker(
                      point: center,
                      width: 28,
                      height: 28,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.deepSage,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.lightCream,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                    // Cami İşaretçileri
                    for (final Mosque mosque in state.mosques)
                      Marker(
                        point: LatLng(mosque.latitude, mosque.longitude),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          key: ValueKey<String>('mosque_pin_${mosque.osmId}'),
                          onTap: () => _focusMosque(mosque),
                          child: Container(
                            decoration: BoxDecoration(
                              color: state.selectedMosque?.osmId == mosque.osmId
                                  ? AppColors.deepSage
                                  : AppColors.sage,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.lightCream,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.mosque_rounded,
                              size: 18,
                              color: AppColors.lightCream,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.locationAlertMessage != null) ...[
          const SizedBox(height: 12),
          Card(
            key: const ValueKey<String>('mosques_location_alert_card'),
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
                          'mosques_open_settings_button',
                        ),
                        onPressed: controller.openDeviceSettings,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Ayarlara Git'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>(
                          'mosques_manual_city_button',
                        ),
                        onPressed: _openManualCityPicker,
                        icon: const Icon(Icons.location_city_rounded, size: 18),
                        label: const Text('Manuel Şehir Seç'),
                      ),
                      FilledButton.icon(
                        key: const ValueKey<String>(
                          'mosques_retry_gps_button',
                        ),
                        onPressed: controller.locateViaGps,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Tekrar Dene'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (state.statusMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outline),
            ),
            child: Row(
              children: [
                Icon(
                  state.isOfflineFallback
                      ? Icons.cloud_off_rounded
                      : Icons.offline_pin_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.statusMessage!,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),

        if (state.errorMessage != null && state.mosques.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.map_outlined, size: 36, color: scheme.primary),
                  const SizedBox(height: 10),
                  Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: controller.refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Tekrar Dene'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openManualCityPicker,
                        icon: const Icon(Icons.location_city_rounded),
                        label: const Text('Manuel Şehir Seç'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else if (!state.isLoading && state.mosques.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                '5 km yarıçap içinde kayıtlı cami bulunamadı. Konumu yenileyebilirsiniz.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (final Mosque mosque in state.mosques) ...[
            _MosqueListCard(
              mosque: mosque,
              selected: state.selectedMosque?.osmId == mosque.osmId,
              onTap: () => _focusMosque(mosque),
              onDirections: () => controller.openDirections(mosque),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _MosqueListCard extends StatelessWidget {
  const _MosqueListCard({
    required this.mosque,
    required this.selected,
    required this.onTap,
    required this.onDirections,
  });

  final Mosque mosque;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outline,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.mintGreen.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.mosque_rounded, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mosque.name,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mosque.address != null && mosque.address!.isNotEmpty
                          ? '${mosque.formattedDistance} • ${mosque.address}'
                          : '${mosque.formattedDistance} uzaklıkta',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: ValueKey<String>('mosque_directions_${mosque.osmId}'),
                onPressed: onDirections,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.directions_rounded, size: 18),
                label: const Text('Yol Tarifi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
