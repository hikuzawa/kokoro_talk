import java.util.Properties
import java.io.FileInputStream

// リリース署名の設定は android/key.properties から読み込みます（このファイルはGit管理外）。
// 未配置の場合はデバッグ署名でビルドし、ローカルでの動作確認は継続できるようにしています。
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.hikuzawa.kokorotalk"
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
        applicationId = "com.hikuzawa.kokorotalk"

        // AdMob のアプリID。本番用IDは環境変数 ADMOB_APP_ID_ANDROID または
        // gradle.properties の admobAppIdAndroid で渡します（未指定時はGoogleのテストID）。
        manifestPlaceholders["admobAppId"] =
            System.getenv("ADMOB_APP_ID_ANDROID")
                ?: (project.findProperty("admobAppIdAndroid") as String?)
                ?: "ca-app-pub-3940256099942544~3347511713"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // 環境変数（CI）と key.properties（ローカル）の両方に対応します。
            keyAlias = System.getenv("ANDROID_KEY_ALIAS") ?: keystoreProperties.getProperty("keyAlias")
            keyPassword = System.getenv("ANDROID_KEY_PASSWORD") ?: keystoreProperties.getProperty("keyPassword")
            storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD") ?: keystoreProperties.getProperty("storePassword")
            val storePath = System.getenv("ANDROID_KEYSTORE_PATH") ?: keystoreProperties.getProperty("storeFile")
            if (storePath != null) {
                storeFile = rootProject.file(storePath)
            }
        }
    }

    buildTypes {
        release {
            // 署名情報が揃っている場合のみリリース鍵で署名し、
            // 未設定のローカル環境では `flutter run --release` が動くようデバッグ鍵にフォールバックします。
            val releaseSigning = signingConfigs.getByName("release")
            signingConfig = if (releaseSigning.storeFile?.exists() == true) {
                releaseSigning
            } else {
                logger.lifecycle("WARNING: android/key.properties が見つからないため、デバッグ鍵で署名します（ストア提出不可）。")
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
