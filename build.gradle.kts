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

val publishGroupId: String =
    (findProperty("APPTRACE_GROUP") as? String) ?: "com.github.AmanTheFlame"

val publishVersionName: String =
    (findProperty("APPTRACE_VERSION_NAME") as? String) ?: "0.0.2"

val publishVersionCode: Int =
    ((findProperty("APPTRACE_VERSION_CODE") as? String) ?: "2").toInt()

val compileSdkVer: Int =
    ((findProperty("APPTRACE_COMPILE_SDK") as? String) ?: "35").toInt()

val minSdkVer: Int =
    ((findProperty("APPTRACE_MIN_SDK") as? String) ?: "24").toInt()

val targetSdkVer: Int =
    ((findProperty("APPTRACE_TARGET_SDK") as? String) ?: "35").toInt()

extra["apptraceGroup"] = publishGroupId
extra["apptraceVersionName"] = publishVersionName
extra["apptraceVersionCode"] = publishVersionCode
extra["apptraceCompileSdk"] = compileSdkVer
extra["apptraceMinSdk"] = minSdkVer
extra["apptraceTargetSdk"] = targetSdkVer
extra["apptraceJavaVersion"] = JavaVersion.toVersion((findProperty("APPTRACE_JAVA_VERSION") as? String ?: JavaVersion.VERSION_17.toString()).toInt())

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
