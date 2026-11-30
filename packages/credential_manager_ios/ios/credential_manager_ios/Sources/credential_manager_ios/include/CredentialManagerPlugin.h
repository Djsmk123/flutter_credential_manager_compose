#import <Flutter/Flutter.h>

NS_ASSUME_NONNULL_BEGIN

/// Intentionally empty. All passkey logic lives in Dart, which calls AuthenticationServices directly
/// through ffigen bindings (native code for those is built by hook/build.dart). This class only
/// exists to keep the plugin's iOS registration unchanged.
@interface CredentialManagerPlugin : NSObject <FlutterPlugin>
@end

NS_ASSUME_NONNULL_END
