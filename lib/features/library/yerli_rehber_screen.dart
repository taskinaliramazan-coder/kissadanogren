import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_constants.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/services/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';

enum _YerliCategory {
  all('', 'yerliCatAll'),
  food('Gıda & İçecek', 'yerliCatFood'),
  cleaning('Temizlik & Hijyen', 'yerliCatCleaning'),
  personalCare('Kişisel Bakım', 'yerliCatPersonalCare'),
  healthBaby('Sağlık & Bebek', 'yerliCatHealthBaby'),
  clothing('Giyim & Ayakkabı', 'yerliCatClothing'),
  tech('Teknoloji & Beyaz Eşya', 'yerliCatTech'),
  kitchen('Ev & Mutfak', 'yerliCatKitchen'),
  autoIndustry('Otomotiv & Sanayi', 'yerliCatAutoIndustry'),
  homeLiving('Kırtasiye & Yaşam', 'yerliCatHomeLiving');

  const _YerliCategory(this.jsonValue, this.l10nKey);
  final String jsonValue;
  final String l10nKey;

  static _YerliCategory fromJson(String raw) {
    for (final _YerliCategory c in values) {
      if (c.jsonValue.isNotEmpty && c.jsonValue == raw.trim()) return c;
    }
    return _YerliCategory.all;
  }
}

/// Pozitif Yerli & Milli Üretim Rehberi.
/// Yalnızca doğrulanmış yerli üreticileri tanıtır; olumsuz liste veya
/// karşılaştırma içermez. Çevrimdışı Drift önbellekli + GitHub Pages uyumludur.
class YerliRehberScreen extends ConsumerStatefulWidget {
  const YerliRehberScreen({super.key});

  @override
  ConsumerState<YerliRehberScreen> createState() => _YerliRehberScreenState();
}

