'use client';

import { createBrowserClient } from '@supabase/ssr';
import { getSupabaseEnv } from './env';

let client: ReturnType<typeof createBrowserClient> | null = null;

/**
 * Browser Supabase client. Used for the email-OTP handshake and for Realtime
 * subscriptions; it carries the ADMIN session cookies written by @supabase/ssr.
 */
export function createClient() {
  if (client) return client;
  const { url, publishableKey } = getSupabaseEnv();
  client = createBrowserClient(url, publishableKey);
  return client;
}
