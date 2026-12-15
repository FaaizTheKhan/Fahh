import type { Metadata } from 'next';
import { requireAdmin } from '@/lib/auth';
import { getDispatchData } from '@/lib/data';
import { DispatchBoard } from '@/components/dispatch/dispatch-board';

export const dynamic = 'force-dynamic';

export const metadata: Metadata = {
  title: 'Dispatch Radar',
};

export default async function DispatchPage() {
  // Guard the page itself: pages and layouts render in parallel, so the layout
  // check alone would not stop this loader from running for a non-admin.
  await requireAdmin();

  const { data, error } = await getDispatchData();

  return (
    <DispatchBoard
      initialParcels={data.parcels}
      captains={data.captains}
      dataError={error}
    />
  );
}
