plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.kissadanogren.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Faz 4: flutter_local_notifications zamanlanmış yerel bildirimler için zorunlu desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.kissadanogren.app"
        // Android 6.0+ (API 23): flutter_secure_storage Keystore + modern TLS/HTTPS desteği.
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        multiDexEnabled = true
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // R8 kod küçültme ve kullanılmayan kaynak temizleme (proguard-rules.pro ile Drift, FCM ve yerel bildirim korumalı).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Release imzalama anahtarı eklendiğinde key.properties üzerinden tanımlanır; cihaz test derlemesi için debug anahtarı kullanılır.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
