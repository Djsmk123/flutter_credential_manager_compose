import 'dart:async';
import 'dart:convert';

import 'package:credential_manager_ios/src/utils/parser.dart';
import 'package:credential_manager_platform_interface/credential_manager_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:objective_c/objective_c.dart' as objc;

import 'passkey_support.dart';
import 'third_party/ios_bindings.g.dart' as ios;

/// `ASAuthorizationControllerRequestOptionPreferImmediatelyAvailableCredentials`.
const _preferImmediatelyAvailableOption = 1;

/// iOS implementation of Credential Manager.
///
/// Drives Apple's AuthenticationServices passkey APIs (`ASAuthorizationController` and the platform
/// public-key credential provider) directly from Dart through `ffigen` bindings (see
/// `tool/ffigen.dart`). The controller delegate and presentation-context provider are implemented in
/// Dart; there is no Swift logic in this plugin.
class CredentialManagerIos extends CredentialManagerPlatform {
  /// Creates a [CredentialManagerIos].
  CredentialManagerIos();

  /// Keeps each in-flight controller and its Dart-implemented delegate/anchor provider alive until
  /// the request completes: `ASAuthorizationController` only holds them weakly, so dropping them
  /// would silently lose the completion and hang the Future.
  final Set<Object> _inFlight = {};

  @override
  Future<String?> getPlatformVersion() async {
    final v = objc.osVersion;
    return 'iOS ${v.patch == 0 ? '${v.major}.${v.minor}' : '${v.major}.${v.minor}.${v.patch}'}';
  }

  @override
  Future<void> init(bool preferImmediatelyAvailableCredentials, String? googleClientId) async {
    // Kept for API compatibility. As before, non-conditional passkey sign-in always requests
    // immediately available credentials, regardless of this flag.
  }

  @override
  Future<void> savePasswordCredentials(PasswordCredential credential) async {
    // Only passkeys are implemented on iOS.
    throw CredentialException(
      code: 103,
      message: "Not implemented",
      details: "savePasswordCredentials is not supported on iOS",
    );
  }

  @override
  Future<GoogleIdTokenCredential?> saveGoogleCredential(bool useButtonFlow, {String? nonce}) async {
    throw CredentialException(
      code: 103,
      message: "Not implemented",
      details: "saveGoogleCredential is not supported on iOS",
    );
  }

  @override
  Future<void> logout() async {
    // The iOS implementation keeps no credential session state, so there is nothing to clear.
  }

  // ---------------------------------------------------------------------------------------------
  // Passkey sign-in
  // ---------------------------------------------------------------------------------------------

