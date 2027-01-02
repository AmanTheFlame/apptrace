# AppTrace Core Common Consumer ProGuard Rules
-keepattributes *Annotation*,Signature
-keep class com.apptrace.core.model.** { *; }
-keep class com.apptrace.core.format.** { *; }
-keepclassmembers class ** {
    @kotlinx.serialization.Serializable <fields>;
}
