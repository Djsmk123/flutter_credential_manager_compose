/// No-op where `dart:ffi` is unavailable (web). The Android/iOS implementations are only registered on
/// native targets - see [native_registration_ffi.dart], which is swapped in via a conditional import in
/// `credential_manager_core.dart`.
///
/// This keeps `credential_manager_android` (which uses `package:jni`) and `credential_manager_ios` (which
/// uses `package:objective_c`) out of web compilation units, where `dart:ffi` doesn't exist.
void registerAndroidPlugin() {}

/// See [registerAndroidPlugin].
void registerIosPlugin() {}
