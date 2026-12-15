import 'server-only';

import { describeDbError } from '@/lib/errors';
import {
  KYC_BUCKET,
  PARCEL_PHOTO_BUCKET,
  documentKind,
  signStoragePaths,
} from '@/lib/storage';
import { createAdminClient } from '@/lib/supabase/admin';
import type {
  CaptainKycView,
  CaptainProfileRow,
  DataResult,
  DispatchCaptain,
  DispatchParcel,
  DisputeRow,
  FinanceSnapshot,
  KycDocument,
  ParcelRow,
  PricingRuleRow,
  ProfileRow,
  SafetyDisputeView,
  WalletLedgerRow,
} from '@/lib/types';

type AdminClient = ReturnType<typeof createAdminClient>;

const PAYOUT_THRESHOLD = 500;

function uniqueIds(values: Array<string | null | undefined>): string[] {
  return Array.from(
    new Set(values.filter((value): value is string => Boolean(value))),
  );
}

function empty<T>(data: T, error: string): DataResult<T> {
  return { data, error };
}

async function loadProfiles(
  admin: AdminClient,
  ids: Array<string | null | undefined>,
): Promise<Map<string, ProfileRow>> {
  const unique = uniqueIds(ids);
  if (unique.length === 0) return new Map();

  const { data, error } = await admin
    .from('profiles')
    .select('id, email, full_name, phone, avatar_url, role, kyc_status, created_at')
    .in('id', unique);

  if (error) throw new Error(describeDbError(error, 'Loading profiles'));

  const rows = (data ?? []) as unknown as ProfileRow[];
  return new Map(rows.map((row) => [row.id, row]));
}

/* -------------------------------------------------------------------------- */
/* Dispatch                                                                   */
/* -------------------------------------------------------------------------- */

export interface DispatchData {
  parcels: DispatchParcel[];
  captains: DispatchCaptain[];
}

export async function getDispatchData(): Promise<DataResult<DispatchData>> {
  const admin = createAdminClient();
  const warnings: string[] = [];

  const [parcelsResult, captainProfilesResult] = await Promise.all([
    admin
      .from('parcels')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(250),
    admin
      .from('captain_profiles')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(500),
  ]);

  if (parcelsResult.error) {
    return empty(
      { parcels: [], captains: [] },
      describeDbError(parcelsResult.error, 'Loading dispatch board'),
    );
  }

  if (captainProfilesResult.error) {
    warnings.push(
      describeDbError(captainProfilesResult.error, 'Loading captain roster'),
    );
  }

  const parcels = (parcelsResult.data ?? []) as unknown as ParcelRow[];
  const captainProfiles = (captainProfilesResult.data ??
    []) as unknown as CaptainProfileRow[];

  const profiles = await loadProfiles(admin, [
    ...parcels.map((parcel) => parcel.sender_id),
    ...parcels.map((parcel) => parcel.captain_id),
    ...captainProfiles.map((captain) => captain.profile_id),
  ]);

  const captainByProfile = new Map(
    captainProfiles.map((captain) => [captain.profile_id, captain]),
  );

  const activeCounts = new Map<string, number>();
  for (const parcel of parcels) {
    if (
      parcel.captain_id &&
      (parcel.status === 'ASSIGNED' ||
        parcel.status === 'MATCHED' ||
        parcel.status === 'PICKED_UP')
    ) {
      activeCounts.set(
        parcel.captain_id,
        (activeCounts.get(parcel.captain_id) ?? 0) + 1,
      );
    }
  }

  const view: DispatchParcel[] = parcels.map((parcel) => {
    const sender = profiles.get(parcel.sender_id);
    const captain = parcel.captain_id
      ? profiles.get(parcel.captain_id)
      : undefined;
    const captainProfile = parcel.captain_id
      ? captainByProfile.get(parcel.captain_id)
      : undefined;

    return {
      ...parcel,
      senderName: sender?.full_name ?? sender?.email ?? 'Unknown sender',
      senderPhone: sender?.phone ?? null,
      captainName: captain?.full_name ?? captain?.email ?? null,
      captainPhone: captain?.phone ?? null,
      captainVehicle: captainProfile
        ? [captainProfile.vehicle_type, captainProfile.vehicle_plate]
            .filter(Boolean)
            .join(' · ') || null
        : null,
      captainProfileId: captainProfile?.id ?? null,
    };
  });

  const captains: DispatchCaptain[] = captainProfiles.map((captain) => {
    const profile = profiles.get(captain.profile_id);
    return {
      profileId: captain.profile_id,
      captainProfileId: captain.id,
      name: profile?.full_name ?? profile?.email ?? 'Unnamed captain',
      phone: profile?.phone ?? null,
      vehicleType: captain.vehicle_type,
      vehiclePlate: captain.vehicle_plate,
      status: captain.status,
      activeParcels: activeCounts.get(captain.profile_id) ?? 0,
    };
  });

  return {
    data: { parcels: view, captains },
    error: warnings.length > 0 ? warnings.join(' ') : null,
  };
}

