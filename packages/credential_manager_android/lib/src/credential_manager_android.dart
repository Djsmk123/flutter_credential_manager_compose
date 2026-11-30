import 'dart:convert';
import 'dart:math';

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

/// `Build.VERSION_CODES.Q`; passkey creation is refused at or below this level, as before.
const _sdkQ = 29;

/// `Build.VERSION_CODES.UPSIDE_DOWN_CAKE`; `prepareGetCredential` needs Android 14+.
const _sdkUpsideDownCake = 34;

/// Byte length of the generated Google Sign-In nonce (hex encoded to 64 characters).
const _nonceByteLength = 32;

/// A request prepared by [CredentialManagerAndroid.prepareCredentials], consumed by the next
/// [CredentialManagerAndroid.getCredentials] call with identical options.
final class _PreparedRequest {
  _PreparedRequest(this.requestJson, this.options, this.handle);

  final String? requestJson;
  final FetchOptionsAndroid options;
  final android.PrepareGetCredentialResponse$PendingGetCredentialHandle handle;

  bool matches(String? json, FetchOptionsAndroid other) =>
      json == requestJson &&
      other.passKey == options.passKey &&
      other.googleCredential == options.googleCredential &&
      other.passwordCredential == options.passwordCredential;
}

/// Marks a failure of the prepared (pending-handle) get path that should fall back to a normal request.
final class _PreparedAttemptFailed implements Exception {
  const _PreparedAttemptFailed();
}

/// Android implementation of Credential Manager.
///
/// Calls Jetpack Credential Manager (`androidx.credentials`) and Google Identity directly from Dart
/// through `jnigen` bindings (see `tool/jnigen.dart`). There is no Kotlin logic in this plugin: the
/// Android side only declares the Gradle dependencies and R8 keep rules.
class CredentialManagerAndroid extends CredentialManagerPlatform {
  /// Creates a [CredentialManagerAndroid].
  CredentialManagerAndroid();

  android.CredentialManager? _credentialManager;
  bool _preferImmediatelyAvailableCredentials = true;
  String? _googleClientId;
  _PreparedRequest? _prepared;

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

