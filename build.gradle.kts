plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.android.library) apply false
    alias(libs.plugins.kotlin.jvm) apply false
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.multiplatform) apply false
    alias(libs.plugins.kotlin.serialization) apply false
    alias(libs.plugins.kotlin.compose) apply false
    alias(libs.plugins.compose.multiplatform) apply false
}

val publishGroupId: String = providers.gradleProperty("APPTRACE_GROUP").get()
val publishVersionName: String = providers.gradleProperty("APPTRACE_VERSION_NAME").get()
val publishVersionCode: Int = providers.gradleProperty("APPTRACE_VERSION_CODE").get().toInt()
val compileSdkVer: Int = providers.gradleProperty("APPTRACE_COMPILE_SDK").get().toInt()
val minSdkVer: Int = providers.gradleProperty("APPTRACE_MIN_SDK").get().toInt()
val targetSdkVer: Int = providers.gradleProperty("APPTRACE_TARGET_SDK").get().toInt()
val javaVersionVer: Int = providers.gradleProperty("APPTRACE_JAVA_VERSION").get().toInt()

extra["apptraceGroup"] = publishGroupId
extra["apptraceVersionName"] = publishVersionName
extra["apptraceVersionCode"] = publishVersionCode
extra["apptraceCompileSdk"] = compileSdkVer
extra["apptraceMinSdk"] = minSdkVer
extra["apptraceTargetSdk"] = targetSdkVer
extra["apptraceJavaVersion"] = JavaVersion.toVersion(javaVersionVer)

subprojects {
    group = publishGroupId
    version = publishVersionName
}

// JitPack entry lifecycle task
tasks.register("install") {
    description = "Installs intended public SDK artifacts into local Maven repository for JitPack"
    group = "publishing"
    dependsOn(
        ":apptrace:publishToMavenLocal",
        ":apptrace-no-op:publishToMavenLocal"
    )
}
