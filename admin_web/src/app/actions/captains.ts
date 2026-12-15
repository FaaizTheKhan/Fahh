'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { describeDbError, errorMessage } from '@/lib/errors';
import { createAdminClient } from '@/lib/supabase/admin';
import type { ActionResult } from '@/lib/types';
import { isUuid } from '@/lib/utils';

export async function reviewCaptainKyc(input: {
  captainProfileId: string;
  decision: 'APPROVED' | 'REJECTED';
  reason?: string;
}): Promise<ActionResult> {
  const { profile } = await requireAdmin();

  if (!isUuid(input.captainProfileId)) {
    return { ok: false, error: 'Invalid captain profile identifier.' };
  }

  if (input.decision !== 'APPROVED' && input.decision !== 'REJECTED') {
    return { ok: false, error: 'Unsupported review decision.' };
  }

  const reason = input.reason?.trim() ?? '';
  if (input.decision === 'REJECTED' && reason.length < 4) {
    return {
      ok: false,
      error: 'A rejection reason of at least 4 characters is required.',
    };
  }

  const admin = createAdminClient();

  try {
    const { data: captain, error: loadError } = await admin
      .from('captain_profiles')
      .select('id, profile_id, status')
      .eq('id', input.captainProfileId)
      .maybeSingle();

    if (loadError) {
      return {
        ok: false,
        error: describeDbError(loadError, 'Loading captain profile'),
      };
    }

    if (!captain) {
      return { ok: false, error: 'Captain profile not found.' };
    }

    const now = new Date().toISOString();

    const { error: captainError } = await admin
      .from('captain_profiles')
      .update({
        status: input.decision,
        rejection_reason: input.decision === 'REJECTED' ? reason : null,
        reviewed_by: profile.id,
        reviewed_at: now,
      })
      .eq('id', input.captainProfileId);

    if (captainError) {
      return {
        ok: false,
        error: describeDbError(captainError, 'Updating captain profile'),
      };
    }

    const { error: profileError } = await admin
      .from('profiles')
      .update({ kyc_status: input.decision })
      .eq('id', captain.profile_id);

    if (profileError) {
      return {
        ok: false,
        error: describeDbError(
          profileError,
          'Updating captain KYC status on profile',
        ),
      };
    }

    revalidatePath('/captains');
    revalidatePath('/dispatch');

    return {
      ok: true,
      message:
        input.decision === 'APPROVED'
          ? 'Captain approved — they can now accept parcels.'
          : 'Captain rejected and notified via their KYC status.',
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}
