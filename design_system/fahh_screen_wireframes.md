# FAHH Screen Wireframes — All 23 Screens

**Brand:** FAHH ("Don't cook, just fahh!")
**Canonical asset:** `./fahh.jpeg` → copied SHA-256-identical to `mobile_app/assets/fahh.jpeg`, registered in `pubspec.yaml`
**Derived brand assets:** `mobile_app/assets/branding/` (transparent splash lockup, app-bar emblem, adaptive/monochrome/legacy launcher icons)
**Type:** OFL fonts bundled in `mobile_app/assets/fonts/` — Barlow Condensed (wordmark), Plus Jakarta Sans (UI), JetBrains Mono (OTP/money)
**Design System:** `design_system/theme_tokens.json` + `design_system/fahh_theme.dart`

---

## Brand Identity Notes (from `./fahh.jpeg` audit)

| Element | Value | Notes |
|---------|-------|-------|
| Dominant canvas background | `#FFC501` | Exact Golden/Amber Yellow — full-bleed splash bg so `fahh.jpeg` blends seamlessly |
| Scooter emblem & FAHH wordmark ink | `#131625` / `#111111` | Deep Jet Black — primary contrast |
| Tagline | **"Don't cook, just fahh!"** | Official sentence case; splash lockup renders uppercase `DON'T COOK, JUST FAHH!` to match `fahh.jpeg` |
| Consumer Mode surfaces | `#FAFAFA`, `#FFFFFF`, `#F3F1E9` | Daylight High-Energy |
| Captain Mode surfaces | `#0D0D0D`, `#181818` | High-Contrast Stealth Dark |
| Captain active polyline / detour pill | `#FFC800` | Electric Golden Yellow |
| Success / payout | `#22C55E` on `#0F291A` | 6.81:1 (Captain) |
| Success / verified chip (Daylight) | `#15803D` on `#DCFCE7` | 4.57:1 AA |
| Danger / COD critical (Daylight) | `#B91C1C` on `#FEE2E2` | 5.3:1 AA |
| Warning / surge | `#B45309` on `#FEF3C7` | 4.51:1 AA (replaces the failing `#D97706`) |
| Consumer muted text | `#6B7080` | 4.73:1 AA on `#FAFAFA` |
| Captain muted text | `#8A8FA3` | 5.53:1 AA on `#181818` |

---

## Design System Reference

| Token | File | Role |
|-------|------|------|
| Brand Golden Yellow exact | `theme_tokens.json` → `color.brand.goldenYellowExact` | Splash, seamless logo blends, CTA fill |
| Jet Black ink | `theme_tokens.json` → `color.ink.jetBlack` | Typography, dark CTAs, scooter emblem |
| Consumer light surfaces | `fahh_theme.dart` → `consumerLight` | Consumer/Sender mode ThemeData |
| Captain dark surfaces | `fahh_theme.dart` → `captainDark` | Captain Mode ThemeData |
| Branding config | `FahhBrandingConfig` | Splash widget, adaptive icon, app bar spec |
| Adaptive tokens | `FahhAdaptiveTokens.consumer` / `.captain` | Runtime mode-specific map pins, detour pills, OTP cards |
| Foundation constants | `FahhSpacing`, `FahhRadii`, `FahhMotion`, `FahhShadows` | Code-side 4pt grid, shapes, motion, elevation |
| Context access | `context.fahhTokens`, `context.fahhMode` | Ergonomic mode-aware tokens inside widgets |

---

## Design Foundations

### Brand asset inventory

| File | Dimensions | Role |
|------|------------|------|
| `assets/fahh.jpeg` | 2048 × 2048 | Canonical supplied artwork (source of truth) |
| `assets/branding/fahh_splash_artwork.png` | 1420 × 1139, transparent | Splash scooter + FAHH lockup; tagline animates as live type |
| `assets/branding/fahh_emblem.png` | 512 × 512, transparent | 36dp top-app-bar badge, empty states, map fallback |
| `assets/branding/fahh_adaptive_foreground.png` | 1024 × 1024, 59% safe zone | Android adaptive icon foreground |
| `assets/branding/fahh_monochrome_foreground.png` | 1024 × 1024 | Android 13+ themed icon |
| `assets/branding/fahh_launcher_legacy.png` | 1024 × 1024 | iOS / legacy launcher icon |
| `assets/branding/fahh_android12_splash_icon.png` | 768 × 768 | Android 12+ system splash icon |
| `assets/fonts/*.ttf` | 400–900 | Bundled OFL families (no runtime fetch) |

### Type system

| Role | Family | Weight | Size / line | Tracking | Usage |
|------|--------|--------|-------------|----------|-------|
| Brand wordmark | Barlow Condensed | 900 italic | 22–36 / 1.05 | +0.2 | App bar, lockups only |
| Display L | Plus Jakarta Sans | 800 | 32 / 38 | −0.6 | Hero amounts, completion |
| Headline L | Plus Jakarta Sans | 800 | 24 / 30 | −0.4 | Screen titles |
| Headline M | Plus Jakarta Sans | 700 | 20 / 26 | −0.2 | Card titles |
| Title L | Plus Jakarta Sans | 700 | 18 / 24 | −0.1 | Section titles |
| Body L | Plus Jakarta Sans | 500 | 15 / 22 | 0 | Primary copy |
| Body M | Plus Jakarta Sans | 400 | 14 / 20 | +0.1 | Secondary copy |
| Label | Plus Jakarta Sans | 700 | 14 / 18 | +0.2 | Buttons, fields |
| Caption | Plus Jakarta Sans | 600 | 12 / 16 | +0.2 | Metadata, chips |
| OTP digit | JetBrains Mono | 800 | 28 / 32 | +4.0 | 4-digit handshake |
| Currency PKR | JetBrains Mono | 800 | 20 / 24 | −0.3 | Fares, payouts, wallet |
| Detour pill | JetBrains Mono | 700 | 12 / 16 | +0.1 | `+X km detour • +Y mins` |

Rules: tabular figures (`tnum`) on every mono style; integer rupees show no decimals (`PKR 420`), wallet balance shows two (`PKR 4,850.00`); distances use one decimal for route totals and integers for detours; never letter-space all-caps body copy.

### Spacing, shape, elevation

- **Grid:** 4pt base; 16dp screen gutters; 16dp card padding; 24dp between sections; 20dp above bottom sheets; bottom safe area + 16dp.
- **Radii:** inputs 14, quick-action cards 18, sheets 28, pills 999, OTP boxes 12, photo thumbnails 12.
- **Elevation:** daylight uses soft ink shadows (`0 4 16 rgba(17,17,17,0.06)`); Captain mode uses 1px `#2D2D34` borders plus an optional yellow glow (`0 0 18 rgba(255,200,0,0.25)`) — no grey Material shadows on obsidian.
- **Borders:** 1dp daylight `#E6E3D8`, 1dp stealth `#2D2D34`; selected states add a 2dp yellow ring, not a second shadow.

### Motion

| Event | Duration | Curve |
|-------|----------|-------|
| Mode toggle | 260ms | `easeInOutCubic` |
| Splash sequence | 1600ms | logo fade/scale then tagline rise |
| Radar pulse | 1800ms loop | ease-out |
| Bottom sheet snap | 280ms | `easeOutCubic` |
| OTP confirm | 320ms | spring |
| Tap feedback | 120ms | scale 0.96 |

