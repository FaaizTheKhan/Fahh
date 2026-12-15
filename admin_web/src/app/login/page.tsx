'use client';

import { useState } from 'react';
import { createBrowserClient } from '@supabase/ssr';

export default function AdminLoginPage() {
  const [email, setEmail] = useState('faaizthekhan@gmail.com');
  const [password, setPassword] = useState('FahhAdmin2026!');
  const [status, setStatus] = useState<string>('Ready (JS hydrated)');
  const [error, setError] = useState<string | null>(null);

  async function handleLogin() {
    setError(null);
    setStatus('1/3 Signing in with Supabase...');

    try {
      const supabase = createBrowserClient(
        process.env.NEXT_PUBLIC_SUPABASE_URL!,
        process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!
      );

      const { data, error: authError } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });

      if (authError || !data.user) {
        setStatus('Failed at step 1');
        setError(`Auth error: ${authError?.message ?? 'No user returned'}`);
        return;
      }

      setStatus('2/3 Checking ADMIN role in public.profiles...');
      const { data: profile, error: profileError } = await supabase
        .from('profiles')
        .select('role')
        .eq('id', data.user.id)
        .single();

      if (profileError || profile?.role !== 'ADMIN') {
        setStatus('Failed at step 2');
        setError(`Profile error: role=${profile?.role ?? 'null'}, msg=${profileError?.message ?? 'not ADMIN'}`);
        return;
      }

      setStatus('3/3 Success! Redirecting to /dispatch...');
      window.location.assign('/dispatch');
    } catch (err) {
      setStatus('Unexpected exception');
      setError(err instanceof Error ? err.message : String(err));
    }
  }

  return (
    <main className="min-h-screen bg-[#09090B] text-zinc-100 flex items-center justify-center p-6">
      <div className="w-full max-w-md rounded-2xl border border-zinc-800 bg-zinc-950/90 p-8 shadow-2xl">
        <div className="mb-6">
          <span className="inline-block rounded bg-[#FACC15]/15 px-2.5 py-1 text-xs font-semibold tracking-wider text-[#FACC15]">
            FAHH CONTROL TOWER
          </span>
          <h1 className="mt-3 text-2xl font-bold tracking-tight">Super Admin Access</h1>
          <p className="mt-1 text-xs font-mono text-emerald-400">Status: {status}</p>
        </div>

        {error && (
          <div className="mb-4 rounded-lg border border-red-500/40 bg-red-950/40 px-3.5 py-2.5 text-xs text-red-300 break-words">
            {error}
          </div>
        )}

        <div className="space-y-4">
          <div>
            <label className="block text-xs font-medium uppercase tracking-wider text-zinc-400">
              Admin Email
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-1.5 w-full rounded-lg border border-zinc-800 bg-zinc-900 px-3.5 py-2.5 text-sm text-white focus:border-[#FACC15] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium uppercase tracking-wider text-zinc-400">
              Password
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="mt-1.5 w-full rounded-lg border border-zinc-800 bg-zinc-900 px-3.5 py-2.5 text-sm text-white focus:border-[#FACC15] focus:outline-none"
            />
          </div>

          <button
            type="button"
            onClick={handleLogin}
            className="w-full rounded-lg bg-[#FACC15] px-4 py-2.5 text-sm font-semibold text-zinc-950 transition hover:bg-yellow-300"
          >
            Sign in to Control Tower →
          </button>
        </div>
      </div>
    </main>
  );
}
