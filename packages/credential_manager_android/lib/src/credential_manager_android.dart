import 'dart:convert';

import 'package:credential_manager_platform_interface/credential_manager_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:jni/jni.dart';

import 'android_errors.dart';
import 'jni_support.dart';
import 'third_party/android_bindings.g.dart' as android;

/// `ConnectionResult.SUCCESS` from Google Play Services.
const _connectionResultSuccess = 0;

/// `Settings.ACTION_ADD_ACCOUNT`.
const _actionAddAccount = 'android.settings.ADD_ACCOUNT_SETTINGS';

/// Android implementation of Credential Manager.
///
/// Calls Jetpack Credential Manager (`androidx.credentials`) and Google Identity directly from Dart
/// through `jnigen` bindings (see `tool/jnigen.dart`); there is no Kotlin logic in between.
///
/// Migration in progress: prepare/Google sign-in/passkey creation/logout still go through the
/// legacy Kotlin method channel until they are ported.
class CredentialManagerAndroid extends CredentialManagerPlatform {
  /// Method channel for the not-yet-ported Kotlin handlers.
  final MethodChannel methodChannel;

  /// Creates a [CredentialManagerAndroid]. Provide a custom [channel] when writing tests.
  CredentialManagerAndroid({MethodChannel? channel})
      : methodChannel = channel ?? const MethodChannel('credential_manager');

  android.CredentialManager? _credentialManager;
  bool _preferImmediatelyAvailableCredentials = true;
  String? _googleClientId;

  /// Whether Google Play Services is available on the device.
  /// Defaults to true and is updated during initialization.
  bool _isGmsAvailable = true;

  android.CredentialManager get _manager {
    final manager = _credentialManager;
    if (manager == null) {
      throw PlatformException(code: '101', message: 'Initialization failure', details: 'Call init() first');
    }
    return manager;
  }

  @override
  Future<String?> getPlatformVersion() async => 'Android ${dartString(android.Build$VERSION.RELEASE)}';

