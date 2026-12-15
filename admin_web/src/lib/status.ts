import type {
  DisputePriority,
  LedgerEntryType,
  ParcelStatus,
} from '@/lib/types';

interface StatusMeta {
  label: string;
  className: string;
  dot: string;
}

/**
 * Parcel states are shared with the consumer/captain apps. `MATCHED` is kept as
 * an alias of `ASSIGNED` because the mobile app writes MATCHED while the admin
 * console surfaces it as ASSIGNED.
 */
export const PARCEL_STATUS_META: Record<string, StatusMeta> = {
  SEARCHING: {
    label: 'Searching',
    className: 'border-gold/30 bg-gold/10 text-gold',
    dot: 'bg-gold',
  },
  ASSIGNED: {
    label: 'Assigned',
    className: 'border-signal-blue/30 bg-signal-blue/10 text-signal-blue',
    dot: 'bg-signal-blue',
  },
  MATCHED: {
    label: 'Assigned',
    className: 'border-signal-blue/30 bg-signal-blue/10 text-signal-blue',
    dot: 'bg-signal-blue',
  },
  PICKED_UP: {
    label: 'Picked up',
    className: 'border-signal-violet/30 bg-signal-violet/10 text-signal-violet',
    dot: 'bg-signal-violet',
  },
  DELIVERED: {
    label: 'Delivered',
    className: 'border-signal-green/30 bg-signal-green/10 text-signal-green',
    dot: 'bg-signal-green',
  },
  DISPUTED: {
    label: 'Disputed',
    className: 'border-signal-red/40 bg-signal-red/10 text-signal-red',
    dot: 'bg-signal-red',
  },
  CANCELLED: {
    label: 'Cancelled',
    className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
    dot: 'bg-obsidian-500',
  },
};

export const KYC_STATUS_META: Record<string, StatusMeta> = {
  PENDING: {
    label: 'Pending review',
    className: 'border-gold/30 bg-gold/10 text-gold',
    dot: 'bg-gold',
  },
  APPROVED: {
    label: 'Approved',
    className: 'border-signal-green/30 bg-signal-green/10 text-signal-green',
    dot: 'bg-signal-green',
  },
  REJECTED: {
    label: 'Rejected',
    className: 'border-signal-red/40 bg-signal-red/10 text-signal-red',
    dot: 'bg-signal-red',
  },
  SUSPENDED: {
    label: 'Suspended',
    className: 'border-signal-amber/30 bg-signal-amber/10 text-signal-amber',
    dot: 'bg-signal-amber',
  },
  UNVERIFIED: {
    label: 'Unverified',
    className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
    dot: 'bg-obsidian-500',
  },
};

export const DISPUTE_STATUS_META: Record<string, StatusMeta> = {
  OPEN: {
    label: 'Open',
    className: 'border-signal-red/40 bg-signal-red/10 text-signal-red',
    dot: 'bg-signal-red',
  },
  UNDER_REVIEW: {
    label: 'Under review',
    className: 'border-gold/30 bg-gold/10 text-gold',
    dot: 'bg-gold',
  },
  ESCALATED: {
    label: 'Escalated',
    className: 'border-signal-amber/30 bg-signal-amber/10 text-signal-amber',
    dot: 'bg-signal-amber',
  },
  RESOLVED: {
    label: 'Resolved',
    className: 'border-signal-green/30 bg-signal-green/10 text-signal-green',
    dot: 'bg-signal-green',
  },
  DISMISSED: {
    label: 'Dismissed',
    className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
    dot: 'bg-obsidian-500',
  },
};

export const PRIORITY_META: Record<DisputePriority, StatusMeta> = {
  LOW: {
    label: 'Low',
    className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
    dot: 'bg-obsidian-500',
  },
  MEDIUM: {
    label: 'Medium',
    className: 'border-signal-blue/30 bg-signal-blue/10 text-signal-blue',
    dot: 'bg-signal-blue',
  },
  HIGH: {
    label: 'High',
    className: 'border-signal-amber/30 bg-signal-amber/10 text-signal-amber',
    dot: 'bg-signal-amber',
  },
  CRITICAL: {
    label: 'Critical',
    className: 'border-signal-red/40 bg-signal-red/10 text-signal-red',
    dot: 'bg-signal-red',
  },
};

export const LEDGER_ENTRY_META: Record<LedgerEntryType, StatusMeta> = {
  TOPUP: {
    label: 'Top-up',
    className: 'border-signal-green/30 bg-signal-green/10 text-signal-green',
    dot: 'bg-signal-green',
  },
  ESCROW_HOLD: {
    label: 'Escrow hold',
    className: 'border-signal-blue/30 bg-signal-blue/10 text-signal-blue',
    dot: 'bg-signal-blue',
  },
  CAPTAIN_EARNING: {
    label: 'Captain earning',
    className: 'border-signal-green/30 bg-signal-green/10 text-signal-green',
    dot: 'bg-signal-green',
  },
  PLATFORM_FEE: {
    label: 'Platform fee',
    className: 'border-gold/30 bg-gold/10 text-gold',
    dot: 'bg-gold',
  },
  COD_COLLECTED: {
    label: 'COD collected',
    className: 'border-signal-amber/30 bg-signal-amber/10 text-signal-amber',
    dot: 'bg-signal-amber',
  },
  COD_SETTLED: {
    label: 'COD settled',
    className: 'border-signal-amber/30 bg-signal-amber/10 text-signal-amber',
    dot: 'bg-signal-amber',
  },
  WITHDRAWAL: {
    label: 'Withdrawal',
    className: 'border-signal-violet/30 bg-signal-violet/10 text-signal-violet',
    dot: 'bg-signal-violet',
  },
  SENDER_SPEND: {
    label: 'Sender spend',
    className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
    dot: 'bg-obsidian-500',
  },
};

export function parcelStatusMeta(status: string | null | undefined): StatusMeta {
  return (
    PARCEL_STATUS_META[status ?? ''] ?? {
      label: status ?? 'Unknown',
      className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
      dot: 'bg-obsidian-500',
    }
  );
}

export function kycStatusMeta(status: string | null | undefined): StatusMeta {
  return (
    KYC_STATUS_META[status ?? ''] ?? {
      label: status ?? 'Unknown',
      className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
      dot: 'bg-obsidian-500',
    }
  );
}

export function disputeStatusMeta(status: string | null | undefined): StatusMeta {
  return (
    DISPUTE_STATUS_META[status ?? ''] ?? {
      label: status ?? 'Unknown',
      className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
      dot: 'bg-obsidian-500',
    }
  );
}

export function priorityMeta(priority: string | null | undefined): StatusMeta {
  return (
    PRIORITY_META[(priority ?? 'LOW') as DisputePriority] ?? PRIORITY_META.LOW
  );
}

export function ledgerEntryMeta(type: string | null | undefined): StatusMeta {
  return (
    LEDGER_ENTRY_META[(type ?? 'SENDER_SPEND') as LedgerEntryType] ?? {
      label: type ?? 'Entry',
      className: 'border-white/10 bg-white/[0.04] text-obsidian-muted',
      dot: 'bg-obsidian-500',
    }
  );
}

export const OPEN_PARCEL_STATUSES: ParcelStatus[] = [
  'SEARCHING',
  'ASSIGNED',
  'MATCHED',
  'PICKED_UP',
  'DISPUTED',
];
