'use client';

import { useMemo, useState } from 'react';
import { useRouter } from 'next/navigation';
import { reviewCaptainKyc } from '@/app/actions/captains';
import { formatDateTime, relativeTime } from '@/lib/format';
import { kycStatusMeta } from '@/lib/status';
import type { CaptainKycView, KycDocument } from '@/lib/types';
import { cn } from '@/lib/utils';
import { Icon } from '@/components/ui/icon';
import { Modal } from '@/components/ui/modal';
import { CopyButton } from '@/components/ui/copy-button';
import { useToast } from '@/components/ui/toast';
import {
  Avatar,
  Button,
  DataNotice,
  EmptyState,
  SectionHeading,
  StatCard,
  StatusPill,
} from '@/components/ui/primitives';

type KycTab = 'PENDING' | 'APPROVED' | 'REJECTED' | 'ALL';

const TABS: Array<{ key: KycTab; label: string }> = [
  { key: 'PENDING', label: 'Pending' },
  { key: 'APPROVED', label: 'Approved' },
  { key: 'REJECTED', label: 'Rejected' },
  { key: 'ALL', label: 'All captains' },
];

function DocumentTile({
  doc,
  onPreview,
}: {
  doc: KycDocument;
  onPreview: (doc: KycDocument) => void;
}) {
  if (!doc.path) {
    return (
      <div className="flex aspect-[4/3] flex-col items-center justify-center gap-1.5 rounded-lg border border-dashed border-white/10 bg-white/[0.015] text-obsidian-500">
        <Icon name="image" size={16} />
        <span className="text-[9px] font-semibold uppercase tracking-[0.1em]">
          Not provided
        </span>
      </div>
    );
  }

  return (
    <button
      type="button"
      onClick={() => onPreview(doc)}
      className="group relative flex aspect-[4/3] flex-col overflow-hidden rounded-lg border border-white/10 bg-obsidian-950 text-left transition-colors hover:border-gold/40"
      aria-label={`Preview ${doc.label}`}
    >
      {doc.url && doc.kind === 'image' ? (
        // eslint-disable-next-line @next/next/no-img-element
        <img
          src={doc.url}
          alt={doc.label}
          className="h-full w-full object-cover opacity-90 transition-opacity group-hover:opacity-100"
          loading="lazy"
        />
      ) : (
        <span className="flex h-full w-full flex-col items-center justify-center gap-2 text-obsidian-muted">
          <Icon name={doc.kind === 'pdf' ? 'file' : 'image'} size={20} />
          <span className="px-2 text-center text-[9px] uppercase tracking-[0.1em]">
            {doc.url ? doc.kind.toUpperCase() : 'Unavailable'}
          </span>
        </span>
      )}

      <span className="absolute inset-x-0 bottom-0 flex items-center justify-between gap-1 bg-gradient-to-t from-obsidian/95 to-transparent px-2 pb-1.5 pt-5">
        <span className="truncate text-[9px] font-semibold text-obsidian-soft">
          {doc.label}
        </span>
        <Icon name="eye" size={11} className="shrink-0 text-gold" />
      </span>
    </button>
  );
}

