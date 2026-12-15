import type { ButtonHTMLAttributes, ReactNode } from 'react';
import { cn } from '@/lib/utils';
import { Icon, type IconName } from '@/components/ui/icon';

/* -------------------------------------------------------------------------- */
/* Button                                                                     */
/* -------------------------------------------------------------------------- */

type ButtonVariant = 'primary' | 'secondary' | 'danger' | 'ghost';

export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant;
  size?: 'sm' | 'md';
  loading?: boolean;
  icon?: IconName;
  iconRight?: IconName;
}

const variantClass: Record<ButtonVariant, string> = {
  primary: 'btn-primary',
  secondary: 'btn-secondary',
  danger: 'btn-danger',
  ghost: 'btn-ghost',
};

export function Button({
  variant = 'secondary',
  size = 'md',
  loading = false,
  icon,
  iconRight,
  className,
  children,
  disabled,
  ...props
}: ButtonProps) {
  return (
    <button
      type="button"
      className={cn(
        variantClass[variant],
        size === 'sm' && 'btn-sm',
        className,
      )}
      disabled={disabled || loading}
      aria-busy={loading || undefined}
      {...props}
    >
      {loading ? (
        <span
          className="h-3.5 w-3.5 animate-spin rounded-full border-2 border-current border-t-transparent"
          aria-hidden="true"
        />
      ) : icon ? (
        <Icon name={icon} size={size === 'sm' ? 14 : 16} />
      ) : null}
      {children}
      {iconRight && !loading ? (
        <Icon name={iconRight} size={size === 'sm' ? 14 : 16} />
      ) : null}
    </button>
  );
}

/* -------------------------------------------------------------------------- */
/* Status pill                                                                */
/* -------------------------------------------------------------------------- */

export function StatusPill({
  label,
  className,
  dot,
  pulse = false,
  size = 'md',
}: {
  label: string;
  className?: string;
  dot?: string;
  pulse?: boolean;
  size?: 'sm' | 'md';
}) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 whitespace-nowrap rounded-full border font-semibold',
        size === 'sm' ? 'px-2 py-0.5 text-[10px]' : 'px-2.5 py-1 text-[11px]',
        className,
      )}
    >
      {dot ? (
        <span className="relative flex h-1.5 w-1.5">
          {pulse ? (
            <span
              className={cn(
                'absolute inline-flex h-full w-full animate-ping rounded-full opacity-70',
                dot,
              )}
            />
          ) : null}
          <span className={cn('relative inline-flex h-1.5 w-1.5 rounded-full', dot)} />
        </span>
      ) : null}
      {label}
    </span>
  );
}

/* -------------------------------------------------------------------------- */
/* Stat card                                                                  */
/* -------------------------------------------------------------------------- */

type StatTone = 'gold' | 'green' | 'red' | 'blue' | 'neutral';

const statTone: Record<StatTone, string> = {
  gold: 'text-gold bg-gold/10 border-gold/20',
  green: 'text-signal-green bg-signal-green/10 border-signal-green/20',
  red: 'text-signal-red bg-signal-red/10 border-signal-red/20',
  blue: 'text-signal-blue bg-signal-blue/10 border-signal-blue/20',
  neutral: 'text-obsidian-soft bg-white/[0.05] border-white/10',
};

