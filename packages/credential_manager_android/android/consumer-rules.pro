# credential_manager_android calls these classes from Dart through jnigen (JNI) bindings, so
# nothing in Java/Kotlin references them and R8 would strip or rename them in release builds.
# Keep exactly the libraries bound in tool/jnigen.dart.
-keep class androidx.credentials.** { *; }
-keep class com.google.android.libraries.identity.googleid.** { *; }
-keep class com.google.android.gms.common.GoogleApiAvailability { *; }
-keep class androidx.core.content.ContextCompat { *; }
