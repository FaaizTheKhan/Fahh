'use client';

import { useMemo, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  savePricingRule,
  setPricingRuleActive,
  type PricingRuleInput,
} from '@/app/actions/pricing';
import { formatPkr } from '@/lib/format';
import type { PricingRuleRow } from '@/lib/types';
import { cn } from '@/lib/utils';
import { Icon, type IconName } from '@/components/ui/icon';
import { Modal } from '@/components/ui/modal';
import { useToast } from '@/components/ui/toast';
import {
  Button,
  DataNotice,
  EmptyState,
  SectionHeading,
  StatCard,
} from '@/components/ui/primitives';

const CORRIDOR_META: Record<
  string,
  { label: string; description: string; icon: IconName }
> = {
  FOOD_EXPRESS: {
    label: 'Food Express',
    description: 'Cravings & hot food drops',
    icon: 'zap',
  },
  INTRA_CITY: {
    label: 'Intra-city parcel',
    description: 'Same-city door-to-door',
    icon: 'package',
  },
  INTER_CITY: {
    label: 'Inter-city en-route',
    description: 'Commuter corridor saver',
    icon: 'mapPin',
  },
};

function corridorMeta(type: string) {
  return (
    CORRIDOR_META[type] ?? {
      label: type
        .toLowerCase()
        .replaceAll('_', ' ')
        .replace(/\b\w/g, (char) => char.toUpperCase()),
      description: 'Custom corridor',
      icon: 'tag' as IconName,
    }
  );
}

function Toggle({
  checked,
  onChange,
  disabled,
  label,
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  disabled?: boolean;
  label: string;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      onClick={() => onChange(!checked)}
      disabled={disabled}
      className={cn(
        'relative inline-flex h-6 w-11 shrink-0 items-center rounded-full border transition-colors disabled:cursor-not-allowed disabled:opacity-60',
        checked
          ? 'border-gold/40 bg-gold/25'
          : 'border-white/10 bg-white/[0.06]',
      )}
    >
      <span
        className={cn(
          'ml-0.5 h-[18px] w-[18px] transform rounded-full shadow transition-transform',
          checked
            ? 'translate-x-[20px] bg-gold'
            : 'translate-x-0 bg-obsidian-muted',
        )}
      />
    </button>
  );
}

function NumberField({
  id,
  label,
  value,
  onChange,
  suffix,
  step = '0.01',
  min = 0,
  max,
  disabled,
}: {
  id: string;
  label: string;
  value: string;
  onChange: (value: string) => void;
  suffix?: string;
  step?: string;
  min?: number;
  max?: number;
  disabled?: boolean;
}) {
  return (
    <div>
      <label htmlFor={id} className="label">
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          type="number"
          inputMode="decimal"
          step={step}
          min={min}
          max={max}
          value={value}
          onChange={(event) => onChange(event.target.value)}
          className="input pr-12 font-mono text-sm tabular"
          disabled={disabled}
        />
        {suffix ? (
          <span className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 font-mono text-[10px] uppercase tracking-wider text-obsidian-500">
            {suffix}
          </span>
        ) : null}
      </div>
    </div>
  );
}

