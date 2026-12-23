import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.veerashaiva.vel.admin"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        val maps = Properties()
        val mapsFile = rootProject.file("maps.local.properties")
        if (mapsFile.isFile) mapsFile.inputStream().use { maps.load(it) }
        manifestPlaceholders["velMapsKey"] = maps.getProperty("VEL_MAPS_KEY", "")
        applicationId = "com.veerashaiva.vel.admin"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releasePassword = providers.environmentVariable("VEL_ADMIN_STORE_PASSWORD").orNull
    val releaseKey = file("${System.getenv("LOCALAPPDATA")}/VEL-Signing/admin.p12")
    signingConfigs {
        create("velRelease") {
            storeFile = releaseKey
            storePassword = releasePassword
            keyAlias = "vel-admin"
            keyPassword = releasePassword
            storeType = "PKCS12"
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("velRelease")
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
