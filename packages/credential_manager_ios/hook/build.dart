// Compiles the Objective-C trampolines that ffigen generated for the Dart bindings
// (src/ios_bindings.m) into a dynamic library shipped as a native asset.
//
// Its asset name matches the library URI of lib/src/third_party/ios_bindings.g.dart, which is where
// the generated `@Native` declarations look their symbols up. Shipping it as its own dylib (instead
// of compiling it into the app executable via CocoaPods/SwiftPM) keeps the symbols exported after
// Xcode strips the executable for App Store archives.
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets || input.config.code.targetOS != OS.iOS) return;
    await CBuilder.library(
      name: 'credential_manager_ios_bindings',
      assetName: 'src/third_party/ios_bindings.g.dart',
      sources: ['src/ios_bindings.m'],
      language: Language.objectiveC,
      flags: ['-fobjc-arc'],
      frameworks: ['Foundation', 'AuthenticationServices', 'UIKit'],
    ).run(input: input, output: output);
  });
}