function RuleCard({ rule }: { rule: PricingRuleRow }) {
  const router = useRouter();
  const { toast } = useToast();
  const meta = corridorMeta(rule.corridor_type);

  const [baseFare, setBaseFare] = useState(String(rule.base_fare ?? 0));
  const [perKm, setPerKm] = useState(String(rule.per_km_rate ?? 0));
  const [surge, setSurge] = useState(String(rule.surge_multiplier ?? 1));
  const [commission, setCommission] = useState(
    String(rule.commission_pct ?? 0),
  );
  const [isActive, setIsActive] = useState(Boolean(rule.is_active));
  const [saving, setSaving] = useState(false);
  const [toggling, setToggling] = useState(false);

  const exampleFare = useMemo(() => {
    const base = Number(baseFare) || 0;
    const per = Number(perKm) || 0;
    const multiplier = Number(surge) || 0;
    return (base + per * 10) * multiplier;
  }, [baseFare, perKm, surge]);

  const dirty =
    Number(baseFare) !== Number(rule.base_fare) ||
    Number(perKm) !== Number(rule.per_km_rate) ||
    Number(surge) !== Number(rule.surge_multiplier) ||
    Number(commission) !== Number(rule.commission_pct);

  async function save() {
    const input: PricingRuleInput = {
      id: rule.id,
      corridor_type: rule.corridor_type,
      base_fare: Number(baseFare),
      per_km_rate: Number(perKm),
      surge_multiplier: Number(surge),
      commission_pct: Number(commission),
      is_active: isActive,
    };

    if (
      !Number.isFinite(input.base_fare) ||
      !Number.isFinite(input.per_km_rate) ||
      !Number.isFinite(input.surge_multiplier) ||
      !Number.isFinite(input.commission_pct)
    ) {
      toast({
        tone: 'error',
        title: 'Invalid pricing',
        description: 'All pricing fields must be valid numbers.',
      });
      return;
    }

    setSaving(true);
    const result = await savePricingRule(input);
    setSaving(false);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Save failed', description: result.error });
      return;
    }

    toast({ tone: 'success', title: `${meta.label} saved`, description: result.message });
    router.refresh();
  }

  async function toggle(next: boolean) {
    setIsActive(next);
    setToggling(true);
    const result = await setPricingRuleActive(rule.id, next);
    setToggling(false);

    if (!result.ok) {
      setIsActive(!next);
      toast({ tone: 'error', title: 'Toggle failed', description: result.error });
      return;
    }

    toast({
      tone: 'success',
      title: next ? `${meta.label} activated` : `${meta.label} paused`,
      description: result.message,
    });
    router.refresh();
  }

  return (
    <article
      className={cn(
        'panel relative flex flex-col overflow-hidden transition-colors',
        isActive ? 'border-white/[0.09]' : 'border-white/[0.05] opacity-80',
      )}
    >
      <div className="flex items-start justify-between gap-3 border-b border-white/[0.06] p-4">
        <div className="flex items-start gap-3">
          <span
            className={cn(
              'flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border',
              isActive
                ? 'border-gold/25 bg-gold/10 text-gold'
                : 'border-white/10 bg-white/[0.03] text-obsidian-muted',
            )}
          >
            <Icon name={meta.icon} size={18} />
          </span>
          <div>
            <div className="flex items-center gap-2">
              <h3 className="text-sm font-bold text-obsidian-soft">{meta.label}</h3>
              {isActive ? (
                <span className="flex items-center gap-1 rounded-full border border-signal-green/25 bg-signal-green/[0.07] px-1.5 py-0.5 font-mono text-[8px] uppercase tracking-[0.12em] text-signal-green">
                  <span className="h-1 w-1 rounded-full bg-signal-green" /> Live
                </span>
              ) : (
                <span className="rounded-full border border-white/10 bg-white/[0.04] px-1.5 py-0.5 font-mono text-[8px] uppercase tracking-[0.12em] text-obsidian-muted">
                  Paused
                </span>
              )}
            </div>
            <p className="mt-0.5 text-[10px] text-obsidian-muted">
              {meta.description} · <span className="font-mono">{rule.corridor_type}</span>
            </p>
          </div>
        </div>

        <div className="flex flex-col items-end gap-1">
          <Toggle
            checked={isActive}
            onChange={(next) => void toggle(next)}
            disabled={toggling}
            label={`${isActive ? 'Disable' : 'Enable'} ${meta.label} pricing`}
          />
          <span className="font-mono text-[8px] uppercase tracking-[0.14em] text-obsidian-500">
            {isActive ? 'Active' : 'Paused'}
          </span>
        </div>
      </div>

      <div className="grid flex-1 gap-3 p-4 sm:grid-cols-2">
        <NumberField
          id={`base-${rule.id}`}
          label="Base fare"
          value={baseFare}
          onChange={setBaseFare}
          suffix="PKR"
          disabled={saving}
        />
        <NumberField
          id={`km-${rule.id}`}
          label="Per-km rate"
          value={perKm}
          onChange={setPerKm}
          suffix="PKR/km"
          disabled={saving}
        />
        <NumberField
          id={`surge-${rule.id}`}
          label="Surge multiplier"
          value={surge}
          onChange={setSurge}
          suffix="×"
          step="0.05"
          min={0.5}
          max={10}
          disabled={saving}
        />
        <NumberField
          id={`commission-${rule.id}`}
          label="Commission"
          value={commission}
          onChange={setCommission}
          suffix="%"
          max={100}
          disabled={saving}
        />

        <div className="sm:col-span-2">
          <div className="flex flex-wrap items-center gap-1.5">
            <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
              Surge presets
            </span>
            {[1, 1.25, 1.5, 2].map((preset) => (
              <button
                key={preset}
                type="button"
                onClick={() => setSurge(String(preset))}
                className={cn(
                  'rounded-md border px-2 py-0.5 font-mono text-[10px] transition-colors',
                  Number(surge) === preset
                    ? 'border-gold/40 bg-gold/10 text-gold'
                    : 'border-white/10 bg-white/[0.02] text-obsidian-muted hover:text-obsidian-soft',
                )}
              >
                {preset.toFixed(preset === 1 ? 1 : 2)}×
              </button>
            ))}
          </div>
        </div>
      </div>

      <div className="mx-4 mb-4 rounded-xl border border-gold/15 bg-gold/[0.04] px-3 py-2.5">
        <div className="flex items-center justify-between gap-2">
          <div>
            <p className="font-mono text-[8px] uppercase tracking-[0.16em] text-gold/70">
              Example · 10 km
            </p>
            <p className="mt-0.5 font-mono text-lg font-bold tabular text-gold">
              {formatPkr(exampleFare)}
            </p>
          </div>
          <div className="text-right font-mono text-[9px] leading-relaxed text-obsidian-500">
            <p>
              base {formatPkr(Number(baseFare) || 0)} +{' '}
              {formatPkr(Number(perKm) || 0)}/km
            </p>
            <p>× {Number(surge) || 0}× surge</p>
          </div>
        </div>
      </div>

      <div className="mt-auto flex items-center justify-between gap-2 border-t border-white/[0.06] px-4 py-3">
        <button
          type="button"
          disabled={!dirty || saving}
          onClick={() => {
            setBaseFare(String(rule.base_fare));
            setPerKm(String(rule.per_km_rate));
            setSurge(String(rule.surge_multiplier));
            setCommission(String(rule.commission_pct));
          }}
          className="text-[10px] font-semibold text-obsidian-muted transition-colors hover:text-obsidian-soft disabled:cursor-not-allowed disabled:opacity-40"
        >
          Reset
        </button>
        <Button
          variant={dirty ? 'primary' : 'secondary'}
          size="sm"
          icon="check"
          loading={saving}
          disabled={!dirty}
          onClick={() => void save()}
        >
          Save corridor
        </Button>
      </div>
    </article>
  );
}