Haptics: light on selection/chip changes, medium on accept/shutter, heavy only on SOS trigger. When `MediaQuery.disableAnimations` is true, replace movement with a 120ms crossfade and stop looping radar/shimmer motion.

### Dual-mode architecture

- One persistent `[ Sender ⇄ Captain ]` pill lives in the top app bar on every authenticated screen. Switching swaps `FahhTheme.consumerLight` ↔ `FahhTheme.captainDark` and the map style; it never pushes a route or loses in-progress state.
- Captain mode is gated: unverified users are routed to Screen 15 ("Verification Pending") with a clear "Continue as Sender" escape hatch.
- Consumer surfaces are warm white with ink type; Captain surfaces are obsidian with `#FAFAFA` type, electric yellow routes, and green net payouts.
- System bars, status icons, and navigation bar tint swap with the mode (`FahhBrandingConfig.consumerOverlayStyle` / `captainOverlayStyle`).
- Widgets read mode-specific values through `context.fahhTokens` rather than branching on brightness.

### Accessibility commitments

- **Touch targets:** minimum 48dp; OTP boxes 52dp; keypad keys 64dp; SOS is 64dp tall.
- **Contrast:** all text pairs audited to WCAG AA or better (see `theme_tokens.json` → `accessibility.contrastAudit`). Warning text was darkened to `#B45309`; muted text was darkened for both modes.
- **No color-only meaning:** status chips pair color with a label/icon; detour pills always spell out `+X km` and `+Y mins`; payment success includes a checkmark.
- **Safety:** SOS requires a 1000ms press-and-hold with a visible ring, then a confirmation; it is never a single tap.
- **Camera fallbacks:** every mandatory capture screen offers "Upload from gallery" and a retake path.
- **Screen readers:** OTP fields expose one grouped semantic label ("4-digit pickup code, 2 of 4 entered"); photos carry descriptive labels; decorative map chrome is excluded.
- **Reduce motion & large text:** layouts reflow at 1.3× text scale; no fixed-height text containers; motion respects the OS setting.

### Primary flows

```text
Shared:      01 Splash → 02 Phone/Email OTP → 03 Profile → 04 Map Home
Sender:      04 → 05 Details → 06 Pre-Seal Photo → 07 Safety → 08 Fare/Offer
                 → 09 Live Radar → 10 Active Tracking → Receipt & Rating
Captain KYC: 04 [Sender ⇄ Captain] → 11 Earn Preview → 12 Transport
                 → 13 CNIC + License → 14 Selfie → 15 Pending → (verify)
Captain:     16 Set Route → 17 Split Map + Radar Feed → 18 Multi-Drop
                 → 19 Pickup Photo + OTP → 20 Delivery Photo + OTP → 18
Utility:     21 Wallet · 22 History · 23 Safety Center (reachable from every mode)
```

### Responsive & platform

- **Reference frame:** 360 × 800dp; support 320–430dp phones without horizontal scroll.
- **Tables/tablets:** forms cap at 480dp content width; maps stay full-bleed; radar feed becomes a right-side rail at ≥ 840dp.
- **Landscape:** Captain split map moves to a 60/40 left/right split; OTP keypads stay bottom-anchored within the safe area.
- **Insets:** status bar transparent; bottom sheets respect gesture insets; camera screens account for notch cutouts.
- **Keyboard:** OTP and form CTAs stay visible; sheets lift above the keyboard rather than resizing the map.

### Iconography & voice

- Material Symbols Rounded, 24dp, optical stroke 1.75; transport icons (bike, car, van, bus/train) are custom 48dp line icons.
- The scooter emblem is a brand mark, not a generic icon; never recolor it outside `#131625` on yellow or yellow on obsidian.
- Voice is direct, warm, and Pakistani-context aware: "Don't cook, just fahh!", "Earn on the route you already travel", "Set your route". Use PKR, 24-hour times, and "Captain" (never "driver").
- Keep "fahh" lowercase inside the tagline and sentence copy; the wordmark alone is uppercase.

---

## Screen Index

| # | Screen | Mode | Section |
|---|--------|------|---------|
| 01 | Splash Screen | Shared | Auth & Onboarding |
| 02 | Phone/Email + OTP Login | Shared | Auth & Onboarding |
| 03 | Unified FAHH Profile Setup | Shared | Auth & Onboarding |
| 04 | Map Home (Consumer/Sender) | Consumer/Sender | Consumer Mode |
| 05 | Item / Parcel Details | Consumer/Sender | Consumer Mode |
| 06 | Pre-Seal Camera Capture | Consumer/Sender | Consumer Mode |
| 07 | Safety Declaration | Consumer/Sender | Consumer Mode |
| 08 | Fare Estimator + Offer Slider | Consumer/Sender | Consumer Mode |
| 09 | Live Captain Radar | Consumer/Sender | Consumer Mode |
| 10 | Active Tracking + Delivery Receipt/Rating (2 states) | Consumer/Sender | Consumer Mode |
| 11 | "Earn on the route you already travel" Preview | Captain | KYC Onboarding |
| 12 | Transport Mode Selection | Captain | KYC Onboarding |
| 13 | CNIC Front/Back & License Upload | Captain | KYC Onboarding |
| 14 | Live Selfie Check | Captain | KYC Onboarding |
| 15 | Verification Pending + "Switch Back to Sender" | Captain | KYC Onboarding |
| 16 | Set Your Route Broadcast | Captain | Captain Mode |
| 17 | Split Map + En-Route Radar Feed | Captain | Captain Mode |
| 18 | Multi-Drop Trip Manager | Captain | Captain Mode |
| 19 | Pickup Photo Inspection + Pickup OTP | Captain | Captain Mode |
| 20 | Proof-of-Delivery Photo + Delivery OTP | Captain | Captain Mode |
| 21 | Unified Wallet | Shared | Utility |
| 22 | Order & Trip History | Shared | Utility |
| 23 | Safety Center | Shared | Utility |

---

## Section 1 — Shared Auth & Onboarding (Screens 01–03)

### Screen 01 — Splash Screen (Shared)

**Purpose:** Full-bleed Golden Yellow brand entry with seamless logo blend and animated tagline.

**Canvas & Surface**
- Background: `#FFC501` (exact `fahh.jpeg` background) — full-bleed, no white box, no hard rectangle edge
- Status bar: dark content icons (`systemNavigationBarIconBrightness: Brightness.dark`), transparent
- Navigation bar: `#FFC501`, dark icons

**UI Components**
| Component | Spec |
|-----------|------|
| Logo lockup | `assets/branding/fahh_splash_artwork.png` — transparent scooter + FAHH wordmark extracted from `fahh.jpeg`; `BoxFit.contain`, width = 72% of screen width, centered with a −8% vertical bias |
| Tagline | `DON'T COOK, JUST FAHH!` as live type — Plus Jakarta Sans `w700`, 14sp, `letterSpacing: 1.6`, `#131625`, centered 20dp below the lockup (official sentence case is used everywhere else) |
| Progress indicator | 18dp circular progress, `#131625`, pinned bottom-center 32dp above the safe area |
| Entrance | Logo fades in and settles from `0.94` → `1.0` scale over 720ms; tagline fades in and rises 20dp between 720–1360ms |
| Exit | Auto-advance to Screen 02 at 2200ms, or immediately on tap; fade-through to the next route |

**Typography**
- Tagline: `Plus Jakarta Sans`, `w700`, 14sp, `#131625`
- Wordmark: already baked into the lockup (Barlow Condensed Black Italic 900)

