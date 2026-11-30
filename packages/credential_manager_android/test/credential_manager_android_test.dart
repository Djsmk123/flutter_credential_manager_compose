import 'package:credential_manager_android/credential_manager_android.dart';
import 'package:credential_manager_android/src/android_errors.dart';
import 'package:credential_manager_platform_interface/credential_manager_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('getCredentials validation (runs before any JNI call)', () {
    test('no enabled option fails with 206', () async {
      await expectLater(
        CredentialManagerAndroid().getCredentials(fetchOptions: FetchOptionsAndroid()),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 206)),
      );
    });

    test('Google option without a client id fails with 503', () async {
      await expectLater(
        CredentialManagerAndroid().getCredentials(fetchOptions: FetchOptionsAndroid(googleCredential: true)),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 503)),
      );
    });

    test('passkey option without a request fails with 208', () async {
      await expectLater(
        CredentialManagerAndroid().getCredentials(fetchOptions: FetchOptionsAndroid(passKey: true)),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 208)),
      );
    });
  });

  test('savePasswordCredentials rejects missing fields with 302', () async {
    await expectLater(
      CredentialManagerAndroid().savePasswordCredentials(PasswordCredential(username: 'a')),
      throwsA(isA<CredentialException>().having((e) => e.code, 'code', 302)),
    );
  });

  test('saveGoogleCredential without a Google client id fails with 503', () async {
    await expectLater(
      CredentialManagerAndroid().saveGoogleCredential(false),
      throwsA(isA<CredentialException>().having((e) => e.code, 'code', 503)),
    );
  });

  test('logout before init fails with 101', () async {
    await expectLater(
      CredentialManagerAndroid().logout(),
      throwsA(isA<CredentialException>().having((e) => e.code, 'code', 101)),
    );
  });

  group('AndroidErrors', () {
    test('passkey creation maps cancellation to 601 and other failures to 602', () {
      expect(AndroidErrors.savePasskey(CreateErrorKind.cancelled, null).code, '601');
      expect(AndroidErrors.savePasskey(CreateErrorKind.other, null).code, '602');
    });

    test('Google and logout specific codes', () {
      expect(AndroidErrors.googleClientNotInitialized().code, '503');
      expect(AndroidErrors.playServicesUnavailable().code, '209');
      expect(AndroidErrors.invalidGoogleResponse().code, '502');
      expect(AndroidErrors.passkeyUnsupported().code, '603');
      expect(AndroidErrors.prepareFailed('x').code, '204');
      expect(AndroidErrors.logoutFailed('x').code, '701');
    });

    test('validateFetch reports Play Services missing as 209', () {
      final error = AndroidErrors.validateFetch(
        passKey: false,
        google: true,
        password: false,
        passkeyRequestJson: null,
        googleClientId: 'client',
        isGmsAvailable: false,
      );
      expect(error?.code, '209');
    });

    test('validateFetch passes a complete request', () {
      final error = AndroidErrors.validateFetch(
        passKey: true,
        google: true,
        password: true,
        passkeyRequestJson: '{}',
        googleClientId: 'client',
        isGmsAvailable: true,
      );
      expect(error, isNull);
    });

    const getCases = <(GetErrorKind, bool, String)>[
      (GetErrorKind.cancelled, false, '201'),
      (GetErrorKind.noCredential, false, '202'),
      (GetErrorKind.other, true, '207'),
      (GetErrorKind.other, false, '204'),
    ];
    for (final (kind, launched, code) in getCases) {
      test('getCredential $kind (addAccountLaunched: $launched) -> $code', () {
        expect(AndroidErrors.getCredential(kind, 'msg', addAccountLaunched: launched).code, code);
      });
    }

    test('validateFetch rejects an empty Google client id with 503', () {
      final error = AndroidErrors.validateFetch(
        passKey: false,
        google: true,
        password: false,
        passkeyRequestJson: null,
        googleClientId: '',
        isGmsAvailable: true,
      );
      expect(error?.code, '503');
    });

    test('passkey creation failures outside createCredential map to 603', () {
      expect(AndroidErrors.passkeyCreationFailed('bad request').code, '603');
    });

    test('savePassword maps cancellation to 301 and other failures to 302', () {
      expect(AndroidErrors.savePassword(CreateErrorKind.cancelled, null).code, '301');
      expect(AndroidErrors.savePassword(CreateErrorKind.other, null).code, '302');
    });

    test('no-Google-account messages are detected case-insensitively', () {
      expect(isNoGoogleAccountMessage('No credentials available'), isTrue);
      expect(isNoGoogleAccountMessage('There are NO ACCOUNTS'), isTrue);
      expect(isNoGoogleAccountMessage('No Google account'), isTrue);
      expect(isNoGoogleAccountMessage('User cancelled'), isFalse);
    });
  });
}
