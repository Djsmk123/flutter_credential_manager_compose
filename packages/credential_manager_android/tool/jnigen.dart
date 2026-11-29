// Regenerates lib/src/third_party/android_bindings.g.dart: Dart bindings for the Jetpack Credential
// Manager / Google Identity classes this package calls directly. Run `make gen-android` from the repo
// root (or `dart run tool/jnigen.dart` here). jnigen resolves the Gradle classpath through the example
// app (it runs `flutter build apk --config-only` there itself), so the Android SDK and a JDK are needed.
import 'dart:io';

import 'package:jnigen/jnigen.dart';

const _classes = [
  // Jetpack Credential Manager
  'androidx.credentials.CredentialManager',
  'androidx.credentials.CredentialManagerCallback',
  'androidx.credentials.Credential',
  'androidx.credentials.CredentialOption',
  'androidx.credentials.GetCustomCredentialOption',
  'androidx.credentials.GetCredentialRequest',
  'androidx.credentials.GetCredentialResponse',
  'androidx.credentials.GetPasswordOption',
  'androidx.credentials.GetPublicKeyCredentialOption',
  'androidx.credentials.CreateCredentialRequest',
  'androidx.credentials.CreateCredentialResponse',
  'androidx.credentials.CreatePasswordRequest',
  'androidx.credentials.CreatePublicKeyCredentialRequest',
  'androidx.credentials.CreatePublicKeyCredentialResponse',
  'androidx.credentials.PasswordCredential',
  'androidx.credentials.PublicKeyCredential',
  'androidx.credentials.CustomCredential',
  'androidx.credentials.PrepareGetCredentialResponse',
  'androidx.credentials.ClearCredentialStateRequest',
  'androidx.credentials.exceptions.GetCredentialException',
  'androidx.credentials.exceptions.GetCredentialCancellationException',
  'androidx.credentials.exceptions.NoCredentialException',
  'androidx.credentials.exceptions.CreateCredentialException',
  'androidx.credentials.exceptions.CreateCredentialCancellationException',
  'androidx.credentials.exceptions.ClearCredentialException',
  'androidx.credentials.exceptions.domerrors.DomError',
  'androidx.credentials.exceptions.publickeycredential.CreatePublicKeyCredentialDomException',
  'androidx.credentials.exceptions.publickeycredential.GetPublicKeyCredentialDomException',
  // Google Identity
  'com.google.android.libraries.identity.googleid.GetGoogleIdOption',
  'com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption',
  'com.google.android.libraries.identity.googleid.GoogleIdTokenCredential',
  'com.google.android.gms.common.GoogleApiAvailability',
  // Android platform
  'androidx.core.content.ContextCompat',
  'android.content.Context',
  'android.content.Intent',
  'android.os.Build',
  'android.os.Bundle',
  'android.os.CancellationSignal',
  'android.net.Uri',
  'java.util.concurrent.Executor',
];

/// Huge Android platform classes we only touch a few members of. Everything else on them is
/// dropped from the output to keep the generated file small.
const _platformAllowlist = <String, Set<String>>{
  'androidx.core.content.ContextCompat': {'getMainExecutor'},
  'android.content.Context': {'getMainExecutor', 'startActivity'},
  'android.content.Intent': {'<init>', 'putExtra', 'addFlags', 'FLAG_ACTIVITY_NEW_TASK'},
  'android.os.Bundle': {},
  'android.net.Uri': {'toString'},
  'android.os.CancellationSignal': {'<init>', 'cancel'},
  'android.os.Build': {},
  'android.os.Build\$VERSION': {'SDK_INT', 'RELEASE'},
};

final class _TrimPlatformClasses extends Visitor {
  _TrimPlatformClasses() : super.base();

  Set<String>? _allowed;

  @override
  void visitClass(ClassDecl c) {
    _allowed = _platformAllowlist[c.binaryName];
    final dollar = c.binaryName.indexOf(r'$');
    // Nested classes of a trimmed platform class are dropped unless explicitly allowlisted.
    if (_allowed == null && dollar > 0 && _platformAllowlist.containsKey(c.binaryName.substring(0, dollar))) {
      c.isIncluded = false;
    }
  }

  @override
  void visitMethod(Method method) {
    final allowed = _allowed;
    if (allowed != null) method.isIncluded = allowed.contains(method.originalName);
  }

  @override
  void visitField(Field field) {
    final allowed = _allowed;
    if (allowed != null) field.isIncluded = allowed.contains(field.originalName);
  }
}

Future<void> main() async {
  final packageRoot = Platform.script.resolve('../');
  await JniGenerator(
    input: Input(
      classes: _classes,
      androidSdk:
          AndroidSdk(addGradleDeps: true, androidExample: packageRoot.resolve('../credential_manager/example/')),
    ),
    visitors: [_TrimPlatformClasses()],
    output: Output(
      dart: DartOutput(
        path: packageRoot.resolve('lib/src/third_party/android_bindings.g.dart'),
        structure: OutputStructure.singleFile,
      ),
    ),
  ).generate();
}