**Micro-interactions**
- Full-bleed yellow remains seamless because the artwork is transparent and the canvas is the exact sampled `#FFC501`
- Subtle breath on the lockup: `1.0` → `1.015` → `1.0` over 1800ms after the entrance settles
- Tap anywhere skips the sequence; reduce-motion swaps movement for a 120ms crossfade
- The baked-in tagline from `fahh.jpeg` is intentionally removed from the splash artwork so the official tagline can animate once, as live type

**Implementation note:** `FahhSplashBrand(onFinished: ...)`, `FahhBrandingConfig.buildSplashLogo()`, `FahhBrandingConfig.splashOverlayStyle`; native launch screen mirrors `color: #FFC501` plus `assets/branding/fahh_splash_artwork.png` in `flutter_native_splash.yaml`.

---

### Screen 02 — Phone/Email + OTP Login (Shared)

**Purpose:** Unified entry authentication supporting Phone OTP and Email OTP.

**Mode:** Consumer/Sender Daylight (default), Captain Stealth Dark if previously captain.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | Back chevron (secondary), icon-only, 24px, `#111111` / stealth `#FAFAFA` |
| Hero text | "Welcome back to FAHH" — `headlineLarge`, 24sp, `w800`, Jet Black |
| Subtitle | "Sign in to send food, parcels, or earn on your route." — `bodyMedium`, 14sp, `#555866` |
| Mode tabs | [Phone] [Email] — segmented control, active fill `#FFC501` / `#FFC800`, inactive outline `#E6E3D8` / `#2D2D34` |
| Input field | Country code dropdown (default `+92 PK`), phone number field, `outlined` border, `w500`, 14sp |
| OTP input | 6 boxes, 44×52dp, 8dp gap (fits 320dp), `JetBrains Mono`, `w800`, 28sp, active border `#FFC501`; paste a 6-digit SMS code into the first box |
| CTA button | "Send Code" — full-width, 54px height, `w800`, Golden Yellow fill `#FFC501`, Jet Black text |
| Resend link | "Didn't receive code? Resend in 0:59" — `labelLarge`, 14sp, `#555866`, countdown timer |
| Divider | "OR" centered, thin line, `#ECEAE2` / `#232329` |
| Alternative | "Continue with Email" — outlined button, `#111111` border, Jet Black text |

**Typography**
- Headline: `Plus Jakarta Sans`, `w800`, 24sp, Jet Black
- Body: `Plus Jakarta Sans`, `w400`, 14sp, `#555866`
- OTP digits: `JetBrains Mono`, `w800`, 28sp, Golden Yellow active

**Micro-interactions**
- OTP auto-focus advances to next box on digit entry
- OTP digit shake animation (`±4px` x-axis, 3 repetitions) on invalid code
- Resend countdown pulses the button text color between muted and primary each second
- Keyboard-aware: OTP card slides up 40% when keyboard opens

---

### Screen 03 — Unified FAHH Profile Setup (Shared)

**Purpose:** One-time profile creation capturing name, role intent, and default preferences.

**UI Components**
| Component | Spec |
|-----------|------|
| Progress stepper | 3 steps: [1] Sign In → [2] Profile → [3] Done; active dot `#FFC501`, inactive `#E6E3D8` |
| Name input | "Full Name" — `outlined`, `w500`, 14sp, placeholder `#6B7080` |
| Role selector | Two pills side-by-side: "Sender / Consumer" (default active, Golden Yellow fill) / "Captain / Rider" (outline) |
| City dropdown | "Select City" (Karachi, Lahore, Islamabad, Rawalpindi, Peshawar, Multan) — `outlined`, chevron down |
| Preferences | Toggle: "Allow location for Captain Radar" (default on); Toggle: "Save payment methods" (default on) |
| CTA | "Complete Profile" — full-width, 54px, Golden Yellow fill, Jet Black text |
| Skip link | "I'll do this later" — `labelLarge`, muted, bottom-aligned |

**Typography**
- Stepper labels: `caption`, 12sp, `w600`
- Name label: `labelLarge`, 14sp, `w700`
- Role pill text: `labelLarge`, 14sp, `w700`

**Micro-interactions**
- Role pill switch triggers haptic feedback (light impact)
- Profile avatar placeholder (40px circle, `#F3F1E9` fill, user initial in Jet Black)
- Form field focus scales input container to 1.01x with Golden Yellow border
- Completion triggers confetti burst (Golden Yellow particles) + auto-navigate to Map Home (Screen 04)

---

## Section 2 — FAHH Consumer / Sender Mode (Screens 04–10)

### Screen 04 — Map Home (Consumer / Sender)

**Purpose:** Primary dashboard — map with persistent `[ Sender ⇄ Captain ]` toggle and three quick-launch mode cards.

**Mode:** Consumer / Sender Daylight High-Energy.

**Canvas & Surface**
- Background: `#FAFAFA` canvas
- Map style: `daylightCleanVector` — light roads, warm off-white land `#F3F1E9`, Jet Black labels
- Top app bar height: 64px, `#FAFAFA`, Jet Black foreground

**UI Components**
| Component | Spec |
|-----------|------|
| App Bar Left | `assets/branding/fahh_emblem.png` in a 36×36 `#FFC501` rounded-10 tile + italic FAHH wordmark (`Barlow Condensed`, `w900`, italic, 22sp) |
| App Bar Center | Persistent `[ Sender ⇄ Captain ]` toggle pill — height 40px, radius 999, track `#EFECE2`, active thumb `#FFC501`, Jet Black text |
| App Bar Right | Unified Wallet balance pill (PKR) + bell notification icon |
| Quick-Launch Card 1 | **Cravings / Food Drop** — surface `#FFF7D6`, border `#FFC501`, badge `#FFC501`/Jet Black, subtitle "Don't cook, just fahh!" |
| Quick-Launch Card 2 | **Local Express Parcel** — surface `#FFFFFF`, border `#E6E3D8`, badge Jet Black/#`FFC501`, subtitle "Same-city door-to-door" |
| Quick-Launch Card 3 | **Inter-City En-Route Saver** — surface `#EFF6FF`, border `#BFDBFE`, badge `#2563EB`/white, subtitle "Save up to 60% via commuters" |
| Map Pin — Pickup | `#FFC501` fill, Jet Black icon, 36×36, drop shadow `rgba(17,17,17,0.06)` |
| Map Pin — Drop-off | Jet Black fill, `#FFC501` icon, 36×36 |
| Floating Action | "New Delivery" — 56px diameter, Golden Yellow fill, Jet Black scooter icon |

**Typography**
- Card titles: `headlineMedium`, 20sp, `w700`, Jet Black
- Card subtitles: `bodyMedium`, 14sp, `#555866`
- Pill text: `labelLarge`, 14sp, `w700`

**Micro-interactions**
- Toggle pill slides between Sender/Captain states over 260ms `easeInOutCubic`; surface theme switches instantly (light ↔ dark)
- Quick-launch card press: scale to 0.96, haptic light impact, ripple `#FFC501` with 0.12 alpha
- Map pins bounce 6px vertically on tap (spring animation, 320ms)
- Radar pulse ring expands from selected pin over 1800ms loop

**Navigation**
- Card 1 → Screen 05 (Item/Parcel Details: Food)
- Card 2 → Screen 05 (Item/Parcel Details: Parcel)
- Card 3 → Screen 08 (Fare Estimator with route preview)

