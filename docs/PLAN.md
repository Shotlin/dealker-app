# Dealker App — Build Plan

Customer mobile app (Flutter) for the Dealker multi-vendor marketplace (B2C first, B2B account mode later).
Forked from the Bakaloo quick-commerce grocery app (`Bakaloo-Enterprise/bakaloo-flutter-app`, history dropped). The backend (`../dealker-backend`) and admin dashboard (`../dealker-dashboard`) already exist; **this app consumes the real API, no mock data.**

## Why this is not "just re-skin the grocery app"
Grocery quick-commerce = one dark-store, instant delivery, fixed catalogue, groceries-only UX (slots, riders, spin wheel…).
Dealker = many vendors, one product has many seller listings with different price/condition/distance, mobiles & electronics (IMEI, QC, warranty, used/new), plus *services* around the product: **returns with QC & price revision, repairs, sell-your-phone, exchange, auctions**, and wallet/loyalty. So:
- Keep the *infrastructure* (Dio/refresh interceptor, Riverpod, go_router, auth/OTP, address, cart, orders, wallet, socket, theme-from-backend home engine).
- Replace/strip grocery-only features; rebuild the UI against `docs/design/`.

## Open decisions (ask the user once, record answers in PROGRESS.md)
1. **Brand assets** — Dealker logo / app icon / splash artwork. Until supplied, assets keep Bakaloo's artwork under Dealker file names (placeholders — must be replaced; they are still Bakaloo's trademark art).
2. **Firebase** — current `google-services.json` / `GoogleService-Info.plist` / `firebase_options.dart` still hold Bakaloo's Firebase keys with `dealker` text substituted → push/Crashlytics/Analytics will not work for `com.dealker.app`. Needs a Dealker Firebase project (or disable Firebase for dev).
3. **Display name** — images show "DMobile Shop" / "DM Wallet" in copy; app is named "Dealker". Confirm.
4. **Two primaries** — home (yellow/pink/navy) vs flows (indigo). Keep as drawn unless told otherwise.
5. Typo "Accerious" in the home design.
6. Package id `com.dealker.app`, Dart package `dealker_app` — change only if the user wants.

## MVP = Home + the minimum to make it real
Goal of the MVP: the **Home screen is pixel-faithful to `01-home.jpg`, fully driven by the live Dealker API**, with working navigation shell, auth, location/address, and cart pill. Everything else is stubbed behind the correct routes.

### Phase 0 — Foundation (must be green before any UI work)
- [x] (done in setup session — baseline 0 errors / 0 warnings / 121 infos) `flutter pub get`, run `build_runner` (generated `*.g.dart/*.freezed.dart` are git-ignored → run `flutter pub run build_runner build --delete-conflicting-outputs`), `flutter analyze` → record baseline error count in PROGRESS.md; get to **0 errors**.
- [ ] `.env` (git-ignored, copy of `.env.example`): `BASE_URL=http://localhost:4500/api/v1` (Android emulator: `10.0.2.2`; the code already normalises localhost). Verify with a real call.
- [ ] Remove certificate pinning / jailbreak / screenshot-prevention for debug builds if they block local HTTP (keep for release).
- [ ] Strip grocery-only features and their routes/providers/assets: `scratch_card`, `spin_wheel`, `cafe`, `off_zone`, `super_mall`, `tutorials`, `purchase_limits`, rider tracking (`rider_location_provider`, map screens), delivery-slot/schedule sheets, first-time-offer teaser, `nav_button` webview, Ola maps (backend removed it), birthday banner. Keep a list in PROGRESS.md of what was removed and why (mirrors backend/dashboard strip in `../PROGRESS.md`).
- [ ] Reconcile API paths with the Dealker backend (`api_constants.dart` vs `../dealker-backend/API_REFERENCE.md`): removed backend modules (riders, ASAP, store-status, app-version, tutorials…) → delete the client calls.
- [ ] App identity: name, launcher label, logos (see open decision 1).

### Phase 1 — Home (MVP core)
Build in this order, each step verified against `01-home.jpg` on the simulator:
1. Design tokens (`app_colors.dart`, `app_text_styles.dart`), canvas gradient.
2. Header: ETA + address + profile.
3. Category quick-tile row (API: `/categories`).
4. Search row: animated placeholder, `Mobile Sell` chip, promo-card strip.
5. Theme tab strip (API: `/theme/tabs`).
6. Hero banner carousel + dots (API: banners/theme `/theme/tabs/:key/home`).
7. ₹0 FEES strip (fee settings).
8. Deal mosaic (API: `/discovery/sections/:section`, theme sections).
9. Sticky navy milestone pill + pink cart pill (`/cart-milestones`, cart provider).
10. Bottom nav with `Repair Mobile etc.` pill.
11. Loading skeletons, empty, error and offline states for every block.
12. Below-the-fold: product rails from `/discovery/home` (design shows none — follow the section manifest from the backend; do not invent sections).

Acceptance: side-by-side screenshot ≈ reference at same width; every number/label comes from the API; pull-to-refresh; no overflow on small (360pt) and large (430pt) screens; `flutter analyze` clean for touched files; widget tests for the data → UI mapping.

### Phase 2 — Browse & buy
Categories + listing (filters/sort), **Similar Products** (`04-similar-products.jpg`), product detail (multi-seller listings, condition, warranty, IMEI/QC badge), search, wishlist, cart, checkout (address, coupon, wallet/points, COD/partial/online via Razorpay), order success.

### Phase 3 — After-sales
Orders list/detail/tracking, **Return flow** (`02-return-flow.jpg`, 12 screens), refund to wallet, reviews, invoices.
- Return flow: reason → photos/video → review → submit → tracking → chat → approval → automatic wallet refund (session 9) **+ pickup tracking (Shiprocket/Porter, status only), QC report + price update, return window + policy, courier tracking for orders (session 10) — all need the backend/dashboard deploy**; only the My Orders restyle (screen 1) is open.

### Phase 4 — Services
**Repair flow** (`03-repair-flow.jpg`), Sell phone (`/sell-requests`), Exchange (`/exchange-requests`), Auctions (`/auctions`).

### Phase 5 — Account & polish
Profile, wallet, loyalty/referrals, notifications, business (B2B) account mode, push, deep links, release builds, store assets.

## Tech rules inherited from the base app (keep)
Clean-ish architecture per feature (`data/domain/presentation`), Riverpod providers, go_router, Dio + retrofit-style datasources, `flutter_screenutil`, remote-theme/section-manifest home engine. Do not re-architect; extend.

## Verification tooling in this workspace
- iOS Simulator tool (`mcp__Claude_Code_iOS_Simulator__control`): attach → launch → screenshot → compare with `docs/design/*`.
- Backend runs in Docker on `:4500` (user's live dev stack — do **not** rebuild/restart it). Dashboard on `:4501` to create banners/themes/products for testing. See `../PROGRESS.md` runbook.