export function StatCard({
  label,
  value,
  hint,
  icon,
  tone = 'neutral',
  footer,
}: {
  label: string;
  value: ReactNode;
  hint?: ReactNode;
  icon: IconName;
  tone?: StatTone;
  footer?: ReactNode;
}) {
  return (
    <div className="panel group relative overflow-hidden p-5">
      <div className="pointer-events-none absolute inset-x-0 top-0 h-px bg-gradient-to-r from-transparent via-white/15 to-transparent" />
      <div className="flex items-start justify-between gap-3">
        <div>
          <p className="eyebrow">{label}</p>
          <p className="mt-2 font-mono text-2xl font-bold tabular text-obsidian-soft">
            {value}
          </p>
        </div>
        <span
          className={cn(
            'flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border transition-transform duration-300 group-hover:scale-105',
            statTone[tone],
          )}
        >
          <Icon name={icon} size={18} />
        </span>
      </div>
      {hint ? (
        <p className="mt-2 text-xs leading-relaxed text-obsidian-muted">{hint}</p>
      ) : null}
      {footer ? <div className="mt-3">{footer}</div> : null}
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/* Empty / notice states                                                      */
/* -------------------------------------------------------------------------- */

export function EmptyState({
  icon = 'package',
  title,
  description,
  action,
  compact = false,
}: {
  icon?: IconName;
  title: string;
  description?: string;
  action?: ReactNode;
  compact?: boolean;
}) {
  return (
    <div
      className={cn(
        'flex flex-col items-center justify-center rounded-2xl border border-dashed border-white/10 bg-white/[0.015] text-center',
        compact ? 'px-6 py-8' : 'px-6 py-16',
      )}
    >
      <span className="flex h-12 w-12 items-center justify-center rounded-2xl border border-white/10 bg-obsidian-800 text-obsidian-muted">
        <Icon name={icon} size={22} />
      </span>
      <h3 className="mt-4 text-sm font-bold text-obsidian-soft">{title}</h3>
      {description ? (
        <p className="mt-1.5 max-w-sm text-xs leading-relaxed text-obsidian-muted">
          {description}
        </p>
      ) : null}
      {action ? <div className="mt-5">{action}</div> : null}
    </div>
  );
}

export function DataNotice({
  message,
  tone = 'warning',
  className,
}: {
  message: string;
  tone?: 'warning' | 'error' | 'info';
  className?: string;
}) {
  const styles = {
    warning:
      'border-signal-amber/25 bg-signal-amber/[0.07] text-signal-amber',
    error: 'border-signal-red/25 bg-signal-red/[0.07] text-signal-red',
    info: 'border-signal-blue/25 bg-signal-blue/[0.07] text-signal-blue',
  } as const;

  return (
    <div
      role="status"
      className={cn(
        'flex items-start gap-2.5 rounded-xl border px-4 py-3 text-xs leading-relaxed',
        styles[tone],
        className,
      )}
    >
      <Icon
        name={tone === 'info' ? 'activity' : 'alertTriangle'}
        size={15}
        className="mt-0.5 shrink-0"
      />
      <span>{message}</span>
    </div>
  );
}

/* -------------------------------------------------------------------------- */
/* Misc                                                                       */
/* -------------------------------------------------------------------------- */

export function Avatar({
  name,
  src,
  size = 36,
  className,
}: {
  name: string | null | undefined;
  src?: string | null;
  size?: number;
  className?: string;
}) {
  const label = (name ?? 'FA')
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0])
    .join('')
    .toUpperCase();

  if (src) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img
        src={src}
        alt={name ?? 'Avatar'}
        width={size}
        height={size}
        className={cn(
          'shrink-0 rounded-full border border-white/10 object-cover',
          className,
        )}
      />
    );
  }

  return (
    <span
      className={cn(
        'flex shrink-0 items-center justify-center rounded-full border border-gold/25 bg-gold/10 font-mono font-bold text-gold',
        className,
      )}
      style={{ width: size, height: size, fontSize: Math.max(10, size / 2.8) }}
      aria-hidden="true"
    >
      {label || 'FA'}
    </span>
  );
}

export function SectionHeading({
  eyebrow,
  title,
  description,
  actions,
}: {
  eyebrow?: string;
  title: string;
  description?: string;
  actions?: ReactNode;
}) {
  return (
    <div className="flex flex-wrap items-end justify-between gap-4">
      <div>
        {eyebrow ? <p className="eyebrow">{eyebrow}</p> : null}
        <h2 className="mt-1.5 text-lg font-bold tracking-tight text-obsidian-soft">
          {title}
        </h2>
        {description ? (
          <p className="mt-1 max-w-2xl text-xs leading-relaxed text-obsidian-muted">
            {description}
          </p>
        ) : null}
      </div>
      {actions ? <div className="flex items-center gap-2">{actions}</div> : null}
    </div>
  );
}
