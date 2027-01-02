plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    id("maven-publish")
}

val compileSdkVer = providers.gradleProperty("APPTRACE_COMPILE_SDK").get().toInt()
val minSdkVer = providers.gradleProperty("APPTRACE_MIN_SDK").get().toInt()

android {
    namespace = "com.apptrace.noop"
    compileSdk = compileSdkVer

    defaultConfig {
        minSdk = minSdkVer
        consumerProguardFiles("consumer-rules.pro")
    }

    publishing {
        singleVariant("release") {
            withSourcesJar()
        }
    }

    buildFeatures {
        compose = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

afterEvaluate {
    publishing {
        publications {
            create<MavenPublication>("release") {
                groupId = rootProject.extra["apptraceGroup"] as String
                artifactId = "apptrace-no-op"
                version = rootProject.extra["apptraceVersionName"] as String
                from(components["release"])
            }
        }
    }
}

dependencies {
    api(project(":core:common"))
    api(project(":domain"))
    implementation(libs.okhttp)
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)

    testImplementation(kotlin("test"))
    testImplementation(libs.okhttp.mockwebserver)
}
