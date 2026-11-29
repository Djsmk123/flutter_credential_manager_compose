
import React from 'react';
import CodeBlock from '@/components/CodeBlock';

const InstallationPage = () => {
  return (
    <div className="animate-fade-in">
      <h1 className="text-3xl font-bold mb-6 text-gray-900 dark:text-white">Installation</h1>

      <div className="my-6 space-y-4">
        <p className="mb-4">Add the dependency to your <code className="px-2 py-1 bg-gray-100 dark:bg-gray-800 rounded text-pink-600 dark:text-pink-400">pubspec.yaml</code> file:</p>
        <CodeBlock 
          language="yaml" 
          code={`dependencies:
  credential_manager: <latest_version>`} 
        />
      </div>

      <div className="my-8 space-y-4">
        <p className="mb-4">Alternatively, you can run the following command:</p>
        <CodeBlock 
          language="bash" 
          code="flutter pub add credential_manager" 
        />
      </div>

      <div className="my-8 space-y-4">
        <p className="mb-4">Sync your project:</p>
        <CodeBlock 
          language="bash" 
          code="flutter pub get" 
        />
      </div>
      
      <div className="my-8 p-4 border-l-4 border-blue-500 bg-blue-50 dark:bg-blue-900/20 dark:border-blue-700 rounded-r-md">
        <h3 className="font-medium text-blue-800 dark:text-blue-300 mb-2">Requirements</h3>
        <p className="text-blue-700 dark:text-blue-200">
          From <code>credential_manager</code> 6.0.0 the plugin calls Jetpack Credential Manager (Android) and AuthenticationServices (iOS) directly from Dart, with no Kotlin or Swift code. This needs Dart <code>3.10</code> / Flutter <code>3.38</code> or newer. Stay on <code>credential_manager: ^5.1.0</code> if you can't upgrade Flutter yet.
        </p>
      </div>

      <div className="my-8 p-4 border-l-4 border-amber-500 bg-amber-50 dark:bg-amber-900/20 dark:border-amber-700 rounded-r-md">
        <h3 className="font-medium text-amber-800 dark:text-amber-300 mb-2">Targeting Web?</h3>
        <p className="text-amber-700 dark:text-amber-200">
          Android and iOS work out of the box, but Web requires one extra step: adding a <code>&lt;script&gt;</code> tag to <code>web/index.html</code>. See the <a href="/configuration" className="font-medium underline hover:text-amber-500 transition-colors">Web Configuration</a> section below.
        </p>
      </div>

      <div className="mt-12 p-4 border-l-4 border-blue-500 bg-blue-50 dark:bg-blue-900/20 dark:border-blue-700 rounded-r-md">
        <h3 className="font-medium text-blue-800 dark:text-blue-300 mb-2">Next Steps</h3>
        <p className="text-blue-700 dark:text-blue-200">After installing the package, check out the <a href="/configuration" className="font-medium underline hover:text-blue-500 transition-colors">Configuration</a> section to properly set up the credential manager.</p>
      </div>
    </div>
  );
};

export default InstallationPage;
