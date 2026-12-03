import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Testlerde deterministik zaman enjeksiyonu sağlayan saat sağlayıcısı.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
