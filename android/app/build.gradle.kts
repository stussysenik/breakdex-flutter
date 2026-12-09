plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.breakdex.breakdex"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.breakdex.breakdex"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
        testInstrumentationRunnerArguments["clearPackageData"] = "true"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")

            // Ship arm64-v8a only: strips the armeabi-v7a + x86_64 sqlite3.so
            // (~2.9MB) so the release APK lands under the 30MB budget. Debug
            // keeps all ABIs for emulator compatibility.
            ndk {
                abiFilters.add("arm64-v8a")
            }
        }
    }

    // Strip prebuilt JNI libs for ABIs we don't ship. sqlite3_flutter_libs
    // bundles libsqlite3.so for all four ABIs inside its AAR; ndk.abiFilters
    // only governs source-built native code, so it won't drop these. arm64-v8a
    // covers virtually every device in the field; dropping armeabi-v7a + x86_64
    // shaves ~2.9MB off the release APK to land under the 30MB budget.
    packaging {
        jniLibs {
            excludes += listOf(
                "lib/armeabi-v7a/libsqlite3.so",
                "lib/armeabi-v7a/libdatastore_shared_counter.so",
                "lib/x86_64/libsqlite3.so",
                "lib/x86_64/libdatastore_shared_counter.so",
            )
        }
    }

    testOptions {
        execution = "ANDROIDX_TEST_ORCHESTRATOR"
    }
}

flutter {
    source = "../.."
}

dependencies {
    androidTestUtil("androidx.test:orchestrator:1.4.2")
}

