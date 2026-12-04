import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Kıssadan Öğren geleceğe hazır özellik bayrakları.
///
/// Şu an uygulama %100 ücretsiz, reklamsız ve tüm özellikleri açık olarak çalışır
/// (`isMonetizationEnabled = false`). Kullanıcıya hiçbir ödeme, abonelik veya reklam
/// ekranı gösterilmez. İleride ek Kıssa Tabu desteleri veya özel temalar için
/// altyapı temiz biçimde hazır tutulur.
@immutable
class FeatureFlags {
  const FeatureFlags({
    this.isMonetizationEnabled = false,
    this.enableExtraTabooDecks = true,
    this.enableCustomThemes = true,
    this.enableCalendarPngShare = true,
    this.enableOfflineTts = true,
  });

  /// Ücretlendirme ve reklam katmanı kapalıdır (`false`).
  final bool isMonetizationEnabled;

  /// Ek İslami Tabu desteleri (ücretlendirme kapalıyken tamamı ücretsiz açıktır).
  final bool enableExtraTabooDecks;

  /// Özel takvim ve tema koleksiyonları (ücretlendirme kapalıyken tamamı açıktır).
  final bool enableCustomThemes;

  /// Takvim yaprağı ve kartların PNG görsel olarak paylaşılması.
  final bool enableCalendarPngShare;

  /// Cihaz içi çevrimdışı Türkçe sesli okuma (TTS).
  final bool enableOfflineTts;

  /// Ücretlendirme kapalı olduğundan tüm içerik ve desteler ücretsiz erişilebilirdir.
  bool get hasFullFreeAccess => !isMonetizationEnabled;

  bool canAccessTabooDeck(String deckId) {
    if (!isMonetizationEnabled) return true;
    return enableExtraTabooDecks || deckId == 'core';
  }

  bool canAccessThemePack(String packId) {
    if (!isMonetizationEnabled) return true;
    return enableCustomThemes || packId == 'default';
  }
}

final featureFlagsProvider = Provider<FeatureFlags>(
  (ref) => const FeatureFlags(),
);
