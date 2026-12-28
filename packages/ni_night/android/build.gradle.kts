plugins {
    id("com.android.library")
}

android {
    namespace = "com.solodevabu.ni_night"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 26
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }
}

// The app bundles the model as a Flutter asset, which the emulator tests do not have.
androidComponents.onVariants { variant ->
    variant.androidTest?.sources?.assets
        ?.addStaticSourceDirectory("../../../assets/models/yamnet")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Without Google Play services, which would report usage to Google.
    implementation("com.google.ai.edge.litert:litert:2.5.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
    testImplementation("org.jetbrains.kotlin:kotlin-test-junit")
    // The real one, because the Android library for unit tests has only stubs.
    testImplementation("org.json:json:20261213")
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("org.jetbrains.kotlin:kotlin-test-junit")
}