export function PricingManager({
  rules,
  dataError,
}: {
  rules: PricingRuleRow[];
  dataError: string | null;
}) {
  const router = useRouter();
  const { toast } = useToast();
  const [createOpen, setCreateOpen] = useState(false);
  const [creating, setCreating] = useState(false);
  const [newCorridor, setNewCorridor] = useState('');
  const [newBase, setNewBase] = useState('100');
  const [newPerKm, setNewPerKm] = useState('40');
  const [newSurge, setNewSurge] = useState('1');
  const [newCommission, setNewCommission] = useState('15');
  const [newActive, setNewActive] = useState(true);

  const activeCount = rules.filter((rule) => rule.is_active).length;
  const avgPerKm =
    rules.length > 0
      ? rules.reduce((sum, rule) => sum + Number(rule.per_km_rate ?? 0), 0) /
        rules.length
      : 0;
  const maxSurge =
    rules.length > 0
      ? Math.max(...rules.map((rule) => Number(rule.surge_multiplier ?? 1)))
      : 0;
  const avgCommission =
    rules.length > 0
      ? rules.reduce((sum, rule) => sum + Number(rule.commission_pct ?? 0), 0) /
        rules.length
      : 0;

  async function createRule() {
    setCreating(true);
    const result = await savePricingRule({
      corridor_type: newCorridor,
      base_fare: Number(newBase),
      per_km_rate: Number(newPerKm),
      surge_multiplier: Number(newSurge),
      commission_pct: Number(newCommission),
      is_active: newActive,
    });
    setCreating(false);

    if (!result.ok) {
      toast({ tone: 'error', title: 'Could not create corridor', description: result.error });
      return;
    }

    toast({ tone: 'success', title: 'Corridor created', description: result.message });
    setCreateOpen(false);
    setNewCorridor('');
    router.refresh();
  }

  return (
    <div className="space-y-6">
      <SectionHeading
        eyebrow="Marketplace economics"
        title="Corridor pricing & surge rules"
        description="Tune base fares, per-km rates and surge multipliers per corridor. Changes write straight to public.pricing_rules and take effect on the next parcel quote."
        actions={
          <Button
            variant="primary"
            size="sm"
            icon="plus"
            onClick={() => setCreateOpen(true)}
          >
            New corridor
          </Button>
        }
      />

      {dataError ? <DataNotice message={dataError} /> : null}

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          label="Active corridors"
          value={`${activeCount}/${rules.length}`}
          icon="tag"
          tone={activeCount > 0 ? 'gold' : 'neutral'}
          hint="Live pricing rules in production"
        />
        <StatCard
          label="Average per-km"
          value={formatPkr(avgPerKm)}
          icon="activity"
          tone="blue"
          hint="Blended across all corridors"
        />
        <StatCard
          label="Peak surge"
          value={`${maxSurge.toFixed(2)}×`}
          icon="zap"
          tone={maxSurge > 1.5 ? 'red' : 'green'}
          hint="Highest configured multiplier"
        />
        <StatCard
          label="Avg commission"
          value={`${avgCommission.toFixed(1)}%`}
          icon="banknote"
          tone="green"
          hint="Platform take rate"
        />
      </div>

      {rules.length === 0 ? (
        <EmptyState
          icon="tag"
          title="No pricing rules yet"
          description="Create the first corridor to start quoting parcels. Food Express, Intra-city and Inter-city are the standard FAHH corridors."
          action={
            <Button variant="primary" icon="plus" onClick={() => setCreateOpen(true)}>
              Create corridor
            </Button>
          }
        />
      ) : (
        <div className="grid gap-4 lg:grid-cols-2 2xl:grid-cols-3">
          {rules.map((rule) => (
            <RuleCard
              key={`${rule.id}:${rule.base_fare}:${rule.per_km_rate}:${rule.surge_multiplier}:${rule.commission_pct}:${rule.is_active}`}
              rule={rule}
            />
          ))}
        </div>
      )}

      <div className="panel flex flex-col gap-3 p-4 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex items-start gap-2.5">
          <Icon name="shield" size={15} className="mt-0.5 shrink-0 text-gold/70" />
          <p className="max-w-2xl text-[10px] leading-relaxed text-obsidian-muted">
            Pricing writes require an ADMIN session and run server-side with the
            secret key. Surge multipliers above 2× should be paired with an
            operations bulletin before activation.
          </p>
        </div>
        <span className="font-mono text-[9px] uppercase tracking-[0.14em] text-obsidian-500">
          {rules.length} rules · updated live
        </span>
      </div>

      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Create corridor pricing"
        description="Add a new priced corridor. Corridor keys are unique in public.pricing_rules."
        footer={
          <>
            <Button
              variant="ghost"
              onClick={() => setCreateOpen(false)}
              disabled={creating}
            >
              Cancel
            </Button>
            <Button
              variant="primary"
              icon="plus"
              loading={creating}
              disabled={!newCorridor.trim()}
              onClick={() => void createRule()}
            >
              Create corridor
            </Button>
          </>
        }
      >
        <div className="space-y-4">
          <div>
            <label htmlFor="new-corridor" className="label">
              Corridor key
            </label>
            <input
              id="new-corridor"
              value={newCorridor}
              onChange={(event) =>
                setNewCorridor(
                  event.target.value.toUpperCase().replace(/[^A-Z0-9_]/g, '_'),
                )
              }
              placeholder="FOOD_EXPRESS"
              className="input font-mono uppercase"
              maxLength={40}
            />
            <p className="mt-1.5 text-[10px] text-obsidian-500">
              Use uppercase snake case, e.g. FOOD_EXPRESS, INTRA_CITY, INTER_CITY.
            </p>
          </div>

          <div className="grid gap-3 sm:grid-cols-2">
            <NumberField
              id="new-base"
              label="Base fare (PKR)"
              value={newBase}
              onChange={setNewBase}
              disabled={creating}
            />
            <NumberField
              id="new-per-km"
              label="Per-km rate (PKR)"
              value={newPerKm}
              onChange={setNewPerKm}
              disabled={creating}
            />
            <NumberField
              id="new-surge"
              label="Surge multiplier"
              value={newSurge}
              onChange={setNewSurge}
              suffix="×"
              step="0.05"
              min={0.5}
              max={10}
              disabled={creating}
            />
            <NumberField
              id="new-commission"
              label="Commission (%)"
              value={newCommission}
              onChange={setNewCommission}
              suffix="%"
              max={100}
              disabled={creating}
            />
          </div>

          <div className="flex items-center justify-between rounded-xl border border-white/[0.07] bg-obsidian-950/50 px-3 py-2.5">
            <div>
              <p className="text-xs font-semibold text-obsidian-soft">
                Activate immediately
              </p>
              <p className="text-[10px] text-obsidian-muted">
                Inactive rules are stored but not quoted.
              </p>
            </div>
            <Toggle
              checked={newActive}
              onChange={setNewActive}
              label="Activate new corridor"
            />
          </div>

          <div className="rounded-xl border border-gold/15 bg-gold/[0.04] px-3 py-2.5">
            <p className="font-mono text-[8px] uppercase tracking-[0.16em] text-gold/70">
              Preview · 10 km
            </p>
            <p className="mt-0.5 font-mono text-lg font-bold tabular text-gold">
              {formatPkr(
                (Number(newBase || 0) + Number(newPerKm || 0) * 10) *
                  Number(newSurge || 0),
              )}
            </p>
          </div>
        </div>
      </Modal>
    </div>
  );
}