---

### Screen 05 — Item / Parcel Details (Consumer / Sender)

**Purpose:** Configure what is being sent — food order details or parcel specifications.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Item Details" + back chevron |
| Category chips | [Food] [Parcels] [Documents] [Grocery] — active fill `#FFC501`, text Jet Black |
| Item name input | "What are you sending?" — `outlined`, `w500`, 14sp |
| Quantity stepper | `-` `1` `+` — Jet Black icons, Golden Yellow active |
| Weight/size selector | For parcels: [Small <1kg] [Medium 1–3kg] [Large 3–10kg] — outline chips |
| Special instructions | Multi-line text area, 3 lines max, placeholder "Leave at door, call on arrival" |
| Fragile toggle | "Handle with care / Fragile" — switch, active `#FFC501` |
| Schedule toggle | "Schedule for later" — date/time picker chip when on |
| CTA | "Continue to Seal" — full-width, 54px, Golden Yellow fill, Jet Black text |

**Typography**
- Header: `headlineLarge`, 24sp, `w800`
- Field labels: `labelLarge`, 14sp, `w700`
- Chip text: `caption`, 12sp, `w600`

**Micro-interactions**
- Category chip switch: slide animation 180ms, haptic selection click
- Weight chip selection: Golden Yellow ring glow, scale 1.02
- Fragile toggle: spring bounce on switch
- CTA disabled until item name ≥ 2 characters; disabled state surface `#F3F1E9`, text `#6B7080`

**Navigation**
- → Screen 06 (Pre-Seal Camera Capture)

---

### Screen 06 — Pre-Seal Camera Capture (Consumer / Sender)

**Purpose:** Mandatory photo of item/parcel before sealing — tamper evidence baseline.

**UI Components**
| Component | Spec |
|-----------|------|
| Camera full-screen preview | 1:1 aspect ratio centered, face-detection overlay brackets |
| Shutter button | 72px diameter circle, Golden Yellow fill, Jet Black camera icon, bottom-center |
| Flash toggle | Icon-only top-right, Jet Black on `#FAFAFA` pill |
| Switch camera | Icon-only top-left, Jet Black |
| Retake | Text link top-left overlay, Jet Black, `#111111` |
| Use Photo | CTA bottom-right, Golden Yellow fill, Jet Black text "Use Photo" |
| Guidance text | "Center item in frame. Ensure lighting is even." — `caption`, 12sp, `#555866`, bottom-left |

**Typography**
- Shutter label (tooltip): `caption`, 12sp
- Guidance: `caption`, 12sp, `#555866`

**Micro-interactions**
- Shutter press: scale to 0.88, haptic medium impact, flash animation (white overlay 120ms)
- Photo captured: thumbnail preview slides up from bottom (bottom sheet, 280ms snap)
- Retake: preview slides down, camera resumes
- Focus ring: tap-to-focus, circle expands 1.5x then contracts over 400ms

**Navigation**
- Use Photo → Screen 07 (Safety Declaration)
- Retake → remain on Screen 06

---

### Screen 07 — Safety Declaration (Consumer / Sender)

**Purpose:** Mandatory safety checkboxes before handoff to Captain.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Safety Declaration" + back chevron |
| Declaration 1 | "Item is sealed and tamper-evident packaging used." — checkbox + text |
| Declaration 2 | "No prohibited / hazardous / illegal items included." — checkbox + text |
| Declaration 3 | "Recipient contact details are accurate and reachable." — checkbox + text |
| Declaration 4 (food) | "Food is packed spill-proof with utensils if needed." — conditional |
| Checkbox | 20×20 square, radius 6, border `#E6E3D8`, checked fill `#FFC501`, checkmark Jet Black |
| Info link | "View FAHH Safety Policy" — `bodyMedium`, 14sp, `#2563EB`, underline on hover |
| CTA | "I Declare & Continue" — full-width, 54px, disabled until all checked, Golden Yellow fill |

**Typography**
- Declaration text: `bodyMedium`, 14sp, `#555866`
- Header: `headlineLarge`, 24sp, `w800`

**Micro-interactions**
- Checkbox tap: spring scale 1.3 → 1.0, checkmark draw animation 200ms
- CTA disabled → enabled: Golden Yellow fade-in 200ms
- All checked: haptic success impact, CTA glow pulse `#FFC501` 0.15 alpha

**Navigation**
- → Screen 08 (Fare Estimator with Offer Slider)

---

### Screen 08 — Fare Estimator + Offer Slider (Consumer / Sender)

**Purpose:** Transparent fare breakdown with negotiable offer slider for inter-city saver and parcel.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Fare Estimate" + back chevron |
| Route chip | Origin → Destination (two location pills, Jet Black text, `#ECEAE2` bg) |
| Distance chip | "12.4 km • ~24 mins" — `caption`, 12sp, `#6B7080` |
| Base fare card | Surface `#FFFFFF`, border `#E6E3D8`, Jet Black text "Base Fare PKR 180" |
| Surge indicator | Optional: "+15% peak demand" — warning amber `#B45309` text |
| Offer slider | Range 0.7× – 1.3× base fare, track `#E6E3D8`, active track `#FFC501`, thumb Jet Black circle 22px |
| Offer value | "Your Offer: PKR 207" — `currencyPkrStyle`, `w800`, 20sp, Jet Black |
| Captain payout split | "Captain earns: PKR 166 (80%)" — `bodyMedium`, 14sp, muted |
| Platform fee | "FAHH service fee: PKR 21" — `caption`, 12sp |
| CTA | "Broadcast Offer" — full-width, 54px, Golden Yellow fill, Jet Black text |

**Typography**
- Offer value: `JetBrains Mono`, `w800`, 20sp, tabular figures
- Card labels: `labelLarge`, 14sp, `w700`

**Micro-interactions**
- Slider drag: haptic light impact at each 0.05 increment, value updates in real-time with spring physics
- Slider thumb: Golden Yellow halo glow expands/contracts on drag
- Offer change recalculates payout split with count-up animation (300ms)
- CTA press: ripple `#FFC501`, navigate to Live Captain Radar

**Navigation**
- → Screen 09 (Live Captain Radar)

---

### Screen 09 — Live Captain Radar (Consumer / Sender)

**Purpose:** Real-time Captain availability radar around pickup location.

**UI Components**
| Component | Spec |
|-----------|------|
| Map | Full background, `daylightCleanVector`, pickup pin `#FFC501` centered |
| Captain avatars | 32×32 circular avatars with transport mode badge (Bike/Car/Van) |
| Captain ETA chips | Floating near avatar: "~3 mins" — surface `#FFFFFF`, border `#E6E3D8`, text Jet Black `w700` |
| Radar pulse | Expanding ring `#FFC501` 0.25 alpha, 1800ms loop from pickup pin |
| Availability badge | Top-right: "12 Captains nearby" — `#F3F1E9` fill, Jet Black text |
| Bottom sheet (collapsed) | "Broadcasting offer..." — Golden Yellow progress strip, cancel text link |
| Bottom sheet (expanded) | Captain list: avatar, name, rating, vehicle, ETA, accept button per card |

**Typography**
- ETA: `detourPillStyle`, 12sp, `w700`, tabular figures
- Captain name: `bodyMedium`, 14sp, `w700`
- Rating: `caption`, 12sp, `#6B7080`

