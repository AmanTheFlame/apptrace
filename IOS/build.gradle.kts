plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.library)
}

val compileSdkVer = providers.gradleProperty("APPTRACE_COMPILE_SDK").get().toInt()
val minSdkVer = providers.gradleProperty("APPTRACE_MIN_SDK").get().toInt()

kotlin {
    androidTarget {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }

    listOf(
        iosX64(),
        iosArm64(),
        iosSimulatorArm64(),
    ).forEach { iosTarget ->
        iosTarget.binaries.framework {
            baseName = "AppTrace"
            isStatic = true
            export(project(":core:common"))
            export(project(":core:platform"))
            export(project(":core:export"))
            export(project(":feature:event"))
        }
    }

    sourceSets {
        commonMain {
            dependencies {
                api(project(":core:common"))
                api(project(":core:platform"))
                api(project(":core:export"))
                api(project(":feature:event"))
            }
        }
        commonTest {
            dependencies {
                implementation(kotlin("test"))
            }
        }
    }
}

android {
    namespace = "com.apptrace.ios"
    compileSdk = compileSdkVer
    defaultConfig { minSdk = minSdkVer }
    compileOptions {
        sourceCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
        targetCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
    }
}
