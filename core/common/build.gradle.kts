plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.serialization)
}

val compileSdkVer = providers.gradleProperty("APPTRACE_COMPILE_SDK").get().toInt()
val minSdkVer = providers.gradleProperty("APPTRACE_MIN_SDK").get().toInt()

val generatedVersionDir = layout.buildDirectory.dir("generated/apptraceVersion/commonMain")
val generateAppTraceVersion by tasks.registering {
    description = "Generates the AppTraceVersion.kt file with the current version name"
    val versionName = rootProject.extra["apptraceVersionName"] as String
    val publishGroupId = rootProject.extra["apptraceGroup"] as String
    inputs.property("versionName", versionName)
    inputs.property("publishGroupId", publishGroupId)
    outputs.dir(generatedVersionDir)
    doLast {
        val file = generatedVersionDir.get().asFile
            .resolve("com/apptrace/core/common/version/AppTraceVersion.kt")
        file.parentFile.mkdirs()
        file.writeText(
            """
            |package com.apptrace.core.common.version
            |
            |object AppTraceVersion {
            |    const val NAME = "$versionName"
            |    const val GROUP = "$publishGroupId"
            |}
            |""".trimMargin()
        )
    }
}

kotlin {
    androidTarget {
        publishLibraryVariants("release")
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
    listOf(
        iosX64(),
        iosArm64(),
        iosSimulatorArm64(),
    )

    sourceSets {
        commonMain {
            kotlin.srcDir(generatedVersionDir)
            dependencies {
                implementation(libs.kotlinx.coroutines.core)
                implementation(libs.kotlinx.serialization.json)
                implementation(libs.kotlinx.datetime)
            }
        }
    }
}

android {
    namespace = "com.apptrace.core.common"
    compileSdk = compileSdkVer
    defaultConfig { minSdk = minSdkVer }
    compileOptions {
        sourceCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
        targetCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
    }
}
