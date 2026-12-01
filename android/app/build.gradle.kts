import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload-Schlüssel für Play-Store-Builds. Die Datei android/key.properties
// liegt nur lokal (siehe .gitignore) und enthält:
//   storeFile=<Pfad zur .jks-Datei>
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
// Anleitung: docs/release.md
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}
val hasUploadKey = keystorePropertiesFile.exists()

android {
    // Interner Paketname des Codes (MainActivity, Ressourcen). Darf von der
    // applicationId abweichen und bleibt, um keinen Code verschieben zu müssen.
    namespace = "io.github.adriangode.tracking_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Eindeutige App-ID im Play Store. Nach dem ersten Upload nicht mehr
        // änderbar.
        applicationId = "io.github.adriangode.macroflame"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Kommt aus pubspec.yaml (version: <versionName>+<versionCode>).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasUploadKey) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Ohne key.properties wird mit dem Debug-Schlüssel signiert, damit
            // `flutter run --release` auch ohne Upload-Schlüssel klappt. Der
            // Play Store lehnt solche Builds ab, es kann also nichts Falsches
            // veröffentlicht werden.
            signingConfig = if (hasUploadKey) {
                signingConfigs.getByName("release")
            } else {
                logger.warn(
                    "WARNUNG: android/key.properties fehlt – Release wird mit " +
                        "dem Debug-Schlüssel signiert (nicht für den Play Store)."
                )
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
