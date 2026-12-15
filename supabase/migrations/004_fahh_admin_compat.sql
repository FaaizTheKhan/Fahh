-- ----------------------------------------------------------------------------
-- 004_fahh_admin_compat.sql — Compatibility additions for admin console
-- ----------------------------------------------------------------------------
-- Purpose: Add missing columns/tables so the admin_web code works seamlessly
-- against a live Supabase database that has run migrations 001-003.
--
-- Admin web queries these exact table/column names (from types.ts / data.ts):
--   public.profiles  (id, email, full_name, phone, avatar_url, role, kyc_status, created_at)
--   public.captain_profiles
--   public.parcels
--   public.pricing_rules  (surge_multiplier, is_active)
--   public.wallet_ledger
--   public.disputes
-- ----------------------------------------------------------------------------

do $$
declare
  v_exists boolean;
begin
  -- Ensure the supabase_realtime publication exists
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;

  -- Ensure role column exists on public.users (the code reads profiles.role for requireAdmin)
  if not exists (select 1 from information_schema.columns where table_name = 'users' and column_name = 'role') then
    alter table public.users add column role text not null default 'SENDER'
      check (role in ('ADMIN', 'SENDER', 'CAPTAIN'));
  end if;

  -- Create profiles view so code querying "profiles" continues to work
  -- This view mirrors the users table with the role column added.
  -- It uses security_invoker = true so RLS applies as normal for the authenticated user.
  execute $$
    create or replace view public.profiles
    with (security_invoker = true) as
    select
      u.id,
      u.email,
      u.full_name,
      u.phone,
      u.avatar_url,
      u.role,
      u.kyc_status,
      u.created_at
    from public.users u;
  $$;

  -- Add surge_multiplier and is_active to pricing_rules if missing
  if not exists (select 1 from information_schema.columns where table_name = 'pricing_rules' and column_name = 'surge_multiplier') then
    alter table public.pricing_rules add column surge_multiplier numeric(5,2) not null default 1.00
      check (surge_multiplier >= 0.5 and surge_multiplier <= 10);
  end if;

  if not exists (select 1 from information_schema.columns where table_name = 'pricing_rules' and column_name = 'is_active') then
    alter table public.pricing_rules add column is_active boolean not null default true;
  end if;

  -- Create disputes table if it does not already exist
  if not exists (select 1 from information_schema.tables where table_name = 'disputes') then
    create table if not exists public.disputes (
      id uuid primary key default gen_random_uuid(),
      parcel_id uuid not null references public.parcels (id) on delete cascade,
      raised_by uuid not null references public.users (id) on delete cascade,
      against_id uuid references public.users (id) on delete set null,
      reason text not null,
      details text,
      is_sos boolean not null default false,
      status text not null default 'OPEN'
        check (status in ('OPEN', 'UNDER_REVIEW', 'RESOLVED', 'ESCALATED', 'DISMISSED')),
      priority text not null default 'LOW'
        check (priority in ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
      pre_seal_photo_url text,
      delivery_photo_url text,
      resolution_action text,
      resolution_notes text,
      resolved_by uuid references public.users (id) on delete set null,
      resolved_at timestamptz,
      created_at timestamptz not null default now()
    );

    comment on table public.disputes is
      'Dispute/SOS cases raised against parcels or captains. Admin actions from the console'
      ' resolve these cases and append ledger entries.';
  end if;

  -- Admin RLS: allow authenticated users (via service_role bypass) to select from
  -- the newly added tables/views. The admin guard (requireAdmin) checks role = 'ADMIN'
  -- from the profiles view, and these policies ensure admin-read works even when
  -- connecting as an authenticated user with the admin's browser JWT.

  -- Enable RLS on disputes if not already on
  if not exists (select 1 from pg_tables where tablename = 'disputes' and rowlevelsecurity = true) then
    alter table public.disputes enable row level security;
  end if;

  -- Policy: authenticated users can select their own disputes (raised_by or against_id)
  drop policy if exists disputes_select_own on public.disputes;
  create policy disputes_select_own
    on public.disputes for select to authenticated
    using (
      raised_by = (select auth.uid())
      or against_id = (select auth.uid())
      or exists (
        select 1 from public.profiles p
        where p.id = (select auth.uid()) and p.role = 'ADMIN'
      )
    );

  -- Policy: service_role (admin) has full access — the requireAdmin() guard
  -- ensures only admins reach server actions, and the service_role key bypasses RLS.
  -- No additional policy needed for service_role since it bypasses RLS by default.

  -- Realtime: add newly relevant tables to the publication
  -- parcels, disputes, and captain_profiles were called out in the README.
  -- We add them here if not already present.
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'parcels'
  ) then
    execute 'alter publication supabase_realtime add table public.parcels';
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'disputes'
  ) then
    execute 'alter publication supabase_realtime add table public.disputes';
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'captain_profiles'
  ) then
    execute 'alter publication supabase_realtime add table public.captain_profiles';
  end if;

  -- Also ensure profiles view is subscribable (Supabase Realtime works best on base tables;
  -- the view is based on users so we also add users if not present).
  -- Note: the existing 003_realtime.sql already adds trip_assignments, captain_live_locations,
  -- active_routes, wallet_ledger. We add the missing ones here.

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'users'
  ) then
    execute 'alter publication supabase_realtime add table public.users';
  end if;

end $$;