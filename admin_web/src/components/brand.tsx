import { cn } from '@/lib/utils';

export function BrandMark({
  size = 36,
  className,
}: {
  size?: number;
  className?: string;
}) {
  return (
    <span
      className={cn(
        'relative inline-flex shrink-0 items-center justify-center overflow-hidden rounded-xl bg-gold font-black italic tracking-tighter text-obsidian shadow-[0_10px_30px_-12px_rgba(250,204,21,0.8)]',
        className,
      )}
      style={{ width: size, height: size, fontSize: size * 0.58 }}
      aria-hidden="true"
    >
      <span className="relative z-10 leading-none">F</span>
      <span className="absolute -right-2 -top-2 h-4 w-4 rounded-full bg-obsidian/15" />
      <span className="absolute -bottom-3 -left-1 h-4 w-4 rounded-full bg-obsidian/10" />
    </span>
  );
}

export function Wordmark({ compact = false }: { compact?: boolean }) {
  return (
    <span className="flex items-baseline gap-1.5">
      <span className="text-lg font-black italic tracking-tight text-obsidian-soft">
        FAHH
      </span>
      {!compact ? (
        <span className="font-mono text-[9px] font-semibold uppercase tracking-[0.22em] text-gold/80">
          Control Tower
        </span>
      ) : null}
    </span>
  );
}
