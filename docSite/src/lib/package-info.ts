/**
 * Current published versions, mirrored from each packages/<name>/pubspec.yaml.
 * Update alongside a release so the home page and API reference stay in sync with `main`.
 */
export const LATEST_VERSION = '5.1.0';

export const packageVersions = [
  { name: 'credential_manager', version: '5.1.0', role: 'Umbrella package — the one you depend on' },
  { name: 'credential_manager_platform_interface', version: '4.0.0', role: 'Shared models, exceptions and interface' },
  { name: 'credential_manager_android', version: '4.1.0', role: 'Android (Jetpack Credential Manager)' },
  { name: 'credential_manager_ios', version: '4.0.0', role: 'iOS (Keychain, AutoFill, passkeys; CocoaPods + SPM)' },
  { name: 'credential_manager_web', version: '2.3.0', role: 'Web (WebAuthn, Credential Management, GIS/FedCM)' },
];
