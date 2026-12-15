-- ============================================================================
-- FAHH — "Don't cook, just fahh!"
-- Migration 001 — Unified Delivery Platform initial schema
-- ============================================================================
-- Target runtime : Supabase (PostgreSQL 15+, PostGIS 3.x)
-- Schemas used   : public (app data), extensions (postgis / pgcrypto / uuid-ossp),
--                  auth (Supabase), storage (Supabase)
--
-- Contents
--   1.  Extensions
--   2.  Utility functions
--   3.  Core tables (users, captain_kyc, active_routes, captain_live_locations,
--                    parcels, trip_assignments, wallet_ledger, pricing_rules)
--   4.  Indexes (incl. GIST spatial indexes)
--   5.  Auth -> public.users sync
--   6.  Column / transition protection triggers
--   7.  RLS helper functions (SECURITY DEFINER, recursion-safe)
--   8.  Row-Level Security policies
--   9.  Geospatial corridor matching RPC: match_parcels_on_route
--   10. Atomic assignment / OTP / escrow RPCs
--   11. Wallet RPCs
--   12. Safe read views
--   13. Privileges
--   14. Storage buckets + signed-URL policies
--   15. Seed pricing rules
--
-- Security model (summary)
--   * Every table has RLS enabled; `anon` has no table privileges at all.
--   * Cross-table policy checks go through SECURITY DEFINER helpers to avoid
--     RLS recursion (parcels <-> trip_assignments <-> users).
--   * `packages.parcels` OTP columns are NOT selectable by clients; they are
--     readable only through `public.get_parcel_otp(...)`.
--     Clients should read parcels via `public.parcels_safe`.
--   * All state transitions that move money or generate OTPs happen only in
--     SECURITY DEFINER RPCs that lock the affected rows FOR UPDATE.
--   * Direct client writes to protected columns are reverted by triggers as a
--     second line of defence behind the column-level GRANTs.
--   * Direct client writes are identified by `current_user` (PostgREST runs
--     them as `authenticated`); SECURITY DEFINER RPCs run as `postgres`.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 1. Extensions
-- ----------------------------------------------------------------------------

create schema if not exists extensions;

create extension if not exists postgis   with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;
create extension if not exists pgcrypto  with schema extensions;

set local search_path = public, extensions;

-- ----------------------------------------------------------------------------
-- 2. Utility functions
-- ----------------------------------------------------------------------------

-- Generic BEFORE UPDATE trigger to stamp updated_at with wall-clock time.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public, extensions
as $$
begin
  new.updated_at := clock_timestamp();
  return new;
end;
$$;

-- Cryptographically-random 4 digit OTP (0000-9999), zero padded.
create or replace function public.generate_otp()
returns varchar(4)
language sql
volatile
set search_path = public, extensions
as $$
  select lpad(
    (('x' || encode(gen_random_bytes(2), 'hex'))::bit(16)::int % 10000)::text,
    4,
    '0'
  );
$$;

-- ----------------------------------------------------------------------------
-- 3. Core tables
-- ----------------------------------------------------------------------------

-- 3.1 users --------------------------------------------------------------
create table if not exists public.users (
  id           uuid primary key references auth.users (id) on delete cascade,
  phone        text unique,
  email        text,
  full_name    text,
  avatar_url   text,
  active_mode  text not null default 'SENDER'
               check (active_mode in ('SENDER', 'CAPTAIN')),
  kyc_status   text not null default 'UNVERIFIED'
               check (kyc_status in ('UNVERIFIED', 'PENDING', 'APPROVED', 'SUSPENDED')),
  trust_tier   integer not null default 1
               check (trust_tier between 1 and 5),
  rating_avg   numeric(3,2) not null default 5.00
               check (rating_avg >= 0 and rating_avg <= 5),
  created_at   timestamptz not null default now()
);

comment on table  public.users is 'FAHH application profile, 1:1 with auth.users.';
comment on column public.users.kyc_status is
  'Only service_role / SECURITY DEFINER code may change this (guarded by trigger).';

-- 3.2 captain_kyc --------------------------------------------------------
create table if not exists public.captain_kyc (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references public.users (id) on delete cascade,
  vehicle_type      text not null
                    check (vehicle_type in ('BIKE', 'CAR', 'VAN', 'COMMUTER_TRANSIT')),
  vehicle_plate     text,
  cnic_number       text,
  cnic_front_url    text,
  cnic_back_url     text,
  license_url       text,
  selfie_url        text,
  rejection_reason  text,
  reviewed_by       uuid references public.users (id) on delete set null,
  reviewed_at       timestamptz,
  created_at        timestamptz not null default now()
);

comment on table public.captain_kyc is
  'Captain KYC submissions. Review fields (reviewed_by / reviewed_at / rejection_reason)
   and users.kyc_status are written by the back office (service_role) only.';

-- 3.3 active_routes ------------------------------------------------------
create table if not exists public.active_routes (
  id                 uuid primary key default gen_random_uuid(),
  captain_id         uuid not null references public.users (id) on delete cascade,
  origin_label       text not null,
  dest_label         text not null,
  origin_geo         geography(Point, 4326) not null,
  dest_geo           geography(Point, 4326) not null,
  route_polyline     geography(LineString, 4326) not null,
  max_detour_meters  integer not null default 3000
                     check (max_detour_meters > 0 and max_detour_meters <= 50000),
  departure_time     timestamptz not null,
  status             text not null default 'ACTIVE'
                     check (status in ('ACTIVE', 'COMPLETED', 'CANCELLED')),
  created_at         timestamptz not null default now(),
  constraint active_routes_origin_is_point check (ST_GeometryType(origin_geo::geometry) = 'ST_Point'),
  constraint active_routes_dest_is_point   check (ST_GeometryType(dest_geo::geometry) = 'ST_Point')
);

-- 3.4 captain_live_locations --------------------------------------------
create table if not exists public.captain_live_locations (
  captain_id   uuid primary key references public.users (id) on delete cascade,
  current_geo  geography(Point, 4326) not null,
  heading      double precision check (heading is null or (heading >= 0 and heading < 360)),
  updated_at   timestamptz not null default now()
);

