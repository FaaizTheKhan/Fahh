# FAHH Mobile App

> **Don't cook, just fahh!** — a dual-mode (Sender ⇄ Captain) food, local-express and inter-city en-route delivery app.

Flutter client for FAHH, built with **Riverpod**, **GoRouter**, **Supabase**, and a **100% free OpenStreetMap stack** (no Google Maps API key anywhere).

---

## 1. Stack

| Concern | Choice |
| --- | --- |
| State | `flutter_riverpod` 3.x (Notifier / AsyncNotifier) |
| Routing | `go_router` with auth + KYC + mode redirects |
| Backend | Supabase (Postgres + RLS + RPC + private Storage) |
| Maps | `flutter_map` + CartoDB Positron (Sender light) / Dark Matter (Captain dark) |
| Geocoding | Photon (`photon.komoot.io`) — autocomplete, reverse geocode, no key |
| Routing / detours | OSRM public demo server (`router.project-osrm.org`) |
| Location | `geolocator` |
| Camera / gallery | `image_picker` |
| Other | `url_launcher`, `share_plus`, `shared_preferences`, `intl`, `uuid` |

No paid tiers, API keys, or billing accounts are required for maps, geocoding or routing.
The public OSRM/Photon endpoints are rate-limited and best-effort — swap
`AppConfig.osrmBaseUrl` / `AppConfig.photonBaseUrl` for a self-hosted instance in production.

---

## 2. Run it

```bash
cd mobile_app
flutter pub get
```

Credentials live in `mobile_app/.env` (loaded with `flutter_dotenv` during
`FahhBootstrap.initialize()`, which calls `Supabase.initialize()` before
`runApp`):

```env
SUPABASE_URL=https://alvaluxlxildnccppkjm.supabase.co
SUPABASE_ANON_KEY=<YOUR_ANON_KEY>
```

> Replace `<YOUR_ANON_KEY>` with the project's anon/publishable key from
> **Supabase Dashboard → Project Settings → API**. Until then the placeholder is
> ignored and the app boots into its “not configured” state. `.env` is
> git-ignored; commit `.env.example` instead.

Optional overrides:

- `SUPABASE_PUBLISHABLE_KEY` is accepted as an alias for `SUPABASE_ANON_KEY`.
- `SUPABASE_PARCEL_BUCKET` / `SUPABASE_KYC_BUCKET` override bucket names
  (defaults: `fahh-parcel-photos` / `fahh-kyc-docs`, matching migration 001).
- `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` still
  works as a fallback when `.env` is absent. Production CI can generate `.env`
  from secrets before `flutter build`.

```bash
flutter run
```

### Regenerate native branding

```bash
dart run flutter_native_splash:create
dart run flutter_launcher_icons
```