**Micro-interactions**
- Captain marker pulse: 1.0 → 1.15 → 1.0 scale over 900ms loop
- Radar ring: continuous expand/fade 1800ms
- Bottom sheet expand: drag up 280ms snap, backdrop blur 8px
- Accept button press: Golden Yellow fill, checkmark replaces text, haptic medium

**Navigation**
- Captain accepts → Screen 10 (Active Tracking + Dual-OTP Handshake)
- Cancel → Screen 04 (Map Home)

---

### Screen 10 — Active Tracking + Delivery Receipt / Rating (Consumer / Sender)

**Purpose:** Live tracking with Dual-OTP Handshake security and post-delivery receipt/rating.

**Two states:**

**State A — Active Tracking (pre-delivery)**
| Component | Spec |
|-----------|------|
| Map | Captain moving polyline Jet Black + `#F5C400` accent, pickup→dropoff route |
| Captain card | Surface `#FFFFFF`, border `#E6E3D8`, avatar + name + vehicle + rating |
| ETA chip | "~8 mins" — `#FFF7D6` fill, `#FFC501` border, text Jet Black |
| Dual-OTP Handshake card | Surface `#111111` (Jet Black), border `#FFC501`, heading "Your handoff codes"; two labelled 4-digit rows: **Pickup code** and **Delivery code** |
| OTP boxes | `JetBrains Mono`, `w800`, 24sp, active border `#FFC501`, fill `#1F2230`; masked as `••••` until the row is tapped |
| Safety helper | "Share the pickup code at pickup. Share the delivery code only when the parcel is in your hand." — `caption`, `#B0B3C2` |
| Primary CTA | "Share Pickup Code" — full-width, Golden Yellow fill, Jet Black text |
| Secondary action | "Call Captain" — outline button, `#FFC501` border/text, phone icon |

**State B — Delivery Receipt & Rating (post-delivery)**
| Component | Spec |
|-----------|------|
| Header | "Delivery Complete" — `headlineLarge` |
| Receipt card | Surface `#FFF7D6`, border `#FFC501`, PKR amount `currencyPkrStyle`, 20sp |
| Captain photo proof | Thumbnail 80×80 radius 12, border `#E6E3D8` |
| Rating stars | 5 stars, unfilled `#E6E3D8`, filled `#FFC501`, 24px |
| Rating input | "How was your FAHH experience?" — `bodyMedium` |
| Quick tags | [Fast] [Friendly] [Careful] — outline chips |
| Comment box | Multi-line, 3 rows, `outlined` |
| CTA | "Rate & Finish" — full-width, Golden Yellow fill, Jet Black text |

**Typography**
- OTP digits: `JetBrains Mono`, `w800`, 24sp
- Amount: `JetBrains Mono`, `w800`, 20sp, tabular figures

**Micro-interactions**
- Code reveal: tap a masked row to reveal for 15s, then auto-mask; long-press copies with a "Code copied" toast
- Delivery code unlocks visually only when the Captain enters the drop-off geofence (or taps "I've arrived"); the pickup code is available immediately
- OTP match (Captain side): sender sees a green `#15803D` check on the row once the Captain confirms; card border pulses once, 300ms
- Captain map marker: smooth interpolated movement 60fps along polyline
- Rating star tap: fill animation with scale pop 1.2 → 1.0
- Submit: confetti burst (Golden Yellow particles), slide to rating complete

**Navigation**
- Pickup OTP verified → tracking continues (State A)
- Delivery OTP verified → State B (receipt & rating)
- Rate & Finish → Screen 22 (Order & Trip History) or Screen 04 (Map Home)

---

## Section 3 — Lazy FAHH Captain KYC Onboarding (Screens 11–15)

### Screen 11 — "Earn on the route you already travel" Preview (Captain KYC)

**Purpose:** Value-prop onboarding convincing users to switch to Captain mode.

**Mode:** Starts in Consumer Daylight, transitions toward Captain Stealth Dark as onboarding progresses.

**UI Components**
| Component | Spec |
|-----------|------|
| Hero illustration | Scooter icon (from `fahh.jpeg`) centered, `#FFC501` bg, 40% screen height |
| Headline | "Earn on the route you already travel" — `headlineLarge`, 24sp, `w800`, Jet Black |
| Subhead | "Going somewhere anyway? Pick up a delivery en-route and get paid." — `bodyMedium`, 14sp |
| Earning preview card | Surface `#FFF7D6`, border `#FFC501`, "Up to PKR 1,200/trip" — `currencyPkrStyle`, `w800` |
| Route examples | Horizontal scroll: [Gulberg → DHA • PKR 450] [Clifton → Saddar • PKR 380] |
| CTA | "Become a Captain" — full-width, 54px, Golden Yellow fill, Jet Black text |
| Skip | "Not now" — `labelLarge`, muted, bottom |

**Typography**
- Headline: `Plus Jakarta Sans`, `w800`, 24sp
- Earning amount: `JetBrains Mono`, `w800`, 24sp

**Micro-interactions**
- Horizontal route cards: snap scrolling, haptic selection on card center
- Earning amount count-up animation on screen enter (600ms)
- CTA press: scale 0.96, navigate to Screen 12

**Navigation**
- → Screen 12 (Transport Mode Selection)

---

### Screen 12 — Transport Mode Selection (Captain KYC)

**Purpose:** Select vehicle / commuter type for deliveries.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Your Transport" + back chevron |
| Mode cards (2×2 grid) | [Bike] [Car] [Van] [Bus/Train Commuter] |
| Card surface | `#FFFFFF`, border `#E6E3D8`, active border `#FFC501` 2px, fill `#FFF7D6` |
| Icon | 48×48 transport icon centered top, Jet Black |
| Label | "Bike" / "Car" / "Van" / "Bus/Train Commuter" — `labelLarge`, 14sp, `w700` |
| Subtext | Max payload per mode — `caption`, 12sp |
| CTA | "Continue" — full-width, Golden Yellow fill, disabled until selection |

**Typography**
- Mode label: `Plus Jakarta Sans`, `w700`, 14sp
- Subtext: `caption`, 12sp

**Micro-interactions**
- Card selection: border turns `#FFC501`, fill `#FFF7D6`, scale 1.02, haptic light
- Unselected: border `#E6E3D8`, fill `#FFFFFF`
- CTA enables with Golden Yellow fade-in

**Navigation**
- → Screen 13 (CNIC Front/Back & License Upload)

---

### Screen 13 — CNIC Front/Back & License Upload (Captain KYC)

**Purpose:** Document capture for CNIC (front & back) and driving license.

**UI Components**
| Component | Spec |
|-----------|------|
| Progress | Step indicator: [1/3 CNIC Front] [2/3 CNIC Back] [3/3 License] — active dot `#FFC501` |
| Document card | Surface `#FFFFFF`, border `#E6E3D8`, placeholder document outline, "Tap to upload CNIC Front" |
| Camera icon | 32×32, Golden Yellow fill, centered on card |
| File picker hint | "or Choose from Gallery" — `bodyMedium`, 14sp, `#2563EB` |
| Validation | Auto-detect document edges, show green overlay when aligned |
| Next button | "Continue" — disabled until current doc uploaded, Golden Yellow fill |
| Skip per doc | "I'll upload later" (only on non-final doc) |

**Typography**
- Card label: `labelLarge`, 14sp, `w700`
- Placeholder: `bodyMedium`, 14sp, `#6B7080`

