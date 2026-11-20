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
    if (google && (googleClientId == null || googleClientId.isEmpty)) {
      return PlatformException(
        code: '503',
        message: 'Google client not initialized',
        details: 'Ensure Google credentials are provided.',
      );
    }
    if (google && !isGmsAvailable) {
      return PlatformException(
        code: '209',
        message: 'Google Play Services not available',
        details: 'Google Sign-In requires Google Play Services',
      );
    }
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
