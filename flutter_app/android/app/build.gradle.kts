import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun signingProp(propKey: String, envKey: String): String? {
    val fromFile = keystoreProperties.getProperty(propKey)?.trim()
    if (!fromFile.isNullOrEmpty()) return fromFile
    val fromEnv = System.getenv(envKey)?.trim()
    if (!fromEnv.isNullOrEmpty()) return fromEnv
    return null
}

val releaseStoreFilePath = signingProp("storeFile", "GEARLAB_KEYSTORE_PATH")
val releaseStorePassword = signingProp("storePassword", "GEARLAB_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingProp("keyAlias", "GEARLAB_KEY_ALIAS")
val releaseKeyPassword = signingProp("keyPassword", "GEARLAB_KEY_PASSWORD")
val releaseStoreFile = releaseStoreFilePath?.let { path ->
    val candidate = file(path)
    if (candidate.isAbsolute) candidate else rootProject.file(path)
}
val hasReleaseSigning = releaseStoreFile != null &&
    releaseStoreFile.exists() &&
    !releaseStorePassword.isNullOrEmpty() &&
    !releaseKeyAlias.isNullOrEmpty() &&
    !releaseKeyPassword.isNullOrEmpty()

val splitPerAbi = project.findProperty("split-per-abi")?.toString()?.toBoolean() == true
val allKnownAbis = listOf("arm64-v8a", "armeabi-v7a", "x86_64", "x86", "riscv64")
val requestedTargetAbis = project.findProperty("target-platform")?.toString()
    ?.split(",")
    ?.mapNotNull { platform ->
        when (platform.trim()) {
            "android-arm64" -> "arm64-v8a"
            "android-arm" -> "armeabi-v7a"
            "android-x64" -> "x86_64"
            "android-x86" -> "x86"
            else -> null
        }
    }
    ?.distinct()
    ?: emptyList()

android {
    namespace = "com.gearlab.gearlab"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.gearlab.gearlab"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Driven by pubspec.yaml (`version: <versionName>+<versionCode>`).
        // Keep versionCode strictly increasing across releases for in-place upgrades.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    packaging {
        jniLibs {
            // Compress native libraries (libflutter.so / libapp.so) inside the
            // APK to substantially reduce download size.
            useLegacyPackaging = true
            if (!splitPerAbi) {
                // Flutter's FlutterPlugin.configureAbiWithoutSplits() runs in
                // afterEvaluate and clears defaultConfig.ndk.abiFilters back to
                // all default ABIs, letting third-party JNI libs (libdartjni.so)
                // leak into non-target ABI dirs without libflutter.so. Exclude
                // non-requested (or unsupported x86/riscv64) ABI dirs at the
                // AGP packaging layer instead.
                val excludedAbis = if (requestedTargetAbis.isNotEmpty()) {
                    allKnownAbis.filterNot { it in requestedTargetAbis }
                } else {
                    listOf("x86", "riscv64")
                }
                excludes.addAll(excludedAbis.map { "lib/$it/*.so" })
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                logger.lifecycle(
                    "GearLab: android/key.properties (or GEARLAB_KEYSTORE_* env) not configured; " +
                        "falling back to debug signing for release build."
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

dependencies {
    val media3Version = "1.5.1"
    implementation("androidx.media3:media3-common:$media3Version")
    implementation("androidx.media3:media3-effect:$media3Version")
    implementation("androidx.media3:media3-transformer:$media3Version")
    implementation("androidx.media3:media3-muxer:$media3Version")
}
