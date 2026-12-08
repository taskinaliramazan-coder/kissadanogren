import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/location/location_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../qibla/qibla_calculator.dart';
import 'mosque_models.dart';
import 'mosques_provider.dart';
import 'mosques_repository.dart';

/// Harita döşeme sağlayıcısı (üretimde OSM politikasına tam uyumlu User-Agent, testte bellek sağlayıcısı).
final osmTileProviderProvider = Provider<TileProvider>((ref) {
  return NetworkTileProvider(
    headers: <String, String>{
      'User-Agent': MosquesRepository.osmUserAgent,
    },
  );
});

/// Karanlık modda OpenStreetMap döşemelerini sakin adaçayı + gece mavisi
/// kartografik tona dönüştüren renk matrisi.
const ColorFilter _kDarkMapColorFilter = ColorFilter.matrix(<double>[
  -0.65, 0.00, 0.00, 0.0, 185,
  0.00, -0.58, 0.00, 0.0, 202,
  0.00, 0.00, -0.52, 0.0, 212,
  0.00, 0.00, 0.00, 1.0, 0,
]);

/// Çevrimdışı veya sunucu kesintisinde seçili şehir merkezine göre güvenli
/// fallback cami listesi (koordinat ve yaklaşık mesafe dahil).
List<Mosque> _buildCityFallbackMosques(TurkeyCity city) {
  final Map<String, List<({String name, double dLat, double dLng})>> curated =
      <String, List<({String name, double dLat, double dLng})>>{
    'Niğde': const <({String name, double dLat, double dLng})>[
      (name: 'Alâeddin Camii', dLat: 0.0024, dLng: 0.0016),
      (name: 'Dışarı Camii', dLat: 0.0006, dLng: 0.0052),
      (name: 'Sungurbey Camii', dLat: -0.0038, dLng: 0.0046),
    ],
    'İstanbul': const <({String name, double dLat, double dLng})>[
      (name: 'Sultanahmet Camii', dLat: -0.0028, dLng: -0.0016),
      (name: 'Ayasofya-i Kebîr Cami-i Şerîfi', dLat: 0.0004, dLng: 0.0018),
      (name: 'Süleymaniye Camii', dLat: 0.0079, dLng: -0.0144),
    ],
    'Ankara': const <({String name, double dLat, double dLng})>[
      (name: 'Hacı Bayram-ı Velî Camii', dLat: 0.0032, dLng: -0.0024),
      (name: 'Kocatepe Camii', dLat: -0.0085, dLng: 0.0045),
      (name: 'Melike Hatun Camii', dLat: 0.0014, dLng: -0.0012),
    ],
    'Konya': const <({String name, double dLat, double dLng})>[
      (name: 'Aziziye Camii', dLat: 0.0018, dLng: 0.0022),
      (name: 'Kapu Camii', dLat: 0.0028, dLng: -0.0015),
      (name: 'Selimiye Camii', dLat: -0.0012, dLng: 0.0042),
    ],
    'İzmir': const <({String name, double dLat, double dLng})>[
      (name: 'Hisar Camii', dLat: 0.0019, dLng: -0.0026),
      (name: 'Konak Yalı Camii', dLat: -0.0032, dLng: -0.0048),
      (name: 'Kemeraltı Camii', dLat: 0.0008, dLng: -0.0014),
    ],
    'Bursa': const <({String name, double dLat, double dLng})>[
      (name: 'Bursa Ulu Camii', dLat: 0.0015, dLng: -0.0018),
      (name: 'Orhan Gazi Camii', dLat: 0.0024, dLng: 0.0012),
      (name: 'Yeşil Camii', dLat: -0.0026, dLng: 0.0072),
    ],
  };

  final List<({String name, double dLat, double dLng})> entries =
      curated[city.name] ??
          <({String name, double dLat, double dLng})>[
            (name: '${city.name} Merkez Ulu Camii', dLat: 0.0022, dLng: 0.0015),
            (name: '${city.name} Çarşı Camii', dLat: -0.0014, dLng: 0.0041),
            (name: '${city.name} Yeni Camii', dLat: -0.0038, dLng: -0.0028),
          ];

  return List<Mosque>.generate(entries.length, (int i) {
    final ({String name, double dLat, double dLng}) e = entries[i];
    final double lat = city.latitude + e.dLat;
    final double lng = city.longitude + e.dLng;
    final double dist = QiblaCalculator.calculateHaversineMeters(
      lat1: city.latitude,
      lng1: city.longitude,
      lat2: lat,
      lng2: lng,
    );
    return Mosque(
      osmId: 'fallback/${city.plateCode}/$i',
      name: e.name,
      latitude: lat,
      longitude: lng,
      address: '${city.name} Merkez',
      distanceMeters: dist,
    );
  });
}