  static int get _sdkInt => android.Build$VERSION.SDK_INT;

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
    _clearPrepared();
  }

  // ---------------------------------------------------------------------------------------------
  // Passwords
  // ---------------------------------------------------------------------------------------------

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
        mapError: (error) => AndroidErrors.savePassword(_createErrorKind(error), error.errorMessage?.toString()),
      );
      response?.release();
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    } on JThrowable catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.savePassword(CreateErrorKind.other, _javaMessage(e)),
        CredentialType.passwordCredentials,
      );
    }
  }

  // ---------------------------------------------------------------------------------------------
  // Unified get (password / passkey / Google) and prepare
  // ---------------------------------------------------------------------------------------------

  @override
  Future<Credentials> getCredentials({CredentialLoginOptions? passKeyOption, FetchOptionsAndroid? fetchOptions}) async {
    final options = fetchOptions ?? FetchOptionsAndroid.all();
    final passkeyRequestJson = passKeyOption == null ? null : jsonEncode(passKeyOption.toJson());
    try {
      final invalid = _validate(options, passkeyRequestJson);
      if (invalid != null) throw invalid;

      final manager = _manager;
      final prepared = _prepared;
      _prepared = null;

      android.GetCredentialResponse? response;
      try {
        if (prepared != null && _sdkInt >= _sdkUpsideDownCake && prepared.matches(passkeyRequestJson, options)) {
          response = await _getWithPreparedHandle(manager, prepared);
        }
      } finally {
        prepared?.handle.release();
      }

      response ??= await awaitCredentialCallback<android.GetCredentialResponse, android.GetCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = _buildGetRequest(options, passkeyRequestJson, arena);
          manager.getCredentialAsync(context, request, null, executor, callback);
        }),
        mapError: (error) => _mapGetError(error, googleFlow: false),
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
    } on JThrowable catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.getCredential(GetErrorKind.other, _javaMessage(e), addAccountLaunched: false),
        CredentialType.passwordCredentials,
      );
    }
  }

  /// Tries the prepared request. A cancellation is final; any other failure returns null so the
  /// caller retries without prefetched data, as the Kotlin implementation did.
  Future<android.GetCredentialResponse?> _getWithPreparedHandle(
    android.CredentialManager manager,
    _PreparedRequest prepared,
  ) async {
    try {
      return await awaitCredentialCallback<android.GetCredentialResponse, android.GetCredentialException>(
        (context, executor, callback) =>
            manager.getCredentialAsync$1(context, prepared.handle, null, executor, callback),
        mapError: (error) => error.isA(android.GetCredentialCancellationException.type)
            ? AndroidErrors.getCredential(
                GetErrorKind.cancelled,
                error.errorMessage?.toString(),
                addAccountLaunched: false,
              )
            : const _PreparedAttemptFailed(),
      );
    } on _PreparedAttemptFailed {
      return null;
    }
  }

  @override
  Future<bool> prepareCredentials({CredentialLoginOptions? passKeyOption, FetchOptionsAndroid? fetchOptions}) async {
    final options = fetchOptions ?? FetchOptionsAndroid.all();
    final passkeyRequestJson = passKeyOption == null ? null : jsonEncode(passKeyOption.toJson());
    _clearPrepared();
    if (_sdkInt < _sdkUpsideDownCake) return false;
    try {
      final invalid = _validate(options, passkeyRequestJson);
      if (invalid != null) throw invalid;

      final manager = _manager;
      final response =
          await awaitCredentialCallback<android.PrepareGetCredentialResponse, android.GetCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = _buildGetRequest(options, passkeyRequestJson, arena);
          manager.prepareGetCredentialAsync(request, null, executor, callback);
        }),
        // "No credentials" just means nothing to prefetch; report it as not prepared.
        mapError: (error) => error.isA(android.NoCredentialException.type)
            ? const _PreparedAttemptFailed()
            : AndroidErrors.prepareFailed(error.errorMessage?.toString()),
      );
      final handle = response?.pendingGetCredentialHandle;
      response?.release();
      if (handle == null) return false;
      _prepared = _PreparedRequest(passkeyRequestJson, options, handle);
      return true;
    } on _PreparedAttemptFailed {
      return false;
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    } on JThrowable catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.prepareFailed(_javaMessage(e)),
        CredentialType.passwordCredentials,
      );
    }
  }

  void _clearPrepared() {
    _prepared?.handle.release();
    _prepared = null;
  }

  PlatformException? _validate(FetchOptionsAndroid options, String? passkeyRequestJson) => AndroidErrors.validateFetch(
        passKey: options.passKey,
        google: options.googleCredential,
        password: options.passwordCredential,
        passkeyRequestJson: passkeyRequestJson,
        googleClientId: _googleClientId,
        isGmsAvailable: _isGmsAvailable,
      );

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
      final google = _googleIdTokenFrom(credential, arena);
      if (google != null) {
        return {'type': 'GoogleIdTokenCredentials', 'data': _googleCredentialJson(google)};
      }
      throw AndroidErrors.noCredentialsFound();
    });
  }

  /// Parses [credential] as a Google ID token credential, or returns null when it is some other type.
  static android.GoogleIdTokenCredential? _googleIdTokenFrom(android.Credential credential, Arena arena) {
    if (!credential.isA(android.CustomCredential.type)) return null;
    final custom = credential.as(android.CustomCredential.type)..releasedBy(arena);
    final googleType = dartString(android.GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL);
    if (dartString(custom.type$1) != googleType) return null;
    try {
      return android.GoogleIdTokenCredential.createFrom$2(custom.data..releasedBy(arena))..releasedBy(arena);
    } on JThrowable catch (e) {
      throw AndroidErrors.invalidGoogleIdToken(e.message);
    }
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
  ///
  /// The dedicated Google sign-in flow ([googleFlow]) never reported "no credentials" as 202: the
  /// message check decides between 207 and 204, so `NoCredentialException` is treated as `other`.
  PlatformException _mapGetError(android.GetCredentialException error, {required bool googleFlow}) {
    final GetErrorKind kind;
    if (error.isA(android.GetCredentialCancellationException.type)) {
      kind = GetErrorKind.cancelled;
    } else if (!googleFlow && error.isA(android.NoCredentialException.type)) {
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

  static CreateErrorKind _createErrorKind(android.CreateCredentialException error) =>
      error.isA(android.CreateCredentialCancellationException.type) ? CreateErrorKind.cancelled : CreateErrorKind.other;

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

  // ---------------------------------------------------------------------------------------------
  // Google Sign-In
  // ---------------------------------------------------------------------------------------------

  @override
  Future<GoogleIdTokenCredential?> saveGoogleCredential(bool useButtonFlow, {String? nonce}) async {
    try {
      if (!_isGmsAvailable) throw AndroidErrors.playServicesUnavailable();
      final clientId = _googleClientId;
      if (clientId == null || clientId.isEmpty) throw AndroidErrors.googleClientNotInitialized();

      final manager = _manager;
      final effectiveNonce = nonce ?? _generateSecureNonce();
      final response = await awaitCredentialCallback<android.GetCredentialResponse, android.GetCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = _buildGoogleRequest(useButtonFlow, clientId, effectiveNonce, arena);
          manager.getCredentialAsync(context, request, null, executor, callback);
        }),
        mapError: (error) => _mapGetError(error, googleFlow: true),
      );
      if (response == null) throw AndroidErrors.invalidGoogleResponse();
      final json = using((arena) {
        response.releasedBy(arena);
        final google = _googleIdTokenFrom(response.credential..releasedBy(arena), arena);
        if (google == null) throw AndroidErrors.invalidGoogleResponse();
        return _googleCredentialJson(google);
      });
      return GoogleIdTokenCredential.fromJson(json);
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.googleIdTokenCredentials);
    } on JThrowable catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.getCredential(GetErrorKind.other, _javaMessage(e), addAccountLaunched: false),
        CredentialType.googleIdTokenCredentials,
      );
    }
  }

  android.GetCredentialRequest _buildGoogleRequest(bool useButtonFlow, String clientId, String nonce, Arena arena) {
    final android.CredentialOption option;
    if (useButtonFlow) {
      final builder = android.GetSignInWithGoogleOption$Builder(clientId.toJString()..releasedBy(arena))
        ..releasedBy(arena);
      builder.setNonce(nonce.toJString()..releasedBy(arena)).releasedBy(arena);
      option = builder.build()..releasedBy(arena);
    } else {
      final builder = android.GetGoogleIdOption$Builder()..releasedBy(arena);
      builder.setFilterByAuthorizedAccounts(false).releasedBy(arena);
      builder.setNonce(nonce.toJString()..releasedBy(arena)).releasedBy(arena);
      builder.setServerClientId(clientId.toJString()..releasedBy(arena)).releasedBy(arena);
      option = builder.build()..releasedBy(arena);
    }
    final requestBuilder = android.GetCredentialRequest$Builder()..releasedBy(arena);
    requestBuilder.setPreferImmediatelyAvailableCredentials(_preferImmediatelyAvailableCredentials).releasedBy(arena);
    requestBuilder.addCredentialOption(option).releasedBy(arena);
    return requestBuilder.build()..releasedBy(arena);
  }

  /// Cryptographically random nonce for Google Sign-In when the caller supplies none.
  static String _generateSecureNonce() {
    final random = Random.secure();
    return List.generate(_nonceByteLength, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  // ---------------------------------------------------------------------------------------------
  // Passkey creation
  // ---------------------------------------------------------------------------------------------

  @override
  Future<PublicKeyCredential> savePasskeyCredentials({required CredentialCreationOptions request}) async {
    try {
      if (_sdkInt <= _sdkQ) throw AndroidErrors.passkeyUnsupported();
      final manager = _manager;
      final requestJson = jsonEncode(request.toJson());
      final response =
          await awaitCredentialCallback<android.CreateCredentialResponse, android.CreateCredentialException>(
        (context, executor, callback) => using((arena) {
          final createRequest = android.CreatePublicKeyCredentialRequest.new$7(
            requestJson.toJString()..releasedBy(arena),
          )..releasedBy(arena);
          manager.createCredentialAsync(context, createRequest, null, executor, callback);
        }),
        mapError: (error) => AndroidErrors.savePasskey(_createErrorKind(error), error.errorMessage?.toString()),
      );
      final registrationJson = using((arena) {
        response?.releasedBy(arena);
        if (response == null || !response.isA(android.CreatePublicKeyCredentialResponse.type)) {
          throw AndroidErrors.passkeyCreationFailed('Unexpected response type');
        }
        final publicKey = response.as(android.CreatePublicKeyCredentialResponse.type)..releasedBy(arena);
        return dartString(publicKey.registrationResponseJson)!;
      });
      return PublicKeyCredential.fromJson(jsonDecode(registrationJson));
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.publicKeyCredentials);
    } on JThrowable catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(
        AndroidErrors.passkeyCreationFailed(_javaMessage(e)),
        CredentialType.publicKeyCredentials,
      );
    }
  }

  // ---------------------------------------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------------------------------------

  @override
  Future<void> logout() async {
    _clearPrepared();
    try {
      final manager = _manager;
      final result = await awaitCredentialCallback<android.Void?, android.ClearCredentialException>(
        (context, executor, callback) => using((arena) {
          final request = android.ClearCredentialStateRequest.new$2()..releasedBy(arena);
          manager.clearCredentialStateAsync(request, null, executor, callback);
        }),
        mapError: (error) => AndroidErrors.logoutFailed(error.errorMessage?.toString()),
      );
      result?.release();
    } on PlatformException catch (e) {
      throw CredentialException(code: int.tryParse(e.code) ?? 701, message: 'Logout failed', details: e.details);
    } on JThrowable catch (e) {
      throw CredentialException(code: 701, message: 'Logout failed', details: _javaMessage(e));
    }
  }

  /// The message of a Java exception thrown synchronously by a binding call (for example a Jetpack
  /// request constructor rejecting its input), releasing the exception. The Kotlin implementation
  /// caught these with a generic `catch (e: Exception)` and reported the operation's fallback code.
  static String _javaMessage(JThrowable e) {
    final message = e.message;
    e.release();
    return message;
  }

  @override
  bool get isGmsAvailable => _isGmsAvailable;
}
