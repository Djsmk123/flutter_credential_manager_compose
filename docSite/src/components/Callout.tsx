import type { ReactNode } from 'react';
import { AlertTriangle, Info, Lightbulb } from 'lucide-react';
import { cn } from '@/lib/utils';

type CalloutVariant = 'info' | 'warning' | 'tip';

const variants: Record<CalloutVariant, { icon: typeof Info; box: string; icon_: string }> = {
  info: { icon: Info, box: 'border-sky-500/30 bg-sky-500/5', icon_: 'text-sky-500' },
  warning: { icon: AlertTriangle, box: 'border-amber-500/30 bg-amber-500/5', icon_: 'text-amber-500' },
  tip: { icon: Lightbulb, box: 'border-emerald-500/30 bg-emerald-500/5', icon_: 'text-emerald-500' },
};

interface CalloutProps {
  title?: string;
  variant?: CalloutVariant;
  children: ReactNode;
  className?: string;
}

/** Shared note/warning/tip box so every page uses one consistent admonition style. */
const Callout = ({ title, variant = 'info', children, className }: CalloutProps) => {
  const { icon: Icon, box, icon_ } = variants[variant];
  return (
    <div className={cn('my-6 flex gap-3 rounded-xl border p-4', box, className)}>
      <Icon className={cn('mt-0.5 h-5 w-5 shrink-0', icon_)} />
      <div className="min-w-0 text-sm leading-6 [&_p]:mt-0">
        {title && <p className="mb-1 font-semibold text-foreground">{title}</p>}
        <div className="text-muted-foreground [&_a]:font-medium [&_a]:text-primary [&_a]:underline">{children}</div>
      </div>
    </div>
  );
};

export default Callout;
