# FAHH — Super Admin Control Tower

Production-ready Next.js **App Router** console for FAHH operations, wired directly to
Supabase (`profiles`, `captain_profiles`, `parcels`, `pricing_rules`, `wallet_ledger`,
`disputes`, Storage and Realtime).

Dark Obsidian `#09090B` + Golden Yellow `#FACC15` executive UI, built with TypeScript,
Tailwind CSS, `@supabase/ssr` and server-only mutations.

---

## Quick start

```bash
cd admin_web
cp .env.local.example .env.local     # fill in your Supabase project values
npm install
npm run dev                          # http://localhost:3001
```

**Node 22+ is required.** `@supabase/supabase-js` v2.114+ (required by
`@supabase/ssr`) only supports Node 20 on a deprecation path.

```bash
npm run build       # production build
npm run start       # serve on :3001
npm run lint        # eslint
npm run typecheck   # tsc --noEmit
```

---

## Environment

`.env.local.example` is the source of truth.

| Variable | Exposure | Purpose |
| --- | --- | --- |
| `NEXT_PUBLIC_SUPABASE_URL` | Browser + server | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Browser + server | Publishable / anon key used by `@supabase/ssr` for the OTP handshake, cookie sessions and Realtime |
| `SUPABASE_SECRET_KEY` | **Server only** | Service-role / secret key. Used by Server Actions and admin reads **after** `requireAdmin()`; never prefix with `NEXT_PUBLIC_` |

`NEXT_PUBLIC_SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` are accepted as legacy
fallbacks, but the publishable/secret pair is preferred.

---

## What ships

| Route | Capability |
| --- | --- |
| `/login` | Email OTP sign-in (`signInWithOtp` → `verifyOtp`), ADMIN role verification, magic-link callback at `/auth/callback`, non-admin sessions revoked |
| `/dispatch` | Live parcel + captain radar, status filters (`SEARCHING`, `ASSIGNED/MATCHED`, `PICKED_UP`, `DELIVERED`, `DISPUTED`, `CANCELLED`), Realtime `parcels` stream with 20s polling fallback, manual reassignment to approved captains, cancellation |
| `/captains` | KYC queue with CNIC front/back, licence and vehicle evidence, signed-URL previews, one-click approve, reason-required reject |
| `/pricing` | Corridor manager for `base_fare`, `per_km_rate`, `surge_multiplier`, `commission_pct` and `is_active`, plus new corridors and example-fare previews |
| `/finance` | Platform commission, captain wallet liability, COD float in transit, payout approvals that append `WITHDRAWAL` ledger entries, recent ledger stream |
| `/safety` | Dispute/SOS queue, side-by-side pre-seal vs delivery photo comparison, under-review, resolution actions (refund, release, warn, escalate, dismiss) |

Every mutation is a **Server Action** that calls `requireAdmin()` before touching the
secret-key client, then revalidates the affected route. Nothing privileged ships to the
browser bundle.

---

## Authentication & guard

1. **`src/middleware.ts`** refreshes the `@supabase/ssr` cookies on every request and
   redirects unauthenticated visitors to `/login?next=…`.
2. **`src/lib/auth.ts`** — `getSessionProfile()` calls `auth.getUser()` (never
   `getSession()`) and reads the role from `public.profiles`. `requireAdmin()` redirects
   to `/login` when unauthenticated or `/login?error=forbidden` when
   `role !== 'ADMIN'`.
3. **`src/app/(console)/layout.tsx`** wraps every operational page in `requireAdmin()`,
   so the guard cannot be bypassed by client navigation.
4. The login form verifies the ADMIN role immediately after OTP verification and signs
   the session out if the profile is not an admin.
5. Every Server Action re-runs `requireAdmin()` — server actions are public endpoints.

### Promote the first admin

```sql
update public.profiles
set role = 'ADMIN'
where email = 'ops@fahh.app';
```

The profile row must exist (normally created by the `auth.users` trigger) before sign-in.

---

## Supabase schema contract

The console queries these exact table/column names. Keep them aligned with the hosted
project.

### `profiles`

`id uuid` (FK `auth.users`), `email text`, `full_name text`, `phone text`,
`avatar_url text`, `role text` (`ADMIN` / `SENDER` / `CAPTAIN`), `kyc_status text`
(`UNVERIFIED` / `PENDING` / `APPROVED` / `REJECTED` / `SUSPENDED`), `created_at timestamptz`.