  @override
  Future<Credentials> getCredentials({CredentialLoginOptions? passKeyOption, FetchOptionsAndroid? fetchOptions}) async {
    if (passKeyOption == null) {
      throw CredentialException(
        code: 103,
        message: "Not implemented",
        details: "Password credentials are not supported on iOS; pass passKeyOption",
      );
    }
    try {
      _requirePasskeySupport();
      final request = LoginRequest.fromJson(passKeyOption.toJson());
      final responseJson = await _authorize(
        buildRequest: () {
          final provider = ios.ASAuthorizationPlatformPublicKeyCredentialProvider.alloc()
              .initWithRelyingPartyIdentifier(request.rpId.toNSString());
          final assertion = provider.createCredentialAssertionRequestWithChallenge(
            decodeChallengeLike(request.challenge).toNSData(),
          );
          // Leaving allowedCredentials untouched when the list is empty keeps the WebAuthn default
          // of offering every credential registered for the rpId.
          if (request.allowCredentialIds.isNotEmpty) {
            assertion.allowedCredentials = objc.NSArray.of(_descriptors(request.allowCredentialIds));
          }
          return assertion;
        },
        perform: (controller) {
          if (request.conditionalUI) {
            controller.performAutoFillAssistedRequests();
          } else {
            controller.performRequestsWithOptions(_preferImmediatelyAvailableOption);
          }
        },
        onAuthorization: (credential) {
          if (!ios.ASAuthorizationPlatformPublicKeyCredentialAssertion.isA(credential)) {
            throw PlatformException(code: IosErrorCodes.unexpectedAuthorizationResponse, message: '', details: '');
          }
          final assertion = ios.ASAuthorizationPlatformPublicKeyCredentialAssertion.as(credential);
          return assertionResponseJson(
            credentialId: assertion.credentialID.toList(),
            clientDataJson: assertion.rawClientDataJSON.toList(),
            authenticatorData: assertion.rawAuthenticatorData.toList(),
            signature: assertion.signature.toList(),
            userHandle: assertion.userID.toList(),
          );
        },
      );
      return CredentialResponseParser.parseCredentialResponse({
        'type': 'PublicKeyCredentials',
        'data': jsonEncode(responseJson),
      });
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.passwordCredentials);
    }
  }

  // ---------------------------------------------------------------------------------------------
  // Passkey registration
  // ---------------------------------------------------------------------------------------------

  @override
  Future<PublicKeyCredential> savePasskeyCredentials({required CredentialCreationOptions request}) async {
    try {
      _requirePasskeySupport();
      final register = RegisterRequest.fromJson(request.toJson());
      if (register == null) {
        throw PlatformException(
          code: IosErrorCodes.invalidRegisterRequest,
          message: 'Invalid RegisterRequest JSON',
          details: null,
        );
      }
      final responseJson = await _authorize(
        buildRequest: () {
          final provider = ios.ASAuthorizationPlatformPublicKeyCredentialProvider.alloc()
              .initWithRelyingPartyIdentifier(register.relyingPartyId.toNSString());
          final registration = provider.createCredentialRegistrationRequestWithChallenge(
            decodeChallengeLike(register.challenge).toNSData(),
            name: register.userName.toNSString(),
            userID: decodeChallengeLike(register.userId).toNSData(),
          );
          if (_atLeast(17, 4)) {
            ios.ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest.as(
              registration,
            ).excludedCredentials = objc.NSArray.of(
              _descriptors(register.excludeCredentialIds),
            );
          }
          return registration;
        },
        perform: (controller) => controller.performRequests(),
        onAuthorization: (credential) {
          if (!ios.ASAuthorizationPlatformPublicKeyCredentialRegistration.isA(credential)) {
            throw PlatformException(
              code: IosErrorCodes.unexpectedAuthorizationResponse,
              message: 'Expected instance of ASAuthorizationPlatformPublicKeyCredentialRegistration',
              details: '',
            );
          }
          final registration = ios.ASAuthorizationPlatformPublicKeyCredentialRegistration.as(credential);
          final attestation = registration.rawAttestationObject;
          if (attestation == null) {
            throw PlatformException(
              code: IosErrorCodes.unexpectedAuthorizationResponse,
              message: 'Missing attestation object in registration response',
              details: '',
            );
          }
          return registrationResponseJson(
            credentialId: registration.credentialID.toList(),
            clientDataJson: registration.rawClientDataJSON.toList(),
            attestationObject: attestation.toList(),
          );
        },
      );

      final credential = PublicKeyCredential.fromJson(responseJson);
      // Parse iOS attestation object
      final authData = AttestationParser.parseAttestationObject(credential.response!.attestationObject!);
      return credential.copyWith(
        response: credential.response?.copyWith(publicKey: authData.$2, authenticatorData: authData.$1),
      );
    } on PlatformException catch (e) {
      throw PlatformExceptionHandler.handlePlatformException(e, CredentialType.publicKeyCredentials);
    }
  }

  // ---------------------------------------------------------------------------------------------
  // ASAuthorizationController plumbing
  // ---------------------------------------------------------------------------------------------

  /// Runs one authorization request and completes with the JSON produced by [onAuthorization].
  ///
  /// Errors from the controller are mapped with [mapAuthorizationError]; anything thrown by
  /// [onAuthorization] fails the future as-is.
  Future<Map<String, Object?>> _authorize({
    required ios.ASAuthorizationRequest Function() buildRequest,
    required void Function(ios.ASAuthorizationController controller) perform,
    required Map<String, Object?> Function(ios.ASAuthorizationCredential credential) onAuthorization,
  }) {
    final completer = Completer<Map<String, Object?>>();
    final controller = ios.ASAuthorizationController.alloc().initWithAuthorizationRequests(
      objc.NSArray.of([buildRequest()]),
    );

    // Delegate callbacks are listener methods: safe whichever thread AuthenticationServices uses.
    final delegate = ios.ASAuthorizationControllerDelegate$Builder.implementAsListener(
      authorizationController_didCompleteWithAuthorization_: (_, authorization) {
        if (completer.isCompleted) return;
        try {
          completer.complete(onAuthorization(authorization.credential));
        } catch (e, st) {
          completer.completeError(e, st);
        }
      },
      authorizationController_didCompleteWithError_: (_, error) {
        if (completer.isCompleted) return;
        completer.completeError(
          mapAuthorizationError(
            domain: error.domain.toDartString(),
            code: error.code,
            message: error.localizedDescription.toDartString(),
          ),
        );
      },
    );
    // Must answer synchronously, so this is a direct implementation. AuthenticationServices calls it
    // on the main thread, which is the thread Dart runs on in Flutter's iOS embedding.
    final anchorProvider = ios.ASAuthorizationControllerPresentationContextProviding$Builder.implement(
      presentationAnchorForAuthorizationController_: (_) => _presentationAnchor(),
    );

    controller.delegate = delegate;
    controller.presentationContextProvider = anchorProvider;
    final keepAlive = (controller, delegate, anchorProvider);
    _inFlight.add(keepAlive);
    try {
      perform(controller);
    } catch (e, st) {
      if (!completer.isCompleted) completer.completeError(e, st);
    }
    return completer.future.whenComplete(() => _inFlight.remove(keepAlive));
  }

  /// The window to present the passkey sheet over: the key window of a connected scene, otherwise
  /// that scene's first window, otherwise the app delegate's `window` (as the Swift implementation
  /// did, for add-to-app hosts and calls made before a scene is active).
  ///
  /// This answers a synchronous Objective-C callback that must return a window, so it never throws:
  /// as a last resort it returns a new, unattached `UIWindow` (the system then presents over the
  /// active scene, like `ASPresentationAnchor()` in Swift).
  static ios.UIWindow _presentationAnchor() {
    final app = ios.UIApplication.getSharedApplication();
    for (final scene in app.connectedScenes.asDart()) {
      if (!ios.UIWindowScene.isA(scene)) continue;
      final windowScene = ios.UIWindowScene.as(scene);
      final key = windowScene.keyWindow;
      if (key != null) return key;
      final windows = windowScene.windows.asDart();
      if (windows.isNotEmpty) return ios.UIWindow.as(windows.first);
    }
    try {
      final window = app.delegate?.window;
      if (window != null) return window;
    } on objc.UnimplementedOptionalMethodException {
      // The delegate has no `window` property (scene-based apps); fall through.
    }
    return ios.UIWindow.alloc().init();
  }

  static List<ios.ASAuthorizationPlatformPublicKeyCredentialDescriptor> _descriptors(List<String> ids) => [
    for (final id in ids)
      if (decodeBase64Url(id) case final bytes?)
        ios.ASAuthorizationPlatformPublicKeyCredentialDescriptor.alloc().initWithCredentialID(bytes.toNSData()),
  ];

  static bool _atLeast(int major, int minor) {
    final v = objc.osVersion;
    return v.major > major || (v.major == major && v.minor >= minor);
  }

  static void _requirePasskeySupport() {
    if (!_atLeast(16, 0)) {
      throw PlatformException(
        code: IosErrorCodes.unsupportedPlatform,
        message: 'Passkey is not supported on this platform',
        details: null,
      );
    }
  }
}
