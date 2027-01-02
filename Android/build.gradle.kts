plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

val compileSdkVer = providers.gradleProperty("APPTRACE_COMPILE_SDK").get().toInt()
val minSdkVer = providers.gradleProperty("APPTRACE_MIN_SDK").get().toInt()
val targetSdkVer = providers.gradleProperty("APPTRACE_TARGET_SDK").get().toInt()
val versionCodeVer = providers.gradleProperty("APPTRACE_VERSION_CODE").get().toInt()
val versionNameVer = providers.gradleProperty("APPTRACE_VERSION_NAME").get()

android {
    namespace = "com.apptrace.sample"
    compileSdk = compileSdkVer

    defaultConfig {
        applicationId = "com.apptrace.sample"
        minSdk = minSdkVer
        targetSdk = targetSdkVer
        versionCode = versionCodeVer
        versionName = versionNameVer
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    lint {
        checkReleaseBuilds = false
        abortOnError = false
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
    implementation(project(":apptrace"))
    implementation(project(":core:common"))
    implementation(project(":core:export"))
    implementation(project(":core:platform"))
    implementation(project(":feature:inspector"))
    implementation(project(":feature:activity"))
    implementation(project(":feature:event"))
    implementation(project(":feature:mock"))
    implementation(project(":feature:db"))
    implementation(project(":feature:settings"))
    implementation(libs.okhttp)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.fragment.ktx)
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.foundation)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons.extended)
    implementation(libs.androidx.compose.ui.tooling.preview)
    debugImplementation(libs.androidx.compose.ui.tooling)
}
