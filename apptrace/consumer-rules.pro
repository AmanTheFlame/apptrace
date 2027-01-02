# AppTrace Consumer ProGuard / R8 Rules
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Keep AppTrace public API facade & initialization ContentProvider
-keep class com.apptrace.AppTrace { *; }
-keep class com.apptrace.AppTraceInitProvider { *; }
-keep class com.apptrace.AppTraceContainer { *; }

# Keep domain & data model serialization
-keepclassmembers class * implements kotlinx.serialization.KSerializer {
    public static final ** INSTANCE;
}
-keepclassmembers class * {
    @kotlinx.serialization.Serializable *;
}
-keep @kotlinx.serialization.Serializable class * { *; }

# Keep all models, use cases, and repositories across feature & core packages
-keep class com.apptrace.core.** { *; }
-keep class com.apptrace.domain.** { *; }
-keep class com.apptrace.data.** { *; }
-keep class com.apptrace.feature.** { *; }
