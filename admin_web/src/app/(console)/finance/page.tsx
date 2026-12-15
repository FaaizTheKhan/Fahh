import type { Metadata } from 'next';
import { requireAdmin } from '@/lib/auth';
import { getFinanceData } from '@/lib/data';
import { FinanceConsole } from '@/components/finance/finance-console';

export const dynamic = 'force-dynamic';

export const metadata: Metadata = {
  title: 'Wallet Ledger',
};

export default async function FinancePage() {
  await requireAdmin();

  const { data, error } = await getFinanceData();

  return <FinanceConsole snapshot={data} dataError={error} />;
}
