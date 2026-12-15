import 'server-only';

import { cache } from 'react';
import type { User } from '@supabase/supabase-js';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import type { ProfileRow } from '@/lib/types';

export interface AdminSession {
  user: User;
  profile: ProfileRow;
}

/**
 * Resolves the current session and its `public.profiles` row. Returns null when
 * unauthenticated or when no profile exists. Role is always read from the
 * database — never from user-editable metadata.
 *
 * Cached per request so the layout and the page it renders share a single auth
 * round-trip.
 */
export const getSessionProfile = cache(async (): Promise<AdminSession | null> => {
  try {
    const supabase = await createClient();

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) return null;

    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .maybeSingle();

    if (profileError || !profile) return null;

    return { user, profile: profile as ProfileRow };
  } catch {
    // Missing env / unreachable Supabase: fail closed. The login page renders a
    // configuration notice instead of leaking a stack trace.
    return null;
  }
});

export function isAdmin(session: AdminSession | null): boolean {
  return session?.profile.role === 'ADMIN';
}

/**
 * Server-side auth guard. Use at the top of every protected page/layout and
 * before every service-role mutation.
 */
export async function requireAdmin(): Promise<AdminSession> {
  const session = await getSessionProfile();

  if (!session) {
    redirect('/login');
  }

  if (session.profile.role !== 'ADMIN') {
    redirect('/login?error=forbidden');
  }

  return session;
}