RLS must allow an authenticated user to `select` their **own** profile row — the guard and
login role check depend on it.

### `captain_profiles`

`id uuid`, `profile_id uuid → profiles.id`, `cnic_number text`, `cnic_front_url text`,
`cnic_back_url text`, `license_url text`, `vehicle_type text`, `vehicle_plate text`,
`vehicle_photo_url text`, `status text` (same values as `kyc_status`),
`rejection_reason text`, `reviewed_by uuid`, `reviewed_at timestamptz`,
`created_at timestamptz`, `updated_at timestamptz`.

### `parcels`

`id uuid`, `sender_id uuid`, `captain_id uuid`, `delivery_type text`,
`recipient_name text`, `recipient_phone text`, `pickup_label text`, `dropoff_label text`,
`category text`, `fare_amount numeric`, `platform_fee numeric`,
`payment_method text` (`ESCROW` / `COD`), `pre_seal_photo_url text`,
`pod_photo_url text`, `status text`, `created_at timestamptz`, `updated_at timestamptz`.

`MATCHED` is folded into `ASSIGNED` in the UI, so both values are safe.

### `pricing_rules`

`id uuid`, `corridor_type text unique`, `base_fare numeric`, `per_km_rate numeric`,
`surge_multiplier numeric`, `commission_pct numeric`, `is_active boolean`,
`created_at timestamptz`, `updated_at timestamptz`.

### `wallet_ledger`

`id uuid`, `user_id uuid`, `parcel_id uuid nullable`,
`entry_type text` (`TOPUP`, `ESCROW_HOLD`, `CAPTAIN_EARNING`, `PLATFORM_FEE`,
`COD_COLLECTED`, `COD_SETTLED`, `WITHDRAWAL`, `SENDER_SPEND`), `amount numeric`,
`balance_after numeric`, `metadata jsonb`, `created_at timestamptz`.

### `disputes`

`id uuid`, `parcel_id uuid`, `raised_by uuid`, `against_id uuid nullable`,
`reason text`, `details text`, `is_sos boolean`, `status text`
(`OPEN` / `UNDER_REVIEW` / `RESOLVED` / `ESCALATED` / `DISMISSED`),
`priority text` (`LOW` / `MEDIUM` / `HIGH` / `CRITICAL`),
`pre_seal_photo_url text`, `delivery_photo_url text`, `resolution_action text`,
`resolution_notes text`, `resolved_by uuid`, `resolved_at timestamptz`,
`created_at timestamptz`.

### Migration note

The checked-in `/supabase/migrations` describe an earlier schema: `public.users` instead
of `profiles`, `captain_kyc` instead of `captain_profiles`, no `disputes`, no `role`,
and no `surge_multiplier` / `is_active`. If the hosted project still uses those names, add
a compatibility migration **or** change the table/column names in
`src/lib/data.ts` and `src/app/actions/*.ts` before deploying. Pages surface a clear
`DataNotice`/error when a table or column is missing — they do not fail silently.

The console also assumes the admin account can `SELECT` these tables through the secret
key (service role bypasses RLS), so server rendering always works once the columns exist.

---

## Realtime

Add the tables the console streams to the publication:

```sql
alter publication supabase_realtime add table public.parcels;
alter publication supabase_realtime add table public.disputes;
alter publication supabase_realtime add table public.captain_profiles;
```

Realtime Postgres Changes evaluates RLS with the **admin's browser JWT**. Add SELECT
policies for admins, for example:

```sql
create policy admin_can_read_parcels
on public.parcels for select to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'ADMIN'
  )
);
```

Repeat for `disputes` and `captain_profiles`. Without publication/RLS, the board still
loads (server reads use the secret key) and falls back to polling every 20–25 seconds;
the realtime pill shows **Polling fallback** instead of **Realtime live**.

---

## Storage

Private buckets (created by the FAHH migrations):

| Bucket | Contents | Path convention |
| --- | --- | --- |
| `fahh-kyc-docs` | CNIC, licence, vehicle evidence | `<captain-profile-or-user-id>/<filename>` |
| `fahh-parcel-photos` | Pre-seal and POD photos | `<parcel-id>/<filename>` |

The console never makes buckets public. It mints **1-hour signed URLs server-side** with
the secret key. Values that are already absolute URLs are passed through; raw object paths
are normalised and signed. Missing objects fall back to per-object signing so one broken
document does not hide the rest.

---

## Finance semantics