/* -------------------------------------------------------------------------- */
/* Captain KYC                                                                */
/* -------------------------------------------------------------------------- */

export async function getCaptainsData(): Promise<
  DataResult<CaptainKycView[]>
> {
  const admin = createAdminClient();

  const { data, error } = await admin
    .from('captain_profiles')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(500);

  if (error) {
    return empty([], describeDbError(error, 'Loading KYC queue'));
  }

  const rows = (data ?? []) as unknown as CaptainProfileRow[];
  const profiles = await loadProfiles(
    admin,
    rows.map((row) => row.profile_id),
  );

  const signed = await signStoragePaths(
    KYC_BUCKET,
    rows.flatMap((row) => [
      row.cnic_front_url,
      row.cnic_back_url,
      row.license_url,
      row.vehicle_photo_url,
    ]),
  );

  const statusWeight: Record<string, number> = {
    PENDING: 0,
    UNVERIFIED: 1,
    SUSPENDED: 2,
    REJECTED: 3,
    APPROVED: 4,
  };

  const view = rows
    .map((row): CaptainKycView => {
      const profile = profiles.get(row.profile_id);
      const docs: KycDocument[] = [
        {
          label: 'CNIC — Front',
          path: row.cnic_front_url ?? '',
          url: row.cnic_front_url
            ? signed.get(row.cnic_front_url) ?? null
            : null,
          kind: documentKind(row.cnic_front_url),
        },
        {
          label: 'CNIC — Back',
          path: row.cnic_back_url ?? '',
          url: row.cnic_back_url ? signed.get(row.cnic_back_url) ?? null : null,
          kind: documentKind(row.cnic_back_url),
        },
        {
          label: 'Driving licence',
          path: row.license_url ?? '',
          url: row.license_url ? signed.get(row.license_url) ?? null : null,
          kind: documentKind(row.license_url),
        },
        {
          label: 'Vehicle photo',
          path: row.vehicle_photo_url ?? '',
          url: row.vehicle_photo_url
            ? signed.get(row.vehicle_photo_url) ?? null
            : null,
          kind: documentKind(row.vehicle_photo_url),
        },
      ];

      return {
        ...row,
        fullName: profile?.full_name ?? profile?.email ?? 'Unnamed captain',
        email: profile?.email ?? null,
        phone: profile?.phone ?? null,
        avatarUrl: profile?.avatar_url ?? null,
        docs,
        missingDocs: docs.filter((doc) => !doc.path).map((doc) => doc.label),
      };
    })
    .sort((a, b) => {
      const weight = (statusWeight[a.status] ?? 9) - (statusWeight[b.status] ?? 9);
      if (weight !== 0) return weight;
      return (
        new Date(b.created_at).getTime() - new Date(a.created_at).getTime()
      );
    });

  return { data: view, error: null };
}

/* -------------------------------------------------------------------------- */
/* Pricing                                                                    */
/* -------------------------------------------------------------------------- */

export async function getPricingData(): Promise<
  DataResult<PricingRuleRow[]>
> {
  const admin = createAdminClient();

  const { data, error } = await admin
    .from('pricing_rules')
    .select('*')
    .order('corridor_type', { ascending: true });

  if (error) {
    return empty([], describeDbError(error, 'Loading pricing rules'));
  }

  return {
    data: (data ?? []) as unknown as PricingRuleRow[],
    error: null,
  };
}

/* -------------------------------------------------------------------------- */
/* Finance                                                                    */
/* -------------------------------------------------------------------------- */

type CodParcel = Pick<
  ParcelRow,
  'id' | 'captain_id' | 'fare_amount' | 'payment_method' | 'status'
>;

