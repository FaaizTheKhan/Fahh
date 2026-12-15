'use client';

import { useEffect, useState, type ReactNode } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { cn } from '@/lib/utils';
import { findNavItem, NAV_ITEMS } from '@/lib/nav';
import { useNow } from '@/hooks/use-now';
import { BrandMark, Wordmark } from '@/components/brand';
import { SignOutButton } from '@/components/sign-out-button';
import { Icon } from '@/components/ui/icon';
import { Avatar } from '@/components/ui/primitives';

function KarachiClock() {
  const now = useNow(30_000);
  const time = new Intl.DateTimeFormat('en-PK', {
    timeZone: 'Asia/Karachi',
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  }).format(now);
  const date = new Intl.DateTimeFormat('en-PK', {
    timeZone: 'Asia/Karachi',
    day: '2-digit',
    month: 'short',
  }).format(now);

  return (
    <div className="hidden items-center gap-2 sm:flex">
      <span className="h-1.5 w-1.5 rounded-full bg-signal-green shadow-[0_0_8px_2px_rgba(34,197,94,0.45)]" />
      <span className="font-mono text-xs tabular text-obsidian-soft">{time}</span>
      <span className="font-mono text-[10px] uppercase tracking-widest text-obsidian-muted">
        {date} PKT
      </span>
    </div>
  );
}

