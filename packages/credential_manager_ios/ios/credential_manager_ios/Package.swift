// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "credential_manager_ios",
    platforms: [
        .iOS("12.0")
    ],
    products: [
        .library(name: "credential-manager-ios", targets: ["credential_manager_ios"])
    ],
    dependencies: [],
    targets: [
        // Only an empty FlutterPlugin class. All passkey logic is in Dart; the ffigen trampolines
        // are compiled by the package's build hook (hook/build.dart) as a native asset.
        .target(
            name: "credential_manager_ios",
            dependencies: [],
            publicHeadersPath: "include",
            // Dart looks up AuthenticationServices/UIKit classes at runtime, so the app must link them.
            linkerSettings: [
                .linkedFramework("AuthenticationServices"),
                .linkedFramework("UIKit")
            ]
        )
    ]
)
