'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { cancelParcel, reassignParcel } from '@/app/actions/dispatch';
import { useRealtimeTable, type RealtimeStatus } from '@/hooks/use-realtime-table';
import {
  formatPkr,
  formatTime,
  relativeTime,
  ageMinutes,
} from '@/lib/format';
import { parcelStatusMeta } from '@/lib/status';
import type {
  DispatchCaptain,
  DispatchParcel,
  ParcelRow,
  ParcelStatus,
} from '@/lib/types';
import { cn } from '@/lib/utils';
import { Icon } from '@/components/ui/icon';
import { Modal } from '@/components/ui/modal';
import { CopyButton } from '@/components/ui/copy-button';
import { useToast } from '@/components/ui/toast';
import {
  Button,
  DataNotice,
  EmptyState,
  SectionHeading,
  StatCard,
  StatusPill,
} from '@/components/ui/primitives';

const FILTERS: Array<{ key: 'ALL' | ParcelStatus; label: string }> = [
  { key: 'ALL', label: 'All' },
  { key: 'SEARCHING', label: 'Searching' },
  { key: 'ASSIGNED', label: 'Assigned' },
  { key: 'PICKED_UP', label: 'Picked up' },
  { key: 'DELIVERED', label: 'Delivered' },
  { key: 'DISPUTED', label: 'Disputed' },
  { key: 'CANCELLED', label: 'Cancelled' },
];

const REASSIGNABLE = ['SEARCHING', 'ASSIGNED', 'MATCHED'];
const CANCELLABLE = ['SEARCHING', 'ASSIGNED', 'MATCHED', 'PICKED_UP'];

const BLIP_POSITIONS = [
  { left: '62%', top: '24%' },
  { left: '28%', top: '38%' },
  { left: '70%', top: '58%' },
  { left: '42%', top: '72%' },
  { left: '20%', top: '62%' },
  { left: '52%', top: '34%' },
  { left: '78%', top: '42%' },
  { left: '36%', top: '18%' },
];

function matchesFilter(parcel: DispatchParcel, filter: 'ALL' | ParcelStatus) {
  if (filter === 'ALL') return true;
  if (filter === 'ASSIGNED') {
    return parcel.status === 'ASSIGNED' || parcel.status === 'MATCHED';
  }
  return parcel.status === filter;
}

function realtimeLabel(status: RealtimeStatus) {
  switch (status) {
    case 'live':
      return { label: 'Realtime live', className: 'text-signal-green', dot: 'bg-signal-green' };
    case 'polling':
      return { label: 'Polling fallback', className: 'text-signal-amber', dot: 'bg-signal-amber' };
    case 'offline':
      return { label: 'Offline', className: 'text-signal-red', dot: 'bg-signal-red' };
    default:
      return { label: 'Connecting', className: 'text-obsidian-muted', dot: 'bg-obsidian-500' };
  }
}

