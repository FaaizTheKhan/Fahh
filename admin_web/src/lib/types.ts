/**
 * Domain contracts for the FAHH Super Admin Control Tower.
 *
 * These mirror the production Supabase tables the console is wired to:
 *   profiles, captain_profiles, parcels, pricing_rules, wallet_ledger, disputes.
 * Keep this file dependency-free so it can be imported from both the server and
 * the browser bundle.
 */

export type UserRole = 'ADMIN' | 'SENDER' | 'CAPTAIN';

export type KycStatus =
  | 'UNVERIFIED'
  | 'PENDING'
  | 'APPROVED'
  | 'REJECTED'
  | 'SUSPENDED';

export type ParcelStatus =
  | 'SEARCHING'
  | 'ASSIGNED'
  | 'MATCHED'
  | 'PICKED_UP'
  | 'DELIVERED'
  | 'DISPUTED'
  | 'CANCELLED';

export type DisputeStatus =
  | 'OPEN'
  | 'UNDER_REVIEW'
  | 'RESOLVED'
  | 'ESCALATED'
  | 'DISMISSED';

export type DisputePriority = 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL';

export type LedgerEntryType =
  | 'TOPUP'
  | 'ESCROW_HOLD'
  | 'CAPTAIN_EARNING'
  | 'PLATFORM_FEE'
  | 'COD_COLLECTED'
  | 'COD_SETTLED'
  | 'WITHDRAWAL'
  | 'SENDER_SPEND';

export interface ProfileRow {
  id: string;
  email: string | null;
  full_name: string | null;
  phone: string | null;
  avatar_url: string | null;
  role: UserRole;
  kyc_status: KycStatus;
  created_at: string;
}

export interface CaptainProfileRow {
  id: string;
  profile_id: string;
  cnic_number: string | null;
  cnic_front_url: string | null;
  cnic_back_url: string | null;
  license_url: string | null;
  vehicle_type: string | null;
  vehicle_plate: string | null;
  vehicle_photo_url: string | null;
  status: KycStatus;
  rejection_reason: string | null;
  reviewed_by: string | null;
  reviewed_at: string | null;
  created_at: string;
  updated_at: string | null;
}

export interface ParcelRow {
  id: string;
  sender_id: string;
  captain_id: string | null;
  delivery_type: string | null;
  recipient_name: string | null;
  recipient_phone: string | null;
  pickup_label: string;
  dropoff_label: string;
  category: string | null;
  fare_amount: number | null;
  platform_fee: number | null;
  payment_method: 'ESCROW' | 'COD' | null;
  pre_seal_photo_url: string | null;
  pod_photo_url: string | null;
  status: ParcelStatus;
  created_at: string;
  updated_at: string | null;
}

export interface PricingRuleRow {
  id: string;
  corridor_type: string;
  base_fare: number;
  per_km_rate: number;
  surge_multiplier: number;
  commission_pct: number;
  is_active: boolean;
  created_at: string;
  updated_at: string | null;
}

export interface WalletLedgerRow {
  id: string;
  user_id: string;
  parcel_id: string | null;
  entry_type: LedgerEntryType;
  amount: number;
  balance_after: number;
  metadata: Record<string, unknown> | null;
  created_at: string;
}

export interface DisputeRow {
  id: string;
  parcel_id: string;
  raised_by: string;
  against_id: string | null;
  reason: string;
  details: string | null;
  is_sos: boolean;
  status: DisputeStatus;
  priority: DisputePriority;
  pre_seal_photo_url: string | null;
  delivery_photo_url: string | null;
  resolution_action: string | null;
  resolution_notes: string | null;
  resolved_by: string | null;
  resolved_at: string | null;
  created_at: string;
}

/* -------------------------------------------------------------------------- */
/* View models                                                                 */
/* -------------------------------------------------------------------------- */

export interface DispatchParcel extends ParcelRow {
  senderName: string;
  senderPhone: string | null;
  captainName: string | null;
  captainPhone: string | null;
  captainVehicle: string | null;
  captainProfileId: string | null;
}

export interface DispatchCaptain {
  profileId: string;
  captainProfileId: string;
  name: string;
  phone: string | null;
  vehicleType: string | null;
  vehiclePlate: string | null;
  status: KycStatus;
  activeParcels: number;
}

export interface KycDocument {
  label: string;
  path: string;
  url: string | null;
  kind: 'image' | 'pdf' | 'unknown';
}

export interface CaptainKycView extends CaptainProfileRow {
  fullName: string;
  email: string | null;
  phone: string | null;
  avatarUrl: string | null;
  docs: KycDocument[];
  missingDocs: string[];
}

export interface CaptainBalance {
  profileId: string;
  name: string;
  email: string | null;
  phone: string | null;
  balance: number;
  codFloat: number;
  activeCodParcels: number;
  lastEntryAt: string | null;
}

export interface FinanceSnapshot {
  platformCommission: number;
  captainLiability: number;
  codFloatInTransit: number;
  eligiblePayouts: number;
  eligiblePayoutTotal: number;
  payoutThreshold: number;
  ledgerCredits: number;
  ledgerDebits: number;
  captains: CaptainBalance[];
  recentEntries: Array<WalletLedgerRow & { captainName: string }>;
}

export interface SafetyDisputeView extends DisputeRow {
  parcelStatus: ParcelStatus | null;
  pickupLabel: string | null;
  dropoffLabel: string | null;
  senderName: string;
  captainName: string | null;
  fareAmount: number | null;
  paymentMethod: string | null;
  preSealUrl: string | null;
  deliveryUrl: string | null;
}

export type ActionResult =
  | { ok: true; message?: string }
  | { ok: false; error: string };

export type DataResult<T> =
  | { data: T; error: null }
  | { data: T; error: string };
