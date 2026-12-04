import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.sarca.biblia"
    // 37: exigido por flutter_local_notifications 23 e androidx.core 1.19.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Exigido pelas notificações agendadas (flutter_local_notifications).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.sarca.biblia"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Chave fixa do Sarça (android/key.properties, fora do git). O Google
    // confere a impressão digital dela no login e na Play. Sem o arquivo
    // (quem só roda os testes), fica a chave de teste padrão.
    val keyFile = rootProject.file("key.properties")
    val sarcaKey = keyFile.exists()
    if (sarcaKey) {
        val props = Properties().apply { keyFile.inputStream().use { load(it) } }
        signingConfigs.create("sarca") {
            storeFile = rootProject.file(props.getProperty("storeFile"))
            storePassword = props.getProperty("storePassword")
            keyAlias = props.getProperty("keyAlias")
            keyPassword = props.getProperty("keyPassword")
        }
    }
    val signing = signingConfigs.getByName(if (sarcaKey) "sarca" else "debug")

    buildTypes {
        debug { signingConfig = signing }
        release { signingConfig = signing }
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

// O conteúdo editorial (devocionais, versículo do dia) é conferido contra a
// Bíblia embutida antes de cada geração do app: referência inexistente ou
// citação que não bate faz a geração falhar (spec 8.3).
val validateContent by tasks.registering(Exec::class) {
    workingDir = rootProject.file("..")
    val dart = if (System.getProperty("os.name").startsWith("Windows")) "dart.bat" else "dart"
    // Na geração de lançamento (release) o conteúdo tem de estar completo.
    val release = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
    val args = mutableListOf(dart, "run", "tool/validate_content.dart")
    if (release) args += "--require-all"
    commandLine(args)
}
tasks.named("preBuild") { dependsOn(validateContent) }