function RadarScope({ parcels }: { parcels: DispatchParcel[] }) {
  const active = parcels
    .filter((parcel) => parcel.status === 'SEARCHING' || parcel.status === 'ASSIGNED' || parcel.status === 'MATCHED')
    .slice(0, BLIP_POSITIONS.length);

  return (
    <div className="panel overflow-hidden">
      <div className="flex items-center justify-between border-b border-white/[0.07] px-4 py-3">
        <div>
          <p className="eyebrow">Corridor radar</p>
          <p className="mt-0.5 text-xs font-semibold text-obsidian-soft">
            {active.length} live signals
          </p>
        </div>
        <span className="flex items-center gap-1.5 font-mono text-[9px] uppercase tracking-[0.16em] text-gold">
          <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-gold" />
          Sweep active
        </span>
      </div>

      <div className="relative mx-auto aspect-square w-full max-w-[300px] p-4">
        <div className="relative h-full w-full rounded-full border border-gold/15 bg-[radial-gradient(circle_at_center,rgba(250,204,21,0.08),rgba(9,9,11,0.2)_62%)]">
          <div className="absolute inset-[12%] rounded-full border border-white/[0.08]" />
          <div className="absolute inset-[28%] rounded-full border border-white/[0.07]" />
          <div className="absolute inset-[44%] rounded-full border border-gold/20" />
          <div className="absolute left-1/2 top-0 h-full w-px -translate-x-1/2 bg-white/[0.05]" />
          <div className="absolute left-0 top-1/2 h-px w-full -translate-y-1/2 bg-white/[0.05]" />
          <div
            className="absolute inset-0 animate-[spin_9s_linear_infinite] rounded-full"
            style={{
              background:
                'conic-gradient(from 0deg, rgba(250,204,21,0.20), rgba(250,204,21,0.04) 22%, transparent 38%)',
              maskImage: 'radial-gradient(circle, black 62%, transparent 63%)',
              WebkitMaskImage: 'radial-gradient(circle, black 62%, transparent 63%)',
            }}
          />

          {active.map((parcel, index) => {
            const position = BLIP_POSITIONS[index];
            const assigned = parcel.status !== 'SEARCHING';
            return (
              <span
                key={parcel.id}
                className="absolute -translate-x-1/2 -translate-y-1/2"
                style={position}
                title={`${parcel.pickup_label} → ${parcel.dropoff_label}`}
              >
                <span
                  className={cn(
                    'absolute -inset-1.5 rounded-full opacity-60',
                    assigned ? 'bg-signal-blue/25' : 'bg-gold/30',
                  )}
                />
                <span
                  className={cn(
                    'relative block h-2 w-2 rounded-full',
                    assigned ? 'bg-signal-blue' : 'bg-gold',
                  )}
                />
              </span>
            );
          })}

          <div className="absolute left-1/2 top-1/2 flex h-9 w-9 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-full border border-gold/30 bg-gold/10">
            <Icon name="radar" size={16} className="text-gold" />
          </div>
        </div>
      </div>

      <div className="flex items-center justify-between border-t border-white/[0.07] px-4 py-2.5 font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
        <span className="flex items-center gap-1.5">
          <span className="h-1.5 w-1.5 rounded-full bg-gold" /> Searching
        </span>
        <span className="flex items-center gap-1.5">
          <span className="h-1.5 w-1.5 rounded-full bg-signal-blue" /> Assigned
        </span>
        <span>30 km radius</span>
      </div>
    </div>
  );
}

