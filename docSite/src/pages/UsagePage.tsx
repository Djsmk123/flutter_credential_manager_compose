import Callout from '@/components/Callout';
import PageHeader from '@/components/PageHeader';
import CodeBlock from "@/components/CodeBlock";
import ImageViewer from "@/components/ImageViewer";
import { getAssetPath } from "@/lib/utils";

const UsagePage = () => {
  return (
    <div>
      <PageHeader eyebrow="Guides" title="Usage" description="How to initialize the plugin and sign users in with passwords, passkeys and Google Sign-In." />

      <h2 className="text-xl sm:text-2xl font-semibold mb-3 sm:mb-4">Initialize Credential Manager</h2>

      <p className="mb-4">
        Create an instance of <strong>CredentialManager</strong> object:
      </p>

      <CodeBlock
        language="dart"
        code={`final CredentialManager credentialManager = CredentialManager();`}
      />

      <p className="mt-4 mb-4">
        Check if the platform is supported by calling <code>isSupportedPlatform</code> property:
      </p>

      <CodeBlock
        language="dart"
        code={`if (credentialManager.isSupportedPlatform) {
  // Platform is supported, initialize the manager
}`}
      />

      <p className="mt-4 mb-4">
        Initialize the manager with the required parameters:
      </p>

      <CodeBlock
        language="dart"
        code={`await credentialManager.init(
  preferImmediatelyAvailableCredentials: true,
);`}
      />

      <Callout variant="info">
        <p>
          <strong>Note:</strong> The <code>preferImmediatelyAvailableCredentials</code> parameter is optional. When set to <code>true</code>, it tells the authorization controller to prefer credentials that are immediately available on the local device. If not provided, it defaults to <code>false</code>, and it will try to fetch the credentials from the platform's native APIs.
        </p>
      </Callout>

      <p className="mt-4 mb-2">
        After calling <code>init</code>, the plugin now exposes <code>credentialManager.isGmsAvailable</code>. Use it to avoid launching Google flows on devices/emulators where Play Services is missing; otherwise you will receive the new <code>209</code> exception code. This check only reflects real availability on Android—on iOS and other platforms it will always return <code>true</code>.
      </p>
      <CodeBlock
        language="dart"
        code={`await credentialManager.init(
  preferImmediatelyAvailableCredentials: true,
  googleClientId: '<your-web-client-id>',
);

if (!credentialManager.isGmsAvailable) {
  // Show a friendly message or fall back to password/passkey flows
  return const Text('Google Play Services is not available on this device');
}`}
      />

      <h2 className="text-2xl font-semibold mt-8 mb-4">Password Based Credentials</h2>

      <p className="mb-4">
        Mechanism of storing and retrieving password based credentials in Android uses native APIs of <a href="https://developer.android.com/jetpack/androidx/releases/credentials" className="text-primary hover:underline">Credential Manager</a> and for iOS it uses autofill service which use keychain to store the credentials. On Web, <code>savePasswordCredentials</code>/<code>getPasswordCredentials</code> use the browser's <a href="https://developer.mozilla.org/en-US/docs/Web/API/Credential_Management_API" className="text-primary hover:underline">Credential Management API</a> directly; the unified <code>getCredentials(fetchOptions: ...)</code> call does not fetch password credentials on Web (only passkeys and Google Sign-In).
      </p>

      <h3 className="text-xl font-semibold mt-6 mb-3">Android</h3>

      <p className="mb-3">Saving Credentials:</p>
      <CodeBlock
        language="dart"
        code={`try {
  await credentialManager.savePasswordCredentials(
    PasswordCredential(
      username: '1234567890',
      password: 'password',
    ),
  );
} on CredentialException catch (e) {
  // Handle the error
  print('Error saving password credential: \${e.message}');
}`}
      />

      <p className="mt-4 mb-3">Retrieving Credentials:</p>
      <CodeBlock
        language="dart"
        code={`try {
  Credentials credential = await credentialManager.getCredentials(
    fetchOptions: FetchOptionsAndroid(
      passwordCredential: true
    ),
  );
} on CredentialException catch (e) {
  // Handle the error
}`}
      />

      <p className="mt-4 mb-3">Handling Response:</p>
      <p className="mb-2">
        Credentials object will have one of the following properties based on the type of credential that is available:
      </p>
      <CodeBlock
        language="dart"
        code={`if (credential.passwordCredential != null) {
  // Handle password credential
  print('Username: \${credential.passwordCredential!.username}');
  print('Password: \${credential.passwordCredential!.password}');
} else if (credential.publicKeyCredential != null) {
  // Handle passkey credential
  print('Passkey ID: \${credential.publicKeyCredential!.id}');
  print('Passkey Raw ID: \${credential.publicKeyCredential!.rawId}');
} else if (credential.googleIdTokenCredential != null) {
  // Handle Google ID token credential
  print('Google ID Token: \${credential.googleIdTokenCredential!.email}');
} else {
  // Handle case where no credentials are available
  print('No credentials available');
}`}
      />

      <h3 className="text-xl font-semibold mt-6 mb-3">iOS</h3>

      <p className="mb-3">Saving Credentials:</p>
      <p className="mb-2">
        Wrap the textfield with of <strong>username</strong> and <strong>password</strong> with <code>AutofillGroup</code> widget:
      </p>
      <CodeBlock
        language="dart"
        code={`AutofillGroup(
  child: Column(
    children: [
    TextFormField(
      autofillHints: const [AutofillHints.username],
      decoration: const InputDecoration(
        labelText: 'Username',
      ),
    ),
    TextFormField(
      autofillHints: const [AutofillHints.password],
      decoration: const InputDecoration(
        labelText: 'Password',
      ),
      obscureText: true,
    ),
    ],
  ),
);`}
      />

      <p className="mt-4 mb-2">
        Now validate the credentials and after action, Native APIs will handle the rest of the things.
      </p>

      <div className="my-4">
        <p className="mb-2 font-medium">iOS Password Autofill:</p>
        <div className="border border-border rounded-lg p-2 inline-block">
          <ImageViewer imageUrls={[getAssetPath("assets/save_password_ios.jpg")]} height="300" />
        </div>
      </div>

      <p className="mt-4 mb-2">
        Retrieving Credentials:
      </p>
      <p className="mb-2">
        It will popup keychain access prompt on <strong>keyboard</strong> when user starts typing in the textfield with autofill hint as <strong>password</strong> and <strong>username</strong>.
      </p>

      <div className="my-4">
        <p className="mb-2 font-medium">iOS Password Autofill on Retrieval:</p>
        <div className="border border-border rounded-lg p-2 inline-block">
          <ImageViewer imageUrls={[getAssetPath("assets/get_password_ios.jpg")]} height="300" />
        </div>
      </div>

      <h2 className="text-2xl font-semibold mt-8 mb-4">Google Sign-In (Android &amp; Web)</h2>

      <p className="mb-2">
        Follow these steps to set up Google Sign-In for your application:
      </p>

      <h3 className="text-xl font-semibold mt-6 mb-3">Setup Google Cloud Console</h3>
      <ol className="list-decimal pl-6 mb-6 space-y-3">
        <li>
          <strong>Access Google Cloud Console</strong>
          <p>Visit the <a href="https://console.cloud.google.com/" className="text-primary hover:underline">Google Cloud Console</a></p>
        </li>
        <li>
          <strong>Create or Select a Project</strong>
          <p>Create a new project or select an existing one</p>
        </li>
        <li>
          <strong>Configure OAuth Consent Screen</strong>
          <p>In the left sidebar, navigate to "APIs & Services" and then "OAuth consent screen"</p>
          <p>Choose the user type (External or Internal)</p>
          <p>Fill in the required information and save</p>
        </li>
        <li>
          <strong>Create Credentials</strong>
          <p>In the left sidebar, go to "APIs & Services" and then "Credentials"</p>
          <p>Click the "Create Credentials" button and select "OAuth client ID"</p>
        </li>
        <li>
          <strong>Set Application Type</strong>
          <p>For Android apps, choose "Android" as the Application Type</p>
        </li>
        <li>
          <strong>Configure Android App</strong>
          <p>Enter your app's package name</p>
          <p>Obtain the SHA-1 certificate fingerprint:</p>
          <CodeBlock
            language="sh"
            code={`cd android && ./gradlew signingReport`}
          />
          <p>or use <code>keytool</code> command:</p>
          <CodeBlock
            language="sh"
            code={`keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`}
          />
          <p>Add the SHA-1 fingerprint to the Google Cloud Console</p>
        </li>
        <li>
          <strong>Create Web Application Credentials</strong>
          <p>Go back to the Credentials page</p>
          <p>Click "Create Credentials" and then "OAuth client ID" again</p>
          <p>Select "Web application" as the Application Type</p>
          <p>
            If you're targeting the <strong>Web</strong> platform, add every origin you'll run the app from under
            "Authorized JavaScript Origins" (e.g. <code>http://localhost:5173</code> for local development,{' '}
            <code>https://yourdomain.com</code> for production). Google Identity Services validates the calling
            origin against this list, so requests fail with a <code>400</code> error if it's missing. Android-only
            projects can leave this blank for now.
          </p>
          <p>Click "Create"</p>
        </li>
      </ol>

      <div className="my-4">
        <p className="mb-2 font-medium">Google Cloud Console:</p>
        <div className="border border-border rounded-lg p-2 inline-block">
          <ImageViewer imageUrls={[getAssetPath("assets/0AuthConsent.jpg")]} height="300" />
        </div>
      </div>

      <ol className="list-decimal pl-6 mb-6 space-y-3" start={8}>
        <li>
          <strong>Obtain Client ID</strong>
          <p>After creation, copy the "Client ID" for the web application.</p>
        </li>
        <li>
          <strong>Set Client ID in Credential Manager</strong>
          <CodeBlock
            language="dart"
            code={`await credentialManager.init(
  googleClientId: '<your-web-client-id>',
);`}
          />
        </li>
      </ol>

      <Callout variant="warning">
        <p>
          <strong>Web only:</strong> add the plugin's script bundle to <code>web/index.html</code> before your
          Flutter app boots, and provide <code>googleClientId</code> when calling <code>init</code>. It powers
          passkeys, password credentials, and Google Sign-In (via Google Identity Services, which uses FedCM under
          the hood) — it is <strong>not</strong> bundled automatically.
        </p>
        <CodeBlock
          language="plaintext"
          code={`<!-- web/index.html, inside <body>, before flutter_bootstrap.js -->
<script src="assets/packages/credential_manager_web/web/passkey_authenticator.js"></script>`}
        />
      </Callout>

      <h3 className="text-xl font-semibold mt-6 mb-3">Sign-In with Google</h3>
      <p className="mb-2">
        Sign up using Google account and then you will be able to see the saved credentials in the app:
      </p>
      <CodeBlock
        language="dart"
        code={`try {
  final GoogleIdTokenCredential credential = await credentialManager.saveGoogleCredential(
    useButtonFlow: false,
    // Optional: supply your own nonce (e.g. a value your backend issued) for
    // replay protection. If omitted, a securely-generated random nonce is
    // used instead - on Android via GetGoogleIdOption/GetSignInWithGoogleOption,
    // on Web via Google Identity Services.
    nonce: null,
  );

} on CredentialException catch (e) {
  // Handle the error
  print('Error saving Google credential: \${e.message}');
}`}
      />

      <p className="mt-4 mb-2">
        <a href="https://pub.dev/documentation/credential_manager/latest/credential_manager/GoogleIdTokenCredential-class.html" className="text-primary hover:underline">GoogleIdTokenCredential</a> object will have the following properties:
      </p>
      <CodeBlock
        language="dart"
        code={`print('Google ID Token: \${credential.email}');`}
      />

      <Callout variant="info">
        <p>
          <strong>Note:</strong> <code>useButtonFlow</code> is <code>true</code> for traditional Google sign in alert dialog flow and <code>false</code> for new Google one tap sign in flow with Credential Manager UI. On Web, this maps to a rendered Google Sign-In button click (<code>true</code>) versus a One Tap prompt (<code>false</code>).
        </p>
      </Callout>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 my-6">
        <div>
          <p className="font-medium mb-2">With using <code>useButtonFlow</code>:</p>
          <div className="border border-border rounded-lg p-2">
            <ImageViewer imageUrls={["https://developer.android.com/static/identity/sign-in/images/add-siwg-animated-2.gif"]} height="300" />

          </div>
        </div>
        <div>
          <p className="font-medium mb-2">Without using <code>useButtonFlow</code>:</p>
          <div className="border border-border rounded-lg p-2">
            <ImageViewer imageUrls={["https://i.ibb.co/KNkgtdV/IMG-20240128-164347.jpg"]} height="300" />

          </div>
        </div>
      </div>

      <h3 className="text-xl font-semibold mt-6 mb-3">Getting Google Sign-In Account</h3>
      <CodeBlock
        language="dart"
        code={`try {
  Credentials credential = await credentialManager.getCredentials(
    fetchOptions: FetchOptionsAndroid(
      googleCredential: true
    ),
  );
  //check if credential is not null
  if (credential.googleIdTokenCredential != null) {
    print('Google Email: \${credential.googleIdTokenCredential!.email}');
  }
} on CredentialException catch (e) {
  // Handle the error
  print('Error getting Google credential: \${e.message}');
}`}
      />

      <h2 className="text-2xl font-semibold mt-8 mb-4">Passkey</h2>

      <p className="mb-4">
        For iOS, we have nothing extra to do apart from hosting Apple Site Association File on your server, which is also required for this plugin to work in <strong>iOS</strong>.
      </p>

      <p className="mb-4">
        PassKey support is for <strong>Android 14+</strong> and <strong>iOS 16+</strong> and above. Other platforms are not supported yet and the SDK will throw an error if you try to use it on those platforms.
      </p>

      <h3 className="text-xl font-semibold mt-6 mb-3">Passkey Setup for Android</h3>
      <ol className="list-decimal pl-6 mb-6 space-y-3">
        <li>
          <strong>Create a Digital Asset Links JSON file (assetlinks.json):</strong>
          <p>Open a text editor and create a new file named <code>assetlinks.json</code>.</p>
          <p>Paste the following content into the file, replacing the placeholders with your specific information:</p>
          <CodeBlock
            language="json"
            code={`[
  {
    "relation": [
      "delegate_permission/common.handle_all_urls",
      "delegate_permission/common.get_login_creds"
    ],
    "target": {
      "namespace": "android_app",
      "package_name": "com.example.android",
      "sha256_cert_fingerprints": [
        "SHA_HEX_VALUE"
      ]
    }
  }
]`}
          />
        </li>
        <li>
          <strong>Host the Digital Asset Links JSON file:</strong>
          <p>Place the file at the following location on your sign-in domain:</p>
          <p><code>https://domain[:optional_port]/.well-known/assetlinks.json</code></p>
        </li>
        <li>
          <strong>Configure your host:</strong>
          <p>Ensure that your host permits Google to retrieve your Digital Asset Link file.</p>
          <p>If you have a <code>robots.txt</code> file, it must allow the Googlebot agent to retrieve <code>/.well-known/assetlinks.json</code>.</p>
          <p>Most sites can use the following configuration:</p>
          <CodeBlock
            language="text"
            code={`User-agent: *
Allow: /.well-known/`}
          />
        </li>
      </ol>

      <h3 className="text-xl font-semibold mt-6 mb-3">Create Passkey Credentials</h3>
      <p className="mb-2">
        <a href="https://pub.dev/documentation/credential_manager/latest/credential_manager/CredentialCreationOptions-class.html" className="text-primary hover:underline">CredentialCreationOptions</a> is a class that is used to create passkey credentials. It has many optional parameters to customize the passkey creation process depending on your requirement and platform support.
      </p>
      <p className="mb-2">
        Here is an example of how to create passkey credentials with default options:
      </p>

      <CodeBlock
        language="dart"
        code={`final credentialCreationOptions = {
  "challenge": "HjBbH__fbLuzy95AGR31yEARA0EMtKlY0NrV5oy3NQw",
  "rp": {"name": "CredMan App Test", "id": rpId},
  "user": {
    "id": EncryptData.getEncodedUserId(),
    "name": username,
    "displayName": username,
  },
  "excludeCredentials": [
    {"id": "ghi789", "type": "public-key"},
    {"id": "jkl012", "type": "public-key"}
  ],
};
//add platform specific options

if (Platform.isAndroid) {
  credentialCreationOptions.addAll({
    "pubKeyCredParams": [
      {"type": "public-key", "alg": -7},
      {"type": "public-key", "alg": -257}
    ],
    "timeout": 1800000,
    "attestation": "none",
    "authenticatorSelection": {
      "authenticatorAttachment": "platform",
      "residentKey": "required",
      //required for android
      "userVerification": "required"
    }
  });
}`}
      />

      <p className="mt-4 mb-2">
        Call <code>savePasskeyCredentials</code> method of <strong>CredentialManager</strong> object with <code>credentialCreationOptions</code> as parameter:
      </p>
      <CodeBlock
        language="dart"
        code={`final PublicKeyCredential credential = await credentialManager.savePasskeyCredentials(
  request: CredentialCreationOptions.fromJson(credentialCreationOptions),
);`}
      />

      <p className="mt-4 mb-2">
        <a href="https://pub.dev/documentation/credential_manager/latest/credential_manager/PublicKeyCredential-class.html" className="text-primary hover:underline">PublicKeyCredential</a> object will have the following properties:
      </p>
      <CodeBlock
        language="dart"
        code={`print('Passkey ID: \${credential.id}');
print('Passkey Raw ID: \${credential.rawId}');`}
      />

      <div className="my-4">
        <div className="border border-border rounded-lg p-2 inline-block">
          <ImageViewer imageUrls={["https://i.ibb.co/XCLvkB3/Whats-App-Image-2024-06-02-at-21-46-17.jpg"]} height="300" />

        </div>
      </div>

      <h3 className="text-xl font-semibold mt-6 mb-3">Get Passkey Credentials</h3>
      <p className="mb-2">
        Call <code>getCredentials</code> method of <strong>CredentialManager</strong> object with <code>fetchOptions</code> parameter set to <code>FetchOptionsAndroid(passKey: true)</code> for Android. For iOS it will automatically fetch the passkey credentials without <code>fetchOptions</code> parameter. It also requires payload data for getting passkey credentials using <code>CredentialLoginOptions</code> which is passed as the <code>passKeyOption</code> parameter.
      </p>

      <Callout variant="info">
        <p>
          <strong>Note:</strong> <code>CredentialLoginOptions</code> is an optional parameter for Android if you don't want to fetch passkey credentials. But if you want to fetch passkey credentials, then you have to provide <code>CredentialLoginOptions</code> as a parameter otherwise it will throw an error on both platforms.
        </p>
      </Callout>

      <p className="mb-2">
        Here is an example of how to get passkey credentials:
      </p>

      <CodeBlock
        language="dart"
        code={`var passKeyLoginOption = CredentialLoginOptions(
  challenge: "HjBbH__fbLuzy95AGR31yEARA0EMtKlY0NrV5oy3NQw",
  rpId: rpId,
  userVerification: "required",
  //only for ios, true only when we want to show the passkey popup on keyboard otherwise false
  conditionalUI: false,
);`}
      />

      <Callout variant="info">
        <p>
          <strong>Note:</strong> <code>rpId</code> is the relying party ID which is your domain name. <code>challenge</code> is a challenge string that the authenticator must complete and it should be base64url encoded string. <code>userVerification</code> is an optional parameter in <strong>iOS</strong> and <strong>Android</strong> (defaults to <code>required</code> if not provided). <code>conditionalUI</code> is only for <strong>iOS</strong> and defaults to <code>false</code> if not provided, which gives a hint passkey popup on keyboard.
        </p>
      </Callout>

      <p className="mb-2">
        Read more about <a href="https://pub.dev/documentation/credential_manager/latest/credential_manager/CredentialLoginOptions-class.html" className="text-primary hover:underline">CredentialLoginOptions</a> for more details.
      </p>

      <p className="mt-4 mb-2">
        Now call <code>getCredentials</code> method with <code>passKeyLoginOption</code> as parameter:
      </p>

      <CodeBlock
        language="dart"
        code={`try {
  Credentials credential = await credentialManager.getCredentials(
    passKeyOption: passKeyLoginOption,
    fetchOptions: FetchOptionsAndroid(
      passKey: true
    ),
  );
  //handle response
  if(credential.publicKeyCredential != null){
    print('Passkey ID: \${credential.publicKeyCredential!.id}');
    print('Passkey Raw ID: \${credential.publicKeyCredential!.rawId}');
  }
} on CredentialException catch (e) {
  // Handle the error
  print('Error getting passkey credential: \${e.message}');
}`}
      />

      <h3 className="text-xl font-semibold mt-6 mb-3">Restrict Which Passkey Is Offered</h3>
      <p className="mb-2">
        By default the OS lists every passkey registered for your relying party. If your backend already knows which
        passkey belongs to the account, pass it through <code>allowCredentials</code> so only that one is offered:
      </p>
      <CodeBlock
        language="dart"
        code={`final passKeyLoginOption = CredentialLoginOptions(
  challenge: '<challenge>',
  rpId: '<rpId>',
  userVerification: 'required',
  allowCredentials: [
    AllowCredential(
      id: '<base64url-credential-id>',
      type: 'public-key',
      transports: ['internal', 'hybrid'],
    ),
  ],
);`}
      />
      <Callout variant="info">
        <code>id</code> must be Base64URL-encoded, as defined by the WebAuthn spec. Entries without a string{' '}
        <code>id</code> are ignored when options are parsed from JSON.
      </Callout>

      <h3 className="text-xl font-semibold mt-6 mb-3">Prepare Credentials (Android 14+)</h3>
      <p className="mb-2">
        <code>prepareCredentials</code> prefetches a matching credential request so the next{' '}
        <code>getCredentials</code> call with the same options can resolve faster. If the prefetched data can no
        longer be used, the plugin falls back to a normal request. On unsupported platforms it returns{' '}
        <code>false</code> and nothing changes.
      </p>
      <CodeBlock
        language="dart"
        code={`// Call early, e.g. when the login screen opens
final prepared = await credentialManager.prepareCredentials(
  passKeyOption: passKeyLoginOption,
  fetchOptions: FetchOptionsAndroid(passKey: true),
);

// Later, with matching options, e.g. on button tap
final credential = await credentialManager.getCredentials(
  passKeyOption: passKeyLoginOption,
  fetchOptions: FetchOptionsAndroid(passKey: true),
);`}
      />

      <h2 className="text-2xl font-semibold mt-8 mb-4">Logout</h2>
      <p className="mb-2">
        It works only on Android and it will clear all the saved credentials from session:
      </p>
      <CodeBlock
        language="dart"
        code={`await credentialManager.logout();`}
      />
      <p className="mb-2">
        More about <a href="https://pub.dev/documentation/credential_manager/latest/credential_manager/CredentialManager/logout.html" className="text-primary hover:underline">logout</a> method.
      </p>

      <h2 className="text-2xl font-semibold mt-8 mb-4">Error Handling</h2>
      <p className="mb-4">
        Handle common errors when working with the Credential Manager:
      </p>

      <Callout variant="warning">
        <p>New Android-focused error codes:</p>
        <ul className="list-disc space-y-1 pl-5">
          <li><code>207</code>: No Google account is present on the device. The plugin automatically opens the “Add account” settings screen so users can add one.</li>
          <li><code>209</code>: Google Play Services is not available, so Google Sign-In and credential fetching are skipped.</li>
        </ul>
        <p>Watch for these codes in <code>CredentialException</code> when calling <code>saveGoogleCredential</code> or <code>getCredentials</code> with <code>googleCredential: true</code>.</p>
      </Callout>

      <CodeBlock
        language="dart"
        code={`try {
  final result = await credentialManager.getCredentials(
    fetchOptions: FetchOptionsAndroid(
      passwordCredential: true,
      googleCredential: true,
      passKey: true,
    ),
  );
  // Process result
} on CredentialException catch (e) {
  if (e.code == 201) {
    print('User cancelled the operation');
  } else {
    print('Credential request failed (\${e.code}): \${e.message}');
  }
} catch (e) {
  print('Unexpected error: \${e}');
}`}
      />

      <h2 className="text-2xl font-semibold mt-8 mb-4">Platform Support</h2>
      <ul className="list-disc pl-6 mb-6 space-y-2">
        <li><strong>Android</strong>: Full support for password credentials, Google Sign-In, and passkeys (Android 14+)</li>
        <li><strong>iOS</strong>: Support for password credentials and passkeys (iOS 16+)</li>
        <li><strong>Web</strong>: Support for passkeys (WebAuthn), password credentials (Credential Management API), and Google Sign-In (Google Identity Services + FedCM) on Chromium-based browsers</li>
      </ul>

      <Callout variant="info" title="Note">
        
        <p>
          Feature availability varies by platform. Implement appropriate fallbacks for unsupported features.
        </p>
      </Callout>
    </div>
  );
};

export default UsagePage;
