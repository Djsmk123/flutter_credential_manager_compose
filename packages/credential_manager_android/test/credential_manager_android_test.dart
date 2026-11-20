import 'dart:convert';

import 'package:credential_manager_android/credential_manager_android.dart';
import 'package:credential_manager_android/src/android_errors.dart';
import 'package:credential_manager_platform_interface/credential_manager_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('credential_manager_test');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  group('prepareCredentials (method channel, not yet ported)', () {
    test('forwards fetch options', () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });

      final manager = CredentialManagerAndroid(channel: channel);
      expect(await manager.prepareCredentials(fetchOptions: FetchOptionsAndroid(passwordCredential: true)), isTrue);
      expect(calls.single.method, 'prepare_credentials');
      expect(jsonDecode((calls.single.arguments as Map<Object?, Object?>)['fetchOptions']! as String), {
        'passKey': false,
        'googleCredential': false,
        'passwordCredential': true,
      });
    });

    test('reports when native preparation is unsupported', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => false,
      );

      final manager = CredentialManagerAndroid(channel: channel);
      expect(await manager.prepareCredentials(fetchOptions: FetchOptionsAndroid(passwordCredential: true)), isFalse);
    });
  });

  group('getCredentials validation (runs before any JNI call)', () {
    test('no enabled option fails with 206', () async {
      await expectLater(
        CredentialManagerAndroid(channel: channel).getCredentials(fetchOptions: FetchOptionsAndroid()),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 206)),
      );
    });

    test('Google option without a client id fails with 503', () async {
      await expectLater(
        CredentialManagerAndroid(channel: channel)
            .getCredentials(fetchOptions: FetchOptionsAndroid(googleCredential: true)),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 503)),
      );
    });

    test('passkey option without a request fails with 208', () async {
      await expectLater(
        CredentialManagerAndroid(channel: channel).getCredentials(fetchOptions: FetchOptionsAndroid(passKey: true)),
        throwsA(isA<CredentialException>().having((e) => e.code, 'code', 208)),
      );
    });
  });

  test('savePasswordCredentials rejects missing fields with 302', () async {
    await expectLater(
      CredentialManagerAndroid(channel: channel).savePasswordCredentials(PasswordCredential(username: 'a')),
      throwsA(isA<CredentialException>().having((e) => e.code, 'code', 302)),
    );
  });

  group('AndroidErrors', () {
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