**Micro-interactions**
- Document detected: green border pulse `#15803D`, haptic light
- Upload success: card thumbnail replaces placeholder, checkmark badge `#15803D` top-right
- Auto-advance to next doc step after upload (500ms delay)
- Edge guidance: corner brackets animate to detected corners

**Navigation**
- Final doc → Screen 14 (Live Selfie Check)

---

### Screen 14 — Live Selfie Check (Captain KYC)

**Purpose:** Liveness verification — real-time selfie match against CNIC photo.

**UI Components**
| Component | Spec |
|-----------|------|
| Camera preview | Full screen, face oval overlay centered, Jet Black ring |
| Instruction | "Look straight and blink once." — `bodyMedium`, 14sp, Jet Black, bottom-center |
| Capture | Auto-capture on face detected (no manual shutter) |
| Progress ring | Circular, `#FFC501`, 2px, around face oval, animates 0→100% |
| Retake | Text link bottom-left, Jet Black |
| Confirm | "Use this photo" — bottom-right, Golden Yellow fill, Jet Black |
| Fallback | "Upload from gallery" — outlined button bottom |

**Typography**
- Instruction: `Plus Jakarta Sans`, `w500`, 14sp
- Button: `labelLarge`, 14sp, `w700`

**Micro-interactions**
- Face detected: oval ring turns green `#15803D`, haptic light
- Liveness blink: instruction text pulses, ring pulses green twice
- Auto-capture: flash animation 120ms, thumbnail slides up 280ms
- Photo accepted: checkmark overlay, auto-advance to Screen 15 after 800ms

**Navigation**
- → Screen 15 (Verification Pending)

---

### Screen 15 — Verification Pending + "Switch Back to Sender" (Captain KYC)

**Purpose:** KYC submission acknowledgment with escape hatch back to Sender mode.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Verification Pending" + back chevron |
| Status icon | Large clock/sand timer, 64×64, `#FFC501` fill |
| Headline | "Your documents are under review." — `headlineLarge`, 24sp, `w800` |
| Subhead | "Usually approved within 2–24 hours. You'll get a push notification." — `bodyMedium`, 14sp |
| Document chips | [CNIC Front ✓] [CNIC Back ✓] [License ✓] [Selfie ✓] — green `#15803D` fill chips |
| Primary CTA | "Continue as Sender" — full-width, 54px, outlined `#111111` border, Jet Black text |
| Secondary | "Stay on Captain waitlist" — `labelLarge`, muted, centered below |
| Estimated card | Surface `#FFF7D6`, border `#FFC501`, "Earn up to PKR 1,200/trip once verified" |

**Typography**
- Headline: `Plus Jakarta Sans`, `w800`, 24sp
- Chip text: `caption`, 12sp, `w600`, `#15803D`

**Micro-interactions**
- Document chips: checkmark draw animation on enter, staggered 100ms
- Status icon: slow rotation 4s loop
- Primary CTA press: fills Jet Black, text `#FFC501`, navigates to Screen 04 (Map Home as Sender)

**Navigation**
- Continue as Sender → Screen 04
- Auto-navigate to Captain Mode (Screen 16) when KYC approved (push + deep link)

---

## Section 4 — FAHH Captain Mode (Screens 16–20)

### Screen 16 — "Set Your Route" Broadcast Card (Captain Mode)

**Purpose:** Captain declares origin, destination, departure time, and max detour for en-route matching.

**Mode:** Captain High-Contrast Stealth Dark — `#0D0D0D` canvas, `#181818` surfaces.

**UI Components**
| Component | Spec |
|-----------|------|
| App Bar | `#0D0D0D`, `#FAFAFA` foreground, FAHH wordmark italic `#FFC800` |
| Route card | Surface `#181818`, border `#2D2D34`, radius 18, full-bleed width |
| Origin input | "From" — `outlined`, fill `#121215`, border `#2D2D34`, text `#FAFAFA`, placeholder `#8A8FA3` |
| Destination input | "To" — same styling |
| Departure time | Time picker chip, clock icon `#FFC800`, text `#FAFAFA` |
| Max detour slider | Label "Max Detour", range 1–10 km, track `#26262C`, active `#FFC800`, thumb `#FFC800`, value chip "5 km" |
| Detour value chip | Surface `#2A2100`, border `#FFC800`, text `#FFC800`, `detourPillStyle` 12sp |
| Broadcast toggle | Switch, active `#FFC800`, "Broadcasting..." state |
| Earnings estimate | "Est. payout: PKR 420" — `currencyPkrStyle`, `w800`, `#22C55E` |
| CTA | "Go Live" — full-width, 56px, `#FFC800` fill, Jet Black text |

**Typography**
- Detour value: `JetBrains Mono`, `w700`, 12sp
- Earnings: `JetBrains Mono`, `w800`, 20sp
- Field labels: `labelLarge`, 14sp, `w700`, `#B0B3C2`

**Micro-interactions**
- Detour slider: haptic at each 1 km increment, value chip expands/contracts, `#FFC800` glow
- Broadcast toggle: switch animation 200ms, when on → CTA becomes "Pause Broadcast", surface `#222226`
- Time picker: bottom sheet slide-up 280ms, `#181818` surface
- CTA press: ripple `#FFC800` 0.24 alpha, navigate to Screen 17

**Navigation**
- Go Live → Screen 17 (Split Map + En-Route Radar Feed)

---

### Screen 17 — Split Map + En-Route Radar Feed (Captain Mode)

**Purpose:** Driver-facing navigation with en-route delivery opportunities and detour economics.

**Mode:** Captain Stealth Dark — `#0D0D0D`, `obsidianStealthVector` map style.

**UI Components**
| Component | Spec |
|-----------|------|
| Map | 60% height top, `obsidianStealthVector`, active route polyline `#FFC800` with glow `rgba(255,200,0,0.30)` |
| Detour pill | Floating top-right map: "+3 km detour • +6 mins" — surface `#2A2100`, border `#FFC800`, text `#FFC800`, `detourPillStyle` |
| Radar feed panel | 40% bottom sheet, surface `#181818`, border-top `#2D2D34` |
| Feed item | Avatar 32×32, sender name, item type icon, detour "+2 km", payout "PKR 380", accept button `#FFC800` |
| Accept button | 44×44, `#FFC800` fill, Jet Black checkmark icon |
| Earnings bar | Bottom-sticky: "Today: PKR 2,150" — `currencyPkrStyle`, surface `#222226` |
| Toggle map/view | Icon button top-left, split ↔ full map |

**Typography**
- Detour pill: `JetBrains Mono`, `w700`, 12sp
- Payout: `JetBrains Mono`, `w800`, 16sp, tabular figures
- Feed item title: `bodyMedium`, 14sp, `#FAFAFA`

**Micro-interactions**
- Detour pill: slides up from bottom when route recalculates, 280ms spring
- Feed item accept: haptic medium, button shows spinner then checkmark, item slides out
- Route polyline: animated draw along path when new detour accepted
- Radar blip: captain location dot pulses `#FFC800` 0.35 alpha, 1200ms loop

**Navigation**
- Accept delivery → Screen 18 (Multi-Drop Trip Manager)

---

### Screen 18 — Multi-Drop Trip Manager (Captain Mode)

**Purpose:** Ordered list of pickups/drop-offs for current en-route trip.