export function ConsoleShell({
  admin,
  children,
}: {
  admin: { name: string; email: string | null };
  children: ReactNode;
}) {
  const pathname = usePathname();
  const active = findNavItem(pathname);
  const [mobileOpen, setMobileOpen] = useState(false);

  useEffect(() => {
    setMobileOpen(false);
  }, [pathname]);

  const sidebar = (
    <div className="flex h-full flex-col">
      <div className="flex h-16 items-center justify-between gap-2 border-b border-white/[0.07] px-5">
        <Link href="/dispatch" className="flex items-center gap-2.5">
          <BrandMark size={32} />
          <Wordmark />
        </Link>
        <button
          type="button"
          onClick={() => setMobileOpen(false)}
          className="rounded-lg p-1.5 text-obsidian-muted hover:bg-white/10 hover:text-obsidian-soft lg:hidden"
          aria-label="Close navigation"
        >
          <Icon name="close" size={18} />
        </button>
      </div>

      <div className="px-4 pt-5">
        <div className="flex items-center gap-2 rounded-xl border border-gold/20 bg-gold/[0.06] px-3 py-2">
          <span className="relative flex h-2 w-2">
            <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-gold/60" />
            <span className="relative inline-flex h-2 w-2 rounded-full bg-gold" />
          </span>
          <span className="font-mono text-[10px] font-semibold uppercase tracking-[0.18em] text-gold">
            Super Admin
          </span>
          <span className="ml-auto font-mono text-[9px] uppercase tracking-widest text-gold/60">
            Tier 0
          </span>
        </div>
      </div>

      <nav className="flex-1 space-y-1 overflow-y-auto px-3 py-4" aria-label="Console">
        <p className="px-3 pb-2 pt-1 font-mono text-[9px] uppercase tracking-[0.24em] text-obsidian-500">
          Operations
        </p>
        {NAV_ITEMS.map((item) => {
          const isActive =
            pathname === item.href || pathname.startsWith(`${item.href}/`);
          return (
            <Link
              key={item.href}
              href={item.href}
              aria-current={isActive ? 'page' : undefined}
              className={cn(
                'group relative flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm transition-colors',
                isActive
                  ? 'bg-white/[0.06] text-obsidian-soft'
                  : 'text-obsidian-muted hover:bg-white/[0.035] hover:text-obsidian-soft',
              )}
            >
              {isActive ? (
                <span className="absolute inset-y-2 left-0 w-0.5 rounded-full bg-gold" />
              ) : null}
              <span
                className={cn(
                  'flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border transition-colors',
                  isActive
                    ? 'border-gold/30 bg-gold/10 text-gold'
                    : 'border-white/[0.07] bg-white/[0.02] text-obsidian-muted group-hover:text-obsidian-soft',
                )}
              >
                <Icon name={item.icon} size={16} />
              </span>
              <span className="min-w-0">
                <span className="block truncate text-[13px] font-semibold">
                  {item.label}
                </span>
                <span className="block truncate text-[10px] text-obsidian-500">
                  {item.description}
                </span>
              </span>
            </Link>
          );
        })}
      </nav>

      <div className="space-y-3 border-t border-white/[0.07] p-3">
        <div className="rounded-xl border border-white/[0.07] bg-obsidian-900/80 p-3">
          <div className="flex items-center gap-2">
            <Icon name="radio" size={13} className="text-signal-green" />
            <span className="text-[10px] font-semibold uppercase tracking-[0.16em] text-obsidian-muted">
              Realtime armed
            </span>
          </div>
          <p className="mt-1.5 text-[10px] leading-relaxed text-obsidian-500">
            Postgres changes stream into Dispatch &amp; Safety with a 20s polling
            fallback.
          </p>
        </div>

        <div className="flex items-center gap-2.5 rounded-xl px-2 py-1.5">
          <Avatar name={admin.name} size={32} />
          <div className="min-w-0 flex-1">
            <p className="truncate text-xs font-semibold text-obsidian-soft">
              {admin.name}
            </p>
            <p className="truncate font-mono text-[10px] text-obsidian-muted">
              {admin.email ?? 'admin'}
            </p>
          </div>
          <SignOutButton label="" className="px-2" />
        </div>
      </div>
    </div>
  );

  return (
    <div className="min-h-screen">
      <a
        href="#console-main"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-[120] focus:rounded-lg focus:bg-gold focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-obsidian"
      >
        Skip to content
      </a>

      <aside className="fixed inset-y-0 left-0 z-50 hidden w-[272px] border-r border-white/[0.07] bg-obsidian-950/80 backdrop-blur-xl lg:block">
        {sidebar}
      </aside>

      {mobileOpen ? (
        <div className="fixed inset-0 z-[60] lg:hidden">
          <div
            className="absolute inset-0 bg-black/70 backdrop-blur-sm"
            onClick={() => setMobileOpen(false)}
            role="presentation"
          />
          <aside className="absolute inset-y-0 left-0 w-[286px] border-r border-white/10 bg-obsidian-950 shadow-2xl">
            {sidebar}
          </aside>
        </div>
      ) : null}

      <div className="lg:pl-[272px]">
        <header className="sticky top-0 z-40 border-b border-white/[0.07] bg-obsidian/80 backdrop-blur-xl">
          <div className="flex h-16 items-center gap-3 px-4 sm:px-6 lg:px-8">
            <button
              type="button"
              onClick={() => setMobileOpen(true)}
              className="rounded-lg border border-white/10 bg-white/[0.03] p-2 text-obsidian-soft lg:hidden"
              aria-label="Open navigation"
            >
              <Icon name="menu" size={18} />
            </button>

            <div className="min-w-0 flex-1">
              <p className="font-mono text-[9px] uppercase tracking-[0.22em] text-obsidian-500">
                Operations / {active.shortLabel}
              </p>
              <h1 className="truncate text-sm font-bold tracking-tight text-obsidian-soft">
                {active.label}
              </h1>
            </div>

            <KarachiClock />

            <span className="hidden items-center gap-1.5 rounded-full border border-white/10 bg-white/[0.03] px-2.5 py-1 md:inline-flex">
              <Icon name="server" size={12} className="text-obsidian-muted" />
              <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-muted">
                Production
              </span>
            </span>

            <div className="flex items-center gap-2 border-l border-white/10 pl-3">
              <Avatar name={admin.name} size={30} />
              <div className="hidden leading-tight xl:block">
                <p className="max-w-[140px] truncate text-[11px] font-semibold text-obsidian-soft">
                  {admin.name}
                </p>
                <p className="font-mono text-[9px] uppercase tracking-widest text-gold/70">
                  Admin
                </p>
              </div>
            </div>
          </div>
        </header>

        <main
          id="console-main"
          className="mx-auto w-full max-w-[1560px] px-4 py-6 sm:px-6 lg:px-8 lg:py-8"
        >
          {children}
        </main>
      </div>
    </div>
  );
}
