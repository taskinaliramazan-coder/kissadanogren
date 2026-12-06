import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_provider.dart';

/// Faz 1 için 4 ana sekmenin ve üst hızlı erişim ekranlarının tutarlı yer tutucu kartı.
class Phase1PlaceholderTab extends StatelessWidget {
  const Phase1PlaceholderTab({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.plannedPhaseLabel,
    required this.highlights,
    this.embedded = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String plannedPhaseLabel;
  final List<String> highlights;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<Widget> content = <Widget>[
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.mintGreen.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: scheme.outline),
                ),
                child: Icon(icon, size: 28, color: scheme.primary),
              ),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  plannedPhaseLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Planlanan Kapsam',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final String item in highlights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ];

    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: content,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: content,
    );
  }
}

/// Üst hızlı erişim ekranı: Zikirmatik (Faz 1 yer tutucu).
class TasbihPlaceholderScreen extends StatelessWidget {
  const TasbihPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zikirmatik')),
      body: const Phase1PlaceholderTab(
        icon: Icons.radio_button_checked_rounded,
        title: 'Dijital Zikirmatik',
        subtitle:
            'Ön tanımlı 33/99 zikir hedefleri, özel zikir ekleme ve her dokunuşta yerel veritabanına anlık kalıcı kayıt altyapısı hazırlandı.',
        plannedPhaseLabel: 'Faz 2 Modülü • Drift tasbih_sessions tablosu hazır',
        highlights: <String>[
          'Büyük dokunmatik sayaç halkası ve hedef tamamlama geri bildirimi',
          'Sesli tıklama, hafif titreşim veya tamamen sessiz çalışma modu',
          'Çevrimdışı kalıcı kayıt ile kaldığınız yerden devam etme',
        ],
      ),
    );
  }
}

/// Üst hızlı erişim ekranı: Favoriler (Faz 1 yer tutucu).
class FavoritesPlaceholderScreen extends StatelessWidget {
  const FavoritesPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favoriler')),
      body: const Phase1PlaceholderTab(
        icon: Icons.bookmark_outline_rounded,
        title: 'Favorilerim Arşivi',
        subtitle:
            'Beğendiğiniz ayet, hadis, kıssa ve hazır mesajları internet bağlantısı olmadan saklayabileceğiniz kişisel arşiv.',
        plannedPhaseLabel: 'Faz 3 Modülü • Drift favorites tablosu hazır',
        highlights: <String>[
          'Ayet, hadis, kıssa ve mesaj kategorilerine göre filtreleme',
          'Tamamen çevrimdışı erişim ve hızlı paylaşım kısayolu',
        ],
      ),
    );
  }
}

/// Üst hızlı erişim ekranı: Ayarlar (Faz 1 anlık Aydınlık/Karanlık tema geçişi dahil).
class SettingsPlaceholderScreen extends ConsumerWidget {
  const SettingsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Görünüm Teması', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Aydınlık ve karanlık pastel tema arasında anlık geçiş yapabilirsiniz.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<ThemeMode>(
                    key: const ValueKey<String>('settings_theme_segmented'),
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Aydınlık'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Karanlık'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: <ThemeMode>{
                      mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light,
                    },
                    onSelectionChanged: (Set<ThemeMode> selected) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(selected.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Phase1PlaceholderTab(
            embedded: true,
            icon: Icons.settings_rounded,
            title: 'Erişilebilirlik ve Tercihler',
            subtitle:
                'Yazı boyutu ölçekleme, şehir değiştirme ve vakit bildirim yönetimi Faz 3 ve Faz 4 ile genişletilecektir.',
            plannedPhaseLabel: 'Faz 1 Çekirdek Ayarları Aktif',
            highlights: <String>[
              'Aydınlık/Karanlık tema seçimi Keychain/Keystore üzerinde saklanır',
              'WCAG AA (>= 4.5:1) kontrast ve minimum 15sp gövde metni standardı',
            ],
          ),
        ],
      ),
    );
  }
}
