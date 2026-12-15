-- 003_fahh_realtime.sql
--
-- Enables Supabase Realtime (Postgres Changes) for exactly the tables the app
-- subscribes to. Without this, `.stream(...)` calls fall back to the app's
-- polling loops (slower) or never update.
--
-- Deliberately NOT added:
--   * public.parcels  — its rows carry pickup_otp / delivery_otp and Realtime
--     cannot apply the column-level grant that hides them. The app watches
--     trip_assignments and re-reads public.parcels_safe instead.
--   * public.parcels_safe — Realtime does not stream views.
--
-- Apply after 001_init and 002_attach_pre_seal.

do $$
declare
  table_name text;
  tables text[] := array[
    'trip_assignments',
    'captain_live_locations',
    'active_routes',
    'wallet_ledger'
  ];
begin
  if not exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) then
    create publication supabase_realtime;
  end if;

  foreach table_name in array tables loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = table_name
    ) then
      execute format(
        'alter publication supabase_realtime add table public.%I',
        table_name
      );
    end if;
  end loop;
end $$;
