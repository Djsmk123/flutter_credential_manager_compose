import type { ReactNode } from 'react';

interface PageHeaderProps {
  eyebrow?: string;
  title: string;
  description?: ReactNode;
}

/** Consistent page title block (eyebrow label, title, lead paragraph) for every docs page. */
const PageHeader = ({ eyebrow, title, description }: PageHeaderProps) => (
  <header className="mb-10 border-b border-border/70 pb-8">
    {eyebrow && (
      <p className="mb-2 text-xs font-semibold uppercase tracking-widest text-primary">{eyebrow}</p>
    )}
    <h1 className="!mb-3 !text-3xl md:!text-4xl">{title}</h1>
    {description && <p className="!mt-0 max-w-2xl text-lg text-muted-foreground">{description}</p>}
  </header>
);

export default PageHeader;