class _YerliRehberScreenState extends ConsumerState<YerliRehberScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _YerliCategory _selectedCategory = _YerliCategory.all;
  String _query = '';
  List<YerliBrandItem> _brands = const <YerliBrandItem>[];
  String _loadedLang = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final String lang = ref.read(appLanguageProvider).code;
    final List<YerliBrandItem> items = await ref
        .read(contentRepositoryProvider)
        .loadYerliRehber(langCode: lang);
    if (!mounted) return;
    setState(() {
      _brands = items;
      _loadedLang = lang;
      _loading = false;
    });
  }

  String _normalizeTr(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .trim();
  }

  List<YerliBrandItem> get _filtered {
    final String q = _normalizeTr(_query);
    return _brands.where((YerliBrandItem item) {
      if (_selectedCategory != _YerliCategory.all &&
          item.category != _selectedCategory.jsonValue) {
        return false;
      }
      if (q.isEmpty) return true;
      return _normalizeTr(item.brandName).contains(q) ||
          _normalizeTr(item.category).contains(q) ||
          _normalizeTr(item.cityOrOrigin).contains(q) ||
          _normalizeTr(item.summary).contains(q);
    }).toList();
  }

  Future<void> _openOfficialSite(String rawUrl) async {
    final Uri? uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https') return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _openSuggestBrand(AppL10n l10n) async {
    HapticFeedback.lightImpact();
    final Uri mailUri = Uri(
      scheme: 'mailto',
      path: AppConstants.supportEmail,
      queryParameters: <String, String>{
        'subject': '${AppConstants.brandName} — ${l10n.t('yerliSuggestBtn')}',
        'body': l10n.t('yerliSuggestMailBody'),
      },
    );
    bool launched = false;
    try {
      launched = await launchUrl(mailUri);
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      await Clipboard.setData(
        const ClipboardData(text: AppConstants.supportEmail),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              '${l10n.t('yerliEmailCopied')}: ${AppConstants.supportEmail}',
            ),
          ),
        );
    }
  }

  IconData _categoryIcon(_YerliCategory cat) {
    return switch (cat) {
      _YerliCategory.clothing => Icons.checkroom_rounded,
      _YerliCategory.tech => Icons.devices_other_rounded,
      _YerliCategory.cleaning => Icons.cleaning_services_rounded,
      _YerliCategory.food => Icons.bakery_dining_rounded,
      _YerliCategory.personalCare => Icons.spa_outlined,
      _YerliCategory.healthBaby => Icons.health_and_safety_outlined,
      _YerliCategory.kitchen => Icons.kitchen_outlined,
      _YerliCategory.autoIndustry => Icons.directions_car_outlined,
      _YerliCategory.homeLiving => Icons.edit_note_rounded,
      _YerliCategory.all => Icons.verified_outlined,
    };
  }

  int _countForCategory(_YerliCategory cat) {
    if (cat == _YerliCategory.all) return _brands.length;
    return _brands
        .where((YerliBrandItem b) => b.category == cat.jsonValue)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    if (_loadedLang.isNotEmpty && _loadedLang != lang.code) {
      Future<void>.microtask(_load);
    }
    final AppL10n l10n = AppL10n(lang);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final List<YerliBrandItem> visible = _filtered;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('yerliGuideTitle'))),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey<String>('yerli_rehber_screen'),
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageHorizontalPadding,
                10,
                AppTheme.pageHorizontalPadding,
                28,
              ),
              children: [
                // 1) Yumuşak mat tanıtım kartı (0px çerçeve)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: AppColors.primaryGradient,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppShadows.elevatedCard(brightness),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${_brands.length} ${l10n.t('yerliVerifiedCountLabel')}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.cardSurface,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.t('yerliGuideHeroTitle'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.cardSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.t('yerliGuideDisclaimer'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 2) Arama çubuğu (0px çerçeve, yumuşak yüzey)
                Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.nightCard
                        : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: TextField(
                    key: const ValueKey<String>('yerli_search_field'),
                    controller: _searchCtrl,
                    onChanged: (String v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l10n.t('yerliSearchHint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 3) Sektör filtre çipleri (ikon + canlı marka sayısı ile derli toplu)
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final _YerliCategory cat in _YerliCategory.values) ...[
                        AppPillChip(
                          key: ValueKey<String>('yerli_cat_${cat.name}'),
                          leadingIcon: _categoryIcon(cat),
                          label: _loading
                              ? l10n.t(cat.l10nKey)
                              : '${l10n.t(cat.l10nKey)} (${_countForCategory(cat)})',
                          selected: _selectedCategory == cat,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedCategory = cat);
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),

                if (!_loading && visible.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        _categoryIcon(_selectedCategory),
                        size: 16,
                        color: AppColors.sagePrimary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.t(_selectedCategory.l10nKey),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${visible.length} / ${_brands.length}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.lightMutedText,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 14),

                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (visible.isEmpty)
                  AppStandardCard(
                    padding: const EdgeInsets.all(22),
                    borderRadius: 20,
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 32,
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.lightMutedText,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.t('yerliEmptyResult'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  )
                else
                  for (final YerliBrandItem brand in visible) ...[
                    _YerliBrandCard(
                      brand: brand,
                      categoryLabel: l10n.t(
                        _YerliCategory.fromJson(brand.category).l10nKey,
                      ),
                      badgeLabel: l10n.t('yerliBadgeLabel'),
                      sourceLabel: l10n.t('yerliOfficialSite'),
                      icon: _categoryIcon(
                        _YerliCategory.fromJson(brand.category),
                      ),
                      onOpenSource: () =>
                          _openOfficialSite(brand.websiteOrSource),
                    ),
                    const SizedBox(height: 10),
                  ],

                const SizedBox(height: 12),

                // 4) Alt katkı / düzeltme bağlantısı
                AppStandardCard(
                  key: const ValueKey<String>('yerli_suggest_btn'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  borderRadius: 20,
                  onTap: () => _openSuggestBrand(l10n),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.sagePrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.add_business_outlined,
                          size: 20,
                          color: AppColors.sagePrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('yerliSuggestBtn'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.t('yerliSuggestSub'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.lightMutedText,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }
}

class _YerliBrandCard extends StatelessWidget {
  const _YerliBrandCard({
    required this.brand,
    required this.categoryLabel,
    required this.badgeLabel,
    required this.sourceLabel,
    required this.icon,
    required this.onOpenSource,
  });

  final YerliBrandItem brand;
  final String categoryLabel;
  final String badgeLabel;
  final String sourceLabel;
  final IconData icon;
  final VoidCallback onOpenSource;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color chipBg = isDark
        ? AppColors.darkSoftSurface
        : AppColors.lightSoftSurface;

    return AppStandardCard(
      key: ValueKey<String>('yerli_brand_${brand.id}'),
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.sagePrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 21, color: AppColors.sagePrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.brandName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$categoryLabel · ${brand.cityOrOrigin}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.lightMutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.sagePrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badgeLabel,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.sagePrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            brand.summary,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: InkWell(
              onTap: onOpenSource,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 13,
                      color: AppColors.slateBluePrimary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        sourceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.mistWhite
                              : AppColors.slateBluePrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
