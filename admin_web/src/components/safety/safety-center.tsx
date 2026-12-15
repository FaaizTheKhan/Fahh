'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  resolveDispute,
  setDisputeUnderReview,
  type ResolutionAction,
} from '@/app/actions/safety';
import { useRealtimeTable } from '@/hooks/use-realtime-table';
import {
  formatDateTime,
  formatPkr,
  relativeTime,
} from '@/lib/format';
import {
  disputeStatusMeta,
  parcelStatusMeta,
  priorityMeta,
} from '@/lib/status';
import type { DisputeRow, SafetyDisputeView } from '@/lib/types';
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

type SafetyTab = 'OPEN' | 'SOS' | 'RESOLVED' | 'ALL';

const TABS: Array<{ key: SafetyTab; label: string }> = [
  { key: 'OPEN', label: 'Active cases' },
  { key: 'SOS', label: 'SOS only' },
  { key: 'RESOLVED', label: 'Closed' },
  { key: 'ALL', label: 'All cases' },
];

const OPEN_STATUSES = ['OPEN', 'UNDER_REVIEW', 'ESCALATED'];

const RESOLUTION_OPTIONS: Array<{
  value: ResolutionAction;
  label: string;
  description: string;
  icon: 'wallet' | 'checkCircle' | 'alertTriangle' | 'arrowUpRight' | 'xCircle';
}> = [
  {
    value: 'REFUND_SENDER',
    label: 'Refund sender',
    description: 'Uphold the claim. Record a sender refund decision for finance.',
    icon: 'wallet',
  },
  {
    value: 'RELEASE_CAPTAIN',
    label: 'Release captain payout',
    description: 'Clear the captain and release withheld earnings.',
    icon: 'checkCircle',
  },
  {
    value: 'WARN_CAPTAIN',
    label: 'Warn captain',
    description: 'Resolve with a formal warning on the captain record.',
    icon: 'alertTriangle',
  },
  {
    value: 'ESCALATE',
    label: 'Escalate to trust & safety',
    description: 'Keep the case open for a deeper investigation.',
    icon: 'arrowUpRight',
  },
  {
    value: 'DISMISS',
    label: 'Dismiss dispute',
    description: 'No action required. Close without financial impact.',
    icon: 'xCircle',
  },
];

function PhotoPanel({
  label,
  sublabel,
  url,
  onOpen,
  tone,
}: {
  label: string;
  sublabel: string;
  url: string | null;
  onOpen: () => void;
  tone: 'gold' | 'blue';
}) {
  return (
    <div
      className={cn(
        'overflow-hidden rounded-xl border bg-obsidian-950',
        tone === 'gold' ? 'border-gold/20' : 'border-signal-blue/20',
      )}
    >
      <div className="flex items-center justify-between gap-2 border-b border-white/[0.06] px-3 py-2">
        <div>
          <p
            className={cn(
              'font-mono text-[8px] uppercase tracking-[0.16em]',
              tone === 'gold' ? 'text-gold' : 'text-signal-blue',
            )}
          >
            {label}
          </p>
          <p className="text-[9px] text-obsidian-500">{sublabel}</p>
        </div>
        <span className="flex h-5 w-5 items-center justify-center rounded border border-white/10 bg-white/[0.03] text-obsidian-muted">
          <Icon name={tone === 'gold' ? 'package' : 'checkCircle'} size={11} />
        </span>
      </div>

      {url ? (
        <button
          type="button"
          onClick={onOpen}
          className="group relative block h-44 w-full overflow-hidden text-left"
          aria-label={`Open ${label}`}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={url}
            alt={label}
            className="h-full w-full object-cover opacity-90 transition-opacity group-hover:opacity-100"
            loading="lazy"
          />
          <span className="absolute right-2 top-2 rounded-md border border-white/15 bg-obsidian/80 p-1 text-obsidian-soft backdrop-blur-sm">
            <Icon name="eye" size={12} />
          </span>
        </button>
      ) : (
        <div className="flex h-44 flex-col items-center justify-center gap-2 text-obsidian-500">
          <Icon name="image" size={20} />
          <span className="text-[9px] uppercase tracking-[0.12em]">
            Evidence missing
          </span>
        </div>
      )}
    </div>
  );
}

