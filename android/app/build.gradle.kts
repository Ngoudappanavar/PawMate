plugins {
    id("com.android.application")
    id("kotlin-android")
    // 1. ADD THIS LINE FOR FIREBASE
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.pawmate"
    // 2. USE FIXED SDK NUMBERS (Better for stability)
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Match these to the JAVA_HOME (Java 17) we set up earlier
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // 3. ENABLE THIS FOR BETTER COMPATIBILITY
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.example.pawmate"
        minSdk = flutter.minSdkVersion // Or 24 if you prefer
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// 4. ADD THIS ENTIRE BLOCK AT THE VERY BOTTOM
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
