import type { Metadata } from 'next';
import { requireAdmin } from '@/lib/auth';
import { getPricingData } from '@/lib/data';
import { PricingManager } from '@/components/pricing/pricing-manager';

export const dynamic = 'force-dynamic';

export const metadata: Metadata = {
  title: 'Corridor Pricing',
};

export default async function PricingPage() {
  await requireAdmin();

  const { data, error } = await getPricingData();

  return <PricingManager rules={data} dataError={error} />;
}
