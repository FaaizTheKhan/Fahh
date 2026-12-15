import type { Metadata } from 'next';
import { requireAdmin } from '@/lib/auth';
import { getSafetyData } from '@/lib/data';
import { SafetyCenter } from '@/components/safety/safety-center';

export const dynamic = 'force-dynamic';

export const metadata: Metadata = {
  title: 'Safety Center',
};

export default async function SafetyPage() {
  await requireAdmin();

  const { data, error } = await getSafetyData();

  return <SafetyCenter disputes={data} dataError={error} />;
}