/// Referans görsele uygun OpenStreetMap Yakındaki Camiler görünümü:
/// - Koyu/aydınlık temaya uyumlu OSM harita kartı + kartografik zemin (sıfır boş gri ekran)
/// - Kullanıcı konum noktası + adaçayı kubbeli cami pinleri + `+`/`-` yakınlaştırma
/// - Altında çerçevesiz cami kartları (mesafe · yürüme süresi · `Yol Tarifi` hap butonu)
/// - Konum izni veya internet yoksa seçili şehir merkezine göre fallback listesi + yenileme kartı.
class NearbyMosquesView extends ConsumerStatefulWidget {
  const NearbyMosquesView({super.key});

  @override
  ConsumerState<NearbyMosquesView> createState() => _NearbyMosquesViewState();
}

class _NearbyMosquesViewState extends ConsumerState<NearbyMosquesView> {
  final MapController _mapController = MapController();
  double _currentZoom = 13.8;
  bool _hasTileLoadError = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _recenterMap(double lat, double lng) {
    _currentZoom = 13.8;
    try {
      _mapController.move(LatLng(lat, lng), _currentZoom);
    } catch (_) {}
  }

  void _adjustZoom(double delta, double lat, double lng) {
    _currentZoom = (_currentZoom + delta).clamp(10.0, 18.0);
    try {
      final LatLng center = _mapController.camera.center;
      _mapController.move(center, _currentZoom);
    } catch (_) {
      try {
        _mapController.move(LatLng(lat, lng), _currentZoom);
      } catch (_) {}
    }
  }

