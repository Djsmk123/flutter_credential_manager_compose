import 'package:credential_manager_android/credential_manager_android.dart';
import 'package:credential_manager_ios/credential_manager_ios.dart';

/// Registers the Android implementation. Only compiled where `dart:ffi` is available - see
/// `native_registration_stub.dart` for the web no-op counterpart.
void registerAndroidPlugin() {
  CredentialManagerAndroidPlugin.registerWith();
}

/// Registers the iOS implementation. Only compiled where `dart:ffi` is available.
void registerIosPlugin() {
  CredentialManagerIosPlugin.registerWith();
}
