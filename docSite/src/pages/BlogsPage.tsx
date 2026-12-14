import PageHeader from '@/components/PageHeader';
import React from 'react';

const BlogsPage = () => {
  return (
    <div className="">
      <PageHeader eyebrow="Community" title="Blogs" description="Articles and write-ups about the plugin." />

      <div className="mt-8 grid gap-6">
        <div className="card-hover overflow-hidden rounded-xl border border-border bg-card">
          <div className="p-6">
            <h2 className="text-xl font-bold mb-3">
              <a
                href="https://dev.to/djsmk123/unlocking-the-future-passwordless-authenticationpasskey-with-flutter-and-nodejs-1ojh"
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary hover:underline"
              >
                Unlocking the Future: Passwordless Authentication (Passkey) With Flutter and Node.js
              </a>
            </h2>
            <p className="text-muted-foreground mb-4">
              A comprehensive guide on implementing passwordless authentication using passkeys with Flutter and Node.js.
            </p>
            <div className="flex items-center">
              <span className="text-sm text-muted-foreground">By </span>
              <a
                href="https://github.com/djsmk123"
                target="_blank"
                rel="noopener noreferrer"
                className="ml-1 text-sm text-primary hover:underline"
              >
                @djsmk123
              </a>
            </div>
            <a
              href="https://dev.to/djsmk123/unlocking-the-future-passwordless-authenticationpasskey-with-flutter-and-nodejs-1ojh"
              target="_blank"
              rel="noopener noreferrer"
              className="mt-4 inline-block px-4 py-2 bg-primary text-primary-foreground rounded-md hover:bg-primary/90 transition-colors text-sm"
            >
              Read Article
            </a>
          </div>
        </div>
      </div>

      <div className="rounded-xl border border-border bg-muted/40 p-6 mt-8">
        <h2 className="text-lg font-semibold mb-4">Write a Blog About This Package</h2>
        <p className="text-muted-foreground mb-4">
          Did you write a blog about this package? Please let me know, and I'll add it to the list by opening a PR and contacting the project maintainer.
        </p>
        <div className="flex space-x-4">
          <a
            href="https://github.com/Djsmk123/flutter_credential_manager_compose/pulls"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-block px-4 py-2 bg-primary text-primary-foreground rounded-md hover:bg-primary/90 transition-colors text-sm"
          >
            Open a PR
          </a>
          <a
            href="https://github.com/Djsmk123/flutter_credential_manager_compose/issues"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-block px-4 py-2 bg-secondary text-secondary-foreground rounded-md hover:bg-secondary/80 transition-colors text-sm"
          >
            Open an Issue
          </a>
        </div>
      </div>

      <div className="mt-8">
        <h2 className="text-xl font-bold mb-4">Related Resources</h2>
        <ul className="space-y-2">
          <li>
            <a
              href="https://developer.android.com/identity/sign-in/credential-manager"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary hover:underline"
            >
              Android Credential Manager Documentation
            </a>
          </li>
          <li>
            <a
              href="https://developer.apple.com/documentation/security/keychain_services"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary hover:underline"
            >
              iOS Keychain Services Documentation
            </a>
          </li>
          <li>
            <a
              href="https://pub.dev/packages/credential_manager"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary hover:underline"
            >
              Credential Manager Package on pub.dev
            </a>
          </li>
        </ul>
      </div>
    </div>
  );
};

export default BlogsPage;
