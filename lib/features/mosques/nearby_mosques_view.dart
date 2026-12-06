import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import 'mosque_models.dart';
import 'mosques_provider.dart';
import 'mosques_repository.dart';

/// Harita döşeme sağlayıcısı (üretimde OSM politikasına tam uyumlu User-Agent, testte bellek sağlayıcısı).
final osmTileProviderProvider = Provider<TileProvider>((ref) {
  return NetworkTileProvider(
    headers: const <String, String>{
      'User-Agent': MosquesRepository.osmUserAgent,
    },
  );
});

/// OpenStreetMap (`flutter_map`) + çok katmanlı ücretsiz Cami Bulucu görünümü.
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
      _mapController.move(LatLng(mosque.latitude, mosque.longitude), 15.2);
    } catch (_) {}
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
          } catch (_) {}
        }
      },
    );
    final MosquesState state = ref.watch(mosquesControllerProvider);
    final MosquesController controller =
        ref.read(mosquesControllerProvider.notifier);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final TileProvider tileProvider = ref.watch(osmTileProviderProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color qiblaFg = AppColors.accentQibla.foreground(brightness);
    final Color qiblaTint = AppColors.accentQibla.tint(brightness);
    final LatLng center = LatLng(state.centerLat, state.centerLng);
    final bool isGpsMode = state.isGpsCoordinate;

    return ListView(
      key: const ValueKey<String>('nearby_mosques_view'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Üst konum, şehir seçici, GPS ve yenileme şeridi
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: qiblaFg.withValues(alpha: 0.25)),
            boxShadow: AppShadows.softCard(brightness),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: qiblaTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.mosque_rounded, color: qiblaFg, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _openManualCityPicker,
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  state.locationLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: qiblaFg,
                              ),
                            ],
                          ),
                          Text(
                            state.isLoading
                                ? l10n.t('mosquesScanning')
                                : '5 km • ${state.mosques.length} cami',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: qiblaFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('mosques_gps_button'),
                    tooltip: l10n.t('mosquesUseGps'),
                    onPressed: state.isLoading ? null : controller.locateViaGps,
                    icon: Icon(Icons.my_location_rounded, color: qiblaFg),
                  ),
                  IconButton(
                    key: const ValueKey<String>('mosques_refresh_button'),
                    tooltip: l10n.t('mosquesRefresh'),
                    onPressed: state.isLoading ? null : controller.refresh,
                    icon: Icon(
                      state.isLoading
                          ? Icons.sync_rounded
                          : Icons.refresh_rounded,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              if (state.isLoading) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    color: qiblaFg,
                    backgroundColor: qiblaTint,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Ücretsiz OpenStreetMap Harita Kartı (flutter_map — boş gri ekran korumalı)
        Container(
          height: 276,
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSoftSurface
                : AppColors.lightSoftSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.outline),
            boxShadow: AppShadows.softCard(brightness),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                FlutterMap(
                  key: const ValueKey<String>('mosques_flutter_map'),
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 13.5,
                    backgroundColor: isDark
                        ? AppColors.darkSoftSurface
                        : AppColors.lightSoftSurface,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      fallbackUrl:
                          'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.kissadanogren.app',
                      tileProvider: tileProvider,
                      evictErrorTileStrategy:
                          EvictErrorTileStrategy.notVisibleRespectMargin,
                    ),
                    CircleLayer(
                      circles: <CircleMarker>[
                        CircleMarker(
                          point: center,
                          radius:
                              MosquesRepository.defaultRadiusMeters.toDouble(),
                          useRadiusInMeter: true,
                          color: qiblaFg.withValues(alpha: 0.10),
                          borderColor: qiblaFg.withValues(alpha: 0.45),
                          borderStrokeWidth: 1.4,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: <Marker>[
                        Marker(
                          point: center,
                          width: 28,
                          height: 28,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.lapisPrimary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.cardSurface,
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                        for (final Mosque mosque in state.mosques)
                          Marker(
                            point: LatLng(mosque.latitude, mosque.longitude),
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              key:
                                  ValueKey<String>('mosque_pin_${mosque.osmId}'),
                              onTap: () => _focusMosque(mosque),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: state.selectedMosque?.osmId ==
                                          mosque.osmId
                                      ? AppColors.matteBrass
                                      : qiblaFg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.cardSurface,
                                    width: 2.2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.mosque_rounded,
                                  size: 18,
                                  color: AppColors.cardSurface,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: Container(
                        margin: const EdgeInsets.all(8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              scheme.surfaceContainerLow.withValues(alpha: 0.92),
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
                if (!isGpsMode)
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            scheme.surfaceContainerLow.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_city_outlined,
                            size: 13,
                            color: qiblaFg,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            l10n.t('mosquesCityFallbackNote'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (state.isLoading)
                  PositionedDirectional(
                    bottom: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            scheme.surfaceContainerLow.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: qiblaFg,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            l10n.t('loading'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!isGpsMode && state.locationAlertMessage == null) ...[
          const SizedBox(height: 10),
          AppStandardCard(
            key: const ValueKey<String>('mosques_permission_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.my_location_outlined, size: 19, color: qiblaFg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.t('mosquesPermissionBanner'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const ValueKey<String>('mosques_request_perm_button'),
                  onPressed: state.isLoading ? null : controller.locateViaGps,
                  child: Text(
                    l10n.t('mosquesGrantPermission'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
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
                      Icon(Icons.location_off_rounded, color: qiblaFg),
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
              color: qiblaTint.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: qiblaFg.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Icon(
                  state.isOfflineFallback
                      ? Icons.cloud_off_rounded
                      : Icons.verified_outlined,
                  size: 18,
                  color: qiblaFg,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.statusMessage!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),

        if (state.isLoading && state.mosques.isEmpty)
          AppLoadingState(message: l10n.t('mosquesScanning'))
        else if (state.errorMessage != null && state.mosques.isEmpty)
          AppErrorRetryState(
            message: state.errorMessage!,
            retryLabel: l10n.t('retry'),
            onRetry: controller.refresh,
          )
        else if (!state.isLoading && state.mosques.isEmpty)
          AppStandardCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Bu bölgede kayıtlı cami bulunamadı. GPS veya başka bir şehir seçip yenileyebilirsiniz.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: controller.refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(l10n.t('mosquesSearchAgain')),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openManualCityPicker,
                      icon: const Icon(Icons.location_city_outlined, size: 18),
                      label: Text(l10n.t('mosquesChangeCity')),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          for (final Mosque mosque in state.mosques) ...[
            _MosqueListCard(
              mosque: mosque,
              selected: state.selectedMosque?.osmId == mosque.osmId,
              accentFg: qiblaFg,
              accentTint: qiblaTint,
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
    required this.accentFg,
    required this.accentTint,
    required this.onTap,
    required this.onDirections,
  });

  final Mosque mosque;
  final bool selected;
  final Color accentFg;
  final Color accentTint;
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
          color: selected ? accentFg : scheme.outline,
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
                  color: selected ? accentFg : accentTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.mosque_rounded,
                  color: selected ? AppColors.ivoryCard : accentFg,
                  size: 22,
                ),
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
                    const SizedBox(height: 3),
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
                  foregroundColor: accentFg,
                  side: BorderSide(color: accentFg.withValues(alpha: 0.45)),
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
