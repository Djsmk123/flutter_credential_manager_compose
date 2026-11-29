Pod::Spec.new do |s|
  s.name             = 'credential_manager_ios'
  s.version          = '2.0.5'
  s.summary          = 'iOS implementation of the credential_manager plugin using Keychain and Autofill.'
  s.description      = <<-DESC
                       iOS implementation of the credential_manager plugin. This package provides iOS-specific implementation using Keychain and Autofill for secure credential storage.
                       DESC
  s.homepage         = 'https://github.com/Djsmk123/flutter_credential_manager_compose'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Djsmk123' => 'djsmk123@example.com' }
  s.source           = { :git => 'https://github.com/Djsmk123/flutter_credential_manager_compose.git', :tag => s.version.to_s }
  s.ios.deployment_target = '12.0'
  s.source_files = 'credential_manager_ios/Sources/credential_manager_ios/**/*.{h,m}'
  s.public_header_files = 'credential_manager_ios/Sources/credential_manager_ios/include/*.h'
  s.requires_arc = true
  # Dart looks up AuthenticationServices/UIKit classes at runtime, so the app must link them.
  s.frameworks = 'AuthenticationServices', 'UIKit'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'
end
