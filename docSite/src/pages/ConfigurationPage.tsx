import Callout from '@/components/Callout';
import PageHeader from '@/components/PageHeader';
import CodeBlock from '@/components/CodeBlock';
import ImageViewer from '@/components/ImageViewer';
import { getAssetPath } from '@/lib/utils';

const ConfigurationPage = () => {
  return (
    <div>
      <PageHeader eyebrow="Getting Started" title="Configuration" description="Native setup for Android, iOS and Web." />

      <p className="my-4">
        It is recommended to use the latest version of Android Studio and Xcode to ensure compatibility with the latest Android and iOS SDKs.
      </p>

      <p className="my-4">
        Android, iOS, and Web each have some configuration to ensure that the library works properly.
      </p>

      <h2 className="mt-8 mb-4">Requirements</h2>
      <div className="my-6 overflow-x-auto rounded-xl border border-border">
        <table className="w-full border-collapse">
          <thead>
            <tr>
              <th className="bg-muted/50 px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">Platform</th>
              <th className="bg-muted/50 px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">Minimum</th>
              <th className="bg-muted/50 px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">Notes</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td className="border-t border-border px-4 py-3 text-sm font-semibold">Android</td>
              <td className="border-t border-border px-4 py-3 text-sm">API 23 (Android 6.0)</td>
              <td className="border-t border-border px-4 py-3 text-sm text-muted-foreground">Built with Java 17 and <code>compileSdk</code> 36. <code>prepareCredentials</code> needs Android 14+.</td>
            </tr>
            <tr>
              <td className="border-t border-border px-4 py-3 text-sm font-semibold">iOS</td>
              <td className="border-t border-border px-4 py-3 text-sm">iOS 12.0</td>
              <td className="border-t border-border px-4 py-3 text-sm text-muted-foreground">Passkeys require iOS 16+. CocoaPods and Swift Package Manager are both supported.</td>
            </tr>
            <tr>
              <td className="border-t border-border px-4 py-3 text-sm font-semibold">Web</td>
              <td className="border-t border-border px-4 py-3 text-sm">Browser with WebAuthn</td>
              <td className="border-t border-border px-4 py-3 text-sm text-muted-foreground">HTTPS (or <code>localhost</code>). Google Sign-In uses FedCM on Chromium (Chrome/Edge 108+) and falls back to the standard Google Identity Services flow elsewhere.</td>
            </tr>
          </tbody>
        </table>
      </div>

      <h2 className="mt-8 mb-4">Android Configuration</h2>

      <h3 className="mt-6 mb-2">Proguard Rules</h3>

      <p className="mb-2">Create or update <code>android/app/proguard-rules.pro</code>:</p>
      <CodeBlock
        code={`-if class androidx.credentials.CredentialManager
-keep class androidx.credentials.playservices.** {
  *;
}`}
        language="plaintext"
      />

      <h3 className="mt-6 mb-2">Gradle Configuration</h3>
      <p className="mb-2">Update <code>android/app/build.gradle</code>:</p>
      <CodeBlock
        language="kotlin"
        code={`android {
  buildTypes {
    release {
      minifyEnabled true
      proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
    }
  }
}`}
      />

      <h3 className="mt-6 mb-2">Digital Asset Links Setup</h3>

      <ol className="list-decimal pl-6 mb-6">
        <li className="mb-2">
          <p>Create a Digital Asset Links JSON file (<code>assetlinks.json</code>):</p>
          <CodeBlock
            code={`[
  {
    "relation": [
      "delegate_permission/common.handle_all_urls",
      "delegate_permission/common.get_login_creds"
    ],
    "target": {
      "namespace": "android_app",
      "package_name": "your.package.name",
      "sha256_cert_fingerprints": [
        "YOUR_APP_SIGNATURE_SHA256_HASH"
      ]
    }
  }
]`}
            language="json"
          />
        </li>

        <li className="mb-2">
          <p>Host this file on your sign-in domain at:</p>
          <CodeBlock code={`https://yourdomain.com/.well-known/assetlinks.json`} language="plaintext" />
        </li>

        <li className="mb-2">
          <p>Configure <code>robots.txt</code> to allow Google to access your asset links file:</p>

          <CodeBlock
            code={`User-agent: *
Allow: /.well-known/`}
            language="plaintext"
          />
        </li>
      </ol>

      <h3 className="mt-6 mb-2">Google Sign-In Setup</h3>

      <ol className="list-decimal pl-6 mb-6">
        <li className="mb-2">Go to the <a href="https://console.cloud.google.com/" target="_blank" rel="noopener noreferrer">Google Cloud Console</a></li>
        <li className="mb-2">Create or select a project</li>
        <li className="mb-2">Configure the OAuth consent screen</li>
        <li className="mb-2">
          Create OAuth client ID credentials: an <strong>Android</strong> type client (tied to your SHA-1 +
          package name, so Google trusts the calling app — you don't use this client ID directly in code), and
          a separate <strong>Web application</strong> type client (its client ID is what you actually pass as{' '}
          <code>googleClientId</code>, for both Android and Web)
        </li>
        <li className="mb-2">
          <p>For Android, obtain SHA-1 certificate fingerprint:</p>
          <CodeBlock code={`cd android && ./gradlew signingReport`} language="bash" />
          <p className="my-2">or</p>
          <CodeBlock
            code={`keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`}
            language="bash"
          />
        </li>
      </ol>

      <h2 className="mt-8 mb-4">iOS Configuration</h2>

      <p className="mb-4">
        For iOS, it uses <a href="https://developer.apple.com/documentation/security/keychain_services" target="_blank" rel="noopener noreferrer">Keychain</a> for storing passkeys and <a href="https://developer.apple.com/documentation/uikit/text_input/adding_password_autofill_support_to_your_app" target="_blank" rel="noopener noreferrer">Autofill</a> for managing credentials.
      </p>

      <p className="mb-4">
        Password autofill was introduced with iOS 11 and got major updates with iOS 12, including security code autofill, password suggestions, and support for third-party managers.
      </p>

      <h3 className="mt-6 mb-2">Swift Package Manager (SPM) Support</h3>

      <p className="mb-4">
        Starting with version 3.0.0, <code>credential_manager_ios</code> ships a <code>Package.swift</code> alongside
        its existing podspec, so it works with both <strong>Swift Package Manager</strong> and <strong>CocoaPods</strong>.
        Flutter uses Swift Package Manager by default starting with Flutter 3.24, and CocoaPods' trunk registry went
        read-only on December 2, 2026 — new plugin versions can now only be published via SPM, so migrating is
        recommended.
      </p>

      <h4 className="mt-4 mb-2 font-semibold">Enabling SPM</h4>
      <ol className="list-decimal pl-6 mb-6">
        <li className="mb-2">
          Enable Swift Package Manager support in Flutter, if it isn't already the default for your channel:
          <CodeBlock code="flutter config --enable-swift-package-manager" language="bash" />
        </li>
        <li className="mb-2">
          Run <code>flutter pub get</code> and then <code>flutter run</code> or <code>flutter build ios</code>.
          Flutter automatically detects that <code>credential_manager_ios</code> ships a <code>Package.swift</code>{' '}
          and integrates it as a Swift Package instead of a CocoaPods dependency.
        </li>
        <li className="mb-2">
          If your project still has an <code>ios/Podfile</code> with other CocoaPods dependencies, Flutter keeps
          using CocoaPods for those while resolving SPM-compatible plugins (like this one) through Swift Package
          Manager — no manual migration of the whole project is required.
        </li>
      </ol>

      <h4 className="mt-4 mb-2 font-semibold">Migrating an existing CocoaPods-only project</h4>
      <ol className="list-decimal pl-6 mb-6">
        <li className="mb-2">
          Once every plugin your app depends on supports SPM, remove CocoaPods integration:
          <CodeBlock
            code={`cd ios
pod deintegrate`}
            language="bash"
          />
        </li>
        <li className="mb-2">
          Delete the generated <code>Podfile</code> and <code>Podfile.lock</code> if you have no remaining
          CocoaPods-only dependencies.
        </li>
        <li className="mb-2">
          Re-run <code>flutter build ios</code> — Flutter regenerates the Xcode project against Swift Package
          Manager.
        </li>
      </ol>

      <p className="mb-4">
        See Flutter's official{' '}
        <a href="https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers" target="_blank" rel="noopener noreferrer">
          Swift Package Manager for app developers
        </a>{' '}
        guide for more details.
      </p>

      <h3 className="mt-6 mb-2">Enabling Password AutoFill</h3>

      <ol className="list-decimal pl-6 mb-6">
        <li className="mb-2">Open your project in Xcode.</li>
        <li className="mb-2">Go to your app target &gt; Signing & Capabilities tab.</li>
        <li className="mb-2">Click "+" and select <strong>Associated Domains</strong>.</li>
        <li className="mb-2">Add domains like <code>applinks:yourdomain.com</code> and <code>webcredentials:yourdomain.com</code>.</li>
        <li className="mb-2">
          <ImageViewer imageUrls={[getAssetPath("assets/associated_domain.png")]} height="300" />
          Ensure your website hosts an <code>apple-app-site-association</code> file at the root with:
          <CodeBlock
            code={`{   
  "applinks": {
    "apps": [],
    "details": [{
      "appIDs": ["<team_id>.com.yourappname"]
    }]
  },
  "webcredentials": {
    "apps": [
      "<team_id>.com.yourappname"   
    ]
  }
}`}
            language="json"
          />
        </li>
        <li className="mb-2">
          Validate your file:
          <CodeBlock code={`curl -X GET https://yourdomain.com/.well-known/apple-app-site-association`} language="bash" />
          Or use the <a href="https://branch.io/resources/aasa-validator/" target="_blank" rel="noopener noreferrer">Branch AASA Validator</a>.
        </li>
      </ol>

      <h3 className="mt-6 mb-2">Keychain Group</h3>

      <ul className="list-disc pl-6 mb-6">
        <li className="mb-2">Add the <strong>Keychain Sharing</strong> capability.</li>
        <li className="mb-2">Enter the keychain group name shared across apps in the same team.</li>
      </ul>

      {/* Update ImageViewer reference */}
      <ImageViewer imageUrls={[getAssetPath("assets/keychain.png")]} height="300" />

      <h3 className="mt-6 mb-2">Apple App Site Association File Example</h3>

      <CodeBlock
        code={`{
  "webcredentials": {
    "apps": [ "TEAM_ID.your.bundle.identifier" ]
  },
  "applinks": {
    "apps": [],
    "details": [
      {
        "appID": "TEAM_ID.your.bundle.identifier",
        "paths": [ "*" ]
      }
    ]
  }
}`}
        language="json"
      />

      <h2 className="mt-8 mb-4">Web Configuration</h2>

      <h3 className="mt-6 mb-2">Load the JavaScript Bundle</h3>

      <p className="mb-2">
        Unlike Android/iOS, the Web implementation is not wired up automatically. Add a <code>&lt;script&gt;</code>{' '}
        tag to <code>web/index.html</code>, before Flutter boots, so passkeys, password credentials, and Google
        Sign-In are available:
      </p>
      <CodeBlock
        language="plaintext"
        code={`<body>
  <!-- Load CredentialManagerWeb before Flutter -->
  <script src="assets/packages/credential_manager_web/web/passkey_authenticator.js"></script>
  <script src="flutter_bootstrap.js" async></script>
</body>`}
      />

      <h3 className="mt-6 mb-2">Google Sign-In (Google Identity Services)</h3>

      <p className="mb-2">
        Google Sign-In on Web is powered by{' '}
        <a href="https://developers.google.com/identity/gsi/web/guides/overview" target="_blank" rel="noopener noreferrer">
          Google Identity Services
        </a>{' '}
        (GIS), which uses FedCM under the hood in supporting browsers. Reuse the same <strong>Web application</strong>{' '}
        OAuth client ID from above (not the Android-type client) — but this time fill in{' '}
        <strong>Authorized JavaScript origins</strong> with every origin you'll run the app from:
      </p>
      <ul className="list-disc pl-6 mb-6">
        <li className="mb-2">Local development: <code>http://localhost:PORT</code> (pick a fixed port; avoid 5000/7000 on macOS — reserved by AirPlay Receiver / ControlCenter)</li>
        <li className="mb-2">Production: <code>https://yourdomain.com</code></li>
      </ul>
      <CodeBlock
        language="dart"
        code={`await credentialManager.init(
  preferImmediatelyAvailableCredentials: true,
  googleClientId: '<your-web-client-id>.apps.googleusercontent.com',
);`}
      />

      <Callout variant="warning">
        <p>
          <strong>Note:</strong> GIS requires the exact origin (scheme + host + port) to match one of the
          "Authorized JavaScript origins" entries, or sign-in fails with a <code>400</code> error. There's no
          trailing-slash tolerance — double check for typos if you hit this.
        </p>
      </Callout>

      <h3 className="mt-6 mb-2">Passkeys &amp; Password Credentials (WebAuthn)</h3>

      <p className="mb-4">
        Passkeys use the browser's <a href="https://developer.mozilla.org/en-US/docs/Web/API/Web_Authentication_API" target="_blank" rel="noopener noreferrer">WebAuthn API</a>, and password credentials use the{' '}
        <a href="https://developer.mozilla.org/en-US/docs/Web/API/Credential_Management_API" target="_blank" rel="noopener noreferrer">Credential Management API</a> — no extra native setup is required, but both require a secure context
        (HTTPS, or <code>localhost</code> during development). Reuse the <code>rpId</code> you'd configure for
        iOS/Android's Digital Asset Links / Associated Domains — for local testing set it to <code>localhost</code>.
      </p>

      <p className="my-4">
        After completing these configurations, your application will be ready to use all features of the Credential Manager plugin.
      </p>
    </div>
  );
};

export default ConfigurationPage;
