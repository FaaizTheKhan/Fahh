'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { describeDbError, errorMessage } from '@/lib/errors';
import { createAdminClient } from '@/lib/supabase/admin';
import type { ActionResult, DisputeStatus } from '@/lib/types';
import { isUuid } from '@/lib/utils';

export type ResolutionAction =
  | 'REFUND_SENDER'
  | 'RELEASE_CAPTAIN'
  | 'WARN_CAPTAIN'
  | 'ESCALATE'
  | 'DISMISS';

const ACTION_LABEL: Record<ResolutionAction, string> = {
  REFUND_SENDER: 'Sender refunded',
  RELEASE_CAPTAIN: 'Captain payout released',
  WARN_CAPTAIN: 'Captain warned',
  ESCALATE: 'Escalated to trust & safety',
  DISMISS: 'Dispute dismissed',
};

const ACTION_STATUS: Record<ResolutionAction, DisputeStatus> = {
  REFUND_SENDER: 'RESOLVED',
  RELEASE_CAPTAIN: 'RESOLVED',
  WARN_CAPTAIN: 'RESOLVED',
  ESCALATE: 'ESCALATED',
  DISMISS: 'DISMISSED',
};

export async function resolveDispute(input: {
  disputeId: string;
  action: ResolutionAction;
  notes: string;
}): Promise<ActionResult> {
  const { profile } = await requireAdmin();

  if (!isUuid(input.disputeId)) {
    return { ok: false, error: 'Invalid dispute identifier.' };
  }

  if (!(input.action in ACTION_LABEL)) {
    return { ok: false, error: 'Unsupported resolution action.' };
  }

  const notes = input.notes?.trim() ?? '';
  if (notes.length < 4) {
    return {
      ok: false,
      error: 'Resolution notes are required (at least 4 characters).',
    };
  }

  const admin = createAdminClient();

  try {
    const { data: dispute, error: loadError } = await admin
      .from('disputes')
      .select('id, status')
      .eq('id', input.disputeId)
      .maybeSingle();

    if (loadError) {
      return { ok: false, error: describeDbError(loadError, 'Loading dispute') };
    }

    if (!dispute) {
      return { ok: false, error: 'Dispute not found.' };
    }

    if (dispute.status === 'RESOLVED' || dispute.status === 'DISMISSED') {
      return { ok: false, error: 'This dispute is already closed.' };
    }

    const { error } = await admin
      .from('disputes')
      .update({
        status: ACTION_STATUS[input.action],
        resolution_action: ACTION_LABEL[input.action],
        resolution_notes: notes,
        resolved_by: profile.id,
        resolved_at: new Date().toISOString(),
      })
      .eq('id', input.disputeId);

    if (error) {
      return { ok: false, error: describeDbError(error, 'Resolving dispute') };
    }

    revalidatePath('/safety');
    revalidatePath('/dispatch');
    revalidatePath('/finance');

    return {
      ok: true,
      message: `${ACTION_LABEL[input.action]} — case closed by ${
        profile.full_name ?? profile.email ?? 'admin'
      }.`,
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}

export async function setDisputeUnderReview(
  disputeId: string,
): Promise<ActionResult> {
  await requireAdmin();

  if (!isUuid(disputeId)) {
    return { ok: false, error: 'Invalid dispute identifier.' };
  }

  const admin = createAdminClient();

  try {
    const { error } = await admin
      .from('disputes')
      .update({ status: 'UNDER_REVIEW' })
      .eq('id', disputeId)
      .in('status', ['OPEN', 'ESCALATED']);

    if (error) {
      return {
        ok: false,
        error: describeDbError(error, 'Updating dispute status'),
      };
    }

    revalidatePath('/safety');
    return { ok: true, message: 'Dispute marked under review.' };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}
