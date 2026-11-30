# 5.0.0
- **Migration: AuthenticationServices is now called directly from Dart.** Passkey registration and sign-in
  build `ASAuthorizationPlatformPublicKeyCredentialProvider` requests and drive `ASAuthorizationController`
  from Dart through `ffigen` bindings (`package:objective_c`); the controller delegate and presentation anchor
  are implemented in Dart. All Swift (`PasskeyService`, the register/authenticate controllers, request/response
  models and error mapping) is removed, as is the `credential_manager` method channel. The native target is an
  empty Objective-C plugin class, shared unchanged by CocoaPods and Swift Package Manager.
- The generated Objective-C trampolines are compiled by a build hook (`hook/build.dart`) into a native-asset
  framework, so their symbols stay exported in stripped App Store builds.
- **Breaking:** requires Dart `>=3.10.0` / Flutter `>=3.38.0` (needed by `package:objective_c` and native
  assets).
- **Breaking:** `CredentialManagerIos()` no longer accepts a `channel:` argument or exposes `methodChannel`.
- `logout()` now completes successfully as a no-op (iOS keeps no credential session); it previously threw
  because no native handler existed.
- `getCredentials` without a `passKeyOption` now throws `CredentialException` code `103` ("Not implemented")
  instead of a missing-plugin error.
- The passkey sheet's presentation anchor keeps the Swift fallbacks: a connected scene's key/first window,
  then the app delegate's `window` (add-to-app hosts, calls before a scene is active), then a new `UIWindow`.
- Passkey error codes and the registration/assertion response JSON are unchanged.
- Bindings are regenerated with `make gen-ios` (`dart run tool/ffigen.dart`, macOS with Xcode).

## 4.0.0
- Bumped `credential_manager_platform_interface` to `^4.0.0` (required for `allowCredentials`)
- Honor `allowCredentials` on passkey assertion requests: parses the WebAuthn `allowCredentials`
  descriptors into `PasskeyLoginRequest.allowCredentialIDs` and assigns `request.allowedCredentials`
  when non-empty, so the OS only offers credentials the relying party allows instead of every passkey
  registered for the rpId
- No breaking changes to the public Dart API

## 3.2.0
- **Fixes #92: passkey registration/authentication silently hangs since 3.0.1.** `savePassKeyCredentials`
  and `getPasskeyCredentials` created `PasskeyService` as a local variable with no strong reference
  held anywhere; once the enclosing method returned, it deallocated immediately. Since
  `ASAuthorizationController`'s delegate and presentation-context-provider are held weakly, this
  silently dropped the completion callback (success or failure) and the Dart `Future` never
  resolved — no exception, no error code, forever. `[weak self]` in `PasskeyService`'s own
  completion closures (added in 3.0.1's SwiftLint cleanup) is what exposed this: previously an
  unintentional retain cycle kept the object graph alive long enough to mask the bug.
- `CredentialManagerPlugin` now holds a strong reference to each in-flight `PasskeyService` for the
  duration of its call, removed once its own `FlutterResult` fires. Uses a collection rather than a
  single slot, so overlapping passkey calls (e.g. register and get in flight together) don't cause
  one call's `PasskeyService` to release another's out from under its still-active authorization.
- No breaking changes to the public Dart API

## 3.1.0
- Bumped `credential_manager_platform_interface` to `^3.0.0` (required — the previously-declared
  `^2.0.8` resolves to a published version that predates the `nonce` parameter this package's
  `saveGoogleCredential` override already relies on)
- `savePasswordCredentials` and `saveGoogleCredential` now throw an explicit `CredentialException`
  (code 103, "Not implemented") instead of silently reporting success without saving
  (`savePasswordCredentials`) or surfacing an uncaught `MissingPluginException` from a
  method-channel call with no native handler (`saveGoogleCredential`) — neither has a native Swift
  implementation on iOS today
- No breaking changes to the public Dart API

## 3.0.1
- Added SwiftLint configuration and CI checks; fixed all reported violations (force casts replaced with safe casts, wrapped long lines, aligned switch cases, extracted long functions)
- No functional or API changes

## 3.0.0
- Added Swift Package Manager (SPM) support via a new `Package.swift` manifest, alongside the existing CocoaPods podspec
- Moved Swift sources from `ios/Classes` to `ios/credential_manager_ios/Sources/credential_manager_ios` (single source of truth for both CocoaPods and SPM)
- No breaking changes to the Dart API; existing CocoaPods-based apps continue to work unchanged

## 2.0.8
- Added `isGmsAvailable` to platform interface
- Handle `exception code 209` for Google Play Services not available
- on Android, Google account is not logged in, the plugin will  launch Google Sign-In flow.
- Updated documentation

## 2.0.7
- Fixed plugin score issues

## 2.0.6

- Removed plugin_platform_interface dependency

## 2.0.5

- Initial release of iOS implementation package
- iOS-specific implementation using Keychain and Autofill
- Supports password credentials, passkeys, and Google Sign-In
- Includes iOS-specific passkey attestation parsing

