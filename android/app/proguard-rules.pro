# Kıssadan Öğren — Android Release R8 / ProGuard Kuralları
# Drift (SQLite), Firebase Cloud Messaging (Spark), flutter_local_notifications,
# flutter_secure_storage (Keystore/Tink) ve Geolocator sınıflarını korur.

# 1. Flutter Engine & Plugin kayıtları
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# 2. Drift / sqlite3_flutter_libs (yerel JNI ve SQLite bağlayıcıları)
-keep class eu.simonbinder.sqlite3_flutter_libs.** { *; }
-keep class org.sqlite.** { *; }
-dontwarn org.sqlite.**

# 3. flutter_local_notifications & Gson (zamanlanmış bildirimler + BOOT_COMPLETED alıcıları)
-keep class com.dexterous.** { *; }
-keepclassmembers class com.dexterous.** { *; }
-keepattributes Signature, InnerClasses, EnclosingMethod, *Annotation*
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# 4. Firebase Core & Firebase Cloud Messaging (Spark anonim konu abonelikleri)
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keepattributes RuntimeVisibleAnnotations, RuntimeVisibleParameterAnnotations
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# 5. flutter_secure_storage, AndroidX Security Crypto & Google Tink (Keystore şifreleme)
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# 6. Konum, Pusula ve URL başlatıcı eklentileri
-keep class com.baseflow.geolocator.** { *; }
-keep class com.hemanthraj.fluttercompass.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }

# 7. Uygulama yerel Kotlin bileşenleri (MainActivity & PrayerHomeWidgetProvider)
-keep class com.kissadanogren.app.** { *; }

# 8. Kotlin Coroutines / Desugaring uyumluluğu
-dontwarn kotlinx.coroutines.**
-dontwarn java.lang.invoke.StringConcatFactory
