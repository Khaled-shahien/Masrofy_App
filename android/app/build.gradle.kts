import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

fun signingValue(propertyName: String, environmentName: String): String? {
    return keystoreProperties.getProperty(propertyName)
        ?: System.getenv(environmentName)
}

val releaseStoreFile = signingValue("storeFile", "MASROFY_ANDROID_STORE_FILE")
val releaseStorePassword =
    signingValue("storePassword", "MASROFY_ANDROID_STORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "MASROFY_ANDROID_KEY_ALIAS")
val releaseKeyPassword =
    signingValue("keyPassword", "MASROFY_ANDROID_KEY_PASSWORD")
val hasReleaseSigningConfig =
    listOf(
        releaseStoreFile,
        releaseStorePassword,
        releaseKeyAlias,
        releaseKeyPassword,
    ).all { !it.isNullOrBlank() }

android {
    namespace = "com.khaledshahien.masrofy"
    // flutter_local_notifications 23 requires compiling against API 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.khaledshahien.masrofy"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigningConfig) {
                storeFile = rootProject.file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigningConfig) {
                signingConfig = signingConfigs.getByName("release")
            }
            // R8 code shrinking/obfuscation and resource shrinking. Flutter
            // enables these by default; stated explicitly so they cannot be
            // switched off silently. Dart code is obfuscated separately with
            // --obfuscate (see tool/build_release.*).
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
}

gradle.taskGraph.whenReady {
    val isReleaseBuild = allTasks.any { task ->
        task.path.startsWith(":app:") &&
            task.name.contains("Release") &&
            (
                task.name.startsWith("assemble") ||
                    task.name.startsWith("bundle") ||
                    task.name.startsWith("package")
                )
    }
    // CI compiles release bundles to prove they build, without any signing
    // secrets. Such artifacts are unsigned and cannot be uploaded to Play.
    val allowUnsigned = System.getenv("MASROFY_ALLOW_UNSIGNED_RELEASE") == "true"
    if (isReleaseBuild && !hasReleaseSigningConfig && !allowUnsigned) {
        throw GradleException(
            "Android release signing is not configured. " +
                "Create android/key.properties from key.properties.example " +
                "or set MASROFY_ANDROID_* environment variables. " +
                "Release builds must not use debug signing."
        )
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
