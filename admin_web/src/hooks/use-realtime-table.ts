'use client';

import { useEffect, useRef, useState } from 'react';
import { createClient } from '@/lib/supabase/client';

export type RealtimeStatus = 'connecting' | 'live' | 'polling' | 'offline';

export interface RealtimeChange<T> {
  eventType: 'INSERT' | 'UPDATE' | 'DELETE';
  new: T;
  old: Partial<T>;
  commit_timestamp?: string;
  errors: unknown;
  schema: string;
  table: string;
}

interface UseRealtimeTableOptions<T> {
  table: string;
  event?: '*' | 'INSERT' | 'UPDATE' | 'DELETE';
  enabled?: boolean;
  pollMs?: number;
  onPayload: (payload: RealtimeChange<T>) => void;
  onPoll?: () => void;
}

/**
 * Subscribes to Postgres Changes for a table and keeps a polling fallback so
 * operators never stare at stale data when Realtime is unavailable (or when the
 * table has not been added to the `supabase_realtime` publication).
 */
export function useRealtimeTable<T>({
  table,
  event = '*',
  enabled = true,
  pollMs = 20_000,
  onPayload,
  onPoll,
}: UseRealtimeTableOptions<T>): RealtimeStatus {
  const [status, setStatus] = useState<RealtimeStatus>('connecting');

  const payloadRef = useRef(onPayload);
  const pollRef = useRef(onPoll);

  useEffect(() => {
    payloadRef.current = onPayload;
    pollRef.current = onPoll;
  }, [onPayload, onPoll]);

  useEffect(() => {
    if (!enabled) {
      setStatus('offline');
      return;
    }

    let cancelled = false;
    let channel: ReturnType<ReturnType<typeof createClient>['channel']> | null =
      null;

    try {
      const supabase = createClient();
      channel = supabase
        .channel(`fahh-admin:${table}:${Math.random().toString(36).slice(2)}`)
        .on('postgres_changes', { event, schema: 'public', table }, (payload: unknown) => {
          if (!cancelled) {
            payloadRef.current(payload as RealtimeChange<T>);
          }
        })
        .subscribe((state: string) => {
          if (cancelled) return;
          if (state === 'SUBSCRIBED') setStatus('live');
          else if (state === 'CHANNEL_ERROR' || state === 'TIMED_OUT')
            setStatus('polling');
          else if (state === 'CLOSED') setStatus('offline');
          else setStatus('connecting');
        });
    } catch {
      setStatus('polling');
    }

    const interval = setInterval(() => {
      if (!cancelled) pollRef.current?.();
    }, pollMs);

    return () => {
      cancelled = true;
      clearInterval(interval);
      if (channel) {
        try {
          createClient().removeChannel(channel);
        } catch {
          // Ignore teardown failures during navigation.
        }
      }
    };
  }, [table, event, enabled, pollMs]);

  return status;
}
