import 'admin_audit_screen.dart';

/// Salt-okunur teşhis ve kaynak doğruluk ekranı (`DiagnosticsScreen`).
///
/// Ayarlar ekranındaki sürüm numarasına 7 kez dokunulduğunda açılır.
/// Kod veya APK içinde hiçbir sunucu anahtarı, admin yazma token'ı veya
/// gizli kimlik bilgisi barındırmaz; yalnızca yerel JSON bütünlüğünü,
/// 4 dil anahtar eşitliğini, önbellek/senkron durumunu ve bildirim testini gösterir.
typedef DiagnosticsScreen = AdminAuditScreen;