-- 3.5 parcels ------------------------------------------------------------
create table if not exists public.parcels (
  id                   uuid primary key default gen_random_uuid(),
  sender_id            uuid not null references public.users (id) on delete cascade,
  delivery_type        text not null default 'LOCAL_PARCEL'
                       check (delivery_type in ('FOOD_EXPRESS', 'LOCAL_PARCEL', 'INTERCITY_ENROUTE')),
  recipient_name       text not null,
  recipient_phone      text not null,
  pickup_label         text not null,
  dropoff_label        text not null,
  pickup_geo           geography(Point, 4326) not null,
  dropoff_geo          geography(Point, 4326) not null,
  category             text,
  weight_tier          text,
  declared_value       numeric(10,2) check (declared_value is null or declared_value >= 0),
  pre_seal_photo_url   text not null,
  pod_photo_url        text,
  fare_amount          numeric(10,2) check (fare_amount is null or fare_amount >= 0),
  platform_fee         numeric(10,2) check (platform_fee is null or platform_fee >= 0),
  payment_method       text not null default 'ESCROW'
                       check (payment_method in ('ESCROW', 'COD')),
  pickup_otp           varchar(4) check (pickup_otp is null or pickup_otp ~ '^[0-9]{4}$'),
  delivery_otp         varchar(4) check (delivery_otp is null or delivery_otp ~ '^[0-9]{4}$'),
  status               text not null default 'SEARCHING'
                       check (status in ('SEARCHING', 'MATCHED', 'PICKED_UP', 'DELIVERED', 'CANCELLED', 'DISPUTED')),
  created_at           timestamptz not null default now()
);

comment on column public.parcels.pickup_otp is
  'Secret. Never granted to clients directly; read via public.get_parcel_otp().';
comment on column public.parcels.delivery_otp is
  'Secret. Visible to the sender only (to hand to the recipient); never to the captain.';

-- 3.6 trip_assignments ---------------------------------------------------
create table if not exists public.trip_assignments (
  id             uuid primary key default gen_random_uuid(),
  parcel_id      uuid not null unique references public.parcels (id) on delete cascade,
  captain_id     uuid not null references public.users (id) on delete restrict,
  route_id       uuid references public.active_routes (id) on delete set null,
  detour_meters  integer check (detour_meters is null or detour_meters >= 0),
  assigned_at    timestamptz not null default now(),
  picked_up_at   timestamptz,
  delivered_at   timestamptz
);

-- 3.7 wallet_ledger ------------------------------------------------------
-- Append-only double-entry style ledger. `balance_after` is the user's wallet
-- balance immediately after the entry. Ordering uses clock_timestamp() so that
-- multiple entries written in one transaction keep distinct timestamps.
create table if not exists public.wallet_ledger (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references public.users (id) on delete cascade,
  parcel_id      uuid references public.parcels (id) on delete set null,
  entry_type     text not null
                 check (entry_type in (
                   'TOPUP', 'ESCROW_HOLD', 'CAPTAIN_EARNING', 'PLATFORM_FEE',
                   'COD_COLLECTED', 'COD_SETTLED', 'WITHDRAWAL', 'SENDER_SPEND'
                 )),
  amount         numeric(10,2) not null,
  balance_after  numeric(10,2) not null,
  metadata       jsonb not null default '{}'::jsonb,
  created_at     timestamptz not null default clock_timestamp()
);