**Mode:** Captain Stealth Dark.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Active Trip — 3 Drops" + pause/end trip toggle |
| Trip progress | Stepper [Pickup 1 ✓] [Drop 1] [Pickup 2] [Drop 2] [Pickup 3] [Drop 3] — active `#FFC800` |
| Drop card | Surface `#181818`, border `#2D2D34`, radius 14, avatar, recipient name, address, item type icon |
| Status chip | "Pending" / "Picked Up" / "Delivered" — `#2A2100`/`#22C55E` border, text match |
| Reorder handle | Drag icon left, visible on long-press |
| Earnings per drop | "PKR 180" right-aligned, `currencyPkrStyle` |
| Total trip payout | Bottom-sticky card, surface `#0F291A`, border `#22C55E`, "Net: PKR 540" — `#22C55E`, `currencyPkrStyle` |
| CTA | "Mark Picked Up" / "Mark Delivered" — `#FFC800` fill, Jet Black |

**Typography**
- Stepper: `caption`, 12sp, `w600`
- Address: `bodyMedium`, 14sp, `#B0B3C2`
- Payout: `JetBrains Mono`, `w800`, 16sp

**Micro-interactions**
- Card swipe: left swipe reveals "Call Recipient" / "Navigate" actions
- Status change: chip color transitions with 300ms crossfade, haptic light
- Reorder: long-press 600ms lifts card 8px with shadow, drag reorders with spring
- Total payout: count-up animation on each drop completion

**Navigation**
- Current drop → Screen 19 (Pickup Photo Inspection + Pickup OTP)

---

### Screen 19 — Pickup Photo Inspection + 4-Digit Pickup OTP Keypad (Captain Mode)

**Purpose:** Verify package condition at pickup and complete Dual-OTP Handshake first half.

**Mode:** Captain Stealth Dark.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Pickup Verification" + back chevron |
| Photo instruction | "Capture package condition before loading." — `bodyMedium`, 14sp, `#B0B3C2` |
| Camera preview | 1:1 centered, face-detection-style corner brackets `#FFC800` |
| Shutter | 68px circle, `#FFC800` fill, Jet Black camera icon |
| Photo thumbnail | 80×80 radius 12, border `#FFC800`, appears after capture |
| OTP card | Surface `#181818`, border `#FFC800`, radius 18, heading "Enter 4-Digit Pickup OTP" |
| OTP boxes | 4 boxes, `JetBrains Mono`, `w800`, 28sp, fill `#121215`, border `#FFC800`, text `#FAFAFA` |
| Keypad | 3×4 grid numeric + backspace, keys surface `#25252B`, text `#FAFAFA` |
| Resend OTP | Text link, `#FFC800`, countdown "Resend in 0:59" |
| CTA | "Confirm Pickup" — `#FFC800` fill, Jet Black, disabled until OTP complete |

**Typography**
- OTP digits: `JetBrains Mono`, `w800`, 28sp
- Keypad numbers: `JetBrains Mono`, `w700`, 20sp
- Card heading: `headlineMedium`, 20sp, `w700`, `#FAFAFA`

**Micro-interactions**
- OTP auto-advance: each digit moves focus to next box
- Keypad press: scale 0.92, haptic light
- OTP complete: CTA glows `#FFC800` 0.25 alpha pulse
- Mismatch: boxes shake `±4px` x3, border flashes `#EF4444` 300ms
- Photo capture: flash 120ms, thumbnail slides up

**Navigation**
- Confirm Pickup → Screen 20 (Proof-of-Delivery Photo + Delivery OTP) OR en-route to next drop

---

### Screen 20 — Proof-of-Delivery Photo + 4-Digit Delivery OTP Keypad (Captain Mode)

**Purpose:** Capture delivery proof and complete Dual-OTP Handshake second half; trigger payout.

**Mode:** Captain Stealth Dark.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Delivery Confirmation" + back chevron |
| Photo instruction | "Capture package at drop-off location." — `bodyMedium`, 14sp, `#B0B3C2` |
| Camera preview | 1:1 centered, corner brackets `#FFC800` |
| Shutter | 68px circle, `#FFC800` fill |
| OTP card | Surface `#181818`, border `#FFC800`, heading "Enter 4-Digit Delivery OTP" |
| OTP boxes | 4 boxes, `JetBrains Mono`, `w800`, 28sp, `#121215` fill, `#FFC800` border |
| Keypad | 3×4 numeric grid, `#25252B` keys |
| Payout preview | "Trip earns: PKR 180" — `currencyPkrStyle`, `#22C55E` |
| CTA | "Complete Delivery" — `#FFC800` fill, Jet Black |
| Success toast | Surface `#0F291A`, border `#22C55E`, "Delivered + PKR 180" — green check |

**Typography**
- Same as Screen 19 OTP/keypad specs

**Micro-interactions**
- OTP match: card border `#22C55E`, checkmark, haptic success
- CTA press: spinner 600ms, then success toast slides up from bottom
- Payout preview: count-up animation on delivery completion
- Success toast: auto-dismiss 3000ms, swipe-to-dismiss
- Photo: flash, thumbnail, optional retake

**Navigation**
- Complete → Screen 18 (trip updates) → when all drops done → Screen 22 (Trip History) with earnings

---

## Section 5 — Shared Utility (Screens 21–23)

### Screen 21 — FAHH Unified Wallet (Shared)

**Purpose:** Single wallet — Captains spend earnings as Senders or withdraw; Senders top-up and track COD float.

**Mode:** Adapts to current active mode (Consumer light / Captain dark).

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "FAHH Wallet" + back chevron |
| Balance card | Surface elevated, radius 24, "PKR 4,850.00" — `currencyPkrStyle`, `w800`, 32sp |
| Balance gradient | Consumer: `#FFF7D6` → `#FFFFFF`; Captain: `#181818` → `#222226` |
| Action pills (row) | [Add Money] [Send Money] [Withdraw] [View Statement] |
| Withdraw section | Destinations: [JazzCash] [EasyPaisa] [Bank Transfer] — icon + label chips |
| COD Float Limit meter | Horizontal track, segments: Healthy (green) / Warning (amber) / Critical (red), current fill `#FFC800` or `#22C55E` |
| COD text | "COD Float Available: PKR 1,200" — `labelLarge`, 14sp |
| Transaction list | Recent: type icon, merchant/captain name, amount `currencyPkrStyle`, date `caption` |
| Empty state | Illustration + "No transactions yet" |

**Typography**
- Balance: `JetBrains Mono`, `w800`, 32sp
- Amount: `JetBrains Mono`, `w800`, 16sp, tabular figures
- Section headers: `labelLarge`, 14sp, `w700`

**Micro-interactions**
- COD meter: fill animates to value on screen enter, color shifts green→amber→red at thresholds
- Withdraw destination tap: chip border glows `#FFC800` / `#FFC501`, bottom sheet opens for amount
- Transaction pull-to-refresh: Golden Yellow refresh indicator
- Balance tap: toggles masked/hidden (PKR ••••)

**Navigation**
- Withdraw → amount entry bottom sheet → confirmation → Screen 22
- Add Money → payment method bottom sheet

---

### Screen 22 — Order & Trip History (Shared)

**Purpose:** Chronological list of all Sender orders and Captain trips.

