'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { describeDbError, errorMessage } from '@/lib/errors';
import { createAdminClient } from '@/lib/supabase/admin';
import type { ActionResult } from '@/lib/types';
import { isUuid } from '@/lib/utils';

/**
 * Approves a captain payout by appending a WITHDRAWAL entry to the append-only
 * wallet ledger. The balance is recomputed from the ledger immediately before
 * the insert and the amount is capped at the available balance.
 *
 * For hard concurrency guarantees under simultaneous payouts, wrap this in a
 * SECURITY DEFINER RPC with `SELECT ... FOR UPDATE` on the captain profile.
 */
export async function approvePayout(input: {
  captainId: string;
  amount: number;
}): Promise<ActionResult> {
  const { profile } = await requireAdmin();

  if (!isUuid(input.captainId)) {
    return { ok: false, error: 'Invalid captain identifier.' };
  }

  const amount = Number(input.amount);
  if (!Number.isFinite(amount) || amount <= 0) {
    return { ok: false, error: 'Payout amount must be greater than zero.' };
  }

  const admin = createAdminClient();

  try {
    const { data: captainProfile, error: profileError } = await admin
      .from('profiles')
      .select('id, full_name, email')
      .eq('id', input.captainId)
      .maybeSingle();

    if (profileError) {
      return {
        ok: false,
        error: describeDbError(profileError, 'Loading captain account'),
      };
    }

    if (!captainProfile) {
      return { ok: false, error: 'Captain account not found.' };
    }

    const { data: ledger, error: ledgerError } = await admin
      .from('wallet_ledger')
      .select('amount')
      .eq('user_id', input.captainId)
      .limit(5000);

    if (ledgerError) {
      return {
        ok: false,
        error: describeDbError(ledgerError, 'Reading captain wallet'),
      };
    }

    const balance = (ledger ?? []).reduce(
      (sum, entry) => sum + Number(entry.amount ?? 0),
      0,
    );

    if (balance <= 0) {
      return { ok: false, error: 'Captain has no withdrawable balance.' };
    }

    if (amount > balance + 0.001) {
      return {
        ok: false,
        error: `Payout exceeds available balance (PKR ${balance.toFixed(2)}).`,
      };
    }

    const balanceAfter = Number((balance - amount).toFixed(2));
    const reference = `PAYOUT-${Date.now().toString(36).toUpperCase()}`;

    const { error: insertError } = await admin.from('wallet_ledger').insert({
      user_id: input.captainId,
      parcel_id: null,
      entry_type: 'WITHDRAWAL',
      amount: -Math.abs(Number(amount.toFixed(2))),
      balance_after: balanceAfter,
      metadata: {
        kind: 'PAYOUT_APPROVAL',
        reference,
        approved_by: profile.id,
        approved_by_email: profile.email,
        approved_at: new Date().toISOString(),
      },
    });

    if (insertError) {
      return {
        ok: false,
        error: describeDbError(insertError, 'Writing payout to ledger'),
      };
    }

    revalidatePath('/finance');

    return {
      ok: true,
      message: `Payout ${reference} approved for PKR ${amount.toFixed(2)}.`,
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}
