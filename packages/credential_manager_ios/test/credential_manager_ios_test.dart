import 'dart:convert';

import 'package:credential_manager_ios/credential_manager_ios.dart';
import 'package:credential_manager_ios/src/passkey_support.dart';
import 'package:credential_manager_platform_interface/credential_manager_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CredentialManagerIos (no native calls)', () {
    test('getCredentials without a passkey option is not implemented', () async {
      await expectLater(
        CredentialManagerIos().getCredentials(),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 103)),
      );
    });

    test('password and Google flows are not implemented', () async {
      await expectLater(
        CredentialManagerIos().savePasswordCredentials(PasswordCredential(username: 'a', password: 'b')),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 103)),
      );
      await expectLater(
        CredentialManagerIos().saveGoogleCredential(false),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 103)),
      );
    });

    test('logout is a no-op', () async {
      await CredentialManagerIos().logout();
    });
  });

  group('mapAuthorizationError', () {
    String codeFor(String domain, int code, String message) =>
        mapAuthorizationError(domain: domain, code: code, message: message).code;

    test('ASAuthorizationError codes', () {
      expect(codeFor(asAuthorizationErrorDomain, 1001, 'x'), 'cancelled');
      expect(
        codeFor(asAuthorizationErrorDomain, 1001, 'No credentials available for login.'),
        'no-credentials-available',
      );
      expect(codeFor(asAuthorizationErrorDomain, 1002, 'x'), 'invalid-response');
      expect(codeFor(asAuthorizationErrorDomain, 1003, 'x'), 'not-handled');
      expect(codeFor(asAuthorizationErrorDomain, 1004, 'x'), 'failed');
      expect(
        codeFor(asAuthorizationErrorDomain, 1004, 'App is not associated with domain a.com'),
        'domain-not-associated',
      );
      expect(codeFor(asAuthorizationErrorDomain, 1000, 'x'), 'unknown');
    });

    test('other domains', () {
      expect(codeFor('WKErrorDomain', 8, 'x'), 'exclude-credentials-match');
      expect(codeFor('Foo', 1, 'x'), 'ios-unhandled-Foo');
    });

    test('surfaces as CredentialException 504 with the native message, as before', () {
      final e = PlatformExceptionHandler.handlePlatformException(
        mapAuthorizationError(domain: asAuthorizationErrorDomain, code: 1001, message: 'User cancelled'),
        CredentialType.publicKeyCredentials,
      );
      expect(e.code, 504);
      expect(e.message, 'User cancelled');
    });
  });

  group('base64 helpers', () {
    test('base64url round trip without padding', () {
      final bytes = [0xfb, 0xff, 0x01, 0x02];
      final encoded = toBase64Url(bytes);
      expect(encoded, '-_8BAg');
      expect(decodeBase64Url(encoded), bytes);
    });

    test('decodeBase64Padded tolerates missing padding and rejects garbage', () {
      expect(decodeBase64Padded('YQ'), utf8.encode('a'));
      expect(decodeBase64Padded('!!!'), isNull);
    });

    test('decodeChallengeLike: strict base64 decodes, anything else falls back like Swift', () {
      expect(decodeChallengeLike('YWJj'), utf8.encode('abc'));
      // Not valid strict base64 (URL alphabet / bad length): bytes of the base64 of the UTF-8 string.
      expect(decodeChallengeLike('ab-_'), utf8.encode(base64.encode(utf8.encode('ab-_'))));
      expect(decodeChallengeLike('abc'), utf8.encode(base64.encode(utf8.encode('abc'))));
    });
  });

  group('request parsing', () {
    test('RegisterRequest requires rp and user fields', () {
      expect(RegisterRequest.fromJson({'challenge': 'c'}), isNull);
      final request = RegisterRequest.fromJson({
        'challenge': 'c',
        'rp': {'id': 'example.com', 'name': 'Example'},
        'user': {'id': 'u', 'name': 'n', 'displayName': 'd'},
        'excludeCredentials': [
          {'id': 'AAAA', 'type': 'public-key'},
          {'type': 'public-key'},
        ],
      })!;
      expect(request.relyingPartyId, 'example.com');
      expect(request.excludeCredentialIds, ['AAAA']);
    });

    test('LoginRequest defaults', () {
      final request = LoginRequest.fromJson({'rpId': 'example.com'});
      expect(request.challenge, '');
      expect(request.conditionalUI, isFalse);
      expect(request.allowCredentialIds, isEmpty);
    });

    test('assertion JSON keeps the historical field aliases', () {
      final json = assertionResponseJson(
        credentialId: [1],
        clientDataJson: [2],
        authenticatorData: [3],
        signature: [4],
        userHandle: [5],
      );
      final response = json['response']! as Map<String, Object?>;
      expect(response['attestationObject'], response['authenticatorData']);
      expect(response['publicKey'], response['signature']);
      expect(json['id'], json['rawId']);
    });
  });
}