  @override
  Future<void> init(bool preferImmediatelyAvailableCredentials, String? googleClientId) async {
    try {
      withContext((context, {required isActivity}) {
        final availability = android.GoogleApiAvailability.instance;
        _isGmsAvailable = availability.isGooglePlayServicesAvailable(context) == _connectionResultSuccess;
        availability.release();

        _credentialManager?.release();
        final companion = android.CredentialManager.Companion;
        _credentialManager = companion.create(context);
        companion.release();
      });
    } catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.initFailure(e.toString()),
        CredentialType.passwordCredentials,
      );
    }
    _preferImmediatelyAvailableCredentials = preferImmediatelyAvailableCredentials;
    if (googleClientId != null) _googleClientId = googleClientId;

    // The not-yet-ported Kotlin handlers keep their own state.
    await methodChannel.invokeMethod<Map<Object?, Object?>>('init', {
      'prefer_immediately_available_credentials': preferImmediatelyAvailableCredentials,
      'google_client_id': googleClientId,
    });
  }

  @override
  Future<void> savePasswordCredentials(PasswordCredential credential) async {
    final username = credential.username;
    final password = credential.password;
    if (username == null || password == null) {
      throw CredentialException(
        code: 302,
        message: 'Missing required fields',
        details: 'Username and password are required',
      );
    }
    try {
      final manager = _manager;
      final response =
          await awaitCredentialCallback<android.CreateCredentialResponse, android.CreateCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = android.CreatePasswordRequest(
            username.toJString()..releasedBy(arena),
            password.toJString()..releasedBy(arena),
            null,
            _preferImmediatelyAvailableCredentials,
            false,
          )..releasedBy(arena);
          manager.createCredentialAsync(context, request, null, executor, callback);
        }),
        mapError: (error) => AndroidErrors.savePassword(
          error.isA(android.CreateCredentialCancellationException.type)
              ? CreateErrorKind.cancelled
              : CreateErrorKind.other,
          error.errorMessage?.toString(),
        ),
      );
      response?.release();
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    }
  }

  @override
  Future<Credentials> getCredentials({CredentialLoginOptions? passKeyOption, FetchOptionsAndroid? fetchOptions}) async {
    final options = fetchOptions ?? FetchOptionsAndroid.all();
    final passkeyRequestJson = passKeyOption == null ? null : jsonEncode(passKeyOption.toJson());
    try {
      final invalid = AndroidErrors.validateFetch(
        passKey: options.passKey,
        google: options.googleCredential,
        password: options.passwordCredential,
        passkeyRequestJson: passkeyRequestJson,
        googleClientId: _googleClientId,
        isGmsAvailable: _isGmsAvailable,
      );
      if (invalid != null) throw invalid;

      final manager = _manager;
      final response = await awaitCredentialCallback<android.GetCredentialResponse, android.GetCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = _buildGetRequest(options, passkeyRequestJson, arena);
          manager.getCredentialAsync(context, request, null, executor, callback);
        }),
        mapError: _mapGetError,
      );
      if (response == null) throw AndroidErrors.noCredentialsFound();
      return CredentialResponseParser.parseCredentialResponse(_credentialEnvelope(response));
    } on PlatformException catch (e) {
      // Return empty Credentials when no credentials are found (code 202)
      // This is a normal expected state, not an error
      if (e.code == '202') {
        return Credentials();
      }
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    }
  }

  android.GetCredentialRequest _buildGetRequest(
    FetchOptionsAndroid options,
    String? passkeyRequestJson,
    Arena arena,
  ) {
    final builder = android.GetCredentialRequest$Builder()..releasedBy(arena);
    builder.setPreferImmediatelyAvailableCredentials(_preferImmediatelyAvailableCredentials).releasedBy(arena);
    if (options.passwordCredential) {
      builder.addCredentialOption(android.GetPasswordOption.new$4()..releasedBy(arena)).releasedBy(arena);
    }
    if (options.passKey && passkeyRequestJson != null) {
      final option = android.GetPublicKeyCredentialOption.new$3(passkeyRequestJson.toJString()..releasedBy(arena))
        ..releasedBy(arena);
      builder.addCredentialOption(option).releasedBy(arena);
    }
    if (options.googleCredential) {
      final googleBuilder = android.GetGoogleIdOption$Builder()..releasedBy(arena);
      googleBuilder.setFilterByAuthorizedAccounts(false).releasedBy(arena);
      // This unified path cannot surface a nonce for backend verification.
      googleBuilder.setServerClientId(_googleClientId!.toJString()..releasedBy(arena)).releasedBy(arena);
      builder.addCredentialOption(googleBuilder.build()..releasedBy(arena)).releasedBy(arena);
    }
    return builder.build()..releasedBy(arena);
  }

  /// Converts a `GetCredentialResponse` into the `{type, data}` envelope [CredentialResponseParser]
  /// understands. Releases [response].
  Map<Object?, Object?> _credentialEnvelope(android.GetCredentialResponse response) {
    return using((arena) {
      response.releasedBy(arena);
      final credential = response.credential..releasedBy(arena);
      if (credential.isA(android.PasswordCredential.type)) {
        final password = credential.as(android.PasswordCredential.type)..releasedBy(arena);
        return {
          'type': 'PasswordCredentials',
          'data': {'username': dartString(password.id), 'password': dartString(password.password)},
        };
      }
      if (credential.isA(android.PublicKeyCredential.type)) {
        final publicKey = credential.as(android.PublicKeyCredential.type)..releasedBy(arena);
        return {'type': 'PublicKeyCredentials', 'data': dartString(publicKey.authenticationResponseJson)};
      }
      if (credential.isA(android.CustomCredential.type)) {
        final custom = credential.as(android.CustomCredential.type)..releasedBy(arena);
        final googleType = dartString(android.GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL);
        if (dartString(custom.type$1) == googleType) {
          final android.GoogleIdTokenCredential google;
          try {
            google = android.GoogleIdTokenCredential.createFrom$2(custom.data..releasedBy(arena))..releasedBy(arena);
          } on JThrowable catch (e) {
            throw AndroidErrors.invalidGoogleIdToken(e.message);
          }
          return {'type': 'GoogleIdTokenCredentials', 'data': _googleCredentialJson(google)};
        }
      }
      throw AndroidErrors.noCredentialsFound();
    });
  }

  static Map<String, Object?> _googleCredentialJson(android.GoogleIdTokenCredential credential) {
    final picture = credential.profilePictureUri;
    final pictureString = picture?.toString();
    picture?.release();
    return {
      'id': dartString(credential.id),
      'idToken': dartString(credential.idToken),
      'displayName': dartString(credential.displayName),
      'givenName': dartString(credential.givenName),
      'familyName': dartString(credential.familyName),
      'phoneNumber': dartString(credential.phoneNumber),
      'profilePictureUri': pictureString,
    };
  }

  /// Maps a `GetCredentialException` (still valid during this call) to a native error code. For the
  /// no-Google-account case it also opens the system add-account screen, as the Kotlin code did.
  PlatformException _mapGetError(android.GetCredentialException error) {
    final GetErrorKind kind;
    if (error.isA(android.GetCredentialCancellationException.type)) {
      kind = GetErrorKind.cancelled;
    } else if (error.isA(android.NoCredentialException.type)) {
      kind = GetErrorKind.noCredential;
    } else {
      kind = GetErrorKind.other;
    }
    final message = error.errorMessage?.toString();
    var addAccountLaunched = false;
    if (kind == GetErrorKind.other && isNoGoogleAccountMessage(message ?? '')) {
      addAccountLaunched = _launchAddGoogleAccount();
    }
    return AndroidErrors.getCredential(kind, message, addAccountLaunched: addAccountLaunched);
  }

  /// Opens the system "add account" screen filtered to Google accounts. Returns whether it launched.
  bool _launchAddGoogleAccount() {
    try {
      return withContext((context, {required isActivity}) {
        using((arena) {
          final intent = android.Intent.new$3(_actionAddAccount.toJString()..releasedBy(arena))..releasedBy(arena);
          final accountTypes = JArray.of<JString>(JString.type, ['com.google'.toJString()..releasedBy(arena)])
            ..releasedBy(arena);
          intent.putExtra$19('accountTypes'.toJString()..releasedBy(arena), accountTypes)?.releasedBy(arena);
          intent.addFlags(android.Intent.FLAG_ACTIVITY_NEW_TASK)?.releasedBy(arena);
          context.startActivity(intent);
        });
        return true;
      });
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> prepareCredentials({CredentialLoginOptions? passKeyOption, FetchOptionsAndroid? fetchOptions}) async {
    try {
      final prepared = await methodChannel.invokeMethod<bool>(
        'prepare_credentials',
        _credentialRequestParameters(passKeyOption: passKeyOption, fetchOptions: fetchOptions),
      );
      return prepared ?? false;
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    }
  }

  Map<String, String> _credentialRequestParameters({
    CredentialLoginOptions? passKeyOption,
    FetchOptionsAndroid? fetchOptions,
  }) {
    final parameters = <String, String>{};
    if (passKeyOption != null) {
      parameters['passKeyOption'] = jsonEncode(passKeyOption.toJson());
    }

    parameters['fetchOptions'] = jsonEncode((fetchOptions ?? FetchOptionsAndroid.all()).toJson());
    return parameters;
  }

  @override
  Future<GoogleIdTokenCredential?> saveGoogleCredential(bool useButtonFlow, {String? nonce}) async {
    try {
      final res = await methodChannel.invokeMethod<Map<Object?, Object?>>('save_google_credential', {
        "useButtonFlow": useButtonFlow,
        "nonce": nonce,
      });

      if (res == null) {
        throw CredentialException(
          code: 505,
          message: "Google credential decode error",
          details: "Null response received",
        );
      }
      return GoogleIdTokenCredential.fromJson(jsonDecode(jsonEncode(res)));
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.googleIdTokenCredentials);
    }
  }

  @override
  Future<PublicKeyCredential> savePasskeyCredentials({required CredentialCreationOptions request}) async {
    try {
      final res = await methodChannel.invokeMethod<String>('save_public_key_credential', {
        "requestJson": jsonEncode(request.toJson()),
      });

      if (res != null) {
        return PublicKeyCredential.fromJson(jsonDecode(res));
      }

      throw CredentialException(code: 302, message: "Create Credentials failed", details: null);
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.publicKeyCredentials);
    }
  }

  @override
  Future<void> logout() async {
    final res = await methodChannel.invokeMethod<String>('logout');
    if (res != null && res == "Logout successful") {
      return;
    }
    throw CredentialException(code: 504, message: "Logout failed", details: null);
  }

  @override
  bool get isGmsAvailable {
    return _isGmsAvailable;
  }
}