export function SafetyCenter({
  disputes,
  dataError,
}: {
  disputes: SafetyDisputeView[];
  dataError: string | null;
}) {
  const router = useRouter();
  const { toast } = useToast();

  const [tab, setTab] = useState<SafetyTab>('OPEN');
  const [search, setSearch] = useState('');
  const [resolveTarget, setResolveTarget] = useState<SafetyDisputeView | null>(null);
  const [action, setAction] = useState<ResolutionAction>('REFUND_SENDER');
  const [notes, setNotes] = useState('');
  const [pendingId, setPendingId] = useState<string | null>(null);
  const [preview, setPreview] = useState<{ url: string; label: string } | null>(null);
  const refreshTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    return () => {
      if (refreshTimer.current) clearTimeout(refreshTimer.current);
    };
  }, []);

  const realtimeStatus = useRealtimeTable<DisputeRow>({
    table: 'disputes',
    onPayload: (payload) => {
      if (payload.eventType === 'DELETE') return;
      if (refreshTimer.current) clearTimeout(refreshTimer.current);
      refreshTimer.current = setTimeout(() => router.refresh(), 450);
    },
    onPoll: () => router.refresh(),
    pollMs: 25_000,
  });

  const counts = useMemo(() => {
    const open = disputes.filter((dispute) =>
      OPEN_STATUSES.includes(dispute.status),
    );
    return {
      ALL: disputes.length,
      OPEN: open.length,
      SOS: open.filter((dispute) => dispute.is_sos).length,
      RESOLVED: disputes.filter(
        (dispute) => dispute.status === 'RESOLVED' || dispute.status === 'DISMISSED',
      ).length,
    };
  }, [disputes]);

  const visible = useMemo(() => {
    const term = search.trim().toLowerCase();
    return disputes.filter((dispute) => {
      if (tab === 'OPEN' && !OPEN_STATUSES.includes(dispute.status)) return false;
      if (tab === 'SOS' && !dispute.is_sos) return false;
      if (
        tab === 'RESOLVED' &&
        dispute.status !== 'RESOLVED' &&
        dispute.status !== 'DISMISSED'
      ) {
        return false;
      }
      if (!term) return true;
      return [
        dispute.id,
        dispute.parcel_id,
        dispute.reason,
        dispute.details,
        dispute.senderName,
        dispute.captainName,
        dispute.pickupLabel,
        dispute.dropoffLabel,
      ]
        .filter(Boolean)
        .some((value) => String(value).toLowerCase().includes(term));
    });
  }, [disputes, tab, search]);

  async function markUnderReview(dispute: SafetyDisputeView) {
    setPendingId(dispute.id);
    const result = await setDisputeUnderReview(dispute.id);
    setPendingId(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Update failed', description: result.error });
      return;
    }
    toast({ tone: 'success', title: 'Case under review', description: result.message });
    router.refresh();
  }

  async function submitResolution() {
    if (!resolveTarget) return;
    setPendingId(resolveTarget.id);
    const result = await resolveDispute({
      disputeId: resolveTarget.id,
      action,
      notes,
    });
    setPendingId(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Resolution failed', description: result.error });
      return;
    }

    toast({ tone: 'success', title: 'Case updated', description: result.message });
    setResolveTarget(null);
    setNotes('');
    setAction('REFUND_SENDER');
    router.refresh();
  }

  return (
    <div className="space-y-6">
      <SectionHeading
        eyebrow="Trust & safety"
        title="Dispute & SOS safety center"
        description="Compare pre-seal evidence against delivery proof, triage SOS escalations and close cases with an auditable resolution."
        actions={
          <span className="flex items-center gap-1.5 rounded-full border border-white/10 bg-white/[0.03] px-2.5 py-1.5">
            <span
              className={cn(
                'h-1.5 w-1.5 rounded-full',
                realtimeStatus === 'live'
                  ? 'bg-signal-green'
                  : realtimeStatus === 'polling'
                    ? 'bg-signal-amber'
                    : 'bg-obsidian-500',
              )}
            />
            <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-muted">
              {realtimeStatus === 'live' ? 'Realtime live' : 'Refresh loop'}
            </span>
          </span>
        }
      />

      {dataError ? <DataNotice message={dataError} /> : null}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          label="Active cases"
          value={counts.OPEN}
          icon="alertTriangle"
          tone={counts.OPEN > 0 ? 'gold' : 'neutral'}
          hint="Open, under review or escalated"
        />
        <StatCard
          label="SOS escalations"
          value={counts.SOS}
          icon="siren"
          tone={counts.SOS > 0 ? 'red' : 'neutral'}
          hint="Emergency signals needing immediate response"
        />
        <StatCard
          label="Closed cases"
          value={counts.RESOLVED}
          icon="checkCircle"
          tone="green"
          hint="Resolved or dismissed"
        />
        <StatCard
          label="Photo comparisons"
          value={disputes.filter((dispute) => dispute.preSealUrl || dispute.deliveryUrl).length}
          icon="image"
          tone="blue"
          hint="Cases with at least one evidence image"
        />
      </div>

      <div className="panel overflow-hidden">
        <div className="flex flex-col gap-3 border-b border-white/[0.07] p-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="eyebrow">Case queue</p>
              <p className="mt-0.5 text-xs text-obsidian-muted">
                {visible.length} case{visible.length === 1 ? '' : 's'} in view
              </p>
            </div>
            <div className="relative w-full sm:w-72">
              <Icon
                name="search"
                size={14}
                className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-obsidian-500"
              />
              <input
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search case, parcel, reason…"
                className="input py-2 pl-9 text-xs"
                aria-label="Search disputes"
              />
            </div>
          </div>

          <div className="scrollbar-none flex gap-1.5 overflow-x-auto">
            {TABS.map((item) => {
              const count = counts[item.key] ?? 0;
              const active = tab === item.key;
              return (
                <button
                  key={item.key}
                  type="button"
                  onClick={() => setTab(item.key)}
                  className={cn(
                    'flex shrink-0 items-center gap-1.5 rounded-lg border px-3 py-1.5 text-[11px] font-semibold transition-colors',
                    active
                      ? item.key === 'SOS'
                        ? 'border-signal-red/40 bg-signal-red/10 text-signal-red'
                        : 'border-gold/40 bg-gold/10 text-gold'
                      : 'border-white/[0.07] bg-white/[0.02] text-obsidian-muted hover:border-white/15 hover:text-obsidian-soft',
                  )}
                >
                  {item.label}
                  <span
                    className={cn(
                      'rounded px-1 font-mono text-[9px]',
                      active ? 'bg-white/10' : 'bg-white/[0.06] text-obsidian-500',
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
              icon="shield"
              title={tab === 'OPEN' ? 'No active disputes' : 'No cases match this view'}
              description={
                tab === 'OPEN'
                  ? 'The safety queue is clear. SOS signals and delivery disputes appear here in realtime.'
                  : 'Switch tabs or clear the search field.'
              }
              compact
            />
          </div>
        ) : (
          <div className="grid gap-4 p-4 2xl:grid-cols-2">
            {visible.map((dispute) => {
              const statusMeta = disputeStatusMeta(dispute.status);
              const priority = priorityMeta(dispute.priority);
              const parcelMeta = dispute.parcelStatus
                ? parcelStatusMeta(dispute.parcelStatus)
                : null;
              const isOpen = OPEN_STATUSES.includes(dispute.status);
              const isPending = pendingId === dispute.id;

              return (
                <article
                  key={dispute.id}
                  className={cn(
                    'flex flex-col overflow-hidden rounded-xl border bg-obsidian-900/50',
                    dispute.is_sos && isOpen
                      ? 'border-signal-red/35 shadow-[0_0_30px_-18px_rgba(239,68,68,0.8)]'
                      : 'border-white/[0.07]',
                  )}
                >
                  <div className="flex items-start justify-between gap-3 border-b border-white/[0.06] p-4">
                    <div className="min-w-0">
                      <div className="flex flex-wrap items-center gap-2">
                        {dispute.is_sos ? (
                          <span className="flex items-center gap-1 rounded-full border border-signal-red/40 bg-signal-red/15 px-2 py-0.5 font-mono text-[9px] font-bold uppercase tracking-[0.14em] text-signal-red">
                            <Icon name="siren" size={10} /> SOS
                          </span>
                        ) : null}
                        <StatusPill
                          label={statusMeta.label}
                          className={statusMeta.className}
                          dot={statusMeta.dot}
                          size="sm"
                          pulse={isOpen}
                        />
                        <StatusPill
                          label={`${priority.label} priority`}
                          className={priority.className}
                          dot={priority.dot}
                          size="sm"
                        />
                        {parcelMeta ? (
                          <StatusPill
                            label={parcelMeta.label}
                            className={parcelMeta.className}
                            size="sm"
                          />
                        ) : null}
                      </div>
                      <h3 className="mt-2 text-sm font-bold leading-snug text-obsidian-soft">
                        {dispute.reason}
                      </h3>
                      <div className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-1 font-mono text-[9px] text-obsidian-500">
                        <span>Case</span>
                        <CopyButton value={dispute.id} />
                        <span>· Parcel</span>
                        <CopyButton value={dispute.parcel_id} />
                        <span>· {relativeTime(dispute.created_at)}</span>
                      </div>
                    </div>
                    <div className="shrink-0 text-right">
                      <p className="font-mono text-[8px] uppercase tracking-[0.14em] text-obsidian-500">
                        Raised by
                      </p>
                      <p className="max-w-[120px] truncate text-[10px] font-semibold text-obsidian-soft">
                        {dispute.senderName}
                      </p>
                      <p className="max-w-[120px] truncate font-mono text-[9px] text-obsidian-500">
                        vs {dispute.captainName ?? 'unassigned'}
                      </p>
                    </div>
                  </div>

                  <div className="grid gap-3 p-4 sm:grid-cols-2">
                    <PhotoPanel
                      label="Pre-seal"
                      sublabel="Captured by sender at handoff"
                      url={dispute.preSealUrl}
                      tone="gold"
                      onOpen={() =>
                        setPreview({
                          url: dispute.preSealUrl!,
                          label: 'Pre-seal evidence',
                        })
                      }
                    />
                    <PhotoPanel
                      label="Delivery / POD"
                      sublabel="Captured by captain at drop-off"
                      url={dispute.deliveryUrl}
                      tone="blue"
                      onOpen={() =>
                        setPreview({
                          url: dispute.deliveryUrl!,
                          label: 'Delivery proof',
                        })
                      }
                    />
                  </div>

                  <div className="grid gap-3 px-4 pb-3 sm:grid-cols-[1fr_auto]">
                    <div className="rounded-lg border border-white/[0.06] bg-obsidian-950/50 px-3 py-2">
                      <p className="font-mono text-[8px] uppercase tracking-[0.14em] text-obsidian-500">
                        Route · fare
                      </p>
                      <p className="mt-0.5 truncate text-[11px] text-obsidian-soft">
                        {dispute.pickupLabel ?? 'Pickup'} →{' '}
                        {dispute.dropoffLabel ?? 'Drop-off'}
                      </p>
                      <p className="mt-0.5 font-mono text-[9px] text-obsidian-muted">
                        {formatPkr(dispute.fareAmount)} ·{' '}
                        {dispute.paymentMethod ?? 'ESCROW'}
                      </p>
                    </div>
                    {dispute.details ? (
                      <div className="max-w-full rounded-lg border border-white/[0.06] bg-obsidian-950/50 px-3 py-2 sm:max-w-[280px]">
                        <p className="font-mono text-[8px] uppercase tracking-[0.14em] text-obsidian-500">
                          Statement
                        </p>
                        <p className="mt-0.5 line-clamp-3 text-[10px] leading-relaxed text-obsidian-muted">
                          {dispute.details}
                        </p>
                      </div>
                    ) : null}
                  </div>

                  {dispute.resolution_action || dispute.resolution_notes ? (
                    <div className="mx-4 mb-3 rounded-lg border border-signal-green/15 bg-signal-green/[0.04] px-3 py-2">
                      <p className="font-mono text-[8px] uppercase tracking-[0.14em] text-signal-green">
                        {dispute.resolution_action ?? 'Resolution'}
                      </p>
                      <p className="mt-0.5 text-[10px] leading-relaxed text-obsidian-muted">
                        {dispute.resolution_notes ?? 'No notes recorded.'}
                      </p>
                      <p className="mt-1 font-mono text-[8px] text-obsidian-500">
                        Closed {formatDateTime(dispute.resolved_at)}
                      </p>
                    </div>
                  ) : null}

                  <div className="mt-auto flex items-center justify-between gap-2 border-t border-white/[0.06] px-4 py-3">
                    <span className="font-mono text-[9px] uppercase tracking-[0.12em] text-obsidian-500">
                      {isOpen
                        ? dispute.status === 'ESCALATED'
                          ? 'Waiting on trust & safety'
                          : 'Decision required'
                        : 'Case closed'}
                    </span>
                    <div className="flex items-center gap-2">
                      {isOpen && dispute.status !== 'UNDER_REVIEW' ? (
                        <Button
                          variant="secondary"
                          size="sm"
                          icon="eye"
                          loading={isPending}
                          onClick={() => void markUnderReview(dispute)}
                        >
                          Reviewing
                        </Button>
                      ) : null}
                      {isOpen ? (
                        <Button
                          variant="primary"
                          size="sm"
                          icon="shield"
                          onClick={() => {
                            setResolveTarget(dispute);
                            setAction(
                              dispute.is_sos ? 'ESCALATE' : 'REFUND_SENDER',
                            );
                            setNotes('');
                          }}
                        >
                          Resolve case
                        </Button>
                      ) : (
                        <span className="inline-flex items-center gap-1 rounded-lg border border-white/10 bg-white/[0.03] px-2.5 py-1.5 font-mono text-[9px] uppercase tracking-[0.1em] text-obsidian-muted">
                          <Icon name="lock" size={10} /> Audited
                        </span>
                      )}
                    </div>
                  </div>
                </article>
              );
            })}
          </div>
        )}
      </div>

      {/* Resolution modal */}
      <Modal
        open={Boolean(resolveTarget)}
        onClose={() => {
          if (!pendingId) {
            setResolveTarget(null);
            setNotes('');
          }
        }}
        title="Resolve safety case"
        description={
          resolveTarget
            ? `${resolveTarget.reason} · parcel ${resolveTarget.parcel_id.slice(0, 8)}`
            : undefined
        }
        size="lg"
        footer={
          <>
            <Button
              variant="ghost"
              onClick={() => setResolveTarget(null)}
              disabled={Boolean(pendingId)}
            >
              Cancel
            </Button>
            <Button
              variant="primary"
              icon="shield"
              loading={Boolean(pendingId)}
              disabled={notes.trim().length < 4}
              onClick={() => void submitResolution()}
            >
              Record resolution
            </Button>
          </>
        }
      >
        <div className="space-y-4">
          <div className="grid gap-2 sm:grid-cols-2">
            {RESOLUTION_OPTIONS.map((option) => {
              const active = action === option.value;
              return (
                <button
                  key={option.value}
                  type="button"
                  onClick={() => setAction(option.value)}
                  className={cn(
                    'flex items-start gap-2.5 rounded-xl border p-3 text-left transition-colors',
                    active
                      ? 'border-gold/40 bg-gold/[0.08]'
                      : 'border-white/[0.07] bg-white/[0.02] hover:border-white/15',
                  )}
                  aria-pressed={active}
                >
                  <span
                    className={cn(
                      'mt-0.5 flex h-7 w-7 shrink-0 items-center justify-center rounded-lg border',
                      active
                        ? 'border-gold/30 bg-gold/15 text-gold'
                        : 'border-white/10 bg-white/[0.03] text-obsidian-muted',
                    )}
                  >
                    <Icon name={option.icon} size={13} />
                  </span>
                  <span className="min-w-0">
                    <span className="block text-[11px] font-bold text-obsidian-soft">
                      {option.label}
                    </span>
                    <span className="mt-0.5 block text-[9px] leading-relaxed text-obsidian-muted">
                      {option.description}
                    </span>
                  </span>
                </button>
              );
            })}
          </div>

          <div>
            <label htmlFor="resolution-notes" className="label">
              Resolution notes
            </label>
            <textarea
              id="resolution-notes"
              value={notes}
              onChange={(event) => setNotes(event.target.value)}
              rows={4}
              maxLength={600}
              className="input resize-none"
              placeholder="Summarise the evidence reviewed and the decision rationale…"
            />
            <div className="mt-1.5 flex items-center justify-between text-[10px] text-obsidian-500">
              <span>Stored with your admin ID and timestamp.</span>
              <span className="font-mono">{notes.trim().length}/600</span>
            </div>
          </div>

          {action === 'REFUND_SENDER' || action === 'RELEASE_CAPTAIN' ? (
            <div className="flex items-start gap-2 rounded-xl border border-signal-amber/25 bg-signal-amber/[0.06] px-3 py-2.5 text-[10px] leading-relaxed text-signal-amber">
              <Icon name="alertTriangle" size={13} className="mt-0.5 shrink-0" />
              <span>
                This records the safety decision. Execute the matching ledger
                refund or payout from Finance so the money movement is auditable.
              </span>
            </div>
          ) : null}
        </div>
      </Modal>

      {/* Evidence preview */}
      <Modal
        open={Boolean(preview)}
        onClose={() => setPreview(null)}
        title={preview?.label ?? 'Evidence'}
        description="Private parcel photo served through a short-lived signed URL."
        size="xl"
        footer={
          preview ? (
            <a
              href={preview.url}
              target="_blank"
              rel="noreferrer"
              className="btn-secondary"
            >
              <Icon name="external" size={14} /> Open original
            </a>
          ) : null
        }
      >
        {preview ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={preview.url}
            alt={preview.label}
            className="mx-auto max-h-[64vh] w-auto rounded-xl border border-white/10 object-contain"
          />
        ) : null}
      </Modal>
    </div>
  );
}
