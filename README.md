# FAHH — Super Admin Control Tower & Mobile App

Fullstack delivery platform: admin console (Next.js) + mobile client (Flutter) wired to Supabase.

---

## Quick start — Admin Web Console

```bash
cd admin_web
cp .env.local.example .env.local     # fill in your Supabase project values
npm install
npm run dev                          # http://localhost:3001
```

### Production build

```bash
npm run build       # production build
npm run start       # serve on :3001
npm run lint        # eslint
npm run typecheck   # tsc --noEmit
```

**Node 22+ is required.** `@supabase/ssr` v2.114+ supports Node 20 on a deprecation path.

### Environment

`.env.local.example` is the source of truth.

| Variable | Exposure | Purpose |
| --- | --- | --- |
| `NEXT_PUBLIC_SUPABASE_URL` | Browser + server | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Browser + server | Publishable / anon key used by `@supabase/ssr` for the OTP handshake, cookie sessions and Realtime |
| `SUPABASE_SECRET_KEY` | **Server only** | Service-role / secret key. Used by Server Actions and admin reads **after** `requireAdmin()`; never prefix with `NEXT_PUBLIC_` |

`NEXT_PUBLIC_SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` are accepted as legacy fallbacks, but the publishable/secret pair is preferred.

---

## Quick start — Mobile App (Flutter)

```bash
cd mobile_app
flutter pub get
flutter run
```

### Analysis & checks

```bash
flutter analyze
flutter test
```

### Credentials

Credentials live in `mobile_app/.env` (loaded with `flutter_dotenv` during `FahhBootstrap.initialize()`, which calls `Supabase.initialize()` before `runApp`):

```env
SUPABASE_URL=https://<YOUR_SUPABASE_PROJECT_URL>
SUPABASE_ANON_KEY=<YOUR_SUPABASE_ANON_KEY>
```

> Replace `<YOUR_SUPABASE_ANON_KEY>` with the project's anon/publishable key from **Supabase Dashboard → Project Settings → API**. Until then the placeholder is ignored and the app boots into its "not configured" state. `.env` is git-ignored; commit `.env.example` instead.

### Database setup

Apply the migrations **in order** in the Supabase SQL editor or via the CLI:

```bash
supabase db push          # or paste the files manually
```

1. `supabase/migrations/001_fahh_init.sql` — Full schema, enums, RLS, triggers, pricing rules, wallet ledger, storage buckets.
2. `supabase/migrations/002_fahh_attach_pre_seal.sql` — `attach_pre_seal_photo(p_parcel_id uuid, p_path text)` — narrowly scoped `SECURITY DEFINER` RPC.
3. `supabase/migrations/003_fahh_realtime.sql` — Adds `trip_assignments`, `captain_live_locations`, `active_routes` and `wallet_ledger` to the `supabase_realtime` publication. Required for the app's Realtime subscriptions.
4. `supabase/migrations/004_fahh_admin_compat.sql` — **New.** Adds `role` column on `public.users`, creates `public.profiles` view, adds `surge_multiplier` & `is_active` on `public.pricing_rules`, creates `public.disputes` table, admin RLS policies, and Realtime publication additions. Required for the admin console to work without missing-table notices.

Storage buckets are **private**:

```
fahh-parcel-photos/{parcel_id}/pre_seal.jpg
fahh-parcel-photos/{parcel_id}/pod.jpg
fahh-kyc-docs/{auth.uid()}/cnic_front.jpg
fahh-kyc-docs/{auth.uid()}/cnic_back.jpg
fahh-kyc-docs/{auth.uid()}/license.jpg
fahh-kyc-docs/{auth.uid()}/selfie.jpg
```

The app stores object **paths**, never public URLs, and renders them through short-lived signed URLs.

---

## Project structure

```
fahh/
├─ admin_web/          # Next.js App Router console (port 3001)
├─ mobile_app/         # Flutter client (Senders + Captains)
├─ supabase/           # Migrations 001–004
└─ design_system/      # Shared UI tokens
```

---

## Scripts summary

| Command | Package | Description |
| --- | --- | --- |
| `npm run dev` | admin_web | Start dev server on :3001 |
| `npm run build` | admin_web | Production build |
| `npm run start` | admin_web | Serve production build on :3001 |
| `npm run lint` | admin_web | ESLint |
| `npm run typecheck` | admin_web | `tsc --noEmit` |
| `flutter analyze` | mobile_app | Dart static analysis |
| `flutter test` | mobile_app | Unit tests |
| `flutter run` | mobile_app | Start mobile app |
```

---

Built for FAHH — *Don't cook, just fahh!*