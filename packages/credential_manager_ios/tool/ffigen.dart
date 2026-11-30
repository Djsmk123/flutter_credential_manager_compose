// Regenerates lib/src/third_party/ios_bindings.g.dart and the Objective-C trampolines in
// src/ios_bindings.m (compiled by hook/build.dart). Run `make gen-ios` from the repo root (or
// `dart run tool/ffigen.dart` here); macOS with Xcode only.
import 'dart:io';

import 'package:ffigen/ffigen.dart';

/// Only these Objective-C interfaces/protocols are bound; everything they reference is generated
/// as an opaque stub.
const _interfaces = {
  'ASAuthorization',
  'ASAuthorizationController',
  'ASAuthorizationRequest',
  'ASAuthorizationPlatformPublicKeyCredentialProvider',
  'ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest',
  'ASAuthorizationPlatformPublicKeyCredentialAssertionRequest',
  'ASAuthorizationPublicKeyCredentialRegistrationRequest',
  'ASAuthorizationPublicKeyCredentialAssertionRequest',
  'ASAuthorizationPlatformPublicKeyCredentialRegistration',
  'ASAuthorizationPlatformPublicKeyCredentialAssertion',
  'ASAuthorizationPlatformPublicKeyCredentialDescriptor',
  'UIApplication',
  'UIScene',
  'UIWindowScene',
  'UIWindow',
  'UIView',
  'UIResponder',
};

const _protocols = {
  'ASAuthorizationControllerDelegate',
  'ASAuthorizationControllerPresentationContextProviding',
  'ASAuthorizationCredential',
  'ASAuthorizationPublicKeyCredentialRegistration',
  'ASAuthorizationPublicKeyCredentialAssertion',
  'ASPublicKeyCredential',
  'ASAuthorizationProvider',
  'ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest',
  'UIApplicationDelegate',
};

/// Members we actually call, per interface or protocol. Those not listed keep all members.
const _members = <String, Set<String>>{
  'UIApplication': {'sharedApplication', 'connectedScenes', 'delegate'},
  'UIWindowScene': {'windows', 'keyWindow'},
  'UIWindow': {'isKeyWindow', 'alloc', 'init'},
  'UIView': {},
  'UIResponder': {},
  'UIScene': {},
  'UIApplicationDelegate': {'window'},
};

Future<void> main() async {
  final packageRoot = Platform.script.resolve('../');
  final sdk = (await Process.run('xcrun', ['--sdk', 'iphoneos', '--show-sdk-path'])).stdout.toString().trim();
  FfiGenerator(
    output: Output(
      dart: DartOutput(path: packageRoot.resolve('lib/src/third_party/ios_bindings.g.dart')),
      objectiveCFile: packageRoot.resolve('src/ios_bindings.m'),
    ),
    objectiveC: const ObjectiveC(),
    input: Input(
      entryPoints: [packageRoot.resolve('src/ios_bindings.h')],
      compilerOptions: ['-isysroot', sdk, '-target', 'arm64-apple-ios16.0', '-x', 'objective-c'],
    ),
    visitors: [
      Visitor(
        objCInterface: (node) {
          node.isIncluded = _interfaces.contains(node.name);
        },
        objCProtocol: (node) {
          node.isIncluded = _protocols.contains(node.name);
        },
        objCMethod: (node) {
          final parent = node.parent;
          final owner = switch (parent) {
            ObjCInterface() => parent.originalName,
            ObjCCategory() => parent.interface.originalName,
            ObjCProtocol() => parent.originalName,
            _ => null,
          };
          final allowed = _members[owner];
          if (allowed != null) node.isIncluded = allowed.contains(node.selector);
        },
        // NSInteger/NSUInteger-backed enums from AuthenticationServices; their size is well defined on
        // Apple's 64-bit ABIs, which are the only targets this file is used on.
        enumClass: (node) {
          node.silenceWarning = true;
        },
      ),
    ],
  ).generate();
}
