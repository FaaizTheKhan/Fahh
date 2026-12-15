'use client';

import { useEffect } from 'react';
import { Button } from '@/components/ui/primitives';

export default function ConsoleError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    console.error('[FAHH admin]', error);
  }, [error]);

  return (
    <div className="flex min-h-[60vh] items-center justify-center">
      <div className="panel w-full max-w-lg p-8 text-center">
        <p className="font-mono text-[10px] uppercase tracking-[0.22em] text-signal-red">
          Control tower fault
        </p>
        <h2 className="mt-2 text-lg font-bold text-obsidian-soft">
          This view could not load
        </h2>
        <p className="mt-2 text-xs leading-relaxed text-obsidian-muted">
          {error.message || 'An unexpected error occurred while querying Supabase.'}
        </p>
        {error.digest ? (
          <p className="mt-2 font-mono text-[10px] text-obsidian-500">
            digest: {error.digest}
          </p>
        ) : null}
        <div className="mt-6 flex justify-center gap-2">
          <Button variant="primary" icon="refresh" onClick={() => reset()}>
            Retry
          </Button>
          <Button
            variant="secondary"
            onClick={() => {
              window.location.href = '/dispatch';
            }}
          >
            Back to dispatch
          </Button>
        </div>
      </div>
    </div>
  );
}
