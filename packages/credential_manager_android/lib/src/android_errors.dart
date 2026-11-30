import 'package:flutter/services.dart';

/// Coarse classification of a Jetpack `GetCredentialException`, decided by the caller from the
/// exception's Java class so the mapping below stays plain Dart (and unit-testable).
enum GetErrorKind {
  /// `GetCredentialCancellationException`.
  cancelled,

  /// `NoCredentialException`.
  noCredential,

  /// Any other `GetCredentialException`.
  other,
}

/// Coarse classification of a Jetpack `CreateCredentialException`.
enum CreateErrorKind {
  /// `CreateCredentialCancellationException`.
  cancelled,

  /// Any other `CreateCredentialException`.
  other,
}

/// Whether a get-credential failure message means the device has no Google account, in which case
/// the plugin opens the add-account settings screen (error code 207).
bool isNoGoogleAccountMessage(String message) {
  final lower = message.toLowerCase();
  return lower.contains('no credentials available') || lower.contains('no accounts') || lower.contains('no google');
}

/// Native error codes, as [PlatformException]s so `PlatformExceptionHandler` maps them exactly as it
/// did for the former Kotlin implementation.
abstract final class AndroidErrors {
  /// Initialization threw.
  static PlatformException initFailure(String? details) =>
      PlatformException(code: '101', message: 'Initialization failure', details: details);

  /// `createCredential` for a password failed.
  static PlatformException savePassword(CreateErrorKind kind, String? message) => switch (kind) {
        CreateErrorKind.cancelled =>
          PlatformException(code: '301', message: 'Save credentials canceled', details: message),
        CreateErrorKind.other => PlatformException(code: '302', message: 'Create credentials failed', details: message),
      };

  /// `getCredential` failed. [addAccountLaunched] is true when the no-Google-account case was
  /// detected and the settings screen was opened.
  static PlatformException getCredential(GetErrorKind kind, String? message, {required bool addAccountLaunched}) {
    switch (kind) {
      case GetErrorKind.cancelled:
        return PlatformException(code: '201', message: 'Login canceled', details: message);
      case GetErrorKind.noCredential:
        return PlatformException(code: '202', message: 'No credentials found', details: message);
      case GetErrorKind.other:
        if (addAccountLaunched) {
          return PlatformException(
            code: '207',
            message: 'No Google account present; launched account settings',
            details: message,
          );
        }
        return PlatformException(code: '204', message: 'Login failed $message', details: message);
    }
  }

  /// The returned credential was of an unsupported type.
  static PlatformException noCredentialsFound() =>
      PlatformException(code: '202', message: 'No credentials found', details: null);

  /// A Google ID token credential could not be parsed.
  static PlatformException invalidGoogleIdToken(String? details) =>
      PlatformException(code: '501', message: 'Received an invalid google id token response', details: details);

  /// `prepareGetCredential` failed with something other than "no credentials".
  static PlatformException prepareFailed(String? message) =>
      PlatformException(code: '204', message: 'Credential preparation failed $message', details: message);

  /// Google sign-in requested before a Google client id was provided to `init`.
  static PlatformException googleClientNotInitialized() => PlatformException(
        code: '503',
        message: 'Google client is not initialized yet',
        details: 'Check if Google credentials is provided',
      );

  /// Google sign-in requested on a device without Google Play Services.
  static PlatformException playServicesUnavailable() => PlatformException(
        code: '209',
        message: 'Google Play Services not available',
        details: 'Google Sign-In requires Google Play Services',
      );

  /// Google sign-in returned something other than a Google ID token.
  static PlatformException invalidGoogleResponse() =>
      PlatformException(code: '502', message: 'Invalid request', details: null);

  /// Passkey creation on a device below Android 10 (API 29 and lower, as before).
  static PlatformException passkeyUnsupported() => PlatformException(
        code: '603',
        message: 'Passkey is not supported on this device',
        details: 'Android version is less than 10',
      );

  /// `createCredential` for a passkey failed.
  static PlatformException savePasskey(CreateErrorKind kind, String? message) => switch (kind) {
        CreateErrorKind.cancelled => PlatformException(
            code: '601',
            message: 'Save credentials operation was cancelled',
            details: message,
          ),
        CreateErrorKind.other => PlatformException(
            code: '602',
            message: 'Failed to create passkey credentials',
            details: message,
          ),
      };

  /// Passkey creation failed outside `createCredential` itself (for example the request JSON was
  /// rejected while building the request, or the response had an unexpected type).
  static PlatformException passkeyCreationFailed(String? details) =>
      PlatformException(code: '603', message: 'Failed to fetch passkey', details: details);

  /// `clearCredentialState` failed.
  static PlatformException logoutFailed(String? message) =>
      PlatformException(code: '701', message: 'Logout failed', details: message);

  /// Validates fetch options before any native call, mirroring the old Kotlin checks.
  static PlatformException? validateFetch({
    required bool passKey,
    required bool google,
    required bool password,
    required String? passkeyRequestJson,
    required String? googleClientId,
    required bool isGmsAvailable,
  }) {
    if (!passKey && !google && !password) {
      return PlatformException(
        code: '206',
        message: 'Credential fetch options are not enabled',
        details: 'Enable at least one credential fetch option (passkey, Google, or password).',
      );
    }
    if (google && (googleClientId == null || googleClientId.isEmpty)) return googleClientNotInitialized();
    if (google && !isGmsAvailable) return playServicesUnavailable();
    if (passKey && passkeyRequestJson == null) {
      return PlatformException(
        code: '208',
        message: 'RequestJson is required',
        details: 'Provide requestJson for passkey.',
      );
    }
    return null;
  }
}
