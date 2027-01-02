# AppTrace Domain Consumer ProGuard Rules
-keepattributes *Annotation*,Signature
-keep class com.apptrace.domain.model.** { *; }
-keep class com.apptrace.domain.repository.** { *; }