export function KycQueue({
  captains,
  dataError,
}: {
  captains: CaptainKycView[];
  dataError: string | null;
}) {
  const router = useRouter();
  const { toast } = useToast();

  const [tab, setTab] = useState<KycTab>('PENDING');
  const [search, setSearch] = useState('');
  const [pendingId, setPendingId] = useState<string | null>(null);
  const [rejectTarget, setRejectTarget] = useState<CaptainKycView | null>(null);
  const [rejectReason, setRejectReason] = useState('');
  const [preview, setPreview] = useState<KycDocument | null>(null);

  const counts = useMemo(() => {
    const base: Record<string, number> = { ALL: captains.length };
    for (const captain of captains) {
      base[captain.status] = (base[captain.status] ?? 0) + 1;
    }
    return base;
  }, [captains]);

  const visible = useMemo(() => {
    const term = search.trim().toLowerCase();
    return captains.filter((captain) => {
      if (tab !== 'ALL' && captain.status !== tab) return false;
      if (!term) return true;
      return [
        captain.fullName,
        captain.email,
        captain.phone,
        captain.cnic_number,
        captain.vehicle_plate,
        captain.vehicle_type,
        captain.status,
      ]
        .filter(Boolean)
        .some((value) => String(value).toLowerCase().includes(term));
    });
  }, [captains, tab, search]);

  const pending = counts.PENDING ?? 0;
  const approved = counts.APPROVED ?? 0;
  const rejected = counts.REJECTED ?? 0;
  const missing = captains.filter((captain) => captain.missingDocs.length > 0).length;

  async function approve(captain: CaptainKycView) {
    setPendingId(captain.id);
    const result = await reviewCaptainKyc({
      captainProfileId: captain.id,
      decision: 'APPROVED',
    });
    setPendingId(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Approval failed', description: result.error });
      return;
    }

    toast({
      tone: 'success',
      title: `${captain.fullName} approved`,
      description: result.message,
    });
    router.refresh();
  }

  async function reject() {
    if (!rejectTarget) return;
    setPendingId(rejectTarget.id);
    const result = await reviewCaptainKyc({
      captainProfileId: rejectTarget.id,
      decision: 'REJECTED',
      reason: rejectReason,
    });
    setPendingId(null);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Rejection failed', description: result.error });
      return;
    }

    toast({
      tone: 'success',
      title: `${rejectTarget.fullName} rejected`,
      description: result.message,
    });
    setRejectTarget(null);
    setRejectReason('');
    router.refresh();
  }

  return (
    <div className="space-y-6">
      <SectionHeading
        eyebrow="Trust & verification"
        title="Captain KYC queue"
        description="Review CNIC, driving licence and vehicle evidence from the private fahh-kyc-docs bucket. Documents are exposed only through short-lived signed URLs."
        actions={
          <span className="hidden items-center gap-1.5 rounded-full border border-white/10 bg-white/[0.03] px-2.5 py-1.5 font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-muted sm:flex">
            <Icon name="lock" size={11} />
            Signed URLs · 60 min
          </span>
        }
      />

      {dataError ? <DataNotice message={dataError} /> : null}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          label="Pending review"
          value={pending}
          icon="clock"
          tone={pending > 0 ? 'gold' : 'neutral'}
          hint="Captains waiting for KYC approval"
        />
        <StatCard
          label="Approved captains"
          value={approved}
          icon="shield"
          tone="green"
          hint="Cleared to accept parcels"
        />
        <StatCard
          label="Rejected"
          value={rejected}
          icon="xCircle"
          tone={rejected > 0 ? 'red' : 'neutral'}
          hint="Applications declined"
        />
        <StatCard
          label="Incomplete files"
          value={missing}
          icon="alertTriangle"
          tone={missing > 0 ? 'red' : 'neutral'}
          hint="Missing one or more required documents"
        />
      </div>

      <div className="panel overflow-hidden">
        <div className="flex flex-col gap-3 border-b border-white/[0.07] p-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="eyebrow">Verification queue</p>
              <p className="mt-0.5 text-xs text-obsidian-muted">
                {visible.length} captain{visible.length === 1 ? '' : 's'} in view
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
                placeholder="Search name, CNIC, plate…"
                className="input py-2 pl-9 text-xs"
                aria-label="Search captains"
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
              icon="shield"
              title={
                tab === 'PENDING'
                  ? 'KYC queue is clear'
                  : 'No captains match this view'
              }
              description={
                tab === 'PENDING'
                  ? 'New applications land here automatically. Approved captains can immediately accept parcels.'
                  : 'Try another tab or clear the search field.'
              }
              compact
            />
          </div>
        ) : (
          <div className="grid gap-4 p-4 lg:grid-cols-2">
            {visible.map((captain) => {
              const meta = kycStatusMeta(captain.status);
              const isPending = pendingId === captain.id;
              const canReview = captain.status === 'PENDING' || captain.status === 'UNVERIFIED';

              return (
                <article
                  key={captain.id}
                  className="flex flex-col rounded-xl border border-white/[0.07] bg-obsidian-900/50"
                >
                  <div className="flex items-start gap-3 border-b border-white/[0.06] p-4">
                    <Avatar
                      name={captain.fullName}
                      src={captain.avatarUrl}
                      size={42}
                    />
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <h3 className="truncate text-sm font-bold text-obsidian-soft">
                          {captain.fullName}
                        </h3>
                        <StatusPill
                          label={meta.label}
                          className={meta.className}
                          dot={meta.dot}
                          size="sm"
                        />
                      </div>
                      <p className="mt-0.5 truncate font-mono text-[10px] text-obsidian-muted">
                        {captain.email ?? 'No email'}
                        {captain.phone ? ` · ${captain.phone}` : ''}
                      </p>
                      <div className="mt-1.5 flex flex-wrap items-center gap-2 font-mono text-[9px] uppercase tracking-[0.12em] text-obsidian-500">
                        <span className="rounded border border-white/10 bg-white/[0.03] px-1.5 py-0.5 text-obsidian-muted">
                          {captain.vehicle_type ?? 'Vehicle pending'}
                        </span>
                        {captain.vehicle_plate ? (
                          <span className="rounded border border-white/10 bg-white/[0.03] px-1.5 py-0.5 text-obsidian-muted">
                            {captain.vehicle_plate}
                          </span>
                        ) : null}
                        <span>Submitted {relativeTime(captain.created_at)}</span>
                      </div>
                    </div>
                    <div className="flex flex-col items-end gap-1">
                      <CopyButton value={captain.id} label="Copy captain profile ID" />
                      <span
                        className="font-mono text-[9px] text-obsidian-500"
                        title={formatDateTime(captain.created_at)}
                      >
                        {formatDateTime(captain.created_at).split(',')[0]}
                      </span>
                    </div>
                  </div>

                  <div className="grid flex-1 gap-4 p-4 sm:grid-cols-[1fr_170px]">
                    <div>
                      <div className="mb-2 flex items-center justify-between">
                        <p className="font-mono text-[9px] uppercase tracking-[0.16em] text-obsidian-500">
                          Evidence
                        </p>
                        {captain.missingDocs.length > 0 ? (
                          <span className="font-mono text-[9px] uppercase tracking-[0.1em] text-signal-amber">
                            {captain.missingDocs.length} missing
                          </span>
                        ) : (
                          <span className="flex items-center gap-1 font-mono text-[9px] uppercase tracking-[0.1em] text-signal-green">
                            <Icon name="check" size={10} /> Complete
                          </span>
                        )}
                      </div>
                      <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
                        {captain.docs.map((doc) => (
                          <DocumentTile
                            key={doc.label}
                            doc={doc}
                            onPreview={setPreview}
                          />
                        ))}
                      </div>
                    </div>

                    <div className="space-y-2 rounded-lg border border-white/[0.06] bg-obsidian-950/40 p-3">
                      <div>
                        <p className="font-mono text-[8px] uppercase tracking-[0.16em] text-obsidian-500">
                          CNIC
                        </p>
                        <p className="mt-0.5 font-mono text-[11px] text-obsidian-soft">
                          {captain.cnic_number ?? 'Not provided'}
                        </p>
                      </div>
                      <div className="h-px bg-white/[0.06]" />
                      <div>
                        <p className="font-mono text-[8px] uppercase tracking-[0.16em] text-obsidian-500">
                          Reviewed
                        </p>
                        <p className="mt-0.5 text-[10px] text-obsidian-muted">
                          {captain.reviewed_at
                            ? formatDateTime(captain.reviewed_at)
                            : 'Awaiting review'}
                        </p>
                      </div>
                    </div>
                  </div>

                  {captain.rejection_reason ? (
                    <div className="mx-4 mb-3 rounded-lg border border-signal-red/20 bg-signal-red/[0.06] px-3 py-2 text-[10px] leading-relaxed text-signal-red">
                      <span className="font-bold">Rejection reason: </span>
                      {captain.rejection_reason}
                    </div>
                  ) : null}

                  <div className="flex items-center justify-between gap-2 border-t border-white/[0.06] px-4 py-3">
                    <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
                      {captain.status === 'APPROVED'
                        ? 'Cleared for dispatch'
                        : captain.status === 'REJECTED'
                          ? 'Application closed'
                          : 'Decision required'}
                    </span>
                    <div className="flex items-center gap-2">
                      {canReview ? (
                        <>
                          <Button
                            variant="danger"
                            size="sm"
                            icon="xCircle"
                            disabled={isPending}
                            onClick={() => {
                              setRejectTarget(captain);
                              setRejectReason('');
                            }}
                          >
                            Reject
                          </Button>
                          <Button
                            variant="primary"
                            size="sm"
                            icon="check"
                            loading={isPending}
                            onClick={() => void approve(captain)}
                          >
                            Approve
                          </Button>
                        </>
                      ) : captain.status === 'APPROVED' ? (
                        <span className="inline-flex items-center gap-1 rounded-lg border border-signal-green/25 bg-signal-green/[0.07] px-2.5 py-1.5 text-[10px] font-bold text-signal-green">
                          <Icon name="checkCircle" size={12} /> Approved
                        </span>
                      ) : (
                        <Button
                          variant="secondary"
                          size="sm"
                          icon="refresh"
                          loading={isPending}
                          onClick={() => void approve(captain)}
                        >
                          Re-approve
                        </Button>
                      )}
                    </div>
                  </div>
                </article>
              );
            })}
          </div>
        )}
      </div>

      {/* Reject modal */}
      <Modal
        open={Boolean(rejectTarget)}
        onClose={() => {
          if (!pendingId) {
            setRejectTarget(null);
            setRejectReason('');
          }
        }}
        title="Reject captain application"
        description={
          rejectTarget
            ? `${rejectTarget.fullName} will lose the ability to accept parcels until re-approved.`
            : undefined
        }
        tone="danger"
        footer={
          <>
            <Button
              variant="ghost"
              onClick={() => setRejectTarget(null)}
              disabled={Boolean(pendingId)}
            >
              Keep pending
            </Button>
            <Button
              variant="danger"
              icon="xCircle"
              loading={Boolean(pendingId)}
              disabled={rejectReason.trim().length < 4}
              onClick={() => void reject()}
            >
              Confirm rejection
            </Button>
          </>
        }
      >
        <label htmlFor="rejection-reason" className="label">
          Rejection reason
        </label>
        <textarea
          id="rejection-reason"
          value={rejectReason}
          onChange={(event) => setRejectReason(event.target.value)}
          rows={4}
          maxLength={400}
          placeholder="e.g. CNIC back image is unreadable. Re-upload a clear photo."
          className="input resize-none"
        />
        <div className="mt-1.5 flex items-center justify-between text-[10px] text-obsidian-500">
          <span>Shared with the captain in the app.</span>
          <span className="font-mono">{rejectReason.trim().length}/400</span>
        </div>
      </Modal>

      {/* Document preview modal */}
      <Modal
        open={Boolean(preview)}
        onClose={() => setPreview(null)}
        title={preview?.label ?? 'Document'}
        description="Private KYC evidence served through a short-lived signed URL."
        size="xl"
        footer={
          preview?.url ? (
            <a
              href={preview.url}
              target="_blank"
              rel="noreferrer"
              className="btn-secondary"
            >
              <Icon name="external" size={14} />
              Open original
            </a>
          ) : null
        }
      >
        {preview?.url && preview.kind === 'image' ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={preview.url}
            alt={preview.label}
            className="mx-auto max-h-[62vh] w-auto rounded-xl border border-white/10 object-contain"
          />
        ) : preview?.url ? (
          <div className="flex flex-col items-center gap-3 rounded-xl border border-dashed border-white/15 bg-obsidian-950/60 px-6 py-16 text-center">
            <Icon name="file" size={28} className="text-obsidian-muted" />
            <p className="text-xs text-obsidian-muted">
              This document cannot be previewed inline. Open the original in a new
              tab.
            </p>
          </div>
        ) : (
          <p className="py-10 text-center text-xs text-obsidian-muted">
            No signed URL could be generated. The object may have been removed.
          </p>
        )}
      </Modal>
    </div>
  );
}
