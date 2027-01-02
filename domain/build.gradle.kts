plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.serialization)
}

android {
    namespace = "com.apptrace.domain"
    compileSdk = rootProject.extra["apptraceCompileSdk"] as Int

    defaultConfig {
        minSdk = rootProject.extra["apptraceMinSdk"] as Int
    }

    compileOptions {
        sourceCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
        targetCompatibility = rootProject.extra["apptraceJavaVersion"] as JavaVersion
    }

    kotlinOptions {
        jvmTarget = (rootProject.extra["apptraceJavaVersion"] as JavaVersion).toString()
    }
}

dependencies {
    api(project(":core:common"))
    implementation(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.serialization.json)
    testImplementation(kotlin("test"))
    testImplementation(libs.junit)
    testImplementation(libs.kotlinx.coroutines.test)
}