export async function getFinanceData(): Promise<
  DataResult<FinanceSnapshot>
> {
  const emptySnapshot: FinanceSnapshot = {
    platformCommission: 0,
    captainLiability: 0,
    codFloatInTransit: 0,
    eligiblePayouts: 0,
    eligiblePayoutTotal: 0,
    payoutThreshold: PAYOUT_THRESHOLD,
    ledgerCredits: 0,
    ledgerDebits: 0,
    captains: [],
    recentEntries: [],
  };

  const admin = createAdminClient();

  const [ledgerResult, codResult, captainResult] = await Promise.all([
    admin
      .from('wallet_ledger')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(2000),
    admin
      .from('parcels')
      .select('id, captain_id, fare_amount, payment_method, status')
      .eq('payment_method', 'COD')
      .in('status', ['ASSIGNED', 'MATCHED', 'PICKED_UP'])
      .limit(1000),
    admin.from('captain_profiles').select('profile_id').limit(5000),
  ]);

  if (ledgerResult.error) {
    return empty(
      emptySnapshot,
      describeDbError(ledgerResult.error, 'Loading wallet ledger'),
    );
  }

  const entries = (ledgerResult.data ?? []) as unknown as WalletLedgerRow[];
  const codParcels = (codResult.error ? [] : codResult.data ??
    []) as unknown as CodParcel[];

  const profiles = await loadProfiles(admin, [
    ...entries.map((entry) => entry.user_id),
    ...codParcels.map((parcel) => parcel.captain_id),
  ]);

  const captainProfileIds = new Set<string>(
    (captainResult.error ? [] : captainResult.data ?? [])
      .map((row) => String((row as { profile_id?: string }).profile_id ?? ''))
      .filter(Boolean),
  );

  const balanceByUser = new Map<
    string,
    { balance: number; lastEntryAt: string | null }
  >();
  let ledgerCredits = 0;
  let ledgerDebits = 0;
  let platformCommission = 0;

  for (const entry of entries) {
    const amount = Number(entry.amount ?? 0);
    const current = balanceByUser.get(entry.user_id) ?? {
      balance: 0,
      lastEntryAt: null,
    };

    current.balance += amount;
    if (
      !current.lastEntryAt ||
      new Date(entry.created_at).getTime() >
        new Date(current.lastEntryAt).getTime()
    ) {
      current.lastEntryAt = entry.created_at;
    }
    balanceByUser.set(entry.user_id, current);

    if (amount > 0) ledgerCredits += amount;
    else ledgerDebits += Math.abs(amount);

    if (entry.entry_type === 'PLATFORM_FEE' || entry.entry_type === 'COD_SETTLED') {
      platformCommission += Math.abs(amount);
    }
  }

  const codByCaptain = new Map<string, { total: number; count: number }>();
  let codFloatInTransit = 0;
  for (const parcel of codParcels) {
    if (!parcel.captain_id) continue;
    const fare = Number(parcel.fare_amount ?? 0);
    codFloatInTransit += fare;
    const current = codByCaptain.get(parcel.captain_id) ?? {
      total: 0,
      count: 0,
    };
    current.total += fare;
    current.count += 1;
    codByCaptain.set(parcel.captain_id, current);
  }

  const captainIds = uniqueIds([
    ...balanceByUser.keys(),
    ...codByCaptain.keys(),
  ]).filter(
    (profileId) =>
      profiles.get(profileId)?.role === 'CAPTAIN' ||
      captainProfileIds.has(profileId) ||
      codByCaptain.has(profileId),
  );

  const captains = captainIds
    .map((profileId) => {
      const profile = profiles.get(profileId);
      const wallet = balanceByUser.get(profileId);
      const cod = codByCaptain.get(profileId);
      return {
        profileId,
        name: profile?.full_name ?? profile?.email ?? 'Unknown account',
        email: profile?.email ?? null,
        phone: profile?.phone ?? null,
        balance: Number((wallet?.balance ?? 0).toFixed(2)),
        codFloat: Number((cod?.total ?? 0).toFixed(2)),
        activeCodParcels: cod?.count ?? 0,
        lastEntryAt: wallet?.lastEntryAt ?? null,
      };
    })
    .sort((a, b) => b.balance - a.balance);

  const payable = captains.filter(
    (captain) => captain.balance >= PAYOUT_THRESHOLD,
  );

  const snapshot: FinanceSnapshot = {
    platformCommission: Number(platformCommission.toFixed(2)),
    captainLiability: Number(
      captains
        .reduce((sum, captain) => sum + Math.max(0, captain.balance), 0)
        .toFixed(2),
    ),
    codFloatInTransit: Number(codFloatInTransit.toFixed(2)),
    eligiblePayouts: payable.length,
    eligiblePayoutTotal: Number(
      payable.reduce((sum, captain) => sum + captain.balance, 0).toFixed(2),
    ),
    payoutThreshold: PAYOUT_THRESHOLD,
    ledgerCredits: Number(ledgerCredits.toFixed(2)),
    ledgerDebits: Number(ledgerDebits.toFixed(2)),
    captains,
    recentEntries: entries.slice(0, 18).map((entry) => ({
      ...entry,
      captainName:
        profiles.get(entry.user_id)?.full_name ??
        profiles.get(entry.user_id)?.email ??
        'Unknown account',
    })),
  };

  const warnings: string[] = [];
  if (codResult.error) {
    warnings.push(describeDbError(codResult.error, 'Loading COD float'));
  }
  if (captainResult.error) {
    warnings.push(
      describeDbError(captainResult.error, 'Loading captain roster'),
    );
  }

  return {
    data: snapshot,
    error: warnings.length > 0 ? warnings.join(' ') : null,
  };
}

