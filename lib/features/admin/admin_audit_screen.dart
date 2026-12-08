import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_constants.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_deep_link.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/content_repository.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../library/ilim_kutuphanesi_screen.dart';
import '../taboo/taboo_models.dart';

@immutable
class _AuditSnapshot {
  const _AuditSnapshot({
    required this.counts,
    required this.missingSourceLabels,
    required this.missingL10nByLang,
    required this.lastSyncIso,
    required this.socialCount,
  });

  final Map<String, int> counts;
  final List<String> missingSourceLabels;
  final Map<String, List<String>> missingL10nByLang;
  final String? lastSyncIso;
  final int socialCount;

  int get totalMissingL10n => missingL10nByLang.values
      .fold<int>(0, (int sum, List<String> v) => sum + v.length);

  bool get isHealthy => missingSourceLabels.isEmpty && totalMissingL10n == 0;
}

/// Ayarlar ekranındaki sürüm numarasına 7 kez dokunup PIN girilerek açılan
/// gizli **Yönetici & Denetim Paneli** (normal kullanıcılara tamamen görünmez).
///
/// Yayın derlemelerinde PIN `--dart-define=KISSADAN_ADMIN_PIN=XXXX` ile
/// değiştirilebilir.
class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  static const String _configuredPin = String.fromEnvironment(
    'KISSADAN_ADMIN_PIN',
    defaultValue: '1453',
  );

  /// Girilen PIN'i derleme zamanı tanımlı yönetici PIN'i ile doğrular.
  static bool verifyPin(String input) => input.trim() == _configuredPin;

  /// PIN diyalogunu gösterir; doğru girilirse [AdminAuditScreen] sayfasını açar.
  static Future<void> promptAndOpen(BuildContext context) async {
    final bool? unlocked = await showDialog<bool>(
      context: context,
      builder: (_) => const _AdminPinDialog(),
    );

    if (unlocked == true && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AdminAuditScreen()),
      );
    }
  }

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminPinDialog extends StatefulWidget {
  const _AdminPinDialog();

  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final TextEditingController _ctrl = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (AdminAuditScreen.verifyPin(_ctrl.text)) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _showError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return AlertDialog(
      key: const ValueKey<String>('admin_pin_dialog'),
      backgroundColor: isDark ? AppColors.nightCard : AppColors.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            size: 22,
            color: isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Yönetici Doğrulaması',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: TextField(
        key: const ValueKey<String>('admin_pin_input'),
        controller: _ctrl,
        obscureText: true,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 8,
        decoration: InputDecoration(
          labelText: 'PIN',
          counterText: '',
          errorText: _showError ? 'Geçersiz PIN.' : null,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const ValueKey<String>('admin_pin_submit_btn'),
          onPressed: _submit,
          child: const Text('Giriş'),
        ),
      ],
    );
  }
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  _AuditSnapshot? _snapshot;
  bool _loading = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runAudit);
  }

  Future<void> _runAudit() async {
    final ContentRepository repo = ref.read(contentRepositoryProvider);
    final RemoteSyncService legacySync = ref.read(remoteSyncServiceProvider);

    final Map<String, int> counts = <String, int>{};
    final List<String> missingSources = <String>[];

    // 1) Kütüphane modülleri
    final List<({String label, ContentModuleKey mod})> libSpecs =
        <({String label, ContentModuleKey mod})>[
      (label: 'Siyer-i Nebî', mod: ContentModuleKey.librarySiyer),
      (label: '40 Hadis & Şerh', mod: ContentModuleKey.libraryHadis40),
      (label: 'Sahabe & Âlimler', mod: ContentModuleKey.librarySahabeAlimler),
      (label: 'İslam Kavramları', mod: ContentModuleKey.libraryKavramlar),
      (label: 'İlmihal & Fıkıh', mod: ContentModuleKey.libraryIlmihalFikih),
    ];

    for (final spec in libSpecs) {
      final Map<String, dynamic> raw = await repo.loadRawModule(spec.mod);
      final List<dynamic> list =
          raw['items'] as List<dynamic>? ?? const <dynamic>[];
      counts[spec.label] = list.length;
      for (int i = 0; i < list.length; i++) {
        final Object? e = list[i];
        if (e is Map<String, dynamic>) {
          final String src = (e['source'] ?? '').toString().trim();
          if (src.isEmpty) {
            missingSources.add('${spec.mod.key}:${e['id'] ?? i}');
          }
        }
      }
    }

    // Kıssalar
    final Map<String, dynamic> kissalarRaw =
        await legacySync.loadModuleJson(RemoteModuleKey.kissalar);
    final List<dynamic> stories =
        kissalarRaw['stories'] as List<dynamic>? ?? const <dynamic>[];
    counts['Kıssalar Arşivi'] = stories.length;
    for (int i = 0; i < stories.length; i++) {
      final Object? s = stories[i];
      if (s is Map<String, dynamic>) {
        final String src =
            (s['source_ref'] ?? s['source'] ?? '').toString().trim();
        if (src.isEmpty) {
          missingSources.add('kissalar:${s['id'] ?? i}');
        }
      }
    }

    // 2) Oyun modülleri
    final List<TabooCard> kelam = await repo.loadKelamCards();
    counts['Kelâm & Kavram'] = kelam.length;
    for (final TabooCard c in kelam) {
      if (c.source.trim().isEmpty) missingSources.add('kelam:${c.id}');
    }

    final AtlasBundle atlas = await repo.loadTarihAtlas();
    counts['Atlas Olayları'] = atlas.events.length;
    counts['Atlas Kademeleri'] = atlas.chapters.length;

    final List<SourcedQuizQuestion> meclis =
        await repo.loadIlimMeclisiQuestions();
    counts['İlim Meclisi'] = meclis.length;

    final List<SourcedQuizQuestion> menzil = await repo.loadMenzilQuestions();
    counts['Menzil & Hikmet'] = menzil.length;

    final List<SocialFeedItem> social = await repo.loadSocialFeed();

    // 3) 4 Dil çeviri eşitliği
    final Map<String, List<String>> missingL10n = <String, List<String>>{};
    for (final AppLanguage lang in AppLanguage.values) {
      final List<String> miss = AppL10n.missingKeysFor(lang);
      if (miss.isNotEmpty) {
        missingL10n[lang.code.toUpperCase()] = miss;
      }
    }

    final String? lastSync = await repo.getLastSyncIso();
    if (!mounted) return;
    setState(() {
      _snapshot = _AuditSnapshot(
        counts: counts,
        missingSourceLabels: missingSources,
        missingL10nByLang: missingL10n,
        lastSyncIso: lastSync,
        socialCount: social.length,
      );
      _loading = false;
    });
  }

  Future<void> _forceSync() async {
    if (_syncing) return;
    HapticFeedback.lightImpact();
    setState(() => _syncing = true);
    final int legacyUpdated =
        await ref.read(remoteSyncServiceProvider).syncChangedModules();
    final int repoUpdated =
        await ref.read(contentRepositoryProvider).forceRefreshAll();
    await _runAudit();
    if (!mounted) return;
    setState(() => _syncing = false);
    final int total = legacyUpdated + repoUpdated;
    showAppSnackBar(
      context,
      total > 0
          ? 'Önbellek yenilendi ($total modül güncellendi).'
          : 'Senkronizasyon tamamlandı (yerel yedekler güncel veya çevrimdışı).',
      isSuccess: true,
    );
  }

  Future<void> _sendTest(TestNotificationKind kind, String label) async {
    HapticFeedback.selectionClick();
    await ref
        .read(notificationCenterProvider.notifier)
        .sendTypedTestNotification(kind);
    if (!mounted) return;
    showAppSnackBar(context, '$label yerel testi tetiklendi.', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppLanguage currentLang = ref.watch(appLanguageProvider);
    final ThemeMode currentTheme = ref.watch(themeModeProvider);
    final AppTextScale currentScale = ref.watch(textScaleProvider);
    final NotificationCenterState notifState =
        ref.watch(notificationCenterProvider);
    final bool newReleasesSubscribed = notifState.preferences.masterEnabled &&
        notifState.preferences.subscribedTopics
            .contains(SparkFcmTopic.newReleases);
    final Color accent =
        isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;
    final Color okColor = isDark ? AppColors.successDark : AppColors.success;
    final Color errColor = isDark ? AppColors.darkError : AppColors.error;
    final _AuditSnapshot? snap = _snapshot;

    return Scaffold(
      key: const ValueKey<String>('admin_audit_screen'),
      backgroundColor: isDark ? AppColors.nightGround : AppColors.marbleScaffold,
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTheme.pageHorizontalPadding,
              10,
              AppTheme.pageHorizontalPadding,
              32,
            ),
            children: [
              // Üst Başlık
              Row(
                children: [
                  AppTactileScale(
                    borderRadius: 99,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.cardSurface,
                        boxShadow: AppShadows.softCard(brightness),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.arrow_back_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const AppSvgIcon(AppSvgIconName.navGames, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yönetici & Denetim Paneli',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'v${AppConstants.appVersion} · ${AppConstants.packageId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? AppColors.darkMutedText
                                : AppColors.lightMutedText,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1) Sağlık Özeti & İçerik Adetleri
              _AuditCard(
                title: 'İçerik, Kaynak & Çeviri Denetimi',
                trailing: IconButton(
                  tooltip: 'Yeniden tara',
                  onPressed: _runAudit,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
                child: _loading || snap == null
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            key: const ValueKey<String>(
                              'admin_health_status_banner',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: (snap.isHealthy ? okColor : errColor)
                                  .withValues(alpha: isDark ? 0.18 : 0.11),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  snap.isHealthy
                                      ? Icons.verified_rounded
                                      : Icons.warning_amber_rounded,
                                  size: 18,
                                  color: snap.isHealthy ? okColor : errColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    snap.isHealthy
                                        ? 'Tüm kaynaklar (%100) ve 4 dil anahtarları eksiksiz.'
                                        : 'Eksik kaynak: ${snap.missingSourceLabels.length} · Eksik çeviri: ${snap.totalMissingL10n}',
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color:
                                          snap.isHealthy ? okColor : errColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final MapEntry<String, int> entry
                                  in snap.counts.entries)
                                _MetricChip(
                                  label: entry.key,
                                  value: '${entry.value}',
                                  accent: accent,
                                ),
                              _MetricChip(
                                label: 'Sosyal Yayın',
                                value: '${snap.socialCount}',
                                accent: accent,
                              ),
                            ],
                          ),
                          if (snap.missingSourceLabels.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Kaynaksız kayıtlar: ${snap.missingSourceLabels.take(8).join(', ')}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: errColor,
                              ),
                            ),
                          ],
                          if (snap.missingL10nByLang.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            for (final MapEntry<String, List<String>> e
                                in snap.missingL10nByLang.entries)
                              Text(
                                '${e.key} eksik (${e.value.length}): ${e.value.take(5).join(', ')}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: errColor,
                                ),
                              ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 14),

              // 2) Tek Dokunuşla Yerel Test Bildirimleri
              _AuditCard(
                title: 'Yerel Test Bildirimleri',
                subtitle:
                    'yeni_icerikler konu durumu: ${newReleasesSubscribed ? "Abone (Açık)" : "Kapalı"}',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey<String>(
                            'admin_test_notif_prayer',
                          ),
                          onPressed: () => _sendTest(
                            TestNotificationKind.prayer,
                            'Ezan / Vakit',
                          ),
                          icon: const Icon(Icons.access_time_rounded, size: 17),
                          label: const Text('Ezan Testi'),
                        ),
                        FilledButton.icon(
                          key: const ValueKey<String>(
                            'admin_test_notif_friday',
                          ),
                          onPressed: () => _sendTest(
                            TestNotificationKind.friday,
                            'Cuma Mesajı',
                          ),
                          icon: const Icon(Icons.mosque_outlined, size: 17),
                          label: const Text('Cuma Testi'),
                        ),
                        FilledButton.icon(
                          key: const ValueKey<String>(
                            'admin_test_notif_release',
                          ),
                          onPressed: () => _sendTest(
                            TestNotificationKind.newRelease,
                            'YouTube/IG Yeni İçerik',
                          ),
                          icon: const Icon(
                            Icons.play_circle_outline_rounded,
                            size: 17,
                          ),
                          label: const Text('YT/IG Yeni İçerik'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('admin_test_deeplink_btn'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const IlimKutuphanesiScreen(
                              highlightNewReleases: true,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text('Yeni Yayınlar Deep-Link Önizle'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3) GitHub Pages Önbellek Yenileme
              _AuditCard(
                title: 'GitHub Pages İçerik Önbelleği',
                subtitle:
                    'Son senkron: ${snap?.lastSyncIso ?? 'Henüz senkronize edilmedi'}',
                child: FilledButton.icon(
                  key: const ValueKey<String>('admin_force_sync_btn'),
                  onPressed: _syncing ? null : _forceSync,
                  icon: Icon(
                    _syncing ? Icons.hourglass_top_rounded : Icons.sync_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _syncing
                        ? 'Yenileniyor...'
                        : 'Önbelleği Zorla Yenile',
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4) Hızlı Görsel Kontrol (4 Dil + Tema + Ölçek)
              _AuditCard(
                title: 'Hızlı Görsel & RTL Kontrol',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dil (4 Dil / AR RTL)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final AppLanguage lang in AppLanguage.values)
                          AppPillChip(
                            key: ValueKey<String>('admin_lang_${lang.code}'),
                            label: '${lang.code.toUpperCase()} · ${lang.nativeLabel}',
                            selected: currentLang == lang,
                            onTap: () => ref
                                .read(appLanguageProvider.notifier)
                                .setLanguage(lang),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Tema Modu',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppPillChip(
                          key: const ValueKey<String>('admin_theme_light'),
                          label: 'Aydınlık',
                          selected: currentTheme == ThemeMode.light,
                          onTap: () => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.light),
                        ),
                        AppPillChip(
                          key: const ValueKey<String>('admin_theme_dark'),
                          label: 'Karanlık',
                          selected: currentTheme == ThemeMode.dark,
                          onTap: () => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.dark),
                        ),
                        AppPillChip(
                          key: const ValueKey<String>('admin_theme_system'),
                          label: 'Sistem',
                          selected: currentTheme == ThemeMode.system,
                          onTap: () => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.system),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Yazı Ölçeği',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final AppTextScale sc in AppTextScale.values)
                          AppPillChip(
                            key: ValueKey<String>(
                              'admin_scale_${sc.storageKey}',
                            ),
                            label: '${sc.factor.toStringAsFixed(2)}×',
                            selected: currentScale == sc,
                            onTap: () => ref
                                .read(textScaleProvider.notifier)
                                .setTextScale(sc),
                          ),
                      ],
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

class _AuditCard extends StatelessWidget {
  const _AuditCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.lightMutedText,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSoftSurface : AppColors.lightSoftSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: theme.textTheme.labelMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
