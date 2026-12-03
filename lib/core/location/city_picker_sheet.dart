import 'package:material_ui/material_ui.dart';

import '../constants/turkey_cities.dart';

/// Namaz Vakitleri ve Ayarlar ekranları tarafından ortak kullanılan,
/// büyük yazı boyutlarında taşmayan Türkiye 81 il seçici alt sayfası.
class TurkeyCityPickerSheet extends StatefulWidget {
  const TurkeyCityPickerSheet({
    super.key,
    required this.selectedCity,
    this.searchFieldKey = const ValueKey<String>('city_picker_search_field'),
    this.itemKeyPrefix = 'city_picker_item_',
  });

  final TurkeyCity selectedCity;
  final Key searchFieldKey;
  final String itemKeyPrefix;

  @override
  State<TurkeyCityPickerSheet> createState() => _TurkeyCityPickerSheetState();
}

class _TurkeyCityPickerSheetState extends State<TurkeyCityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<TurkeyCity> cities = filterTurkeyCities(_query);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Şehir Seçin (81 İl)',
                    style: theme.textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: widget.searchFieldKey,
              onChanged: (String value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'İl adı veya plaka kodu ara (ör. Konya, 42)...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: cities.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Aramanızla eşleşen il bulunamadı.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: cities.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (BuildContext context, int index) {
                        final TurkeyCity city = cities[index];
                        final bool selected =
                            city.plateCode == widget.selectedCity.plateCode;
                        return ListTile(
                          key: ValueKey<String>(
                            '${widget.itemKeyPrefix}${city.plateCode}',
                          ),
                          selected: selected,
                          leading: SizedBox(
                            width: 44,
                            height: 34,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: selected
                                    ? scheme.primary
                                    : scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      city.formattedPlate,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        color: selected
                                            ? scheme.onPrimary
                                            : scheme.onSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            city.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: selected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: scheme.primary,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(city),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
