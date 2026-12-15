import type { Metadata } from 'next';
import { requireAdmin } from '@/lib/auth';
import { getCaptainsData } from '@/lib/data';
import { KycQueue } from '@/components/captains/kyc-queue';

export const dynamic = 'force-dynamic';

export const metadata: Metadata = {
  title: 'Captain KYC',
};

export default async function CaptainsPage() {
  await requireAdmin();

  const { data, error } = await getCaptainsData();

  return <KycQueue captains={data} dataError={error} />;
}
