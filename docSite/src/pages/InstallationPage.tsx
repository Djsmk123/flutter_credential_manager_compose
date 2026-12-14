import { Link } from 'react-router-dom';
import CodeBlock from '@/components/CodeBlock';
import Callout from '@/components/Callout';
import PageHeader from '@/components/PageHeader';

const InstallationPage = () => {
  return (
    <div className="animate-fade-in">
      <PageHeader
        eyebrow="Getting Started"
        title="Installation"
        description="Add credential_manager to your Flutter project. Android, iOS and Web implementations are included automatically."
      />

      <h2 className="!mt-0">1. Add the dependency</h2>
      <p>
        Run the command below, or add the dependency to your <code>pubspec.yaml</code> by hand:
      </p>
      <CodeBlock language="bash" code="flutter pub add credential_manager" />
      <CodeBlock
        language="yaml"
        code={`dependencies:
  credential_manager: ^5.1.0`}
      />

      <h2>2. Sync your project</h2>
      <CodeBlock language="bash" code="flutter pub get" />

      <Callout variant="warning" title="Targeting Web?">
        Android and iOS work out of the box, but Web requires one extra step: adding a <code>&lt;script&gt;</code> tag
        to <code>web/index.html</code>. See{' '}
        <Link to="/configuration">Web Configuration</Link>.
      </Callout>

      <Callout variant="info" title="Next steps">
        Continue to <Link to="/configuration">Configuration</Link> to set up Digital Asset Links, Associated Domains
        and Google Sign-In for your app.
      </Callout>
    </div>
  );
};

export default InstallationPage;