/* -------------------------------------------------------------------------- */
/* Safety                                                                     */
/* -------------------------------------------------------------------------- */

export async function getSafetyData(): Promise<
  DataResult<SafetyDisputeView[]>
> {
  const admin = createAdminClient();

  const { data, error } = await admin
    .from('disputes')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(200);

  if (error) {
    return empty([], describeDbError(error, 'Loading disputes'));
  }

  const disputes = (data ?? []) as unknown as DisputeRow[];
  const parcelIds = uniqueIds(disputes.map((dispute) => dispute.parcel_id));

  const parcelResult = parcelIds.length
    ? await admin.from('parcels').select('*').in('id', parcelIds)
    : { data: [], error: null };

  const parcels = (parcelResult.data ?? []) as unknown as ParcelRow[];
  const parcelById = new Map(parcels.map((parcel) => [parcel.id, parcel]));

  const profiles = await loadProfiles(admin, [
    ...disputes.map((dispute) => dispute.raised_by),
    ...disputes.map((dispute) => dispute.against_id),
    ...parcels.map((parcel) => parcel.sender_id),
    ...parcels.map((parcel) => parcel.captain_id),
  ]);

  const signed = await signStoragePaths(
    PARCEL_PHOTO_BUCKET,
    disputes.flatMap((dispute) => {
      const parcel = parcelById.get(dispute.parcel_id);
      return [
        dispute.pre_seal_photo_url,
        dispute.delivery_photo_url,
        parcel?.pre_seal_photo_url,
        parcel?.pod_photo_url,
      ];
    }),
  );

  const view = disputes.map((dispute): SafetyDisputeView => {
    const parcel = parcelById.get(dispute.parcel_id);
    const sender = parcel ? profiles.get(parcel.sender_id) : undefined;
    const captain = parcel?.captain_id
      ? profiles.get(parcel.captain_id)
      : undefined;

    const preSealRaw =
      dispute.pre_seal_photo_url ?? parcel?.pre_seal_photo_url ?? null;
    const deliveryRaw =
      dispute.delivery_photo_url ?? parcel?.pod_photo_url ?? null;

    return {
      ...dispute,
      parcelStatus: parcel?.status ?? null,
      pickupLabel: parcel?.pickup_label ?? null,
      dropoffLabel: parcel?.dropoff_label ?? null,
      senderName: sender?.full_name ?? sender?.email ?? 'Unknown sender',
      captainName: parcel?.captain_id
        ? captain?.full_name ?? captain?.email ?? 'Assigned captain'
        : null,
      fareAmount: parcel?.fare_amount ?? null,
      paymentMethod: parcel?.payment_method ?? null,
      preSealUrl: preSealRaw ? signed.get(preSealRaw) ?? null : null,
      deliveryUrl: deliveryRaw ? signed.get(deliveryRaw) ?? null : null,
    };
  });

  const warning = parcelResult.error
    ? describeDbError(parcelResult.error, 'Loading disputed parcels')
    : null;

  return { data: view, error: warning };
}
