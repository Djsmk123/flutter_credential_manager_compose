import Callout from '@/components/Callout';
import PageHeader from '@/components/PageHeader';
import React from 'react';

const ReactNativePage = () => {
  return (
    <div>
      <PageHeader eyebrow="Reference" title="React Native" />

      {/* Warning Box */}
      <Callout variant="warning" title="Flutter only">This library is currently only available for Flutter. React Native support is not yet available.</Callout>

      <h2 className="text-xl font-bold mt-8 mb-4 ">React Native Alternatives</h2>

      <p className="mb-6 text-muted-foreground">
        While this specific library doesn't support React Native, there are similar libraries available for React Native that provide credential management functionality:
      </p>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        {/* Android Alternatives */}
        <div className="overflow-hidden rounded-xl border border-border bg-card p-6">
          <h3 className="font-bold text-lg mb-2 ">Android Alternatives</h3>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <a
                href="https://github.com/react-native-google-signin/google-signin"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline font-medium"
              >
                @react-native-google-signin/google-signin
              </a>
              <p className="text-muted-foreground mt-1 text-sm">
                Google Sign-in for React Native
              </p>
            </li>
            <li>
              <a
                href="https://github.com/FormidableLabs/react-native-app-auth"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline font-medium"
              >
                react-native-app-auth
              </a>
              <p className="text-muted-foreground mt-1 text-sm">
                OAuth2 library for React Native
              </p>
            </li>
            <li>
              <a
                href="https://github.com/oblador/react-native-keychain"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline font-medium"
              >
                react-native-keychain
              </a>
              <p className="text-muted-foreground mt-1 text-sm">
                Keychain/Keystore access for React Native
              </p>
            </li>
          </ul>
        </div>

        {/* iOS Alternatives */}
        <div className="overflow-hidden rounded-xl border border-border bg-card p-6">
          <h3 className="font-bold text-lg mb-2 ">iOS Alternatives</h3>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <a
                href="https://github.com/oblador/react-native-keychain"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline font-medium"
              >
                react-native-keychain
              </a>
              <p className="text-muted-foreground mt-1 text-sm">
                Keychain access for React Native
              </p>
            </li>
            <li>
              <a
                href="https://github.com/invertase/react-native-apple-authentication"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline font-medium"
              >
                @invertase/react-native-apple-authentication
              </a>
              <p className="text-muted-foreground mt-1 text-sm">
                Apple authentication for React Native
              </p>
            </li>
          </ul>
        </div>
      </div>

      <h2 className="text-xl font-bold mt-8 mb-4 ">Passkey Support in React Native</h2>

      <p className="mb-4 text-muted-foreground">
        As of now, comprehensive passkey support in React Native is still evolving. Here are some resources to explore:
      </p>

      <ul className="list-disc pl-6 mb-6 space-y-2 text-muted-foreground">
        <li>
          <a
            href="https://github.com/justinsafrit/react-native-passkey"
            target="_blank"
            rel="noopener noreferrer"
            className="text-primary hover:underline font-medium"
          >
            react-native-passkey
          </a>
          <p className="text-muted-foreground mt-1">
            An experimental library for passkey support in React Native
          </p>
        </li>
        <li>
          <a
            href="https://w3c.github.io/webauthn/"
            target="_blank"
            rel="noopener noreferrer"
            className="text-primary hover:underline font-medium"
          >
            Web Authentication API (WebAuthn)
          </a>
          <p className="text-muted-foreground mt-1">
            The underlying standard for passkeys that some React Native libraries implement
          </p>
        </li>
      </ul>

      {/* Info Box */}
      <Callout variant="info">
        Interested in a React Native version of the Credential Manager package? Open a feature request on our{' '}
        <a href="https://github.com/Djsmk123/flutter_credential_manager_compose/issues" target="_blank" rel="noopener noreferrer">GitHub repository</a>.
      </Callout>
    </div>
  );
};

export default ReactNativePage;
