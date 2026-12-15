'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { describeDbError, errorMessage } from '@/lib/errors';
import { createAdminClient } from '@/lib/supabase/admin';
import type { ActionResult } from '@/lib/types';
import { isUuid } from '@/lib/utils';

const REASSIGNABLE = ['SEARCHING', 'ASSIGNED', 'MATCHED'];
const CANCELLABLE = ['SEARCHING', 'ASSIGNED', 'MATCHED', 'PICKED_UP'];

export async function reassignParcel(input: {
  parcelId: string;
  captainId: string;
}): Promise<ActionResult> {
  const { profile } = await requireAdmin();

  if (!isUuid(input.parcelId) || !isUuid(input.captainId)) {
    return { ok: false, error: 'Invalid parcel or captain identifier.' };
  }

  const admin = createAdminClient();

  try {
    const { data: captain, error: captainError } = await admin
      .from('captain_profiles')
      .select('id, profile_id, status')
      .eq('profile_id', input.captainId)
      .maybeSingle();

    if (captainError) {
      return {
        ok: false,
        error: describeDbError(captainError, 'Validating captain'),
      };
    }

    if (!captain || captain.status !== 'APPROVED') {
      return {
        ok: false,
        error: 'Only KYC-approved captains can be assigned to a parcel.',
      };
    }

    const { data: parcel, error: parcelError } = await admin
      .from('parcels')
      .select('id, status')
      .eq('id', input.parcelId)
      .maybeSingle();

    if (parcelError) {
      return { ok: false, error: describeDbError(parcelError, 'Loading parcel') };
    }

    if (!parcel) {
      return { ok: false, error: 'Parcel not found.' };
    }

    if (!REASSIGNABLE.includes(parcel.status)) {
      return {
        ok: false,
        error: `Parcel is ${parcel.status} and can no longer be reassigned.`,
      };
    }

    const { error: updateError } = await admin
      .from('parcels')
      .update({ captain_id: input.captainId, status: 'ASSIGNED' })
      .eq('id', input.parcelId)
      .in('status', REASSIGNABLE);

    if (updateError) {
      return {
        ok: false,
        error: describeDbError(updateError, 'Reassigning parcel'),
      };
    }

    revalidatePath('/dispatch');
    revalidatePath('/finance');

    return {
      ok: true,
      message: `Parcel reassigned by ${profile.full_name ?? profile.email ?? 'admin'}.`,
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}

export async function cancelParcel(parcelId: string): Promise<ActionResult> {
  const { profile } = await requireAdmin();

  if (!isUuid(parcelId)) {
    return { ok: false, error: 'Invalid parcel identifier.' };
  }

  const admin = createAdminClient();

  try {
    const { data: parcel, error: parcelError } = await admin
      .from('parcels')
      .select('id, status')
      .eq('id', parcelId)
      .maybeSingle();

    if (parcelError) {
      return { ok: false, error: describeDbError(parcelError, 'Loading parcel') };
    }

    if (!parcel) {
      return { ok: false, error: 'Parcel not found.' };
    }

    if (!CANCELLABLE.includes(parcel.status)) {
      return {
        ok: false,
        error: `Parcel is ${parcel.status} and cannot be cancelled from the tower.`,
      };
    }

    const { error: updateError } = await admin
      .from('parcels')
      .update({ status: 'CANCELLED' })
      .eq('id', parcelId)
      .in('status', CANCELLABLE);

    if (updateError) {
      return {
        ok: false,
        error: describeDbError(updateError, 'Cancelling parcel'),
      };
    }

    revalidatePath('/dispatch');
    revalidatePath('/finance');

    return {
      ok: true,
      message: `Parcel cancelled by ${profile.full_name ?? profile.email ?? 'admin'}.`,
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}
