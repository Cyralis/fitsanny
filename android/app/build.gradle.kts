import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") version "4.4.4" apply false
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val requestedTasks = gradle.startParameter.taskNames.map { it.substringAfterLast(':') }
val releasePackagingRequested = requestedTasks.any { task ->
    task in listOf("assemble", "build", "bundle") ||
        (task.contains("Release") &&
            listOf("assemble", "bundle", "package").any(task::startsWith))
}
if (releasePackagingRequested) {
    check(
        keystorePropertiesFile.isFile &&
            listOf("keyAlias", "keyPassword", "storeFile", "storePassword")
                .all { !keystoreProperties.getProperty(it).isNullOrBlank() } &&
            keystoreProperties.getProperty("storeFile")?.let { file(it).isFile } == true
    ) {
        "Release packaging requires valid credentials in android/key.properties and an existing keystore file."
    }
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:34.6.0"))
    implementation("com.google.android.material:material:1.13.0")
}


android {
    namespace = "com.fabs.fitsanny"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.fabs.fitsanny"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}
