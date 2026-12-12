import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    id("com.google.devtools.ksp")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "de.schepel.schplitt"
    // AppFunctions (ADR 0012) need 37; Flutter's default is lower.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "de.schepel.schplitt"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Both from pubspec.yaml.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The identity provider sends the browser back to
        // de.schepel.schplitt://oauth (flutter_appauth).
        manifestPlaceholders["appAuthRedirectScheme"] = "de.schepel.schplitt"
        // The domain whose invite links open straight in the app (App
        // Links, ADR 0004); its server vouches for the app in
        // /.well-known/assetlinks.json. Set in gradle.properties.
        manifestPlaceholders["appLinkHost"] =
            providers.gradleProperty("schplitt.appLinkHost").get()
    }

    buildFeatures {
        buildConfig = true
    }

    // A list of the dependencies that only Google can decrypt. F-Droid
    // refuses APKs with it; Google Play gets it in the bundle.
    dependenciesInfo {
        includeInApk = false
    }

    // play: Google Play, push through FCM. foss: F-Droid, no Google
    // services, push through UnifiedPush (ADR 0008). Both share the
    // application ID; only one can be installed at a time.
    flavorDimensions += "distribution"
    productFlavors {
        create("play") {
            dimension = "distribution"
            // The Firebase project this build receives pushes from (ADR
            // 0032): schplitt.firebaseConfig names its google-services.json,
            // e.g. in ~/.gradle/gradle.properties. Without it, no push.
            val firebase = firebaseIds(
                providers.gradleProperty("schplitt.firebaseConfig").orNull,
                "de.schepel.schplitt",
            )
            for ((name, value) in firebase) {
                buildConfigField("String", name, "\"$value\"")
            }
        }
        create("foss") {
            dimension = "distribution"
        }
    }

    // Release builds are signed with the key in the PKCS12 keystore that
    // SCHPLITT_KEYSTORE names, with the password in
    // SCHPLITT_KEYSTORE_PASSWORD and the alias in SCHPLITT_KEY_ALIAS
    // (ADR 0010). Without it, with the debug key, so that
    // `flutter run --release` works anywhere.
    val releaseKeystore = providers.environmentVariable("SCHPLITT_KEYSTORE").orNull
        ?.takeIf { it.isNotBlank() }
    signingConfigs {
        if (releaseKeystore != null) {
            create("release") {
                storeFile = homeRelativeFile(releaseKeystore)
                storePassword = requiredEnvironmentVariable("SCHPLITT_KEYSTORE_PASSWORD")
                keyAlias = requiredEnvironmentVariable("SCHPLITT_KEY_ALIAS")
                // A PKCS12 keystore has one password for the store and its keys.
                keyPassword = storePassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    implementation("androidx.core:core:1.18.0")
    // App actions for system assistants such as Gemini (ADR 0012); part
    // of Android, not of Google's services, so in both flavors.
    implementation("androidx.appfunctions:appfunctions:1.0.0")
    ksp("androidx.appfunctions:appfunctions-compiler:1.0.0")
    // Only the play flavor contains Firebase (ADR 0008).
    "playImplementation"(platform("com.google.firebase:firebase-bom:35.2.0"))
    "playImplementation"("com.google.firebase:firebase-messaging")
    // Only the foss flavor contains UnifiedPush (ADR 0008). The second one
    // talks to the device's Google services without any code of Google's.
    "fossImplementation"("org.unifiedpush.android:connector:3.3.6")
    "fossImplementation"("org.unifiedpush.android:embedded-fcm-distributor:3.1.0")
}

// The UnifiedPush connector depends on Tink for Java, flutter_secure_storage
// on the same classes as Tink for Android: only the latter may stay, as
// the connector's documentation advises.
configurations.configureEach {
    resolutionStrategy.dependencySubstitution {
        substitute(module("com.google.crypto.tink:tink"))
            .using(module("com.google.crypto.tink:tink-android:1.24.0"))
    }
}

/** The file at [path], with a leading `~/` meaning the home directory. */
fun homeRelativeFile(path: String): File =
    File(path.replaceFirst(Regex("^~(?=/)"), System.getProperty("user.home")))

/** The value of the environment variable [name]; fails if it is unset or blank. */
fun requiredEnvironmentVariable(name: String): String =
    providers.environmentVariable(name).orNull?.takeIf { it.isNotBlank() }
        ?: throw GradleException("SCHPLITT_KEYSTORE is set, but $name is not")

/**
 * The IDs Firebase needs, read from the google-services.json at [path]
 * for the app [packageName]; empty strings without a file.
 */
fun firebaseIds(path: String?, packageName: String): Map<String, String> {
    val names = listOf(
        "FIREBASE_APP_ID", "FIREBASE_API_KEY", "FIREBASE_PROJECT_ID", "FIREBASE_SENDER_ID",
    )
    if (path.isNullOrBlank()) return names.associateWith { "" }
    val file = homeRelativeFile(path)
    @Suppress("UNCHECKED_CAST")
    val json = JsonSlurper().parse(file) as Map<String, Any?>
    val project = json["project_info"] as Map<String, Any?>
    val clients = json["client"] as List<Map<String, Any?>>
    val client = clients.firstOrNull { client ->
        val info = client["client_info"] as Map<String, Any?>
        val android = info["android_client_info"] as Map<String, Any?>
        android["package_name"] == packageName
    } ?: throw GradleException("$file has no Android app $packageName")
    val info = client["client_info"] as Map<String, Any?>
    val keys = client["api_key"] as List<Map<String, Any?>>
    return names.zip(
        listOf(
            info["mobilesdk_app_id"],
            keys.first()["current_key"],
            project["project_id"],
            project["project_number"],
        ).map { it.toString() },
    ).toMap()
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// The SQLite source that Flutter's build compiles (pubspec.yaml, "hooks").
val fetchSqlite = tasks.register<Exec>("fetchSqlite") {
    commandLine("bash", rootProject.file("../tool/fetch_sqlite.sh").path)
}
tasks.matching { it.name.startsWith("compileFlutterBuild") }.configureEach {
    dependsOn(fetchSqlite)
}
