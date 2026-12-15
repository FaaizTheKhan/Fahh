'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import { cn } from '@/lib/utils';
import { Icon, type IconName } from '@/components/ui/icon';

type ToastTone = 'success' | 'error' | 'info';

interface ToastInput {
  title: string;
  description?: string;
  tone?: ToastTone;
  durationMs?: number;
}

interface ToastItem extends ToastInput {
  id: number;
}

interface ToastContextValue {
  toast: (input: ToastInput) => void;
}

const ToastContext = createContext<ToastContextValue | null>(null);

const toneStyles: Record<
  ToastTone,
  { wrap: string; icon: IconName; iconWrap: string }
> = {
  success: {
    wrap: 'border-signal-green/30',
    icon: 'checkCircle',
    iconWrap: 'bg-signal-green/10 text-signal-green',
  },
  error: {
    wrap: 'border-signal-red/30',
    icon: 'xCircle',
    iconWrap: 'bg-signal-red/10 text-signal-red',
  },
  info: {
    wrap: 'border-gold/25',
    icon: 'activity',
    iconWrap: 'bg-gold/10 text-gold',
  },
};

export function ToastProvider({ children }: { children: ReactNode }) {
  const [items, setItems] = useState<ToastItem[]>([]);
  const counter = useRef(0);
  const timers = useRef<Map<number, ReturnType<typeof setTimeout>>>(new Map());

  const dismiss = useCallback((id: number) => {
    setItems((current) => current.filter((item) => item.id !== id));
    const timer = timers.current.get(id);
    if (timer) clearTimeout(timer);
    timers.current.delete(id);
  }, []);

  const toast = useCallback(
    (input: ToastInput) => {
      counter.current += 1;
      const id = counter.current;
      setItems((current) => [...current.slice(-3), { ...input, id }]);
      const timer = setTimeout(
        () => dismiss(id),
        input.durationMs ?? (input.tone === 'error' ? 7000 : 4500),
      );
      timers.current.set(id, timer);
    },
    [dismiss],
  );

  useEffect(() => {
    const map = timers.current;
    return () => {
      map.forEach((timer) => clearTimeout(timer));
      map.clear();
    };
  }, []);

  const value = useMemo(() => ({ toast }), [toast]);

  return (
    <ToastContext.Provider value={value}>
      {children}
      <div
        aria-live="polite"
        aria-atomic="false"
        className="pointer-events-none fixed inset-x-4 bottom-4 z-[100] flex flex-col items-end gap-2 sm:inset-x-auto sm:right-6 sm:bottom-6"
      >
        {items.map((item) => {
          const tone = item.tone ?? 'info';
          const styles = toneStyles[tone];
          return (
            <div
              key={item.id}
              role="status"
              className={cn(
                'pointer-events-auto flex w-full max-w-sm items-start gap-3 rounded-xl border bg-obsidian-800/95 p-3.5 shadow-2xl backdrop-blur-md animate-fade-up',
                styles.wrap,
              )}
            >
              <span
                className={cn(
                  'mt-0.5 flex h-7 w-7 shrink-0 items-center justify-center rounded-lg',
                  styles.iconWrap,
                )}
              >
                <Icon name={styles.icon} size={15} />
              </span>
              <div className="min-w-0 flex-1">
                <p className="text-xs font-bold text-obsidian-soft">
                  {item.title}
                </p>
                {item.description ? (
                  <p className="mt-0.5 break-words text-[11px] leading-relaxed text-obsidian-muted">
                    {item.description}
                  </p>
                ) : null}
              </div>
              <button
                type="button"
                onClick={() => dismiss(item.id)}
                className="rounded-md p-1 text-obsidian-muted transition-colors hover:bg-white/10 hover:text-obsidian-soft"
                aria-label="Dismiss notification"
              >
                <Icon name="close" size={13} />
              </button>
            </div>
          );
        })}
      </div>
    </ToastContext.Provider>
  );
}

export function useToast(): ToastContextValue {
  const context = useContext(ToastContext);
  if (!context) {
    throw new Error('useToast must be used inside <ToastProvider>');
  }
  return context;
}