Brand source is `assets/fahh.jpeg` (Golden Yellow `#FFC501`, jet-black scooter
emblem, tagline “Don't cook, just fahh!”). The splash is full-bleed `#FFC501`
with a transparent logo lockup; Android uses an adaptive icon with a matching
yellow background and a monochrome layer for themed icons.

---

## 3. Database setup (required)

Apply the migrations **in order** in the Supabase SQL editor or via the CLI:

```bash
supabase db push          # or paste the files manually
```

1. `supabase/migrations/001_fahh_init.sql`
   - Full schema, enums, RLS, triggers, pricing rules, wallet ledger, storage buckets.
2. `supabase/migrations/002_fahh_attach_pre_seal.sql`
   - `attach_pre_seal_photo(p_parcel_id uuid, p_path text)` — narrowly scoped
     `SECURITY DEFINER` RPC.
3. `supabase/migrations/003_fahh_realtime.sql`
   - Adds `trip_assignments`, `captain_live_locations`, `active_routes` and
     `wallet_ledger` to the `supabase_realtime` publication. Required for the
     app’s Realtime subscriptions (it never subscribes to `parcels`).

> **Why 002 exists:** `protect_parcel_columns()` freezes `pre_seal_photo_url` on
> any client `UPDATE`, so the app cannot insert a parcel and then patch the photo
> path. The app inserts the row with `pre_seal_photo_url = 'pending'`, uploads to
> `fahh-parcel-photos/{parcel_id}/pre_seal.jpg`, then calls this RPC. Without 002,
> the pre-seal camera screen will report a permission error.

Storage buckets are **private**:

```
fahh-parcel-photos/{parcel_id}/pre_seal.jpg
fahh-parcel-photos/{parcel_id}/pod.jpg
fahh-kyc-docs/{auth.uid()}/cnic_front.jpg
fahh-kyc-docs/{auth.uid()}/cnic_back.jpg
fahh-kyc-docs/{auth.uid()}/license.jpg
fahh-kyc-docs/{auth.uid()}/selfie.jpg
```

The app stores object **paths**, never public URLs, and renders them through
short-lived signed URLs (`StorageService` / `ParcelPhoto`).

---

## 4. Contract highlights the client relies on

- **`public.parcels_safe`** is the only parcel source. It excludes both OTP
  columns; direct reads of `parcels` are column-restricted.
- OTPs come from **`get_parcel_otp(p_parcel_id uuid, p_kind text)`** with kind
  exactly `PICKUP` or `DELIVERY`. The Sender may read both; the Captain only
  `PICKUP` — the recipient reads `DELIVERY` in their own app.
- **`match_parcels_on_route(p_route_id uuid)`** → parcels whose pickup/drop-off
  sit on the Captain’s broadcast corridor.
- **`accept_parcel(p_parcel_id, p_route_id, p_detour_meters)`** → server-priced
  JSON (`fare_amount`, `platform_fee`, `net_earnings`, `status`, `assignment_id`).
  The fare slider in the UI is a **preview only**; the server locks the fare.
- **`verify_pickup_otp(p_parcel_id uuid, p_otp varchar(4))`**
- **`verify_delivery_otp(p_parcel_id uuid, p_otp varchar(4), p_pod_url text)`**
  (POD path is mandatory; releases escrow into the wallet ledger).
- **`wallet_balance()`** → `numeric(10,2)`; `wallet_ledger` is append-only and
  read-only for clients.

Seeded pricing:

| Corridor | Base | Per km | Platform fee |
| --- | --- | --- | --- |
| `FOOD_EXPRESS` | PKR 60 | 25 | 12% |
| `INTRA_CITY` | PKR 100 | 40 | 15% |
| `INTER_CITY` | PKR 350 | 18 | 10% |

The client decodes PostGIS **EWKB hex** (Point / LineString, with SRID) because
Supabase returns spatial columns in that form. `GeoCodec` also accepts WKT and
GeoJSON as fallbacks.

---

## 5. Dual-mode rules

- `[ Sender ⇄ Captain ]` switching never signs the user out; the preference is
  persisted through `PreferencesService` and mirrored to `users.active_mode`.
- Captain mode is gated on KYC: `users.kyc_status` is back-office controlled and
  cannot be set to `PENDING` by a client. The UI treats an existing
  `captain_kyc` submission as “pending”, and only `APPROVED` unlocks Captain mode.
- Sender theme: `FahhTheme.consumerLight`. Captain theme: `FahhTheme.captainDark`.
  Both share the Golden Yellow `#FFC501` brand accents.

---

## 6. Project layout

```
lib/
  main.dart / app.dart / router.dart / shell/
  core/
    config/        app config, Supabase bootstrap
    models/        enums, parcel, trip, KYC, wallet, safety, OSRM, place
    providers/     Riverpod providers (auth, mode, parcels, captain, wallet…)
    repositories/  thin Supabase/RPC wrappers
    services/      OSRM, Photon, location, storage, preferences, externals
    theme/         FahhTheme + tokens (exact design-system port)
    utils/         EWKB codec, geo math, formatters, validators, errors
  features/
    splash, auth, sender, kyc, captain, wallet, history, safety
  shared/
    widgets/       buttons, cards, map, OTP keypad, photo, status chips…
    utils/         snackbars/haptics
```

23 screens: splash, OTP login, profile setup, Sender home, parcel details,
pre-seal camera, safety declaration, fare estimator, live searching radar,
active tracking + receipt, KYC preview/transport/documents/selfie/pending,
Captain route setup, en-route radar, active trip, pickup inspection, delivery
confirmation, wallet, history, safety center.

---

## 7. Tests & checks

```bash
flutter analyze
flutter test
```

`test/` holds pure-logic tests (EWKB/geo decoding, formatters, validators,
fare math) that run without a Supabase project.

---

## 8. Known limitations (by design of migration 001)

- **Withdrawals:** no client-callable payout RPC or ledger insert exists.
  “Withdraw” records a locally persisted request (`PreferencesService`) for the
  settlement desk. It never mints or mutates wallet balance. Add a server-side
  payout migration before shipping real money movement.
- **Top-ups:** routed to support (WhatsApp) so the ledger stays
  server-authoritative; the client cannot credit itself.
- **Ratings:** stored locally per parcel; no `reviews` table is granted to
  clients in 001.
- **Captain phone numbers:** never exposed to Senders by RLS. In-app calling is
  relayed through support.
- **Realtime:** the app does not subscribe to `parcels` (to avoid leaking OTP
  columns). It subscribes to `trip_assignments` changes plus
  `captain_live_locations` GPS, and polls `parcels_safe` for status.
- **Captain discovery for Senders:** derived from visible `active_routes` +
  `user_public_profiles`, because `captain_live_locations` RLS allows only the
  Captain themself and the assigned trip.
