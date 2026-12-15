import { requireAdmin } from '@/lib/auth';
import { ConsoleShell } from '@/components/layout/console-shell';
import { ToastProvider } from '@/components/ui/toast';

export const dynamic = 'force-dynamic';

export default async function ConsoleLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const { profile, user } = await requireAdmin();

  return (
    <ToastProvider>
      <ConsoleShell
        admin={{
          name: profile.full_name ?? user.email ?? 'Administrator',
          email: profile.email ?? user.email ?? null,
        }}
      >
        {children}
      </ConsoleShell>
    </ToastProvider>
  );
}