-- 3.8 pricing_rules ------------------------------------------------------
create table if not exists public.pricing_rules (
  id               uuid primary key default gen_random_uuid(),
  corridor_type    text not null unique
                   check (corridor_type in ('FOOD_EXPRESS', 'INTRA_CITY', 'INTER_CITY')),
  base_fare        numeric(10,2) not null check (base_fare >= 0),
  per_km_rate      numeric(10,2) not null check (per_km_rate >= 0),
  commission_pct   numeric(5,2) not null check (commission_pct >= 0 and commission_pct <= 100),
  tier1_cod_limit  numeric(10,2) not null check (tier1_cod_limit >= 0),
  tier2_cod_limit  numeric(10,2) not null check (tier2_cod_limit >= 0),
  created_at       timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 4. Indexes
-- ----------------------------------------------------------------------------

-- Required GIST spatial indexes
create index if not exists idx_active_routes_route_polyline_gist
  on public.active_routes using gist (route_polyline);
create index if not exists idx_parcels_pickup_geo_gist
  on public.parcels using gist (pickup_geo);
create index if not exists idx_parcels_dropoff_geo_gist
  on public.parcels using gist (dropoff_geo);
create index if not exists idx_captain_live_locations_current_geo_gist
  on public.captain_live_locations using gist (current_geo);

-- Supporting B-tree indexes for RLS filters, joins and RPC lookups
create index if not exists idx_parcels_status_created
  on public.parcels (created_at desc) where status = 'SEARCHING';
create index if not exists idx_parcels_sender_created
  on public.parcels (sender_id, created_at desc);
create index if not exists idx_active_routes_captain_status
  on public.active_routes (captain_id, status);
create index if not exists idx_active_routes_departure
  on public.active_routes (departure_time) where status = 'ACTIVE';
create index if not exists idx_captain_kyc_user_created
  on public.captain_kyc (user_id, created_at desc);
create index if not exists idx_trip_assignments_captain_assigned
  on public.trip_assignments (captain_id, assigned_at desc);
create index if not exists idx_wallet_ledger_user_created
  on public.wallet_ledger (user_id, created_at desc);
create index if not exists idx_wallet_ledger_parcel
  on public.wallet_ledger (parcel_id) where parcel_id is not null;
create index if not exists idx_users_kyc_status
  on public.users (kyc_status);
create index if not exists idx_users_email
  on public.users (email);

-- ----------------------------------------------------------------------------
-- 5. Auth -> public.users sync
-- ----------------------------------------------------------------------------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  insert into public.users (id, phone, email, full_name, avatar_url)
  values (
    new.id,
    nullif(btrim(coalesce(new.phone, '')), ''),
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Backfill profiles for users that existed before this migration ran.
insert into public.users (id, phone, email, full_name, avatar_url)
select
  u.id,
  nullif(btrim(coalesce(u.phone, '')), ''),
  u.email,
  coalesce(u.raw_user_meta_data ->> 'full_name', u.raw_user_meta_data ->> 'name'),
  u.raw_user_meta_data ->> 'avatar_url'
from auth.users u
on conflict do nothing;

-- ----------------------------------------------------------------------------
-- 6. Column / transition protection triggers
-- ----------------------------------------------------------------------------
-- Direct client writes run as `authenticated` (or `anon`). RPCs owned by
-- `postgres` and the back office (`service_role`) are allow-listed.

create or replace function public.protect_user_columns()
returns trigger
language plpgsql
set search_path = public, extensions
as $$
begin
  if current_user in ('postgres', 'supabase_admin', 'service_role', 'supabase_auth_admin') then
    return new;
  end if;

  -- A user may edit contact/profile fields only. KYC standing, trust tier and
  -- rating are system-managed.
  new.id          := old.id;
  new.kyc_status  := old.kyc_status;
  new.trust_tier  := old.trust_tier;
  new.rating_avg  := old.rating_avg;
  new.created_at  := old.created_at;
  return new;
end;
$$;

drop trigger if exists trg_users_protect_columns on public.users;
create trigger trg_users_protect_columns
  before update on public.users
  for each row execute function public.protect_user_columns();

create or replace function public.protect_parcel_columns()
returns trigger
language plpgsql
set search_path = public, extensions
as $$
begin
  if current_user in ('postgres', 'supabase_admin', 'service_role', 'supabase_auth_admin') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    -- Clients always create a clean, un-priced, SEARCHING parcel. Fares and
    -- OTPs are produced server-side by accept_parcel().
    new.sender_id          := auth.uid();
    new.status             := 'SEARCHING';
    new.pickup_otp         := null;
    new.delivery_otp       := null;
    new.pod_photo_url      := null;
    new.fare_amount        := null;
    new.platform_fee       := null;
    return new;
  end if;

  -- UPDATE: clients (the sender) may only edit descriptive fields while the
  -- parcel is still SEARCHING, and may only transition SEARCHING -> CANCELLED.
  new.sender_id          := old.sender_id;
  new.delivery_type      := old.delivery_type;
  new.pickup_otp         := old.pickup_otp;
  new.delivery_otp       := old.delivery_otp;
  new.pod_photo_url      := old.pod_photo_url;
  new.fare_amount        := old.fare_amount;
  new.platform_fee       := old.platform_fee;
  new.pre_seal_photo_url := old.pre_seal_photo_url;
  new.created_at         := old.created_at;

  if new.status is distinct from old.status then
    if not (old.status = 'SEARCHING' and new.status = 'CANCELLED') then
      raise exception 'INVALID_PARCEL_STATUS_TRANSITION'
        using errcode = '42501',
              detail = format('client cannot move parcel from %s to %s', old.status, new.status);
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_parcels_protect_columns on public.parcels;
create trigger trg_parcels_protect_columns
  before insert or update on public.parcels
  for each row execute function public.protect_parcel_columns();

drop trigger if exists trg_captain_live_locations_updated_at on public.captain_live_locations;
create trigger trg_captain_live_locations_updated_at
  before update on public.captain_live_locations
  for each row execute function public.set_updated_at();

-- The ledger is append-only for everyone except service_role / definer code.
create or replace function public.block_ledger_mutation()
returns trigger
language plpgsql
set search_path = public, extensions
as $$
begin
  if current_user in ('postgres', 'supabase_admin', 'service_role') then
    if tg_op = 'DELETE' then
      return old;
    end if;
    return new;
  end if;
  raise exception 'WALLET_LEDGER_IS_APPEND_ONLY' using errcode = '42501';
end;
$$;

drop trigger if exists trg_wallet_ledger_append_only on public.wallet_ledger;
create trigger trg_wallet_ledger_append_only
  before update or delete on public.wallet_ledger
  for each row execute function public.block_ledger_mutation();

-- ----------------------------------------------------------------------------
-- 7. RLS helper functions
-- ----------------------------------------------------------------------------
-- SECURITY DEFINER so they can read across tables without triggering each
-- table's RLS (which would recurse between parcels / trip_assignments / users).

create or replace function public.is_approved_captain(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.users u
    where u.id = p_user_id
      and u.kyc_status = 'APPROVED'
  );
$$;

create or replace function public.is_parcel_sender(p_parcel_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.parcels p
    where p.id = p_parcel_id
      and p.sender_id = auth.uid()
  );
$$;

create or replace function public.is_parcel_captain(p_parcel_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.trip_assignments ta
    where ta.parcel_id = p_parcel_id
      and ta.captain_id = auth.uid()
  );
$$;

create or replace function public.is_trip_counterparty(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.trip_assignments ta
    join public.parcels p on p.id = ta.parcel_id
    where p.status in ('MATCHED', 'PICKED_UP', 'DELIVERED')
      and (
        (ta.captain_id = p_user_id and p.sender_id = auth.uid())
        or (p.sender_id = p_user_id and ta.captain_id = auth.uid())
      )
  );
$$;

create or replace function public.shares_active_parcel_with_captain(p_captain_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.trip_assignments ta
    join public.parcels p on p.id = ta.parcel_id
    where ta.captain_id = p_captain_id
      and p.sender_id = auth.uid()
      and p.status in ('MATCHED', 'PICKED_UP')
  );
$$;

-- Used by storage.objects policies. p_folder is the first path segment of the
-- object name, expected to be a parcel UUID. Text comparisons are used (rather
-- than ::uuid casts) so malformed paths simply evaluate to false.
create or replace function public.can_access_parcel_folder(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.parcels p
    where p.id::text = p_folder
      and (
        p.sender_id = auth.uid()
        or exists (
          select 1
          from public.trip_assignments ta
          where ta.parcel_id = p.id
            and ta.captain_id = auth.uid()
        )
      )
  );
$$;

create or replace function public.is_parcel_sender_folder(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.parcels p
    where p.id::text = p_folder
      and p.sender_id = auth.uid()
  );
$$;

create or replace function public.parcel_exists_by_text(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1
    from public.parcels p
    where p.id::text = p_folder
  );
$$;

-- ----------------------------------------------------------------------------
-- 8. Row-Level Security
-- ----------------------------------------------------------------------------

alter table public.users                  enable row level security;
alter table public.captain_kyc            enable row level security;
alter table public.active_routes          enable row level security;
alter table public.captain_live_locations enable row level security;
alter table public.parcels                enable row level security;
alter table public.trip_assignments       enable row level security;
alter table public.wallet_ledger          enable row level security;
alter table public.pricing_rules          enable row level security;

-- 8.1 users
drop policy if exists users_select_self_or_counterparty on public.users;
create policy users_select_self_or_counterparty
  on public.users for select to authenticated
  using (
    id = (select auth.uid())
    or public.is_trip_counterparty(id)
  );

drop policy if exists users_update_self on public.users;
create policy users_update_self
  on public.users for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- 8.2 captain_kyc (insert + read own; review mutations are service_role only)
drop policy if exists captain_kyc_select_self on public.captain_kyc;
create policy captain_kyc_select_self
  on public.captain_kyc for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists captain_kyc_insert_self on public.captain_kyc;
create policy captain_kyc_insert_self
  on public.captain_kyc for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and reviewed_by is null
    and reviewed_at is null
    and rejection_reason is null
  );

-- 8.3 active_routes (marketplace visibility; only APPROVED captains broadcast)
drop policy if exists active_routes_select on public.active_routes;
create policy active_routes_select
  on public.active_routes for select to authenticated
  using (
    status = 'ACTIVE'
    or captain_id = (select auth.uid())
  );

drop policy if exists active_routes_insert on public.active_routes;
create policy active_routes_insert
  on public.active_routes for insert to authenticated
  with check (
    captain_id = (select auth.uid())
    and public.is_approved_captain()
  );

drop policy if exists active_routes_update on public.active_routes;
create policy active_routes_update
  on public.active_routes for update to authenticated
  using (
    captain_id = (select auth.uid())
    and public.is_approved_captain()
  )
  with check (captain_id = (select auth.uid()));

drop policy if exists active_routes_delete on public.active_routes;
create policy active_routes_delete
  on public.active_routes for delete to authenticated
  using (
    captain_id = (select auth.uid())
    and public.is_approved_captain()
  );

-- 8.4 captain_live_locations
drop policy if exists captain_live_locations_select on public.captain_live_locations;
create policy captain_live_locations_select
  on public.captain_live_locations for select to authenticated
  using (
    captain_id = (select auth.uid())
    or public.shares_active_parcel_with_captain(captain_id)
  );

drop policy if exists captain_live_locations_insert on public.captain_live_locations;
create policy captain_live_locations_insert
  on public.captain_live_locations for insert to authenticated
  with check (
    captain_id = (select auth.uid())
    and public.is_approved_captain()
  );

drop policy if exists captain_live_locations_update on public.captain_live_locations;
create policy captain_live_locations_update
  on public.captain_live_locations for update to authenticated
  using (
    captain_id = (select auth.uid())
    and public.is_approved_captain()
  )
  with check (captain_id = (select auth.uid()));

-- 8.5 parcels (sender sees own; assigned captain sees the assigned parcel)
drop policy if exists parcels_select on public.parcels;
create policy parcels_select
  on public.parcels for select to authenticated
  using (
    sender_id = (select auth.uid())
    or public.is_parcel_captain(id)
  );

drop policy if exists parcels_insert on public.parcels;
create policy parcels_insert
  on public.parcels for insert to authenticated
  with check (sender_id = (select auth.uid()));

drop policy if exists parcels_update on public.parcels;
create policy parcels_update
  on public.parcels for update to authenticated
  using (
    sender_id = (select auth.uid())
    and status = 'SEARCHING'
  )
  with check (sender_id = (select auth.uid()));

-- 8.6 trip_assignments (read-only for participants; written only by RPCs)
drop policy if exists trip_assignments_select on public.trip_assignments;
create policy trip_assignments_select
  on public.trip_assignments for select to authenticated
  using (
    captain_id = (select auth.uid())
    or public.is_parcel_sender(parcel_id)
  );

-- 8.7 wallet_ledger (own entries only; append-only via definer RPCs)
drop policy if exists wallet_ledger_select_own on public.wallet_ledger;
create policy wallet_ledger_select_own
  on public.wallet_ledger for select to authenticated
  using (user_id = (select auth.uid()));

-- 8.8 pricing_rules (public read; service_role writes)
drop policy if exists pricing_rules_select on public.pricing_rules;
create policy pricing_rules_select
  on public.pricing_rules for select to authenticated
  using (true);

-- ----------------------------------------------------------------------------
-- 9. Geospatial corridor matching RPC
-- ----------------------------------------------------------------------------

create or replace function public.match_parcels_on_route(p_route_id uuid)
returns table (
  parcel_id             uuid,
  sender_id             uuid,
  delivery_type         text,
  pickup_label          text,
  dropoff_label         text,
  pickup_location       geography,
  dropoff_location      geography,
  detour_to_pickup_m    double precision,
  detour_to_dropoff_m   double precision,
  total_detour_m        double precision,
  fare_amount           numeric(10,2),
  payment_method        text,
  created_at            timestamptz
)
language plpgsql
stable
security definer
set search_path = public, extensions
as $$
declare
  v_uid        uuid := auth.uid();
  v_route      public.active_routes%rowtype;
  v_line       geography;
  v_geom       geometry;
  v_max_detour integer;
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;

  select * into v_route
  from public.active_routes
  where id = p_route_id;

  if not found then
    raise exception 'ROUTE_NOT_FOUND' using errcode = 'P0002';
  end if;
  if v_route.captain_id <> v_uid then
    raise exception 'ROUTE_NOT_OWNED_BY_CAPTAIN' using errcode = '42501';
  end if;
  if not public.is_approved_captain(v_uid) then
    raise exception 'CAPTAIN_KYC_NOT_APPROVED' using errcode = '42501';
  end if;
  if v_route.status <> 'ACTIVE' then
    raise exception 'ROUTE_NOT_ACTIVE' using errcode = '22023';
  end if;

  v_line       := v_route.route_polyline;
  v_geom       := v_route.route_polyline::geometry;
  v_max_detour := coalesce(v_route.max_detour_meters, 3000);

  if v_line is null then
    raise exception 'ROUTE_HAS_NO_GEOMETRY' using errcode = '22023';
  end if;

  return query
  select
    p.id,
    p.sender_id,
    p.delivery_type,
    p.pickup_label,
    p.dropoff_label,
    p.pickup_geo,
    p.dropoff_geo,
    ST_Distance(v_line, p.pickup_geo)::double precision,
    ST_Distance(v_line, p.dropoff_geo)::double precision,
    (ST_Distance(v_line, p.pickup_geo) + ST_Distance(v_line, p.dropoff_geo))::double precision,
    p.fare_amount,
    p.payment_method,
    p.created_at
  from public.parcels p
  where p.status = 'SEARCHING'
    and p.sender_id <> v_uid
    and ST_DWithin(v_line, p.pickup_geo, v_max_detour)
    and ST_DWithin(v_line, p.dropoff_geo, v_max_detour)
    -- Direction of travel: pickup must appear BEFORE dropoff along the
    -- polyline. Captains never backtrack.
    and ST_LineLocatePoint(v_geom, p.pickup_geo::geometry)
        < ST_LineLocatePoint(v_geom, p.dropoff_geo::geometry)
  order by
    (ST_Distance(v_line, p.pickup_geo) + ST_Distance(v_line, p.dropoff_geo)) asc,
    p.created_at asc
  limit 100;
end;
$$;

-- ----------------------------------------------------------------------------
-- 10. Atomic assignment / OTP / escrow RPCs
-- ----------------------------------------------------------------------------

-- 10.1 accept_parcel -----------------------------------------------------
create or replace function public.accept_parcel(
  p_parcel_id uuid,
  p_route_id uuid,
  p_detour_meters integer
)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_captain        uuid := auth.uid();
  v_captain_row    public.users%rowtype;
  v_parcel         public.parcels%rowtype;
  v_route          public.active_routes%rowtype;
  v_rule           public.pricing_rules%rowtype;
  v_corridor       text;
  v_route_geom     geometry;
  v_detour         integer;
  v_kilometers     numeric;
  v_fare           numeric(10,2);
  v_fee            numeric(10,2);
  v_net            numeric(10,2);
  v_cod_outstanding numeric(10,2);
  v_cod_limit      numeric(10,2);
  v_sender_balance numeric(10,2);
  v_pickup_otp     varchar(4);
  v_delivery_otp   varchar(4);
  v_assignment_id  uuid;
begin
  if v_captain is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;

  -- Lock the captain's profile row: serialises COD float checks and ensures
  -- only one accept per captain is evaluated at a time.
  select * into v_captain_row
  from public.users
  where id = v_captain
  for update;

  if not found then
    raise exception 'USER_PROFILE_NOT_FOUND' using errcode = 'P0002';
  end if;
  if v_captain_row.kyc_status <> 'APPROVED' then
    raise exception 'CAPTAIN_KYC_NOT_APPROVED'
      using errcode = '42501',
            detail = format('kyc_status=%s', v_captain_row.kyc_status);
  end if;

  -- Lock the route and validate ownership / liveness.
  select * into v_route
  from public.active_routes
  where id = p_route_id
  for update;

  if not found then
    raise exception 'ROUTE_NOT_FOUND' using errcode = 'P0002';
  end if;
  if v_route.captain_id <> v_captain then
    raise exception 'ROUTE_NOT_OWNED_BY_CAPTAIN' using errcode = '42501';
  end if;
  if v_route.status <> 'ACTIVE' then
    raise exception 'ROUTE_NOT_ACTIVE' using errcode = '22023';
  end if;
  if v_route.departure_time < now() - interval '6 hours' then
    raise exception 'ROUTE_EXPIRED' using errcode = '22023';
  end if;
  if v_route.route_polyline is null then
    raise exception 'ROUTE_HAS_NO_GEOMETRY' using errcode = '22023';
  end if;

  -- Lock the parcel: prevents double-accept by two captains racing.
  select * into v_parcel
  from public.parcels
  where id = p_parcel_id
  for update;

  if not found then
    raise exception 'PARCEL_NOT_FOUND' using errcode = 'P0002';
  end if;
  if v_parcel.status <> 'SEARCHING' then
    raise exception 'PARCEL_NOT_AVAILABLE'
      using errcode = 'P0003',
            detail = format('status=%s', v_parcel.status);
  end if;
  if v_parcel.sender_id = v_captain then
    raise exception 'CAPTAIN_CANNOT_ACCEPT_OWN_PARCEL' using errcode = '42501';
  end if;

  -- Re-validate the corridor and travel direction server-side; never trust the
  -- client-supplied route / detour alone.
  v_route_geom := v_route.route_polyline::geometry;

  if not ST_DWithin(v_route.route_polyline, v_parcel.pickup_geo, v_route.max_detour_meters)
     or not ST_DWithin(v_route.route_polyline, v_parcel.dropoff_geo, v_route.max_detour_meters) then
    raise exception 'PARCEL_OFF_ROUTE' using errcode = '22023';
  end if;

  if ST_LineLocatePoint(v_route_geom, v_parcel.pickup_geo::geometry)
     >= ST_LineLocatePoint(v_route_geom, v_parcel.dropoff_geo::geometry) then
    raise exception 'PARCEL_BACKTRACKS_ROUTE' using errcode = '22023';
  end if;

  v_detour := greatest(coalesce(p_detour_meters, 0), 0);
  if v_detour = 0 then
    v_detour := round(
      ST_Distance(v_route.route_polyline, v_parcel.pickup_geo)
      + ST_Distance(v_route.route_polyline, v_parcel.dropoff_geo)
    )::integer;
  end if;
  if v_detour > v_route.max_detour_meters * 2 then
    raise exception 'DETOUR_EXCEEDS_ROUTE_LIMIT' using errcode = '22023';
  end if;

  -- Pricing ---------------------------------------------------------------
  v_corridor := case v_parcel.delivery_type
    when 'FOOD_EXPRESS'      then 'FOOD_EXPRESS'
    when 'INTERCITY_ENROUTE' then 'INTER_CITY'
    else 'INTRA_CITY'
  end;

  select * into v_rule
  from public.pricing_rules
  where corridor_type = v_corridor;

  if not found then
    raise exception 'PRICING_RULE_MISSING' using errcode = 'P0002', detail = v_corridor;
  end if;

  v_kilometers := greatest(v_detour, 100)::numeric / 1000.0;
  v_fare := coalesce(
    v_parcel.fare_amount,
    round(v_rule.base_fare + v_rule.per_km_rate * v_kilometers, 2)
  );
  v_fee := coalesce(
    v_parcel.platform_fee,
    round(v_fare * v_rule.commission_pct / 100.0, 2)
  );
  v_net := v_fare - v_fee;

  -- Payment guardrails ----------------------------------------------------
  if v_parcel.payment_method = 'COD' then
    -- Outstanding cash the captain is already carrying.
    select coalesce(sum(p.fare_amount), 0)
      into v_cod_outstanding
    from public.trip_assignments ta
    join public.parcels p on p.id = ta.parcel_id
    where ta.captain_id = v_captain
      and p.payment_method = 'COD'
      and p.status in ('MATCHED', 'PICKED_UP');

    v_cod_limit := case
      when coalesce(v_captain_row.trust_tier, 1) >= 2 then v_rule.tier2_cod_limit
      else v_rule.tier1_cod_limit
    end;

    if coalesce(v_cod_outstanding, 0) + v_fare > v_cod_limit then
      raise exception 'COD_FLOAT_LIMIT_EXCEEDED'
        using errcode = '22023',
              detail = format(
                'outstanding=%s fare=%s limit=%s trust_tier=%s',
                v_cod_outstanding, v_fare, v_cod_limit, v_captain_row.trust_tier
              );
    end if;
  else
    -- ESCROW: lock the sender's wallet, verify funds, and place the hold
    -- atomically before the assignment exists.
    perform 1
    from public.users
    where id = v_parcel.sender_id
    for update;

    select coalesce(sum(l.amount), 0)
      into v_sender_balance
    from public.wallet_ledger l
    where l.user_id = v_parcel.sender_id;

    if v_sender_balance < v_fare then
      raise exception 'INSUFFICIENT_WALLET_BALANCE'
        using errcode = '22003',
              detail = format('balance=%s fare=%s', v_sender_balance, v_fare);
    end if;

    insert into public.wallet_ledger
      (user_id, parcel_id, entry_type, amount, balance_after, metadata)
    values
      (v_parcel.sender_id, v_parcel.id, 'ESCROW_HOLD', -v_fare, v_sender_balance - v_fare,
       jsonb_build_object(
         'captain_id', v_captain,
         'route_id', p_route_id,
         'fare_amount', v_fare,
         'platform_fee', v_fee
       ));
  end if;

  -- OTPs ------------------------------------------------------------------
  v_pickup_otp := public.generate_otp();
  v_delivery_otp := public.generate_otp();
  while v_delivery_otp = v_pickup_otp loop
    v_delivery_otp := public.generate_otp();
  end loop;

  insert into public.trip_assignments
    (parcel_id, captain_id, route_id, detour_meters, assigned_at)
  values
    (p_parcel_id, v_captain, p_route_id, v_detour, now())
  returning id into v_assignment_id;

  update public.parcels
     set status        = 'MATCHED',
         pickup_otp    = v_pickup_otp,
         delivery_otp  = v_delivery_otp,
         fare_amount   = v_fare,
         platform_fee  = v_fee
   where id = p_parcel_id;

  return jsonb_build_object(
    'assignment_id', v_assignment_id,
    'parcel_id',     p_parcel_id,
    'captain_id',    v_captain,
    'route_id',      p_route_id,
    'status',        'MATCHED',
    'detour_meters', v_detour,
    'fare_amount',   v_fare,
    'platform_fee',  v_fee,
    'net_earnings',  v_net,
    'assigned_at',   now()
  );
end;
$$;

-- 10.2 verify_pickup_otp -------------------------------------------------
create or replace function public.verify_pickup_otp(
  p_parcel_id uuid,
  p_otp varchar(4)
)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_captain      uuid := auth.uid();
  v_parcel       public.parcels%rowtype;
  v_assignment   public.trip_assignments%rowtype;
  v_now          timestamptz := now();
begin
  if v_captain is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;

  -- Consistent lock order with accept_parcel(): captain profile row first,
  -- then the parcel / assignment. Prevents cross-RPC deadlocks.
  perform 1 from public.users where id = v_captain for update;

  select * into v_parcel
  from public.parcels
  where id = p_parcel_id
  for update;

  if not found then
    raise exception 'PARCEL_NOT_FOUND' using errcode = 'P0002';
  end if;

  select * into v_assignment
  from public.trip_assignments
  where parcel_id = p_parcel_id
    and captain_id = v_captain
  for update;

  if not found then
    raise exception 'NOT_ASSIGNED_CAPTAIN' using errcode = '42501';
  end if;

  if v_parcel.status <> 'MATCHED' then
    raise exception 'INVALID_PARCEL_STATE'
      using errcode = '22023',
            detail = format('expected=MATCHED actual=%s', v_parcel.status);
  end if;

  if p_otp is null or p_otp !~ '^[0-9]{4}$' then
    raise exception 'INVALID_OTP_FORMAT' using errcode = '22023';
  end if;

  if v_parcel.pickup_otp is null or v_parcel.pickup_otp <> p_otp then
    raise exception 'INVALID_PICKUP_OTP' using errcode = '28P01';
  end if;

  update public.parcels
     set status = 'PICKED_UP'
   where id = p_parcel_id;

  update public.trip_assignments
     set picked_up_at = v_now
   where id = v_assignment.id;

  return jsonb_build_object(
    'parcel_id',     p_parcel_id,
    'status',        'PICKED_UP',
    'picked_up_at',  v_now
  );
end;
$$;

-- 10.3 verify_delivery_otp -----------------------------------------------
create or replace function public.verify_delivery_otp(
  p_parcel_id uuid,
  p_otp varchar(4),
  p_pod_url text
)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_captain       uuid := auth.uid();
  v_parcel        public.parcels%rowtype;
  v_assignment    public.trip_assignments%rowtype;
  v_now           timestamptz := now();
  v_fare          numeric(10,2);
  v_fee           numeric(10,2);
  v_net           numeric(10,2);
  v_balance       numeric(10,2);
  v_balance_after numeric(10,2);
begin
  if v_captain is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;

  -- Consistent lock order with accept_parcel(): captain profile row first,
  -- then the parcel / assignment. Prevents cross-RPC deadlocks.
  perform 1 from public.users where id = v_captain for update;

  select * into v_parcel
  from public.parcels
  where id = p_parcel_id
  for update;

  if not found then
    raise exception 'PARCEL_NOT_FOUND' using errcode = 'P0002';
  end if;

  select * into v_assignment
  from public.trip_assignments
  where parcel_id = p_parcel_id
    and captain_id = v_captain
  for update;

  if not found then
    raise exception 'NOT_ASSIGNED_CAPTAIN' using errcode = '42501';
  end if;

  if v_parcel.status <> 'PICKED_UP' then
    raise exception 'INVALID_PARCEL_STATE'
      using errcode = '22023',
            detail = format('expected=PICKED_UP actual=%s', v_parcel.status);
  end if;

  if p_otp is null or p_otp !~ '^[0-9]{4}$' then
    raise exception 'INVALID_OTP_FORMAT' using errcode = '22023';
  end if;

  if v_parcel.delivery_otp is null or v_parcel.delivery_otp <> p_otp then
    raise exception 'INVALID_DELIVERY_OTP' using errcode = '28P01';
  end if;

  if p_pod_url is null or btrim(p_pod_url) = '' then
    raise exception 'POD_PHOTO_REQUIRED' using errcode = '22023';
  end if;

  v_fare := coalesce(v_parcel.fare_amount, 0);
  v_fee  := coalesce(v_parcel.platform_fee, 0);
  v_net  := v_fare - v_fee;

  update public.parcels
     set status         = 'DELIVERED',
         pod_photo_url  = p_pod_url
   where id = p_parcel_id;

  update public.trip_assignments
     set delivered_at = v_now
   where id = v_assignment.id;

  -- The captain profile row is already locked above (wallet mutex). Also lock
  -- the latest ledger row FOR UPDATE before computing the running balance.
  perform 1
  from public.wallet_ledger
  where user_id = v_captain
  order by created_at desc
  limit 1
  for update;

  select coalesce(sum(l.amount), 0)
    into v_balance
  from public.wallet_ledger l
  where l.user_id = v_captain;

  if v_parcel.payment_method = 'ESCROW' then
    -- Funds were already held from the sender in accept_parcel().
    v_balance_after := v_balance + v_net;

    insert into public.wallet_ledger
      (user_id, parcel_id, entry_type, amount, balance_after, metadata)
    values
      (v_captain, p_parcel_id, 'CAPTAIN_EARNING', v_net, v_balance_after,
       jsonb_build_object(
         'payment_method', 'ESCROW',
         'fare_amount', v_fare,
         'platform_fee', v_fee
       ));
  else
    -- COD: the captain is carrying the customer's cash. Record the cash
    -- collected, then settle the platform commission so that the net wallet
    -- movement equals the captain's net earnings.
    v_balance_after := v_balance + v_fare;

    insert into public.wallet_ledger
      (user_id, parcel_id, entry_type, amount, balance_after, metadata)
    values
      (v_captain, p_parcel_id, 'COD_COLLECTED', v_fare, v_balance_after,
       jsonb_build_object('payment_method', 'COD', 'fare_amount', v_fare));

    insert into public.wallet_ledger
      (user_id, parcel_id, entry_type, amount, balance_after, metadata)
    values
      (v_captain, p_parcel_id, 'COD_SETTLED', -(v_fare - v_net), v_balance + v_net,
       jsonb_build_object('payment_method', 'COD', 'platform_fee', v_fee));

    v_balance_after := v_balance + v_net;
  end if;

  return jsonb_build_object(
    'parcel_id',      p_parcel_id,
    'status',         'DELIVERED',
    'delivered_at',   v_now,
    'gross_amount',   v_fare,
    'platform_fee',   v_fee,
    'net_earnings',   v_net,
    'wallet_balance', v_balance_after
  );
end;
$$;

-- 10.4 get_parcel_otp ----------------------------------------------------
-- Sender may read both OTPs (they hand the delivery OTP to the recipient).
-- The assigned captain may only read the PICKUP OTP.
create or replace function public.get_parcel_otp(
  p_parcel_id uuid,
  p_kind text
)
returns varchar(4)
language plpgsql
stable
security definer
set search_path = public, extensions
as $$
declare
  v_uid        uuid := auth.uid();
  v_parcel     public.parcels%rowtype;
  v_is_sender  boolean;
  v_is_captain boolean;
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  if p_kind not in ('PICKUP', 'DELIVERY') then
    raise exception 'INVALID_OTP_KIND' using errcode = '22023';
  end if;

  select * into v_parcel
  from public.parcels
  where id = p_parcel_id;

  if not found then
    raise exception 'PARCEL_NOT_FOUND' using errcode = 'P0002';
  end if;

  v_is_sender := v_parcel.sender_id = v_uid;

  select exists (
    select 1
    from public.trip_assignments ta
    where ta.parcel_id = p_parcel_id
      and ta.captain_id = v_uid
  ) into v_is_captain;

  if v_is_sender then
    return case p_kind
      when 'PICKUP'   then v_parcel.pickup_otp
      else                 v_parcel.delivery_otp
    end;
  elsif v_is_captain and p_kind = 'PICKUP' then
    return v_parcel.pickup_otp;
  else
    raise exception 'NOT_AUTHORIZED_TO_VIEW_OTP' using errcode = '42501';
  end if;
end;
$$;

-- ----------------------------------------------------------------------------
-- 11. Wallet RPCs
-- ----------------------------------------------------------------------------

create or replace function public.wallet_balance()
returns numeric(10,2)
language sql
stable
security definer
set search_path = public, extensions
as $$
  select coalesce(sum(l.amount), 0)::numeric(10,2)
  from public.wallet_ledger l
  where l.user_id = auth.uid();
$$;

-- Service-role only: called by the payment-gateway webhook after a top-up is
-- confirmed. Clients must never be able to mint wallet balance.
create or replace function public.credit_wallet(
  p_user_id uuid,
  p_amount numeric,
  p_reference text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_balance       numeric(10,2);
  v_balance_after numeric(10,2);
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and current_user not in ('postgres', 'supabase_admin') then
    raise exception 'SERVICE_ROLE_REQUIRED' using errcode = '42501';
  end if;

  if p_amount is null or p_amount <= 0 then
    raise exception 'INVALID_AMOUNT' using errcode = '22023';
  end if;

  perform 1
  from public.users
  where id = p_user_id
  for update;

  if not found then
    raise exception 'USER_PROFILE_NOT_FOUND' using errcode = 'P0002';
  end if;

  select coalesce(sum(l.amount), 0)
    into v_balance
  from public.wallet_ledger l
  where l.user_id = p_user_id;

  v_balance_after := v_balance + p_amount;

  insert into public.wallet_ledger
    (user_id, entry_type, amount, balance_after, metadata)
  values
    (p_user_id, 'TOPUP', p_amount, v_balance_after,
     jsonb_build_object('reference', p_reference));

  return jsonb_build_object(
    'user_id', p_user_id,
    'amount',  p_amount,
    'balance', v_balance_after
  );
end;
$$;

-- ----------------------------------------------------------------------------
-- 12. Safe read views
-- ----------------------------------------------------------------------------
-- `parcels_safe` runs with the caller's privileges (security_invoker = true)
-- so RLS applies, but exposes every column except the OTPs. Prefer this view
-- over `select * from parcels`, which is intentionally blocked by column
-- privileges on the OTP columns.

create or replace view public.parcels_safe
with (security_invoker = true) as
select
  p.id,
  p.sender_id,
  p.delivery_type,
  p.recipient_name,
  p.recipient_phone,
  p.pickup_label,
  p.dropoff_label,
  p.pickup_geo,
  p.dropoff_geo,
  p.category,
  p.weight_tier,
  p.declared_value,
  p.pre_seal_photo_url,
  p.pod_photo_url,
  p.fare_amount,
  p.platform_fee,
  p.payment_method,
  p.status,
  p.created_at
from public.parcels p;

-- Public-facing profile card (no phone / email). Runs as owner so callers can
-- look up a captain or counterparty without exposing private columns.
create or replace view public.user_public_profiles
with (security_invoker = false) as
select
  u.id,
  u.full_name,
  u.avatar_url,
  u.active_mode,
  u.trust_tier,
  u.rating_avg,
  u.created_at
from public.users u;

-- ----------------------------------------------------------------------------
-- 13. Privileges
-- ----------------------------------------------------------------------------

-- Tables: start from zero for client roles, then grant the minimum surface.
revoke all on
  public.users,
  public.captain_kyc,
  public.active_routes,
  public.captain_live_locations,
  public.parcels,
  public.trip_assignments,
  public.wallet_ledger,
  public.pricing_rules
from anon, authenticated;

revoke all on public.parcels_safe, public.user_public_profiles from anon;

grant select on public.users to authenticated;
grant update (phone, email, full_name, avatar_url, active_mode) on public.users to authenticated;

grant select, insert on public.captain_kyc to authenticated;

grant select, insert, update, delete on public.active_routes to authenticated;

grant select, insert, update on public.captain_live_locations to authenticated;

grant select (
  id, sender_id, delivery_type, recipient_name, recipient_phone,
  pickup_label, dropoff_label, pickup_geo, dropoff_geo, category,
  weight_tier, declared_value, pre_seal_photo_url, pod_photo_url,
  fare_amount, platform_fee, payment_method, status, created_at
) on public.parcels to authenticated;

grant insert (
  sender_id, delivery_type, recipient_name, recipient_phone,
  pickup_label, dropoff_label, pickup_geo, dropoff_geo, category,
  weight_tier, declared_value, pre_seal_photo_url, payment_method
) on public.parcels to authenticated;

grant update (
  recipient_name, recipient_phone, pickup_label, dropoff_label,
  pickup_geo, dropoff_geo, category, weight_tier, declared_value,
  pre_seal_photo_url, payment_method, status
) on public.parcels to authenticated;

grant select on public.trip_assignments to authenticated;
grant select on public.wallet_ledger to authenticated;
grant select on public.pricing_rules to authenticated;

grant select on public.parcels_safe to authenticated;
grant select on public.user_public_profiles to authenticated;

-- Functions: `anon` gets nothing. Trigger functions are not callable by clients.
revoke all on function public.set_updated_at()               from public, anon, authenticated;
revoke all on function public.handle_new_user()              from public, anon, authenticated;
revoke all on function public.protect_user_columns()         from public, anon, authenticated;
revoke all on function public.protect_parcel_columns()       from public, anon, authenticated;
revoke all on function public.block_ledger_mutation()        from public, anon, authenticated;

revoke all on function public.generate_otp()                 from public, anon, authenticated;

-- RLS helpers: executable by authenticated (they are referenced by policies).
revoke all on function public.is_approved_captain(uuid)                  from public, anon;
revoke all on function public.is_parcel_sender(uuid)                     from public, anon;
revoke all on function public.is_parcel_captain(uuid)                    from public, anon;
revoke all on function public.is_trip_counterparty(uuid)                 from public, anon;
revoke all on function public.shares_active_parcel_with_captain(uuid)    from public, anon;
revoke all on function public.can_access_parcel_folder(text)             from public, anon;
revoke all on function public.is_parcel_sender_folder(text)              from public, anon;
revoke all on function public.parcel_exists_by_text(text)                from public, anon;

grant execute on function public.is_approved_captain(uuid)               to authenticated;
grant execute on function public.is_parcel_sender(uuid)                  to authenticated;
grant execute on function public.is_parcel_captain(uuid)                 to authenticated;
grant execute on function public.is_trip_counterparty(uuid)              to authenticated;
grant execute on function public.shares_active_parcel_with_captain(uuid) to authenticated;
grant execute on function public.can_access_parcel_folder(text)          to authenticated;
grant execute on function public.is_parcel_sender_folder(text)           to authenticated;
grant execute on function public.parcel_exists_by_text(text)             to authenticated;

-- Client-callable RPCs
revoke all on function public.match_parcels_on_route(uuid)                 from public, anon;
revoke all on function public.accept_parcel(uuid, uuid, integer)           from public, anon;
revoke all on function public.verify_pickup_otp(uuid, varchar)             from public, anon;
revoke all on function public.verify_delivery_otp(uuid, varchar, text)     from public, anon;
revoke all on function public.get_parcel_otp(uuid, text)                   from public, anon;
revoke all on function public.wallet_balance()                             from public, anon;

grant execute on function public.match_parcels_on_route(uuid)             to authenticated;
grant execute on function public.accept_parcel(uuid, uuid, integer)       to authenticated;
grant execute on function public.verify_pickup_otp(uuid, varchar)         to authenticated;
grant execute on function public.verify_delivery_otp(uuid, varchar, text) to authenticated;
grant execute on function public.get_parcel_otp(uuid, text)               to authenticated;
grant execute on function public.wallet_balance()                         to authenticated;

-- Back-office only RPC
revoke all on function public.credit_wallet(uuid, numeric, text) from public, anon, authenticated;
grant execute on function public.credit_wallet(uuid, numeric, text) to service_role;

-- ----------------------------------------------------------------------------
-- 14. Storage buckets + policies (private, signed-URL access)
-- ----------------------------------------------------------------------------
-- Path conventions:
--   fahh-kyc-docs/{auth.uid()}/{filename}
--   fahh-parcel-photos/{parcel_id}/{filename}
--
-- Both buckets are PRIVATE. Clients create short-lived signed URLs via the
-- Storage API; a signed URL can only be minted if the caller passes the
-- SELECT policy below.

do $$
begin
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null then
    raise notice 'storage schema not found - skipping bucket and storage policy setup';
    return;
  end if;

  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values
    ('fahh-kyc-docs',      'fahh-kyc-docs',      false, 10485760,
     array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']),
    ('fahh-parcel-photos', 'fahh-parcel-photos', false, 10485760,
     array['image/jpeg', 'image/png', 'image/webp'])
  on conflict (id) do update
    set public             = excluded.public,
        file_size_limit    = excluded.file_size_limit,
        allowed_mime_types = excluded.allowed_mime_types;

  -- 14.1 fahh-kyc-docs ----------------------------------------------------

  drop policy if exists fahh_kyc_select_own on storage.objects;
  create policy fahh_kyc_select_own
    on storage.objects for select to authenticated
    using (
      bucket_id = 'fahh-kyc-docs'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    );

  drop policy if exists fahh_kyc_insert_own on storage.objects;
  create policy fahh_kyc_insert_own
    on storage.objects for insert to authenticated
    with check (
      bucket_id = 'fahh-kyc-docs'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    );

  drop policy if exists fahh_kyc_update_own on storage.objects;
  create policy fahh_kyc_update_own
    on storage.objects for update to authenticated
    using (
      bucket_id = 'fahh-kyc-docs'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    )
    with check (
      bucket_id = 'fahh-kyc-docs'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    );

  drop policy if exists fahh_kyc_delete_own on storage.objects;
  create policy fahh_kyc_delete_own
    on storage.objects for delete to authenticated
    using (
      bucket_id = 'fahh-kyc-docs'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    );

  -- 14.2 fahh-parcel-photos ----------------------------------------------
  -- Reads: only the parcel's sender or its assigned captain.
  drop policy if exists fahh_parcel_photos_select on storage.objects;
  create policy fahh_parcel_photos_select
    on storage.objects for select to authenticated
    using (
      bucket_id = 'fahh-parcel-photos'
      and public.can_access_parcel_folder((storage.foldername(name))[1])
    );

  -- Uploads: participants of an existing parcel (pre-seal photo, POD photo),
  -- or a draft upload into a not-yet-created parcel's UUID folder so the
  -- sender can attach pre_seal_photo_url at parcel creation time. Uploads
  -- into an existing parcel's folder are refused unless the caller is the
  -- sender or the assigned captain.
  drop policy if exists fahh_parcel_photos_insert on storage.objects;
  create policy fahh_parcel_photos_insert
    on storage.objects for insert to authenticated
    with check (
      bucket_id = 'fahh-parcel-photos'
      and (
        public.can_access_parcel_folder((storage.foldername(name))[1])
        or (
          (storage.foldername(name))[1] ~
            '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
          and not public.parcel_exists_by_text((storage.foldername(name))[1])
        )
      )
    );

  -- Only the sender may remove parcel photos.
  drop policy if exists fahh_parcel_photos_delete on storage.objects;
  create policy fahh_parcel_photos_delete
    on storage.objects for delete to authenticated
    using (
      bucket_id = 'fahh-parcel-photos'
      and public.is_parcel_sender_folder((storage.foldername(name))[1])
    );
end;
$$;

-- ----------------------------------------------------------------------------
-- 15. Seed pricing rules
-- ----------------------------------------------------------------------------

insert into public.pricing_rules
  (corridor_type, base_fare, per_km_rate, commission_pct, tier1_cod_limit, tier2_cod_limit)
values
  ('FOOD_EXPRESS',  60.00, 25.00, 12.00,  2000.00,  5000.00),
  ('INTRA_CITY',   100.00, 40.00, 15.00,  3000.00,  8000.00),
  ('INTER_CITY',   350.00, 18.00, 10.00,  5000.00, 15000.00)
on conflict (corridor_type) do nothing;

commit;
