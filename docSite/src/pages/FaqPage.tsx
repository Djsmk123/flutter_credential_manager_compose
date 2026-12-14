import PageHeader from '@/components/PageHeader';
import { Link } from 'react-router-dom';
import CodeBlock from "@/components/CodeBlock";
const FaqPage = () => {
 


  return (
    <div>
      <PageHeader eyebrow="Reference" title="Frequently Asked Questions" />
      
      <div className="space-y-8 mt-6">
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              What is Credential Manager?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              Credential Manager is a Jetpack API that supports multiple sign-in methods, such as username and password, passkeys, and federated sign-in solutions (such as Sign-in with Google) in a single API, thus simplifying the integration for developers. It unifies the sign-in interface across authentication methods, making it clearer and easier for users to sign into apps, regardless of the method they choose.
            </p>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              What is Keychain?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              Keychain is a secure storage system for sensitive information, such as passwords, certificates, and encryption keys. It provides a centralized place to store and manage this information, ensuring that it is protected from unauthorized access.
            </p>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              What is ASAuthorizationController?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              ASAuthorizationController is a class provided by Apple for handling authentication requests and responses. It supports passkeys in iOS 16 and above.
            </p>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How do I clone the repository?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              You can clone the repository using the following command:
            </p>
            <pre className="overflow-x-auto">
              <CodeBlock
                language="sh"
                code={`git clone https://github.com/Djsmk123/flutter_credential_manager_compose`}
              />
            </pre>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How do I initialize Credential Manager?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              To initialize Credential Manager, create an instance of the <code>CredentialManager</code> object and check if the platform is supported by calling the <code>isSupportedPlatform</code> property. Then, initialize the manager with the required parameters.
            </p>
            <pre className="overflow-x-auto">
              <CodeBlock
                language="dart"
                code={`final credentialManager = CredentialManager();
if (credentialManager.isSupportedPlatform) {
  await credentialManager.init(
    preferImmediatelyAvailableCredentials: true,
  );
}`}
              />
            </pre>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How do I save password-based credentials on Android?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="text-sm text-muted-foreground">
              To save password-based credentials on Android, use the <code>savePasswordCredentials</code> method of the <code>CredentialManager</code> object. Wrap the call in a try-catch block to handle any potential errors.
            </p>
            <pre className="overflow-x-auto">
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
  print('Error saving password credential: \${e.message}');
}`}
              />
            </pre>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How do I handle errors?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              You can handle errors by catching the <code>CredentialException</code> in a try-catch block.
            </p>
            <pre className="overflow-x-auto">
              <CodeBlock
                language="dart"
                code={`try {
  // Your credential manager code here
} on CredentialException catch (e) {
  print('Error: \${e.message}');
  // Handle specific error cases if needed
}`}
              />
            </pre>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How do I logout?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              To logout, call the <code>logout</code> method of the <code>CredentialManager</code> object. This will clear the saved credentials from the session.
            </p>
            <pre className="overflow-x-auto">
              <CodeBlock
                language="dart"
                code={`await credentialManager.logout();`}
              />
            </pre>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              How to contribute?
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              We welcome contributions to improve the functionality and documentation of this package. Please see our <Link to="/contributing" className="text-primary hover:underline">contributing guide</Link> for guidelines on how to submit improvements and bug fixes.
            </p>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              License
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              This project is licensed under the MIT License. See the <a href="https://github.com/Djsmk123/flutter_credential_manager_compose/blob/main/LICENSE" target="_blank" rel="noopener noreferrer" className="text-primary hover:underline">LICENSE</a> file for details.
            </p>
          </div>
        </div>
        
        <div className="overflow-hidden rounded-xl border border-border bg-card  ">
          <div className="bg-muted/40 px-4 py-3 sm:px-6">
            <h3 className="!my-0 text-base font-semibold">
              Contact
            </h3>
          </div>
          <div className="border-t border-border px-4 py-4 sm:px-6">
            <p className="!mt-0 text-sm leading-6 text-muted-foreground">
              For questions or feedback, please contact the project maintainer:
            </p>
            <ul className="list-disc pl-5 mt-2 text-sm leading-6 text-muted-foreground">
              <li>Website: <a href="https://smkwinner.vercel.app" target="_blank" rel="noopener noreferrer" className="text-primary hover:underline">https://smkwinner.vercel.app</a></li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  );
};

export default FaqPage;