**Mode:** Adaptive to active mode.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "History" + filter icon |
| Filter tabs | [All] [Deliveries] [Pickups] [Earnings] — active fill `#FFC501`/`#FFC800` |
| History item | Surface card, radius 14, left avatar/icon, center details, right amount + status |
| Item type icon | Food / Parcel / Trip — 32×32, colored by category |
| Title | "Biryani — Karachi" / "Trip: Gulberg → DHA" — `bodyMedium`, 14sp, `w700` |
| Subtitle | Date/time + "Delivered" / "Completed" — `caption`, 12sp |
| Amount | Right-aligned `currencyPkrStyle`, `#22C55E` for earnings, Jet Black for spend |
| Status chip | Pending/Completed/Cancelled — colored border + text |
| Empty state | Illustration, "No history yet", CTA "Start your first fahh" |
| Pull-to-refresh | Golden Yellow indicator |

**Typography**
- Title: `Plus Jakarta Sans`, `w700`, 14sp
- Amount: `JetBrains Mono`, `w700`, 14sp
- Subtitle: `caption`, 12sp, `#6B7080`/`#8A8FA3`

**Micro-interactions**
- Item swipe-left: reveal "Reorder" / "Rate Captain" / "Share Receipt" actions
- Item tap: detail bottom sheet slide-up 280ms
- Filter tab switch: slide animation 180ms, haptic selection
- List scroll: Golden Yellow overscroll glow on Android

**Navigation**
- Item tap → detail sheet → reorder option → Screen 04/05

---

### Screen 23 — Safety Center (Shared)

**Purpose:** SOS emergency, live trip share, and safety resources for both Senders and Captains.

**Mode:** Adaptive to active mode.

**UI Components**
| Component | Spec |
|-----------|------|
| Header | "Safety Center" + back chevron |
| SOS button | Full-width, 64px height, `#EF4444` fill, white text, SOS icon, "EMERGENCY SOS" `w800`, 16sp |
| SOS confirmation | Hold-for-1s ring animation, haptic heavy on trigger |
| Live Trip Share | Card: "Share live trip with emergency contact", toggle switch active `#FFC501`/`#FFC800`, contact picker chip |
| Emergency contacts | List: avatar, name, phone, "Set as primary" radio |
| Safety tips | Horizontal cards: [Verify OTP before handoff] [Check photo proof] [Share trip with family] |
| Support | "Chat with FAHH Safety" — outline button, "Call FAHH Safety" — outlined |
| Divider | `#ECEAE2` / `#232329` |

**Typography**
- SOS: `Plus Jakarta Sans`, `w800`, 16sp, white
- Card titles: `labelLarge`, 14sp, `w700`
- Tips: `bodyMedium`, 14sp

**Micro-interactions**
- SOS hold: ring animates around button 1000ms, on release → emergency flow (dial + share location)
- SOS trigger: haptic heavy impact, screen flash `#EF4444` 0.1 alpha, notification to emergency contacts
- Trip share toggle: spring animation, generates deep link, "Link copied" toast
- Contact selection: radio fill `#FFC501`/`#FFC800`, checkmark

**Navigation**
- SOS → emergency flow (native dialer + location SMS)
- Support chat → WebView / chat screen

---

## Developer Integration

1. **Theme source.** Import `design_system/fahh_theme.dart` (or move it to `mobile_app/lib/theme/` once the app shell exists). It has no third-party dependencies beyond Flutter.
2. **Mode switching.** Keep the active `FahhAppMode` in app state and rebuild the root:

   ```dart
   MaterialApp(
     theme: FahhTheme.byMode(mode),
     themeAnimationDuration: FahhMotion.modeSwitch,
     themeAnimationCurve: FahhMotion.modeSwitchCurve,
     home: const MapHomeScreen(),
   )
   ```

3. **Mode-aware widgets.** Inside any screen:

   ```dart
   final tokens = context.fahhTokens;      // pins, OTP, detour, payout
   final isCaptain = context.isFahhCaptainMode;
   ```

4. **Brand widgets.**

   ```dart
   const FahhSplashBrand(onFinished: goToLogin);
   FahhBrandingConfig.buildAppBarBrandBadge(isCaptainMode: isCaptain);
   ```

5. **Native generation.** After adding `android/` and `ios/` platform folders:
   `dart run flutter_native_splash:create` and `dart run flutter_launcher_icons`.

6. **Do not hard-code hex values in screens.** Use `FahhColors`, `colorScheme`, or `FahhAdaptiveTokens`. The only approved hard-coded color is the native splash `#FFC501` in `flutter_native_splash.yaml`.

---

## Component State Matrix

| Component | Default | Pressed / Active | Disabled | Error / Edge |
|-----------|---------|------------------|----------|--------------|
| Primary CTA | Yellow fill, ink label, 54dp | Scale 0.97, `#E0AE00` fill, light haptic | Warm grey fill, muted label, no elevation | Loading spinner replaces label; keep width fixed |
| Quick-launch card | 18dp radius, 1dp border, icon + title + subtitle | Scale 0.96, 12% yellow ripple | N/A (always actionable) | Unavailable city shows "Coming soon" badge, 60% opacity |
| `[ Sender ⇄ Captain ]` pill | Track `#EFECE2`, ink labels, 40dp | Thumb slides 260ms; haptic selection | Captain side shows lock icon while KYC pending | Pending tap opens Screen 15, never a dead end |
| OTP input | 4 boxes, 52dp, mono digits | Active box 2dp yellow border, auto-advance | Confirm dimmed until 4 digits | Wrong code: ±4dp shake ×3 + `#EF4444` border flash |
| Detour pill | `#2A2100` fill, yellow border/text | Slides up on recalculation | Hidden when detour > max slider value | Zero detour shows `Direct route` |
| Photo proof card | 80dp thumb, 12dp radius | Tap opens full-screen viewer | Placeholder dashed frame + camera icon | Blurred/missing photo shows retake prompt |
| COD float meter | 8dp segmented track | Color shifts healthy → warning → critical | Withdraw disabled when float locked | Critical adds red label + "Settle COD" action |
| SOS button | `#EF4444`, 64dp, hold ring | 1000ms hold fills ring; heavy haptic | Disabled offline with helper text | On trigger: dialer + live-location SMS + contact alert |

---

## Implementation Checklist

- [x] `./fahh.jpeg` copied to `mobile_app/assets/fahh.jpeg` (SHA-256 `a4eb7506…aae259`, verified identical)
- [x] `pubspec.yaml` declares `assets/fahh.jpeg`, `assets/branding/`, fonts, and font licenses
- [x] `design_system/theme_tokens.json` authored with exact `#FFC501` / `#131625` / `#111111`
- [x] `design_system/fahh_theme.dart` exports `FahhTheme.consumerLight`, `FahhTheme.captainDark`, `FahhBrandingConfig`, `FahhSplashBrand`
- [x] Bundled OFL fonts (Plus Jakarta Sans, Barlow Condensed, JetBrains Mono) with weight mappings
- [x] Transparent splash lockup, app-bar emblem, adaptive/monochrome/legacy launcher assets generated
- [x] `flutter_native_splash.yaml` + `flutter_launcher_icons.yaml` authored; packages added to dev dependencies
- [x] `flutter pub get` run in `mobile_app/`
- [x] `flutter analyze` clean on the design-system theme
- [ ] Run `dart run flutter_native_splash:create` and `dart run flutter_launcher_icons` once Android/iOS platform folders exist
- [x] All 23 screens wireframed above with components, typography, micro-interactions

---

**Design Authority:** Principal Product Designer & Design Systems Architect, FAHH  
**Source of Truth:** `./fahh.jpeg` (Golden/Amber Yellow `#FFC501`, Jet Black `#131625`/`#111111`)  
**Tagline:** "Don't cook, just fahh!"
