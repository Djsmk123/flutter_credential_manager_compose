import Callout from '@/components/Callout';
import PageHeader from '@/components/PageHeader';
import { packageVersions } from '@/lib/package-info';

const methods: { name: string; platforms: string; description: string }[] = [
  { name: 'init()', platforms: 'All', description: 'Initializes the plugin. Takes preferImmediatelyAvailableCredentials and an optional googleClientId (required for Google Sign-In).' },
  { name: 'savePasswordCredentials()', platforms: 'Android, Web', description: 'Saves a username/password pair to the platform credential store. Throws CredentialException 103 on iOS, where passwords are handled by AutoFill.' },
  { name: 'savePasskeyCredentials()', platforms: 'All', description: 'Creates a passkey from CredentialCreationOptions and returns a PublicKeyCredential.' },
  { name: 'getCredentials()', platforms: 'All', description: 'Retrieves passkey, password and Google credentials according to passKeyOption and fetchOptions.' },
  { name: 'prepareCredentials()', platforms: 'Android 14+', description: 'Prefetches a matching credential request so the next getCredentials() call resolves faster. Returns false where unsupported.' },
  { name: 'saveGoogleCredential()', platforms: 'Android, Web', description: 'Runs Google Sign-In and returns a GoogleIdTokenCredential. Accepts useButtonFlow and an optional nonce for replay protection.' },
  { name: 'logout()', platforms: 'Android', description: 'Clears the credential state held by the session.' },
];

const models: { name: string; description: React.ReactNode }[] = [
  { name: 'PasswordCredential', description: 'Username and password pair.' },
  { name: 'PublicKeyCredential', description: 'Passkey registration or assertion response returned by the platform.' },
  { name: 'GoogleIdTokenCredential', description: 'Google ID token plus profile information (id, display name, email, picture).' },
  { name: 'CredentialCreationOptions', description: 'Options for creating a passkey (relying party, user, challenge, authenticator selection).' },
  {
    name: 'CredentialLoginOptions',
    description: (
      <>
        Options for passkey authentication. Accepts an optional <code>allowCredentials</code> list of{' '}
        <code>AllowCredential</code> descriptors (<code>id</code>, <code>type</code>, <code>transports</code>) to
        restrict which passkey the OS offers, instead of every passkey registered for the relying party.
      </>
    ),
  },
  { name: 'FetchOptionsAndroid', description: 'Selects which credential types to request on Android (passkey, password, Google).' },
  { name: 'CredentialException', description: 'Thrown on failure; carries a numeric code, a message and optional details.' },
];

const errorCodes: [string, string][] = [
  ['101–103', 'Initialization failure, plugin exception, not implemented'],
  ['201–209', 'Login cancelled, no credentials, mismatch, failed, blocked, fetch options disabled, no Google account, missing requestJson, Play Services unavailable'],
  ['301–302', 'Save cancelled, create credentials failed'],
  ['401–402', 'Encryption or decryption failed'],
  ['501–505', 'Invalid Google token, invalid request, Google client not initialized, operation failed, decode error'],
  ['601–603', 'Passkey cancelled, creation failed, fetch failed'],
];

const th = 'bg-muted/50 px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground';
const td = '[overflow-wrap:anywhere] border-t border-border px-4 py-3 align-top text-sm';

const ApiReferencePage = () => {
  return (
    <div>
      <PageHeader
        eyebrow="Reference"
        title="API Reference"
        description={
          <>
            Public surface of the <code>credential_manager</code> package. For generated, per-member documentation see{' '}
            <a
              href="https://pub.dev/documentation/credential_manager/latest/credential_manager/credential_manager-library.html"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary underline"
            >
              pub.dev
            </a>
            .
          </>
        }
      />

      <h2 className="!mt-0">CredentialManager</h2>
      <p>The main entry point. Construct it once and call <code>init()</code> before anything else.</p>
      <div className="my-6 overflow-x-auto rounded-xl border border-border">
        <table className="w-full table-fixed border-collapse sm:table-auto">
          <thead>
            <tr>
              <th className={th}>Method</th>
              <th className={th}>Platforms</th>
              <th className={th}>Description</th>
            </tr>
          </thead>
          <tbody>
            {methods.map((m) => (
              <tr key={m.name}>
                <td className={`${td} break-words font-mono text-[13px] font-semibold sm:whitespace-nowrap`}>{m.name}</td>
                <td className={`${td} text-muted-foreground`}>{m.platforms}</td>
                <td className={td}>{m.description}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <h2>Models and options</h2>
      <div className="my-6 grid gap-3 md:grid-cols-2">
        {models.map((m) => (
          <div key={m.name} id={m.name.toLowerCase()} className="rounded-xl border border-border bg-card p-4">
            <h3 className="!mb-1 !mt-0 font-mono !text-base">{m.name}</h3>
            <p className="!mt-0 text-sm text-muted-foreground">{m.description}</p>
          </div>
        ))}
      </div>

      <h2>CredentialException codes</h2>
      <div className="my-6 overflow-x-auto rounded-xl border border-border">
        <table className="w-full table-fixed border-collapse sm:table-auto">
          <thead>
            <tr>
              <th className={th}>Codes</th>
              <th className={th}>Meaning</th>
            </tr>
          </thead>
          <tbody>
            {errorCodes.map(([code, text]) => (
              <tr key={code}>
                <td className={`${td} whitespace-nowrap font-mono font-semibold`}>{code}</td>
                <td className={td}>{text}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <h2>Packages</h2>
      <p>The plugin is federated; you only depend on the umbrella package.</p>
      <div className="my-6 overflow-x-auto rounded-xl border border-border">
        <table className="w-full table-fixed border-collapse sm:table-auto">
          <thead>
            <tr>
              <th className={th}>Package</th>
              <th className={th}>Version</th>
              <th className={th}>Role</th>
            </tr>
          </thead>
          <tbody>
            {packageVersions.map((p) => (
              <tr key={p.name}>
                <td className={`${td} font-mono`}>
                  <a href={`https://pub.dev/packages/${p.name}`} target="_blank" rel="noopener noreferrer" className="text-primary hover:underline">
                    {p.name}
                  </a>
                </td>
                <td className={`${td} font-mono`}>{p.version}</td>
                <td className={`${td} text-muted-foreground`}>{p.role}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <h2>Platform background</h2>
      <ul className="list-disc space-y-2 pl-6">
        <li>
          <strong>Android</strong> — <a href="https://developer.android.com/identity/sign-in/credential-manager" target="_blank" rel="noopener noreferrer" className="text-primary underline">Jetpack Credential Manager</a>{' '}
          unifies passwords, passkeys and Sign in with Google in one API.
        </li>
        <li>
          <strong>iOS</strong> — <a href="https://developer.apple.com/documentation/security/keychain_services" target="_blank" rel="noopener noreferrer" className="text-primary underline">Keychain</a>,
          Password AutoFill and{' '}
          <a href="https://developer.apple.com/documentation/authenticationservices/asauthorizationcontroller" target="_blank" rel="noopener noreferrer" className="text-primary underline">ASAuthorizationController</a>{' '}
          for passkeys (iOS 16+).
        </li>
        <li>
          <strong>Web</strong> — WebAuthn, the Credential Management API and Google Identity Services / FedCM on
          Chromium-based browsers.
        </li>
      </ul>

      <Callout variant="tip" title="Verify against source">
        Signatures above are taken from the package source on <code>main</code>. If pub.dev and this page ever
        disagree, the pub.dev API docs for your installed version win.
      </Callout>
    </div>
  );
};

export default ApiReferencePage;
