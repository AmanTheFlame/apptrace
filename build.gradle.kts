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
    (findProperty("APPTRACE_GROUP") as String?)
        ?: (findProperty("GROUP") as String?)
        ?: libs.versions.apptraceGroup.get()

val publishVersionName: String =
    (findProperty("APPTRACE_VERSION_NAME") as String?)
        ?: (findProperty("VERSION") as String?)
        ?: libs.versions.apptrace.get()

val publishVersionCode: Int =
    ((findProperty("APPTRACE_VERSION_CODE") as String?)
        ?: libs.versions.apptraceCode.get()).toInt()

val compileSdkVer: Int =
    ((findProperty("APPTRACE_COMPILE_SDK") as String?)
        ?: libs.versions.compileSdk.get()).toInt()

val minSdkVer: Int =
    ((findProperty("APPTRACE_MIN_SDK") as String?)
        ?: libs.versions.minSdk.get()).toInt()

val targetSdkVer: Int =
    ((findProperty("APPTRACE_TARGET_SDK") as String?)
        ?: libs.versions.targetSdk.get()).toInt()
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
    if (name != "Android" && name != "IOS") {
        apply(plugin = "maven-publish")
        plugins.withId("com.android.library") {
            extensions.configure<com.android.build.api.dsl.LibraryExtension> {
                publishing {
                    singleVariant("release") {
                        withSourcesJar()
                    }
                }
            }
            afterEvaluate {
                extensions.configure<PublishingExtension> {
                    if (publications.findByName("release") == null) {
                        publications.register<MavenPublication>("release") {
                            groupId = publishGroupId
                            artifactId = project.name
                            version = publishVersionName
                            from(components["release"])
                        }
                    }
                }
            }
        }
    }
}
