import 'dart:convert';

import 'package:flutter/services.dart';

/// String error codes of the iOS implementation (formerly `CustomErrors` in Swift).
///
/// They surface as [PlatformException.code]; the shared `PlatformExceptionHandler` reports them as
/// code 504 with the native message, exactly as it did for the Swift implementation.
abstract final class IosErrorCodes {
  static const unexpectedAuthorizationResponse = 'unexpected-authorization-response';
  static const unknown = 'unknown';
  static const invalidRegisterRequest = 'invalid-register-request';
  static const invalidData = 'invalid-data';
  static const invalidChallenge = 'invalid-challenge';
  static const noCredentialsAvailable = 'no-credentials-available';
  static const cancelled = 'cancelled';
  static const invalidResponse = 'invalid-response';
  static const notHandled = 'not-handled';
  static const domainNotAssociated = 'domain-not-associated';
  static const failed = 'failed';
  static const excludeCredentialsMatch = 'exclude-credentials-match';
  static const unsupportedPlatform = 'unsupported-platform';
}

/// `ASAuthorizationErrorDomain`.
const asAuthorizationErrorDomain = 'com.apple.AuthenticationServices.AuthorizationError';

/// Maps an `NSError` reported by `ASAuthorizationController` to the plugin's error code, mirroring
/// the Swift `FlutterError(from: ASAuthorizationError)` / `FlutterError(fromNSError:)` initializers.
PlatformException mapAuthorizationError({required String domain, required int code, required String message}) {
  final String mapped;
  if (domain == asAuthorizationErrorDomain) {
    mapped = switch (code) {
      1001 when message.contains('No credentials available for login.') => IosErrorCodes.noCredentialsAvailable,
      1001 => IosErrorCodes.cancelled,
      1002 => IosErrorCodes.invalidResponse,
      1003 => IosErrorCodes.notHandled,
      1004 when message.contains('is not associated with domain') => IosErrorCodes.domainNotAssociated,
      1004 => IosErrorCodes.failed,
      _ => IosErrorCodes.unknown,
    };
  } else if (domain == 'WKErrorDomain' && code == 8) {
    mapped = IosErrorCodes.excludeCredentialsMatch;
  } else {
    mapped = 'ios-unhandled-$domain';
  }
  return PlatformException(code: mapped, message: message, details: '');
}

/// Decodes base64 that may be missing its `=` padding (Swift `Data.fromBase64`).
Uint8List? decodeBase64Padded(String encoded) {
  final remainder = encoded.length % 4;
  final padded = remainder == 0 ? encoded : encoded.padRight(encoded.length + 4 - remainder, '=');
  try {
    return base64.decode(padded);
  } on FormatException {
    return null;
  }
}

/// Decodes base64url (Swift `Data.fromBase64Url`).
Uint8List? decodeBase64Url(String encoded) => decodeBase64Padded(encoded.replaceAll('-', '+').replaceAll('_', '/'));

/// Encodes bytes as unpadded base64url (Swift `Data.toBase64URL`).
String toBase64Url(List<int> bytes) =>
    base64.encode(bytes).replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');

/// Standard (non-URL) base64 alphabet, as accepted by Foundation's `Data(base64Encoded:)`.
final _strictBase64 = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

/// Decodes a challenge or user id the way the Swift code did: strict base64 first, otherwise the
/// base64 encoding of the string's UTF-8 bytes.
Uint8List decodeChallengeLike(String value) {
  try {
    if (value.length % 4 == 0 && _strictBase64.hasMatch(value)) return base64.decode(value);
  } on FormatException {
    // Fall through to the legacy fallback below.
  }
  return Uint8List.fromList(utf8.encode(base64.encode(utf8.encode(value))));
}

/// Parsed passkey registration request (Swift `RegisterRequest`).
final class RegisterRequest {
  const RegisterRequest({
    required this.challenge,
    required this.relyingPartyId,
    required this.userId,
    required this.userName,
    required this.excludeCredentialIds,
  });

  final String challenge;
  final String relyingPartyId;
  final String userId;
  final String userName;
  final List<String> excludeCredentialIds;

  /// Returns null when a required field is missing, like the Swift `fromJson`.
  static RegisterRequest? fromJson(Map<String, dynamic> json) {
    final challenge = json['challenge'];
    final rp = json['rp'];
    final user = json['user'];
    if (challenge is! String || rp is! Map || user is! Map) return null;
    final rpId = rp['id'];
    final rpName = rp['name'];
    final userId = user['id'];
    final userName = user['name'];
    final displayName = user['displayName'];
    if (rpId is! String || rpName is! String || userId is! String || userName is! String || displayName is! String) {
      return null;
    }
    return RegisterRequest(
      challenge: challenge,
      relyingPartyId: rpId,
      userId: userId,
      userName: userName,
      excludeCredentialIds: _credentialIds(json['excludeCredentials']),
    );
  }
}

/// Parsed passkey login request (Swift `PasskeyLoginRequest`).
final class LoginRequest {
  const LoginRequest({
    required this.challenge,
    required this.rpId,
    required this.conditionalUI,
    required this.allowCredentialIds,
  });

  final String challenge;
  final String rpId;
  final bool conditionalUI;

  /// Base64url credential ids the assertion is restricted to; empty means unrestricted.
  final List<String> allowCredentialIds;

  static LoginRequest fromJson(Map<String, dynamic> json) => LoginRequest(
    challenge: json['challenge'] as String? ?? '',
    rpId: json['rpId'] as String? ?? '',
    conditionalUI: json['conditionalUI'] as bool? ?? false,
    allowCredentialIds: _credentialIds(json['allowCredentials']),
  );
}

List<String> _credentialIds(Object? list) => list is List
    ? [
        for (final c in list)
          if (c is Map && c['id'] is String) c['id'] as String,
      ]
    : const [];

/// Registration result JSON (Swift `RegisterResponse.toJson`).
Map<String, Object?> registrationResponseJson({
  required List<int> credentialId,
  required List<int> clientDataJson,
  required List<int> attestationObject,
}) {
  final id = toBase64Url(credentialId);
  return {
    'id': id,
    'rawId': id,
    'response': {'clientDataJSON': toBase64Url(clientDataJson), 'attestationObject': toBase64Url(attestationObject)},
  };
}

/// Assertion result JSON (Swift `AuthenticateResponse.toJson`), including its historical aliases
/// (`attestationObject` = authenticator data, `publicKey` = signature).
Map<String, Object?> assertionResponseJson({
  required List<int> credentialId,
  required List<int> clientDataJson,
  required List<int> authenticatorData,
  required List<int> signature,
  required List<int> userHandle,
}) {
  final id = toBase64Url(credentialId);
  final authData = toBase64Url(authenticatorData);
  final sig = toBase64Url(signature);
  return {
    'id': id,
    'rawId': id,
    'response': {
      'clientDataJSON': toBase64Url(clientDataJson),
      'attestationObject': authData,
      'authenticatorData': authData,
      'publicKey': sig,
      'signature': sig,
      'userHandle': toBase64Url(userHandle),
    },
  };
}
