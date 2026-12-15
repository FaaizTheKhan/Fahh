import 'server-only';

import { createClient as createSupabaseClient } from '@supabase/supabase-js';
import { getSupabaseEnv, getSupabaseSecret } from './env';

/**
 * Service-role client. Bypasses RLS and must only be called from Server
 * Components / Server Actions *after* `requireAdmin()` has succeeded.
 * Never import this module from a Client Component.
 */
export function createAdminClient() {
  const { url } = getSupabaseEnv();
  const secret = getSupabaseSecret();

  return createSupabaseClient(url, secret, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
      detectSessionInUrl: false,
    },
    global: {
      headers: { 'x-fahh-admin-client': 'control-tower' },
    },
  });
}
