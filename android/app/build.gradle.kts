plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.solodevabu.nightinn"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.solodevabu.nightinn"
        // Health Connect and adaptive icons both need API 26.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Only a stand-in. The upload key never gets near Gradle and its plugins:
            // the release workflow signs the finished files again in a job of its own.
            // Google Play refuses files with this debug key. See docs/RELEASE.md.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Night Inn is not in Amazon's store, so leave out its SDK, which RevenueCat adds.
configurations.configureEach {
    exclude(group = "com.revenuecat.purchases", module = "purchases-hybrid-common-store-amazon")
}

// The release workflow passes -P universalApk. Then the installable APK is made from the
// store bundle, so testing it tests what goes to the store.
if (project.hasProperty("universalApk")) {
    tasks.matching { it.name == "bundleRelease" }.configureEach {
        finalizedBy("packageReleaseUniversalApk")
    }
}

flutter {
    source = "../.."
}