export function DispatchBoard({
  initialParcels,
  captains,
  dataError,
}: {
  initialParcels: DispatchParcel[];
  captains: DispatchCaptain[];
  dataError: string | null;
}) {
  const router = useRouter();
  const { toast } = useToast();

  const [parcels, setParcels] = useState(initialParcels);
  const [filter, setFilter] = useState<'ALL' | ParcelStatus>('ALL');
  const [search, setSearch] = useState('');
  const [reassignTarget, setReassignTarget] = useState<DispatchParcel | null>(null);
  const [selectedCaptain, setSelectedCaptain] = useState('');
  const [cancelTarget, setCancelTarget] = useState<DispatchParcel | null>(null);
  const [pending, setPending] = useState<string | null>(null);
  const [lastEventAt, setLastEventAt] = useState<Date | null>(null);
  const refreshTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    setParcels(initialParcels);
  }, [initialParcels]);

  const approvedCaptains = useMemo(
    () =>
      captains
        .filter((captain) => captain.status === 'APPROVED')
        .sort((a, b) => a.activeParcels - b.activeParcels),
    [captains],
  );

  const captainByProfile = useMemo(
    () => new Map(captains.map((captain) => [captain.profileId, captain])),
    [captains],
  );

  function scheduleRefresh() {
    if (refreshTimer.current) clearTimeout(refreshTimer.current);
    refreshTimer.current = setTimeout(() => {
      router.refresh();
    }, 450);
  }

  useEffect(() => {
    return () => {
      if (refreshTimer.current) clearTimeout(refreshTimer.current);
    };
  }, []);

  const realtimeStatus = useRealtimeTable<ParcelRow>({
    table: 'parcels',
    onPayload: (payload) => {
      setLastEventAt(new Date());

      setParcels((current) => {
        if (payload.eventType === 'DELETE') {
          const oldId = (payload.old as Partial<ParcelRow>)?.id;
          return oldId ? current.filter((parcel) => parcel.id !== oldId) : current;
        }

        const row = payload.new as ParcelRow;
        if (!row?.id) return current;
        const existing = current.find((parcel) => parcel.id === row.id);
        const captain = row.captain_id
          ? captainByProfile.get(row.captain_id)
          : undefined;

        if (!existing) {
          return [
            {
              ...row,
              senderName: 'New sender',
              senderPhone: null,
              captainName: captain?.name ?? null,
              captainPhone: captain?.phone ?? null,
              captainVehicle: captain
                ? [captain.vehicleType, captain.vehiclePlate].filter(Boolean).join(' · ') || null
                : null,
              captainProfileId: captain?.captainProfileId ?? null,
            },
            ...current,
          ];
        }

        return current.map((parcel) =>
          parcel.id === row.id
            ? {
                ...parcel,
                ...row,
                captainName: captain?.name ?? (row.captain_id ? parcel.captainName : null),
                captainPhone: captain?.phone ?? (row.captain_id ? parcel.captainPhone : null),
                captainVehicle: captain
                  ? [captain.vehicleType, captain.vehiclePlate].filter(Boolean).join(' · ') || null
                  : parcel.captainVehicle,
                captainProfileId: captain?.captainProfileId ?? parcel.captainProfileId,
              }
            : parcel,
        );
      });

      scheduleRefresh();
    },
    onPoll: () => router.refresh(),
    pollMs: 20_000,
  });

  const counts = useMemo(() => {
    const base: Record<string, number> = { ALL: parcels.length };
    for (const parcel of parcels) {
      const key =
        parcel.status === 'MATCHED' ? 'ASSIGNED' : parcel.status;
      base[key] = (base[key] ?? 0) + 1;
    }
    return base;
  }, [parcels]);

  const visible = useMemo(() => {
    const term = search.trim().toLowerCase();
    return parcels.filter((parcel) => {
      if (!matchesFilter(parcel, filter)) return false;
      if (!term) return true;
      return [
        parcel.id,
        parcel.recipient_name,
        parcel.recipient_phone,
        parcel.pickup_label,
        parcel.dropoff_label,
        parcel.senderName,
        parcel.captainName,
        parcel.status,
      ]
        .filter(Boolean)
        .some((value) => String(value).toLowerCase().includes(term));
    });
  }, [parcels, filter, search]);

  const searching = counts.SEARCHING ?? 0;
  const assigned = counts.ASSIGNED ?? 0;
  const pickedUp = counts.PICKED_UP ?? 0;
  const disputed = counts.DISPUTED ?? 0;
  const realtime = realtimeLabel(realtimeStatus);

  async function handleReassign() {
    if (!reassignTarget || !selectedCaptain) return;
    setPending(reassignTarget.id);
    const captain = captainByProfile.get(selectedCaptain);

    const result = await reassignParcel({
      parcelId: reassignTarget.id,
      captainId: selectedCaptain,
    });

    setPending(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Reassignment failed', description: result.error });
      return;
    }

    setParcels((current) =>
      current.map((parcel) =>
        parcel.id === reassignTarget.id
          ? {
              ...parcel,
              captain_id: selectedCaptain,
              status: 'ASSIGNED',
              captainName: captain?.name ?? parcel.captainName,
              captainPhone: captain?.phone ?? parcel.captainPhone,
              captainVehicle: captain
                ? [captain.vehicleType, captain.vehiclePlate].filter(Boolean).join(' · ') || null
                : parcel.captainVehicle,
              captainProfileId: captain?.captainProfileId ?? parcel.captainProfileId,
            }
          : parcel,
      ),
    );

    toast({
      tone: 'success',
      title: 'Parcel reassigned',
      description: result.message,
    });
    setReassignTarget(null);
    setSelectedCaptain('');
    router.refresh();
  }

  async function handleCancel() {
    if (!cancelTarget) return;
    setPending(cancelTarget.id);
    const result = await cancelParcel(cancelTarget.id);
    setPending(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Cancellation failed', description: result.error });
      return;
    }

    setParcels((current) =>
      current.map((parcel) =>
        parcel.id === cancelTarget.id
          ? { ...parcel, status: 'CANCELLED' }
          : parcel,
      ),
    );
    toast({ tone: 'success', title: 'Parcel cancelled', description: result.message });
    setCancelTarget(null);
    router.refresh();
  }

  return (
    <div className="space-y-6">
      <SectionHeading
        eyebrow="Live operations"
        title="Parcel & captain dispatch radar"
        description="Every active parcel streamed from Supabase Realtime. Reassign, cancel and escalate without leaving the tower."
        actions={
          <div className="flex items-center gap-2">
            <span className="flex items-center gap-1.5 rounded-full border border-white/10 bg-white/[0.03] px-2.5 py-1.5">
              <span className={cn('h-1.5 w-1.5 rounded-full', realtime.dot)} />
              <span className={cn('font-mono text-[9px] uppercase tracking-[0.14em]', realtime.className)}>
                {realtime.label}
              </span>
            </span>
            <Button
              variant="secondary"
              size="sm"
              icon="refresh"
              onClick={() => router.refresh()}
            >
              Refresh
            </Button>
          </div>
        }
      />

      {dataError ? <DataNotice message={dataError} /> : null}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          label="Searching"
          value={searching}
          icon="search"
          tone="gold"
          hint="Awaiting captain match"
          footer={
            <div className="h-1 overflow-hidden rounded-full bg-white/[0.06]">
              <div
                className="h-full rounded-full bg-gold"
                style={{ width: `${parcels.length ? (searching / parcels.length) * 100 : 0}%` }}
              />
            </div>
          }
        />
        <StatCard
          label="Assigned"
          value={assigned}
          icon="package"
          tone="blue"
          hint="Captain en route to pickup"
        />
        <StatCard
          label="Picked up"
          value={pickedUp}
          icon="activity"
          tone="neutral"
          hint="In transit on corridor"
        />
        <StatCard
          label="Disputed"
          value={disputed}
          icon="siren"
          tone={disputed > 0 ? 'red' : 'neutral'}
          hint="Requires safety review"
          footer={
            disputed > 0 ? (
              <Link
                href="/safety"
                className="inline-flex items-center gap-1 text-[10px] font-semibold text-signal-red hover:underline"
              >
                Open safety center <Icon name="arrowRight" size={11} />
              </Link>
            ) : undefined
          }
        />
      </div>

      <div className="grid gap-5 xl:grid-cols-[minmax(0,1fr)_320px]">
        <div className="panel min-w-0 overflow-hidden">
          <div className="flex flex-col gap-3 border-b border-white/[0.07] p-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="eyebrow">Dispatch board</p>
                <p className="mt-0.5 text-xs text-obsidian-muted">
                  {visible.length} of {parcels.length} parcels
                  {lastEventAt ? (
                    <span className="ml-2 text-obsidian-500">
                      · event {formatTime(lastEventAt.toISOString())}
                    </span>
                  ) : null}
                </p>
              </div>
              <div className="relative w-full sm:w-64">
                <Icon
                  name="search"
                  size={14}
                  className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-obsidian-500"
                />
                <input
                  value={search}
                  onChange={(event) => setSearch(event.target.value)}
                  placeholder="Search parcel, route, captain…"
                  className="input py-2 pl-9 text-xs"
                  aria-label="Search parcels"
                />
              </div>
            </div>

            <div className="scrollbar-none -mb-1 flex gap-1.5 overflow-x-auto pb-1">
              {FILTERS.map((item) => {
                const count = counts[item.key] ?? 0;
                const active = filter === item.key;
                return (
                  <button
                    key={item.key}
                    type="button"
                    onClick={() => setFilter(item.key)}
                    className={cn(
                      'flex shrink-0 items-center gap-1.5 rounded-lg border px-2.5 py-1.5 text-[11px] font-semibold transition-colors',
                      active
                        ? 'border-gold/40 bg-gold/10 text-gold'
                        : 'border-white/[0.07] bg-white/[0.02] text-obsidian-muted hover:border-white/15 hover:text-obsidian-soft',
                    )}
                  >
                    {item.label}
                    <span
                      className={cn(
                        'rounded px-1 font-mono text-[9px]',
                        active ? 'bg-gold/15 text-gold' : 'bg-white/[0.06] text-obsidian-500',
                      )}
                    >
                      {count}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>

          {visible.length === 0 ? (
            <div className="p-4">
              <EmptyState
                icon="radar"
                title="No parcels match this view"
                description="Clear the search or switch filters. New parcels appear here the moment they are created."
                compact
              />
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="table-shell min-w-[940px]">
                <thead>
                  <tr>
                    <th>Parcel</th>
                    <th>Route</th>
                    <th>Captain</th>
                    <th>Fare</th>
                    <th>Age</th>
                    <th>Status</th>
                    <th className="text-right">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {visible.map((parcel) => {
                    const meta = parcelStatusMeta(parcel.status);
                    const actionable = REASSIGNABLE.includes(parcel.status);
                    const cancellable = CANCELLABLE.includes(parcel.status);
                    const age = ageMinutes(parcel.created_at);

                    return (
                      <tr key={parcel.id}>
                        <td>
                          <div className="flex flex-col gap-1">
                            <div className="flex items-center gap-1.5">
                              <span className="font-mono text-[11px] font-bold text-obsidian-soft">
                                {parcel.id.slice(0, 8)}
                              </span>
                              <CopyButton value={parcel.id} />
                            </div>
                            <span className="max-w-[180px] truncate text-[11px] text-obsidian-muted">
                              {parcel.recipient_name ?? 'Recipient'}
                              {parcel.recipient_phone ? ` · ${parcel.recipient_phone}` : ''}
                            </span>
                            <span className="font-mono text-[9px] uppercase tracking-[0.12em] text-obsidian-500">
                              {parcel.delivery_type?.replaceAll('_', ' ') ?? 'PARCEL'}
                            </span>
                          </div>
                        </td>
                        <td>
                          <div className="max-w-[250px] space-y-1">
                            <div className="flex items-start gap-1.5">
                              <span className="mt-1 h-1.5 w-1.5 shrink-0 rounded-full bg-gold" />
                              <span className="truncate text-[11px] text-obsidian-soft">
                                {parcel.pickup_label}
                              </span>
                            </div>
                            <div className="flex items-start gap-1.5">
                              <span className="mt-1 h-1.5 w-1.5 shrink-0 rounded-full bg-obsidian-500" />
                              <span className="truncate text-[11px] text-obsidian-muted">
                                {parcel.dropoff_label}
                              </span>
                            </div>
                          </div>
                        </td>
                        <td>
                          {parcel.captain_id ? (
                            <div className="space-y-0.5">
                              <p className="max-w-[150px] truncate text-[11px] font-semibold text-obsidian-soft">
                                {parcel.captainName ?? 'Assigned captain'}
                              </p>
                              <p className="max-w-[150px] truncate font-mono text-[9px] uppercase tracking-[0.1em] text-obsidian-500">
                                {parcel.captainVehicle ?? 'Vehicle pending'}
                              </p>
                            </div>
                          ) : (
                            <span className="text-[11px] italic text-obsidian-500">
                              Unassigned
                            </span>
                          )}
                        </td>
                        <td>
                          <p className="font-mono text-[12px] font-bold tabular text-obsidian-soft">
                            {formatPkr(parcel.fare_amount)}
                          </p>
                          <p className="font-mono text-[9px] uppercase tracking-[0.12em] text-obsidian-500">
                            {parcel.payment_method ?? 'ESCROW'}
                          </p>
                        </td>
                        <td>
                          <p
                            className={cn(
                              'text-[11px] font-semibold',
                              age > 30 && parcel.status === 'SEARCHING'
                                ? 'text-signal-red'
                                : 'text-obsidian-muted',
                            )}
                            title={parcel.created_at}
                          >
                            {relativeTime(parcel.created_at)}
                          </p>
                          <p className="font-mono text-[9px] text-obsidian-500">
                            {age}m elapsed
                          </p>
                        </td>
                        <td>
                          <StatusPill
                            label={meta.label}
                            className={meta.className}
                            dot={meta.dot}
                            pulse={parcel.status === 'SEARCHING' || parcel.status === 'DISPUTED'}
                          />
                        </td>
                        <td>
                          <div className="flex items-center justify-end gap-1.5">
                            {actionable ? (
                              <Button
                                variant="secondary"
                                size="sm"
                                icon="users"
                                onClick={() => {
                                  setReassignTarget(parcel);
                                  const currentIsApproved =
                                    parcel.captain_id &&
                                    approvedCaptains.some(
                                      (captain) =>
                                        captain.profileId === parcel.captain_id,
                                    );
                                  setSelectedCaptain(
                                    currentIsApproved ? parcel.captain_id! : '',
                                  );
                                }}
                              >
                                Reassign
                              </Button>
                            ) : null}
                            {cancellable ? (
                              <button
                                type="button"
                                onClick={() => setCancelTarget(parcel)}
                                className="rounded-lg border border-signal-red/25 bg-signal-red/[0.07] p-1.5 text-signal-red transition-colors hover:bg-signal-red/15"
                                title="Cancel parcel"
                                aria-label={`Cancel parcel ${parcel.id.slice(0, 8)}`}
                              >
                                <Icon name="xCircle" size={14} />
                              </button>
                            ) : null}
                            {parcel.status === 'DISPUTED' ? (
                              <Link
                                href="/safety"
                                className="inline-flex items-center gap-1 rounded-lg border border-signal-red/25 bg-signal-red/[0.07] px-2 py-1.5 text-[10px] font-bold text-signal-red hover:bg-signal-red/15"
                              >
                                Review <Icon name="arrowUpRight" size={11} />
                              </Link>
                            ) : null}
                            {!actionable && !cancellable && parcel.status !== 'DISPUTED' ? (
                              <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
                                Closed
                              </span>
                            ) : null}
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>

        <div className="space-y-5">
          <RadarScope parcels={parcels} />

          <div className="panel">
            <div className="flex items-center justify-between border-b border-white/[0.07] px-4 py-3">
              <div>
                <p className="eyebrow">Captain roster</p>
                <p className="mt-0.5 text-xs font-semibold text-obsidian-soft">
                  {approvedCaptains.length} approved
                </p>
              </div>
              <Link
                href="/captains"
                className="font-mono text-[9px] uppercase tracking-[0.14em] text-gold hover:underline"
              >
                KYC queue
              </Link>
            </div>
            <div className="divide-y divide-white/[0.05]">
              {approvedCaptains.length === 0 ? (
                <p className="px-4 py-6 text-center text-[11px] text-obsidian-500">
                  No approved captains available.
                </p>
              ) : (
                approvedCaptains.slice(0, 6).map((captain) => (
                  <div
                    key={captain.profileId}
                    className="flex items-center gap-2.5 px-4 py-2.5"
                  >
                    <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg border border-white/10 bg-white/[0.03] font-mono text-[10px] font-bold text-obsidian-muted">
                      {captain.name.slice(0, 2).toUpperCase()}
                    </span>
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[11px] font-semibold text-obsidian-soft">
                        {captain.name}
                      </p>
                      <p className="truncate font-mono text-[9px] uppercase tracking-[0.1em] text-obsidian-500">
                        {[captain.vehicleType, captain.vehiclePlate].filter(Boolean).join(' · ') || 'Vehicle pending'}
                      </p>
                    </div>
                    <span
                      className={cn(
                        'rounded px-1.5 py-0.5 font-mono text-[9px] font-bold',
                        captain.activeParcels > 0
                          ? 'bg-signal-blue/10 text-signal-blue'
                          : 'bg-signal-green/10 text-signal-green',
                      )}
                      title="Active parcels"
                    >
                      {captain.activeParcels}
                    </span>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>
      </div>

      {/* Reassign modal */}
      <Modal
        open={Boolean(reassignTarget)}
        onClose={() => {
          if (!pending) {
            setReassignTarget(null);
            setSelectedCaptain('');
          }
        }}
        title="Reassign parcel"
        description={
          reassignTarget
            ? `${reassignTarget.pickup_label} → ${reassignTarget.dropoff_label}`
            : undefined
        }
        footer={
          <>
            <Button
              variant="ghost"
              onClick={() => {
                setReassignTarget(null);
                setSelectedCaptain('');
              }}
              disabled={Boolean(pending)}
            >
              Cancel
            </Button>
            <Button
              variant="primary"
              icon="users"
              loading={Boolean(pending)}
              disabled={!selectedCaptain}
              onClick={() => void handleReassign()}
            >
              Confirm reassignment
            </Button>
          </>
        }
      >
        {reassignTarget ? (
          <div className="space-y-4">
            <div className="rounded-xl border border-white/[0.07] bg-obsidian-950/60 p-3">
              <p className="font-mono text-[9px] uppercase tracking-[0.16em] text-obsidian-500">
                Current assignment
              </p>
              <p className="mt-1 text-xs font-semibold text-obsidian-soft">
                {reassignTarget.captainName ?? 'Unassigned'}
              </p>
              <p className="font-mono text-[10px] text-obsidian-muted">
                {reassignTarget.captainVehicle ?? 'No vehicle on file'}
              </p>
            </div>

            <div>
              <label htmlFor="captain-select" className="label">
                Approved captain
              </label>
              <select
                id="captain-select"
                value={selectedCaptain}
                onChange={(event) => setSelectedCaptain(event.target.value)}
                className="select"
              >
                <option value="">Select a captain…</option>
                {approvedCaptains.map((captain) => (
                  <option key={captain.profileId} value={captain.profileId}>
                    {captain.name}
                    {captain.vehiclePlate ? ` — ${captain.vehiclePlate}` : ''}
                    {` (${captain.activeParcels} active)`}
                  </option>
                ))}
              </select>
              <p className="mt-2 text-[10px] leading-relaxed text-obsidian-muted">
                Only captains with an APPROVED KYC profile are listed. The parcel
                status moves to ASSIGNED and the captain receives the live
                assignment.
              </p>
            </div>
          </div>
        ) : null}
      </Modal>

      {/* Cancel modal */}
      <Modal
        open={Boolean(cancelTarget)}
        onClose={() => {
          if (!pending) setCancelTarget(null);
        }}
        title="Cancel this parcel?"
        description="This immediately stops the delivery workflow. The sender and assigned captain will see the parcel as CANCELLED."
        tone="danger"
        size="sm"
        footer={
          <>
            <Button
              variant="ghost"
              onClick={() => setCancelTarget(null)}
              disabled={Boolean(pending)}
            >
              Keep parcel
            </Button>
            <Button
              variant="danger"
              icon="xCircle"
              loading={Boolean(pending)}
              onClick={() => void handleCancel()}
            >
              Cancel parcel
            </Button>
          </>
        }
      >
        {cancelTarget ? (
          <div className="space-y-2 rounded-xl border border-signal-red/20 bg-signal-red/[0.05] p-3 text-xs">
            <p className="font-mono text-[10px] text-signal-red">
              {cancelTarget.id}
            </p>
            <p className="font-semibold text-obsidian-soft">
              {cancelTarget.pickup_label} → {cancelTarget.dropoff_label}
            </p>
            <p className="text-obsidian-muted">
              Captain: {cancelTarget.captainName ?? 'Unassigned'} · Fare:{' '}
              {formatPkr(cancelTarget.fare_amount)}
            </p>
          </div>
        ) : null}
      </Modal>
    </div>
  );
}