  void _focusMosque(Mosque mosque) {
    ref.read(mosquesControllerProvider.notifier).selectMosque(mosque);
    _currentZoom = 15.2;
    try {
      _mapController.move(LatLng(mosque.latitude, mosque.longitude), _currentZoom);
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

  String _shortMapLabel(String name) {
    final String clean = name.trim();
    if (clean.length <= 14) return clean;
    final String shortened = clean
        .replaceAll(' Camii', ' C.')
        .replaceAll(' Cami-i Şerîfi', ' C.');
    if (shortened.length <= 15) return shortened;
    return '${shortened.substring(0, 14)}…';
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
            _mapController.move(
              LatLng(next.centerLat, next.centerLng),
              _currentZoom,
            );
          } catch (_) {}
        }
      },
    );

    final MosquesState state = ref.watch(mosquesControllerProvider);
    final MosquesController controller =
        ref.read(mosquesControllerProvider.notifier);
    final TurkeyCity selectedCity = ref.watch(selectedCityProvider);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final TileProvider tileProvider = ref.watch(osmTileProviderProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color sageAccent =
        isDark ? AppColors.sageHighlight : AppColors.sagePrimary;
    final LatLng center = LatLng(state.centerLat, state.centerLng);

    final List<Mosque> fallbackMosques = _buildCityFallbackMosques(selectedCity);
    final List<Mosque> mapMosques =
        state.mosques.isNotEmpty ? state.mosques : fallbackMosques;

    return ListView(
      key: const ValueKey<String>('nearby_mosques_view'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        6,
        AppTheme.pageHorizontalPadding,
        112,
      ),
      children: [
        // 1) Koyu / Aydınlık Temaya Uyumlu OpenStreetMap Harita Kartı (height: 270, sıfır boş gri ekran)
        Container(
          height: 270,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF172531) : const Color(0xFFE6EEEB),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.softCard(brightness),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // Kartografik zemin (döşemeler yüklenirken veya çevrimdışıyken sıfır boş gri kutu)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      key: const ValueKey<String>('mosques_map_grid_backdrop'),
                      painter: _MapCartographicBackdropPainter(
                        isDark: isDark,
                        accentColor: sageAccent,
                      ),
                    ),
                  ),
                ),

                // OpenStreetMap + kullanıcı konumu + adaçayı kubbeli cami pinleri
                FlutterMap(
                  key: const ValueKey<String>('mosques_flutter_map'),
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: _currentZoom,
                    backgroundColor: Colors.transparent,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      fallbackUrl:
                          'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.kissadanogren.app',
                      tileProvider: tileProvider,
                      tileBuilder: isDark
                          ? (BuildContext ctx, Widget tileWidget, TileImage t) {
                              return ColorFiltered(
                                colorFilter: _kDarkMapColorFilter,
                                child: tileWidget,
                              );
                            }
                          : null,
                      evictErrorTileStrategy:
                          EvictErrorTileStrategy.notVisibleRespectMargin,
                      errorTileCallback: (_, _, _) {
                        if (!_hasTileLoadError && mounted) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && !_hasTileLoadError) {
                              setState(() => _hasTileLoadError = true);
                            }
                          });
                        }
                      },
                    ),
                    MarkerLayer(
                      markers: <Marker>[
                        // Kullanıcı konumu mavi/adaçayı parıltılı nokta
                        Marker(
                          point: center,
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF4B89DC)
                                    .withValues(alpha: 0.24),
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF4B89DC),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.8,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Adaçayı kubbeli cami pinleri (ilk 12 cami temiz etiketle)
                        for (final Mosque mosque in mapMosques.take(12))
                          Marker(
                            point: LatLng(mosque.latitude, mosque.longitude),
                            width: 92,
                            height: 54,
                            child: GestureDetector(
                              key: ValueKey<String>('mosque_pin_${mosque.osmId}'),
                              onTap: () => _focusMosque(mosque),
                              child: _MapMosqueDomePin(
                                label: _shortMapLabel(mosque.name),
                                selected:
                                    state.selectedMosque?.osmId == mosque.osmId,
                                isDark: isDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                // Üst-sağ kompakt GPS, Merkeze Dön ve Yenile kontrolleri
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MapControlCircle(
                        key: const ValueKey<String>('mosques_gps_button'),
                        tooltip: l10n.t('mosquesUseGps'),
                        icon: Icons.my_location_rounded,
                        isDark: isDark,
                        onTap: state.isLoading ? null : controller.locateViaGps,
                      ),
                      const SizedBox(width: 6),
                      _MapControlCircle(
                        key: const ValueKey<String>('mosques_recenter_button'),
                        tooltip: l10n.t('mosquesRecenterTooltip'),
                        icon: Icons.center_focus_strong_rounded,
                        isDark: isDark,
                        onTap: () =>
                            _recenterMap(state.centerLat, state.centerLng),
                      ),
                      const SizedBox(width: 6),
                      _MapControlCircle(
                        key: const ValueKey<String>('mosques_refresh_button'),
                        tooltip: l10n.t('mosquesRefresh'),
                        icon: state.isLoading
                            ? Icons.sync_rounded
                            : Icons.refresh_rounded,
                        isDark: isDark,
                        onTap: state.isLoading
                            ? null
                            : () {
                                if (_hasTileLoadError) {
                                  setState(() => _hasTileLoadError = false);
                                }
                                controller.refresh();
                              },
                      ),
                    ],
                  ),
                ),

                // Sağ-alt `+` / `-` yakınlaştırma kapsülü (referans görsel)
                PositionedDirectional(
                  bottom: 12,
                  end: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.nightCard.withValues(alpha: 0.88)
                          : AppColors.cardSurface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: l10n.t('mosquesZoomIn'),
                          child: InkWell(
                            key: const ValueKey<String>('mosques_zoom_in_btn'),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12),
                            ),
                            onTap: () => _adjustZoom(
                              1.0,
                              state.centerLat,
                              state.centerLng,
                            ),
                            child: SizedBox(
                              width: 34,
                              height: 32,
                              child: Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: isDark
                                    ? AppColors.mistWhite
                                    : AppColors.inkText,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 22,
                          height: 0.8,
                          color: isDark
                              ? AppColors.darkLine
                              : AppColors.lightLine,
                        ),
                        Tooltip(
                          message: l10n.t('mosquesZoomOut'),
                          child: InkWell(
                            key: const ValueKey<String>('mosques_zoom_out_btn'),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(12),
                            ),
                            onTap: () => _adjustZoom(
                              -1.0,
                              state.centerLat,
                              state.centerLng,
                            ),
                            child: SizedBox(
                              width: 34,
                              height: 32,
                              child: Icon(
                                Icons.remove_rounded,
                                size: 18,
                                color: isDark
                                    ? AppColors.mistWhite
                                    : AppColors.inkText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Alt-sol OpenStreetMap telif etiketi
                PositionedDirectional(
                  bottom: 10,
                  start: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.nightCard.withValues(alpha: 0.84)
                          : AppColors.cardSurface.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.lightMutedText,
                      ),
                    ),
                  ),
                ),

                if (state.isLoading)
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.nightCard.withValues(alpha: 0.90)
                            : AppColors.cardSurface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: sageAccent,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            l10n.t('loading'),
                            style: theme.textTheme.labelSmall?.copyWith(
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

        // Konum izni / GPS uyarısı
        if (state.locationAlertMessage != null) ...[
          const SizedBox(height: 12),
          AppStandardCard(
            key: const ValueKey<String>('mosques_location_alert_card'),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_off_rounded, color: sageAccent),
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
                      icon: const Icon(Icons.settings_outlined, size: 17),
                      label: Text(l10n.t('mosquesOpenSettings')),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('mosques_manual_city_button'),
                      onPressed: _openManualCityPicker,
                      icon: const Icon(Icons.location_city_rounded, size: 17),
                      label: Text(l10n.t('qiblaManualCityBtn')),
                    ),
                    FilledButton.icon(
                      key: const ValueKey<String>('mosques_retry_gps_button'),
                      onPressed: controller.locateViaGps,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(l10n.t('retry')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),

        // 2) Yakın Cami Listesi — Yükleme veya ağ hatası sırasında dahi liste ASLA boş kalmaz
        if (state.isLoading && state.mosques.isEmpty) ...[
          AppStandardCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            borderRadius: 16,
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: sageAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.t('mosquesScanning'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final Mosque mosque in fallbackMosques) ...[
            _MosqueListCard(
              mosque: mosque,
              selected: state.selectedMosque?.osmId == mosque.osmId,
              walkMinSuffix: l10n.t('mosquesWalkMinSuffix'),
              directionsLabel: l10n.t('mosquesDirections'),
              onTap: () => _focusMosque(mosque),
              onDirections: () => controller.openDirections(mosque),
            ),
            const SizedBox(height: 10),
          ],
        ] else if (state.errorMessage != null && state.mosques.isEmpty) ...[
          AppStandardCard(
            key: const ValueKey<String>('mosques_error_status_card'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIconBadge(
                      foreground: sageAccent,
                      background: AppColors.accentQibla.tint(brightness),
                      size: 40,
                      borderRadius: 12,
                      child: Icon(
                        Icons.cloud_off_rounded,
                        size: 20,
                        color: sageAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('mosquesNetworkErrorTitle'),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: sageAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.t('mosquesNetworkErrorHint'),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const ValueKey<String>('mosques_error_retry_btn'),
                      onPressed: controller.refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(l10n.t('retry')),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('mosques_error_city_btn'),
                      onPressed: _openManualCityPicker,
                      icon: const Icon(Icons.location_city_outlined, size: 17),
                      label: Text(l10n.t('mosquesChangeCity')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              l10n.t('mosquesCityFallbackListTitle'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: isDark
                    ? AppColors.darkMutedText
                    : AppColors.lightMutedText,
              ),
            ),
          ),
          for (final Mosque mosque in fallbackMosques) ...[
            _MosqueListCard(
              mosque: mosque,
              selected: state.selectedMosque?.osmId == mosque.osmId,
              walkMinSuffix: l10n.t('mosquesWalkMinSuffix'),
              directionsLabel: l10n.t('mosquesDirections'),
              onTap: () => _focusMosque(mosque),
              onDirections: () => controller.openDirections(mosque),
            ),
            const SizedBox(height: 10),
          ],
        ] else ...[
          for (final Mosque mosque in mapMosques) ...[
            _MosqueListCard(
              mosque: mosque,
              selected: state.selectedMosque?.osmId == mosque.osmId,
              walkMinSuffix: l10n.t('mosquesWalkMinSuffix'),
              directionsLabel: l10n.t('mosquesDirections'),
              onTap: () => _focusMosque(mosque),
              onDirections: () => controller.openDirections(mosque),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _MapControlCircle extends StatelessWidget {
  const _MapControlCircle({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    return Tooltip(
      message: tooltip,
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 11,
        pressedScale: 0.92,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.nightCard.withValues(alpha: 0.88)
                : AppColors.cardSurface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(11),
            boxShadow: AppShadows.softCard(brightness),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 17,
            color: isDark ? AppColors.sageHighlight : AppColors.sagePrimary,
          ),
        ),
      ),
    );
  }
}

/// Haritada parlayan adaçayı kubbeli cami pini + okunaklı kısa ad etiketi.
class _MapMosqueDomePin extends StatelessWidget {
  const _MapMosqueDomePin({
    required this.label,
    required this.selected,
    required this.isDark,
  });

  final String label;
  final bool selected;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: selected ? 30 : 26,
          height: selected ? 30 : 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.sageHighlight.withValues(
              alpha: selected ? 0.36 : 0.22,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.sageHighlight.withValues(
                  alpha: selected ? 0.60 : 0.36,
                ),
                blurRadius: selected ? 14 : 9,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: AppSvgIcon(
            AppSvgIconName.mosques,
            size: selected ? 20 : 17,
            sageColor: const Color(0xFF9BE0D1),
            mistColor: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: (isDark ? AppColors.nightGround : AppColors.cardSurface)
                .withValues(alpha: 0.80),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.mistWhite : AppColors.inkText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Referans görseldeki çerçevesiz (0px) cami kartı:
/// Sol dairesel adaçayı rozeti + cami adı + mesafe & yürüme süresi + sağda `Yol Tarifi` hapı.
class _MosqueListCard extends StatelessWidget {
  const _MosqueListCard({
    required this.mosque,
    required this.selected,
    required this.walkMinSuffix,
    required this.directionsLabel,
    required this.onTap,
    required this.onDirections,
  });

  final Mosque mosque;
  final bool selected;
  final String walkMinSuffix;
  final String directionsLabel;
  final VoidCallback onTap;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppStandardCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      tinted: selected,
      borderRadius: 20,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AppColors.sagePrimary.withValues(alpha: isDark ? 0.34 : 0.22)
                  : (isDark
                      ? AppColors.darkSoftSurface
                      : AppColors.lightSoftSurface),
            ),
            alignment: Alignment.center,
            child: const AppSvgIcon(
              AppSvgIconName.mosques,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${mosque.formattedDistance} · ${mosque.estimatedWalkingMinutes} $walkMinSuffix',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFeatures: AppTheme.tabularFigures,
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          AppTactileScale(
            key: ValueKey<String>('mosque_directions_${mosque.osmId}'),
            borderRadius: 99,
            pressedScale: 0.94,
            onTap: onDirections,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                directionsLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.mistWhite : AppColors.inkText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Harita döşemeleri yüklenirken veya çevrimdışıyken boş gri kutu oluşmasını
/// engelleyen yumuşak kartografik yol & blok dokusu.
class _MapCartographicBackdropPainter extends CustomPainter {
  const _MapCartographicBackdropPainter({
    required this.isDark,
    required this.accentColor,
  });

  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint blockPaint = Paint()
      ..color = isDark
          ? const Color(0xFF1F383B).withValues(alpha: 0.55)
          : const Color(0xFFD5E4E0).withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;

    // Organik yeşil/adaçayı park & ada blokları
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.04, size.height * 0.14, size.width * 0.28, size.height * 0.44),
        const Radius.circular(18),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.62, size.height * 0.08, size.width * 0.34, size.height * 0.38),
        const Radius.circular(18),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.48, size.height * 0.56, size.width * 0.32, size.height * 0.36),
        const Radius.circular(18),
      ),
      blockPaint,
    );

    // Ana ve ara kartografik yol çizgileri
    final Paint majorRoad = Paint()
      ..color = (isDark ? AppColors.mistWhite : AppColors.slateBluePrimary)
          .withValues(alpha: isDark ? 0.13 : 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final Paint minorRoad = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.10 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (double x = 28; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x + 16, size.height), minorRoad);
    }
    for (double y = 24; y < size.height; y += 44) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 10), minorRoad);
    }

    final Path artery1 = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height * 0.48,
        size.width,
        size.height * 0.14,
      );
    final Path artery2 = Path()
      ..moveTo(size.width * 0.24, 0)
      ..quadraticBezierTo(
        size.width * 0.46,
        size.height * 0.54,
        size.width * 0.76,
        size.height,
      );
    canvas.drawPath(artery1, majorRoad);
    canvas.drawPath(artery2, majorRoad);

    // Merkeze yumuşak mesafe halkası
    final Offset c = Offset(size.width * 0.44, size.height * 0.52);
    canvas.drawCircle(
      c,
      math.min(size.width, size.height) * 0.26,
      Paint()
        ..color = accentColor.withValues(alpha: isDark ? 0.14 : 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _MapCartographicBackdropPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.accentColor != accentColor;
  }
}
