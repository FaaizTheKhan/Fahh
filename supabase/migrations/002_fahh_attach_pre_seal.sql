-- ----------------------------------------------------------------------------
-- 002 — Attach the pre-seal photo after the parcel row exists
-- ----------------------------------------------------------------------------
-- `fahh-parcel-photos/{parcel_id}/pre_seal.jpg` needs the generated parcel id,
-- but `public.protect_parcel_columns()` intentionally freezes
-- `pre_seal_photo_url` on ordinary client UPDATEs. This narrowly-scoped,
-- SECURITY DEFINER RPC lets the Sender attach the object path once, while the
-- parcel is still SEARCHING and the path points inside their own parcel folder.
--
-- Apply with:
--   supabase db push
-- or paste into the Supabase SQL editor after 001_fahh_init.sql.

create or replace function public.attach_pre_seal_photo(
  p_parcel_id uuid,
  p_path text
)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;

  if p_path is null or btrim(p_path) = '' then
    raise exception 'PRE_SEAL_PHOTO_REQUIRED' using errcode = '22023';
  end if;

  -- The object must live in this parcel's private folder so the storage SELECT
  -- policy (`can_access_parcel_folder`) can resolve it for sender and captain.
  if split_part(btrim(p_path), '/', 1) <> p_parcel_id::text then
    raise exception 'INVALID_PHOTO_PATH'
      using errcode = '22023',
            detail = 'path must start with the parcel id';
  end if;

  update public.parcels
     set pre_seal_photo_url = btrim(p_path)
   where id = p_parcel_id
     and sender_id = v_uid
     and status = 'SEARCHING';

  if not found then
    raise exception 'PARCEL_NOT_EDITABLE'
      using errcode = '42501',
            detail = 'only the sender may attach a pre-seal photo while SEARCHING';
  end if;
end;
$$;

revoke all on function public.attach_pre_seal_photo(uuid, text) from public, anon;
grant execute on function public.attach_pre_seal_photo(uuid, text) to authenticated;
