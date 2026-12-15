'use client';

import { useEffect, useMemo, useState } from 'react';
import { useRouter } from 'next/navigation';
import { approvePayout } from '@/app/actions/finance';
import {
  formatDateTime,
  formatPkr,
  relativeTime,
} from '@/lib/format';
import { ledgerEntryMeta } from '@/lib/status';
import type { CaptainBalance, FinanceSnapshot } from '@/lib/types';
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

function PayoutModal({
  captain,
  threshold,
  onClose,
}: {
  captain: CaptainBalance | null;
  threshold: number;
  onClose: () => void;
}) {
  const router = useRouter();
  const { toast } = useToast();
  const [amount, setAmount] = useState(
    captain ? captain.balance.toFixed(2) : '',
  );
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const captainId = captain?.profileId;
  const captainBalance = captain?.balance;

  useEffect(() => {
    setAmount(captainBalance != null ? captainBalance.toFixed(2) : '');
    setError(null);
  }, [captainId, captainBalance]);

  const numericAmount = Number(amount);
  const invalid =
    !Number.isFinite(numericAmount) ||
    numericAmount <= 0 ||
    (captain ? numericAmount > captain.balance + 0.001 : true);

  async function submit() {
    if (!captain) return;
    setPending(true);
    setError(null);
    const result = await approvePayout({
      captainId: captain.profileId,
      amount: numericAmount,
    });
    setPending(false);

    if (!result.ok) {
      setError(result.error);
      return;
    }

    toast({
      tone: 'success',
      title: 'Payout approved',
      description: result.message,
    });
    onClose();
    router.refresh();
  }

  return (
    <Modal
      open={Boolean(captain)}
      onClose={() => {
        if (!pending) onClose();
      }}
      title="Approve captain payout"
      description={
        captain
          ? `Append a WITHDRAWAL entry to the ledger for ${captain.name}. This cannot be undone.`
          : undefined
      }
      size="sm"
      footer={
        <>
          <Button variant="ghost" onClick={onClose} disabled={pending}>
            Cancel
          </Button>
          <Button
            variant="primary"
            icon="banknote"
            loading={pending}
            disabled={invalid}
            onClick={() => void submit()}
          >
            Approve payout
          </Button>
        </>
      }
    >
      {captain ? (
        <div className="space-y-4">
          <div className="flex items-center gap-3 rounded-xl border border-white/[0.07] bg-obsidian-950/60 p-3">
            <Avatar name={captain.name} size={38} />
            <div className="min-w-0 flex-1">
              <p className="truncate text-xs font-bold text-obsidian-soft">
                {captain.name}
              </p>
              <p className="truncate font-mono text-[10px] text-obsidian-muted">
                {captain.email ?? captain.profileId}
              </p>
            </div>
            <div className="text-right">
              <p className="font-mono text-[8px] uppercase tracking-[0.14em] text-obsidian-500">
                Available
              </p>
              <p className="font-mono text-sm font-bold tabular text-signal-green">
                {formatPkr(captain.balance, true)}
              </p>
            </div>
          </div>

          <div>
            <label htmlFor="payout-amount" className="label">
              Payout amount (PKR)
            </label>
            <input
              id="payout-amount"
              type="number"
              inputMode="decimal"
              step="0.01"
              min={0}
              max={captain.balance}
              value={amount}
              onChange={(event) => setAmount(event.target.value)}
              className="input font-mono text-lg tabular"
              disabled={pending}
            />
            <div className="mt-1.5 flex items-center justify-between text-[10px]">
              <span className="text-obsidian-500">
                Minimum payout threshold: {formatPkr(threshold)}
              </span>
              <button
                type="button"
                onClick={() => setAmount(captain.balance.toFixed(2))}
                className="font-semibold text-gold hover:underline"
              >
                Pay full balance
              </button>
            </div>
          </div>

          {captain.codFloat > 0 ? (
            <div className="flex items-start gap-2 rounded-xl border border-signal-amber/25 bg-signal-amber/[0.06] px-3 py-2.5 text-[10px] leading-relaxed text-signal-amber">
              <Icon name="alertTriangle" size={13} className="mt-0.5 shrink-0" />
              <span>
                This captain is carrying {formatPkr(captain.codFloat)} COD across{' '}
                {captain.activeCodParcels} active parcel
                {captain.activeCodParcels === 1 ? '' : 's'}. Confirm cash
                reconciliation before releasing funds.
              </span>
            </div>
          ) : null}

          {error ? (
            <p className="rounded-lg border border-signal-red/25 bg-signal-red/[0.07] px-3 py-2 text-[10px] leading-relaxed text-signal-red">
              {error}
            </p>
          ) : null}
        </div>
      ) : null}
    </Modal>
  );
}

