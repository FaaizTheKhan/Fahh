'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/lib/auth';
import { describeDbError, errorMessage } from '@/lib/errors';
import { createAdminClient } from '@/lib/supabase/admin';
import type { ActionResult } from '@/lib/types';
import { isUuid } from '@/lib/utils';

export interface PricingRuleInput {
  id?: string;
  corridor_type: string;
  base_fare: number;
  per_km_rate: number;
  surge_multiplier: number;
  commission_pct: number;
  is_active: boolean;
}

function validate(input: PricingRuleInput): string | null {
  const corridor = input.corridor_type?.trim().toUpperCase().replace(/\s+/g, '_');
  if (!corridor || corridor.length < 3) {
    return 'Corridor type is required.';
  }
  if (!Number.isFinite(input.base_fare) || input.base_fare < 0) {
    return 'Base fare must be a non-negative number.';
  }
  if (!Number.isFinite(input.per_km_rate) || input.per_km_rate < 0) {
    return 'Per-km rate must be a non-negative number.';
  }
  if (
    !Number.isFinite(input.surge_multiplier) ||
    input.surge_multiplier < 0.5 ||
    input.surge_multiplier > 10
  ) {
    return 'Surge multiplier must be between 0.5× and 10×.';
  }
  if (
    !Number.isFinite(input.commission_pct) ||
    input.commission_pct < 0 ||
    input.commission_pct > 100
  ) {
    return 'Commission must be between 0 and 100 percent.';
  }
  return null;
}

export async function savePricingRule(
  input: PricingRuleInput,
): Promise<ActionResult> {
  await requireAdmin();

  const validationError = validate(input);
  if (validationError) return { ok: false, error: validationError };

  if (input.id && !isUuid(input.id)) {
    return { ok: false, error: 'Invalid pricing rule identifier.' };
  }

  const admin = createAdminClient();
  const corridor = input.corridor_type.trim().toUpperCase().replace(/\s+/g, '_');

  const payload = {
    corridor_type: corridor,
    base_fare: Number(input.base_fare.toFixed(2)),
    per_km_rate: Number(input.per_km_rate.toFixed(2)),
    surge_multiplier: Number(input.surge_multiplier.toFixed(2)),
    commission_pct: Number(input.commission_pct.toFixed(2)),
    is_active: Boolean(input.is_active),
  };

  try {
    if (input.id) {
      const { error } = await admin
        .from('pricing_rules')
        .update(payload)
        .eq('id', input.id);

      if (error) {
        return {
          ok: false,
          error: describeDbError(error, 'Updating pricing rule'),
        };
      }
    } else {
      const { error } = await admin.from('pricing_rules').insert(payload);
      if (error) {
        return {
          ok: false,
          error: describeDbError(error, 'Creating pricing rule'),
        };
      }
    }

    revalidatePath('/pricing');
    revalidatePath('/dispatch');

    return {
      ok: true,
      message: `${corridor} corridor ${input.id ? 'updated' : 'created'}.`,
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}

export async function setPricingRuleActive(
  id: string,
  isActive: boolean,
): Promise<ActionResult> {
  await requireAdmin();

  if (!isUuid(id)) {
    return { ok: false, error: 'Invalid pricing rule identifier.' };
  }

  const admin = createAdminClient();

  try {
    const { error } = await admin
      .from('pricing_rules')
      .update({ is_active: isActive })
      .eq('id', id);

    if (error) {
      return {
        ok: false,
        error: describeDbError(error, 'Toggling pricing rule'),
      };
    }

    revalidatePath('/pricing');
    return {
      ok: true,
      message: isActive ? 'Corridor pricing activated.' : 'Corridor pricing paused.',
    };
  } catch (error) {
    return { ok: false, error: errorMessage(error) };
  }
}