- **Platform commission** = `|PLATFORM_FEE| + |COD_SETTLED|` across the ledger window.
- **Captain liability** = sum of positive captain balances.
- **COD float** = sum of `fare_amount` for `COD` parcels in `ASSIGNED`/`MATCHED`/`PICKED_UP`.
- **Payout approval** appends a `WITHDRAWAL` row with `metadata.kind =
  'PAYOUT_APPROVAL'`, the approving admin, timestamp and a generated reference. The amount
  is capped to the balance recomputed from the ledger at approval time.
- The ledger is treated as append-only. Nothing is updated or deleted.

> **Concurrency:** for strict simultaneous-payout safety, move `approvePayout` into a
> `SECURITY DEFINER` RPC that locks the captain profile row `FOR UPDATE` before computing
> the balance. The current action is safe against overdraws from stale UI data but not
> against two admins clicking approve in the same millisecond.

---

## Safety semantics

`resolveDispute` closes the case (`RESOLVED`, `ESCALATED`, or `DISMISSED`) and records the
action, notes, admin id and timestamp. Refund/release actions **record the decision**; the
actual ledger movement is executed from `/finance` so money always has a ledger trail.

---

## Design system

| Token | Value |
| --- | --- |
| Canvas | `#09090B` (obsidian) |
| Surfaces | `#0E0E11` → `#17171B` |
| Border | `rgba(255,255,255,0.07)` |
| Primary | `#FACC15` (golden yellow) on `#09090B` ink |
| Success / Warning / Danger | `#22C55E` / `#F59E0B` / `#EF4444` |
| Type | Plus Jakarta Sans (display/body) via `next/font`, JetBrains Mono (IDs, currency, timestamps) |
| Motion | Radar sweep, status pulses, toast rise; all respect `prefers-reduced-motion` |

Status colours are centralised in `src/lib/status.ts`; monetary values always render in
tabular mono.

---

## Project map

```
admin_web/
├── .env.local.example
├── src/
│   ├── middleware.ts              # session refresh + auth gate
│   ├── app/
│   │   ├── (console)/            # ADMIN-guarded operational shell
│   │   │   ├── dispatch/         # live radar + reassignment
│   │   │   ├── captains/         # KYC queue
│   │   │   ├── pricing/          # corridor + surge manager
│   │   │   ├── finance/          # ledger + COD float
│   │   │   ├── safety/           # disputes + SOS
│   │   │   ├── layout.tsx        # requireAdmin + ConsoleShell
│   │   │   ├── loading.tsx
│   │   │   └── error.tsx
│   │   ├── actions/              # server actions (all requireAdmin)
│   │   ├── auth/callback/        # PKCE magic-link exchange
│   │   ├── login/                # OTP UI
│   │   ├── globals.css
│   │   └── layout.tsx
│   ├── components/
│   │   ├── dispatch/ captains/ pricing/ finance/ safety/
│   │   ├── layout/console-shell.tsx
│   │   └── ui/                   # icons, buttons, modal, toast, pills
│   ├── hooks/                    # realtime + clock
│   └── lib/
│       ├── supabase/             # browser, server, admin, middleware, env
│       ├── auth.ts               # getSessionProfile / requireAdmin
│       ├── data.ts               # admin reads + view-model assembly
│       ├── storage.ts            # signed URL helper
│       ├── status.ts             # status/badge mappings
│       ├── types.ts              # schema + view-model contracts
│       ├── format.ts             # PKR, dates, relative time
│       └── errors.ts             # Postgres/PostgREST error translation
└── supabase/                     # (optional) future admin-only migrations
```

---

## Security checklist

- [x] Service-role key is server-only (`server-only` import in `src/lib/supabase/admin.ts`).
- [x] `auth.getUser()` used everywhere; roles read from `profiles`, not metadata.
- [x] ADMIN guard in layout **and** every server action.
- [x] Non-admin OTP sessions signed out immediately.
- [x] Private buckets + short-lived signed URLs; no public document URLs.
- [x] Admin routes are `noindex`; security headers set in `next.config.mjs`.
- [x] No OTP/secret parcel columns are selected or rendered.
- [x] Ledger appends only; payout and resolution actions carry admin attribution.
- [ ] Align the hosted schema with the contract above (or map names).
- [ ] Add admin SELECT policies + Realtime publication membership.
- [ ] Set `SUPABASE_SECRET_KEY` only in the server environment; rotate if leaked.

---

Built for FAHH — *Don't cook, just fahh!*
