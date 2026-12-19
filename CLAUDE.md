# Dealker App (Flutter customer app) — Project rules

Read this file, then `PROGRESS.md`, at the start of **every** session. `/dealker-app` does that for you.

## What this is
Customer mobile app for **Dealker**, an Indian multi-vendor marketplace (mobiles/electronics first; B2C now, B2B account mode later). Not a grocery/quick-commerce app — it was forked from one (Bakaloo) and is being converted.
Siblings in the workspace (`..`): `dealker-backend/` (Fastify + Postgres API, :4500), `dealker-dashboard/` (Next.js admin/vendor, :4501), `_reference/` (read-only upstream repos — never edit), `PROGRESS.md` (backend/dashboard history), `AUDIT.md`.

## Source-of-truth order
1. **Design images** in `docs/design/` (+ their description in `docs/DESIGN_SPEC.md`). The user wants *duplicate-accurate* UI.
2. The user's latest instruction.
3. `docs/PLAN.md` (phases, MVP, open decisions).
4. The real backend (`../dealker-backend/API_REFERENCE.md`, route files). Never invent endpoints or fields; read the route/service, then `curl` the **real API** (`https://api.dealker.agnixstudio.in`).

## Hard rules
- **Always test against the user's REAL API and REAL data** (`https://api.dealker.agnixstudio.in`, the app's `.env` `BASE_URL`). Never point the app at `localhost`/Docker/demo data to check a UI change, never test with made-up images or config, and never leave `.env` changed. The user's real uploaded banners, backgrounds and products ARE the test data. Reading from the real API is always fine; if a test would need to WRITE data to it (create/edit a section, banner, product), ask first instead of inventing test rows. Only use a local/scratch backend when the change genuinely needs a database write the user has not approved, and say so up front.
- **Visual verification is mandatory** for every UI change: run the app in the iOS Simulator, screenshot, then *view the reference image and the screenshot together* and list the differences (spacing, radius, colour, font weight, icon, copy). Fix, repeat. Do not claim "matches" without having looked at both in this session. If you can't run the simulator, say so — don't pretend.
- **Real data only.** No hard-coded products, prices, banners, ETA or fee text. If the API can't supply something the design shows, stop and record it as a gap in `PROGRESS.md` ("Backend gaps") and tell the user; don't fake it. Loading/empty/error states are required for every API-backed block.
- **Don't re-architect.** Keep feature-folder clean architecture (`data/domain/presentation`), Riverpod, go_router, Dio. Extend, don't rewrite.
- **Branding:** the product name shown to users is **Dealkr** (spelling changed 2026-11-11; user rule). Technical ids stay `com.dealker.app`, Dart package `dealker_app`, and (for dev/testing only) the legacy host `api.dealker.agnixstudio.in`; production hosts are in `../CANONICAL_IDENTITY.md`. Never write "Dealker" in user-visible text or generated images. Never reintroduce "Bakaloo". `grep -rIil bakaloo lib android ios assets pubspec.yaml` must stay empty (only these docs may mention the old name).
- **Don't touch the user's running Docker stack** (api :4500, dashboard :4501, postgres :5434, redis :6380): no rebuild/restart/drop. Use the scratch-DB recipe in the user's memory (`dealker-test-setup`) if a throwaway backend is needed.
- Don't edit `../_reference/`. Backend/dashboard changes are allowed only when the app genuinely needs them — keep them minimal, additive, tested, and logged in `PROGRESS.md` (and the root `../PROGRESS.md` if it's a backend feature).
- Secrets: never commit/print real keys. `.env` is git-ignored; `.env.example` is the template.
- **No EMI / No-Cost-EMI / instalment features or copy in our system.** Razorpay provides EMI at payment time, so the app, dashboard and backend never compute, store or display EMI (no "No Cost EMI from ₹X/month" line on the product page, no EMI settings). If a design image shows EMI, skip that element and say so; never log it as a backend gap. (User rule, 2026-10-10.)
- Money is INR, `₹` with Indian grouping; money math comes from the server (quote/checkout), never recomputed in the client.
- No git repo here (history was intentionally dropped). Do not `git init` unless asked.

## Commands
```bash
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs   # generated *.g.dart / *.freezed.dart are git-ignored — rerun after changing models
flutter analyze --no-pub            # baseline: 0 errors, 0 warnings (infos exist). Never leave new errors/warnings.
flutter test
flutter run -d <simulator-id> --dart-define-from-file=.env  # .env must exist (cp .env.example .env). Android emulator uses 10.0.2.2 instead of localhost
```
Use `dart run` → fails here; always `flutter pub run …`.

## Visual verification recipe
1. `mcp__Claude_Code_iOS_Simulator__control` action `attach` (before building), build (`flutter build ios --simulator --debug` or `flutter run`), `launch`, `screenshot`.
2. `Read` the matching `docs/design/*.jpg` and the screenshot. Scale rule: `pt = designPx / designWidth * deviceWidth`.
3. Write the diff list in your reply, fix, re-shoot. Also check a small (SE / 360pt) and a large device for overflow.
4. Backend data for testing: create banners/themes/products via the dashboard or API; don't paste fake data into the app.

## Keeping the docs alive (this is how the next session knows where we are)
After **every** meaningful chunk of work, before finishing the turn:
1. Update `PROGRESS.md`: tick/untick the checklist, add a dated "Session log" entry (what changed, files, how verified, what's left), update "Next up", "Decisions", "Backend gaps", "Known issues".
2. If the user gave a new requirement/rule, add it under **Requirements & rules** in `PROGRESS.md` (verbatim intent, dated) — and to this file if it's a standing rule.
3. If the plan changed, update `docs/PLAN.md`. If the design understanding changed, update `docs/DESIGN_SPEC.md`.
Keep entries short and factual; "verified" means you ran it and looked.

## Conventions
- Match surrounding code style; comments only for non-obvious *why*.
- New screens: route in `lib/routing/`, feature under `lib/features/<name>/`, reusable widgets in `lib/shared/widgets/`.
- Design tokens live in `lib/core/theme/` — no magic hex values in widgets.
- Tests: widget/unit tests for data→UI mapping and providers; don't mock the network for the "does it work" check — hit the real API.

## Canonical identity — HARD RULE (added 2026-12-01 after a Play Console rejection)
- The single source of truth for domains, emails, phone numbers, package ids and the signing fingerprint is `../CANONICAL_IDENTITY.md`. **`dealker.in` does not exist** (no DNS); the public website is `https://dealkr.com`, the production API is `https://api.dealkr.com`, support is `support@dealkr.com` / `+91 70117 49005`. (Older notes in this repo that say `dealker.in` are WRONG.)
- Never write a domain, email, phone or legal detail from memory, a plan, or another doc. Read `CANONICAL_IDENTITY.md`, and VERIFY anything public with `dig +short <host>` and `curl -I` before it goes into code, a store form, a policy page or a build.
- Never hand the owner an APK/AAB, website change or store text until `../scripts/check-identity.sh [app-release.apk]` passes (source scan + live URL + binary checks). If it fails, fix it or say exactly why it cannot pass.
- Placeholders like `[TO BE PROVIDED BY OWNER]` must never reach a published page or build; ask the owner for the real value instead of leaving or inventing one.
- Every change to a store field (privacy URL, delete-account URL, contact email/phone/website) must be mirrored in `CANONICAL_IDENTITY.md` and re-checked in Play Console.

- **DOMAIN RULE (owner, 2026-12-05):** only `.com` is owned. Use `https://dealkr.com`, `https://api.dealkr.com`, `support@dealkr.com`. Never write `dealkr.in` or `dealker.in` in code, config, store text or a build.
