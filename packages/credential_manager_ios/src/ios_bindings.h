// Entry point for ffigen (tool/ffigen.dart). Lists the Apple frameworks whose APIs the Dart
// implementation calls directly. The generated trampolines (ios_bindings.m) include it and are
// compiled by hook/build.dart into the native asset the Dart bindings load.
#import <AuthenticationServices/AuthenticationServices.h>
#import <UIKit/UIKit.h>