export function FinanceConsole({
  snapshot,
  dataError,
}: {
  snapshot: FinanceSnapshot;
  dataError: string | null;
}) {
  const [payoutTarget, setPayoutTarget] = useState<CaptainBalance | null>(null);

  const codCaptains = useMemo(
    () => snapshot.captains.filter((captain) => captain.codFloat > 0),
    [snapshot.captains],
  );
  const payoutQueue = useMemo(
    () =>
      snapshot.captains
        .filter((captain) => captain.balance >= snapshot.payoutThreshold)
        .sort((a, b) => b.balance - a.balance),
    [snapshot.captains, snapshot.payoutThreshold],
  );
  const maxCod = Math.max(1, ...codCaptains.map((captain) => captain.codFloat));

  return (
    <div className="space-y-6">
      <SectionHeading
        eyebrow="Settlement & treasury"
        title="Wallet ledger & COD float monitor"
        description="Platform commission, captain wallet liabilities, cash-in-transit exposure and payout approvals — reconciled against the append-only ledger."
        actions={
          <span className="hidden items-center gap-1.5 rounded-full border border-white/10 bg-white/[0.03] px-2.5 py-1.5 font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-muted sm:flex">
            <Icon name="lock" size={11} />
            Append-only
          </span>
        }
      />

      {dataError ? <DataNotice message={dataError} /> : null}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          label="Platform commission"
          value={formatPkr(snapshot.platformCommission)}
          icon="banknote"
          tone="gold"
          hint="Platform fees + COD settlements"
        />
        <StatCard
          label="Captain wallet liability"
          value={formatPkr(snapshot.captainLiability)}
          icon="wallet"
          tone="blue"
          hint="Positive balances owed to captains"
        />
        <StatCard
          label="COD float in transit"
          value={formatPkr(snapshot.codFloatInTransit)}
          icon="package"
          tone={snapshot.codFloatInTransit > 0 ? 'red' : 'neutral'}
          hint={`${codCaptains.length} captain${codCaptains.length === 1 ? '' : 's'} carrying cash`}
        />
        <StatCard
          label="Eligible payouts"
          value={snapshot.eligiblePayouts}
          icon="activity"
          tone={snapshot.eligiblePayouts > 0 ? 'green' : 'neutral'}
          hint={`${formatPkr(snapshot.eligiblePayoutTotal)} above ${formatPkr(snapshot.payoutThreshold)} threshold`}
        />
      </div>

      <div className="grid gap-5 xl:grid-cols-[minmax(0,1.65fr)_minmax(0,1fr)]">
        <div className="panel min-w-0 overflow-hidden">
          <div className="flex items-center justify-between gap-3 border-b border-white/[0.07] p-4">
            <div>
              <p className="eyebrow">Payout approvals</p>
              <p className="mt-0.5 text-xs text-obsidian-muted">
                {payoutQueue.length} captain
                {payoutQueue.length === 1 ? '' : 's'} ready for settlement
              </p>
            </div>
            <span className="rounded-full border border-gold/20 bg-gold/[0.06] px-2 py-1 font-mono text-[9px] uppercase tracking-[0.12em] text-gold">
              Threshold {formatPkr(snapshot.payoutThreshold)}
            </span>
          </div>

          {snapshot.captains.length === 0 ? (
            <div className="p-4">
              <EmptyState
                icon="wallet"
                title="No captain wallets yet"
                description="Ledger entries will appear here as soon as escrow holds and captain earnings are written."
                compact
              />
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="table-shell min-w-[720px]">
                <thead>
                  <tr>
                    <th>Captain</th>
                    <th>Balance</th>
                    <th>COD float</th>
                    <th>Last activity</th>
                    <th className="text-right">Payout</th>
                  </tr>
                </thead>
                <tbody>
                  {snapshot.captains.slice(0, 14).map((captain) => {
                    const eligible = captain.balance >= snapshot.payoutThreshold;
                    return (
                      <tr key={captain.profileId}>
                        <td>
                          <div className="flex items-center gap-2.5">
                            <Avatar name={captain.name} size={30} />
                            <div className="min-w-0">
                              <p className="max-w-[160px] truncate text-[11px] font-semibold text-obsidian-soft">
                                {captain.name}
                              </p>
                              <p className="max-w-[160px] truncate font-mono text-[9px] text-obsidian-500">
                                {captain.email ?? captain.phone ?? '—'}
                              </p>
                            </div>
                          </div>
                        </td>
                        <td>
                          <p
                            className={cn(
                              'font-mono text-[12px] font-bold tabular',
                              captain.balance > 0
                                ? 'text-signal-green'
                                : captain.balance < 0
                                  ? 'text-signal-red'
                                  : 'text-obsidian-muted',
                            )}
                          >
                            {formatPkr(captain.balance, true)}
                          </p>
                        </td>
                        <td>
                          {captain.codFloat > 0 ? (
                            <div>
                              <p className="font-mono text-[11px] tabular text-signal-amber">
                                {formatPkr(captain.codFloat)}
                              </p>
                              <p className="font-mono text-[8px] uppercase tracking-[0.1em] text-obsidian-500">
                                {captain.activeCodParcels} parcel
                                {captain.activeCodParcels === 1 ? '' : 's'}
                              </p>
                            </div>
                          ) : (
                            <span className="font-mono text-[10px] text-obsidian-500">
                              Clear
                            </span>
                          )}
                        </td>
                        <td>
                          <p className="text-[10px] text-obsidian-muted">
                            {captain.lastEntryAt
                              ? relativeTime(captain.lastEntryAt)
                              : 'No entries'}
                          </p>
                        </td>
                        <td className="text-right">
                          <Button
                            variant={eligible ? 'primary' : 'secondary'}
                            size="sm"
                            icon="arrowUpRight"
                            disabled={!eligible}
                            onClick={() => setPayoutTarget(captain)}
                          >
                            {eligible ? 'Approve' : 'Below min'}
                          </Button>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}

          <div className="flex flex-wrap items-center justify-between gap-2 border-t border-white/[0.07] px-4 py-2.5 font-mono text-[9px] uppercase tracking-[0.12em] text-obsidian-500">
            <span>Ledger credits {formatPkr(snapshot.ledgerCredits)}</span>
            <span>Debits {formatPkr(snapshot.ledgerDebits)}</span>
          </div>
        </div>

        <div className="space-y-5">
          <div className="panel overflow-hidden">
            <div className="flex items-center justify-between border-b border-white/[0.07] px-4 py-3">
              <div>
                <p className="eyebrow">COD float monitor</p>
                <p className="mt-0.5 text-xs font-semibold text-obsidian-soft">
                  {formatPkr(snapshot.codFloatInTransit)} in transit
                </p>
              </div>
              <span
                className={cn(
                  'flex h-8 w-8 items-center justify-center rounded-lg border',
                  snapshot.codFloatInTransit > 0
                    ? 'border-signal-amber/25 bg-signal-amber/10 text-signal-amber'
                    : 'border-signal-green/25 bg-signal-green/10 text-signal-green',
                )}
              >
                <Icon name="banknote" size={15} />
              </span>
            </div>

            {codCaptains.length === 0 ? (
              <p className="px-4 py-8 text-center text-[11px] text-obsidian-500">
                No unpaid COD cash in the field.
              </p>
            ) : (
              <div className="space-y-3 p-4">
                {codCaptains.slice(0, 6).map((captain) => (
                  <div key={captain.profileId}>
                    <div className="flex items-center justify-between gap-2">
                      <p className="max-w-[170px] truncate text-[10px] font-semibold text-obsidian-soft">
                        {captain.name}
                      </p>
                      <p className="font-mono text-[10px] tabular text-obsidian-muted">
                        {formatPkr(captain.codFloat)}
                      </p>
                    </div>
                    <div className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-white/[0.06]">
                      <div
                        className={cn(
                          'h-full rounded-full',
                          captain.codFloat > maxCod * 0.66
                            ? 'bg-signal-red'
                            : captain.codFloat > maxCod * 0.33
                              ? 'bg-signal-amber'
                              : 'bg-signal-green',
                        )}
                        style={{ width: `${Math.max(4, (captain.codFloat / maxCod) * 100)}%` }}
                      />
                    </div>
                  </div>
                ))}
                <p className="pt-1 text-[9px] leading-relaxed text-obsidian-500">
                  Exposure is calculated from parcels in ASSIGNED, MATCHED or
                  PICKED_UP with payment_method = COD.
                </p>
              </div>
            )}
          </div>

          <div className="panel p-4">
            <div className="flex items-center gap-2">
              <Icon name="shield" size={14} className="text-gold" />
              <p className="text-[11px] font-bold text-obsidian-soft">
                Settlement policy
              </p>
            </div>
            <ul className="mt-2.5 space-y-2 text-[10px] leading-relaxed text-obsidian-muted">
              <li className="flex gap-2">
                <span className="mt-1 h-1 w-1 shrink-0 rounded-full bg-gold" />
                Payouts append a WITHDRAWAL entry; ledger history is never
                mutated.
              </li>
              <li className="flex gap-2">
                <span className="mt-1 h-1 w-1 shrink-0 rounded-full bg-gold" />
                Balance is recomputed from the ledger at approval time and capped
                to available funds.
              </li>
              <li className="flex gap-2">
                <span className="mt-1 h-1 w-1 shrink-0 rounded-full bg-gold" />
                For simultaneous payout safety, promote this action to a
                FOR UPDATE RPC.
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="panel min-w-0 overflow-hidden">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-white/[0.07] p-4">
          <div>
            <p className="eyebrow">Ledger stream</p>
            <p className="mt-0.5 text-xs text-obsidian-muted">
              Latest 18 entries across all accounts
            </p>
          </div>
          <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
            wallet_ledger
          </span>
        </div>

        {snapshot.recentEntries.length === 0 ? (
          <div className="p-4">
            <EmptyState
              icon="wallet"
              title="Ledger is empty"
              description="Escrow holds, captain earnings and COD settlements will stream here."
              compact
            />
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="table-shell min-w-[820px]">
              <thead>
                <tr>
                  <th>Time</th>
                  <th>Account</th>
                  <th>Type</th>
                  <th>Amount</th>
                  <th>Balance after</th>
                  <th>Parcel</th>
                </tr>
              </thead>
              <tbody>
                {snapshot.recentEntries.map((entry) => {
                  const meta = ledgerEntryMeta(entry.entry_type);
                  const positive = Number(entry.amount) >= 0;
                  return (
                    <tr key={entry.id}>
                      <td>
                        <p className="text-[10px] text-obsidian-muted">
                          {formatDateTime(entry.created_at)}
                        </p>
                        <p className="font-mono text-[9px] text-obsidian-500">
                          {relativeTime(entry.created_at)}
                        </p>
                      </td>
                      <td>
                        <p className="max-w-[170px] truncate text-[11px] font-semibold text-obsidian-soft">
                          {entry.captainName}
                        </p>
                        <p className="font-mono text-[9px] text-obsidian-500">
                          {entry.user_id.slice(0, 8)}
                        </p>
                      </td>
                      <td>
                        <StatusPill
                          label={meta.label}
                          className={meta.className}
                          dot={meta.dot}
                          size="sm"
                        />
                      </td>
                      <td>
                        <span
                          className={cn(
                            'font-mono text-[12px] font-bold tabular',
                            positive ? 'text-signal-green' : 'text-signal-red',
                          )}
                        >
                          {positive ? '+' : '−'}
                          {formatPkr(Math.abs(Number(entry.amount)), true)}
                        </span>
                      </td>
                      <td>
                        <span className="font-mono text-[11px] tabular text-obsidian-muted">
                          {formatPkr(entry.balance_after, true)}
                        </span>
                      </td>
                      <td>
                        {entry.parcel_id ? (
                          <CopyButton value={entry.parcel_id} />
                        ) : (
                          <span className="font-mono text-[9px] text-obsidian-500">
                            —
                          </span>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <PayoutModal
        captain={payoutTarget}
        threshold={snapshot.payoutThreshold}
        onClose={() => setPayoutTarget(null)}
      />
    </div>
  );
}
