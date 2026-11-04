# Dealker · Repair Mobile — visual design system & developer handoff

**Deliverable:** 17 core visual views (including both 9A and 9B appointment branches), plus 11 additional full-height state/variant previews, 3 boards (components, states, tokens), and scroll-position views for long screens.

**Design level:** Android logical viewport 390 × 844. Every `screens/*.png` is rendered at 2× (780 × 1688), and every `screens_390x844/*.png` is an exact-size export.

**Important:** Visual concepts, not a tested Flutter implementation. The customer, devices, shops, prices, timing, addresses, proof photos, ratings, pickup code, and tracking references are illustrative, not live backend records. Never hardcode mockups into production. Use nullable API fields and hide UI content when fields are missing.

## Experience concept

One repair marketplace flow: **Request → Quotes → Book → Repair → Done.** The shop is **not** assigned by an admin; the customer creates one request, receives eligible offers, chooses a shop, then selects either a store appointment or pickup/delivery. The UI does not expose live location, moving courier icons, in-app chat, or EMI.

### Journey screens

| File prefix | Screen | Leading user question | Primary action |
|---|---|---|---|
| `01-home` | Repair Mobile | How does repair work? | Repair my phone |
| `02-device` | Device selection | Which phone? | Next — describe problem |
| `03-problems` | Problems and photos | What is wrong? | Next — where are you? |
| `04-location-publish` | Address and privacy | Who will see my request? | Publish request |
| `05-request-live` | Waiting/receiving offers | Have shops responded? | Compare quotes |
| `06-compare-quotes` | Quote comparison | Which shop fits me? | Choose shop on each quote |
| `07-shop-details` | Shop and quote | What does this price include? | Choose this shop |
| `08-appointment-type` | Fulfilment choice | Visit or pickup? | Continue |
| `09a-store-booking` | Visit appointment | When should I go? | Confirm appointment |
| `09b-online-pickup` | Pickup and return | When/where is pickup? | Confirm pickup |
| `10-booking-confirmed` | Pickup confirmation | What should I do next? | Track repair |
| `11-track-online` | Pickup repair status | Where is my repair in the process? | Contextual / no extra CTA |
| `12-track-store` | Shop visit tracking | Is it ready to collect? | Directions/call if available |
| `13-revised-price` | Inspection price revision | What changed? | Accept new price |
| `14-repair-complete` | Completion / warranty / rate | What did I pay and what is covered? | Submit review |
| `15-my-repairs` | Repair history | Which request needs attention? | Track / compare / rate |
| `16-no-shops-state` | No shops in area | What do I do now? | Try another address |

### Extra views and boards

- `08-pickup-selected`, `10-store-confirmed`, `06-filter-sheet` — fulfilment, booking and filtering variants.
- `01-home-first-time`, `01-home-quotes`, `05-no-quotes`, `16-offline`, `16-error`, `16-guest-login`, `16-no-replies`, `16-location-off` — more conditions.
- `boards/states-board.png` — cancellation, rescheduling, no shops, no replies, skeleton, offline/load errors, guest/permissions, upload failure, expired quote, unavailable slots, price approval.
- `boards/components-board.png` — progress stepper, status chips, quote anatomy, buttons, slot chips, timeline row, trust/privacy, ratings, pricing, upload tile, icons.
- `boards/spec-board.png` — color tokens, sizing, type scale and behavioral rules.
- `boards/journey-contact-sheet.jpg` — overview. All core screens remain separate files.

## Tokens

| Name | Value | Where |
|---|---|---|
| Brand header | `#FFE04A` | Status + app bar only |
| Primary | `#4F3FE0` | Primary action, selected, active step |
| Main text | `#0B1033` | Headings, prices |
| Secondary | `#6B7390` | Subtitles |
| Muted | `#8A93AB` | Inactive, captions |
| Divider / card stroke | `#E6E9F2` | Hairlines |
| Indigo tint | `#F0EFFF` | Informational chips |
| Success | `#15803D` | Completed, verified states |
| Success surface | `#DDF5E4` | Low-emphasis positive states |
| Warning | `#8A5A00` | Price revision, pending action |
| Warning surface | `#FFF0C2` | Quiet warning cards |
| Danger | `#E5232E` | Destructive actions only |
| Danger surface | `#FDECEE` | Error and cancellation indications |
| Canvas | `#FFFFFF` | Main sheet and cards |

### Layout geometry (Flutter logical pixels)

- Viewport: `390 × 844`, responsive for 360–430 logical px.
- Yellow status/app bar stack: `95` logical px, white sheet starts directly below with **24 px top radius**.
- Stepper: `58` px high, five labels. Current step indigo with halo, done indigo with check, future neutral.
- Gutter: `16`; card-to-card gap `12`; section gap around `20–24`.
- Card: white, **16 px** radius, **1 px** hairline border, minimal 5% black shadow.
- CTA: **52 px** height, **14 px** radius, indigo fill and white bold label; sticky at bottom of long forms. Secondary outline 43–44 px.
- Pills: full-round, approx 23–28 px height. Filter chips around 31 px.
- Minimum touch area: **44 × 44** logical px; target at least 48 × 48 for older users when feasible.
- Status dot: 6 px. Timeline dots: 20 px. Icons: 18–24 px, stroke 1.75.
- Flat content layout with large click targets. No gratuitous illustration or emoji.

### Typography

- Production: **Plus Jakarta Sans** for titles, numbers and buttons; **DM Sans** for body.
- Mockup screenshots were rendered with local **Inter** as a visual fallback. No font files are distributed.
- Page / app title: 20 px, extra/semibold.
- Section heading: 16 px bold.
- Body: 14 px regular, line-height around 19–20 px.
- Label: 12 px, medium/semibold. Avoid font sizes below 12 for essential information.
- Prices: 18–21 px bold, tabular figures and Indian digit grouping such as `₹10,499`.
- Scale gracefully up to 130%: rows grow in height, no clipping. Truncate only genuinely secondary labels.

## Backend integration: what the current documentation supports

Reference: `Shotlin/dealker-backend/docs/REPAIRS.md` (GitHub `main`, reviewed October 2026).

- `GET /api/v1/repairs/config` — channels, device types/issues and policy settings.
- `GET /api/v1/repairs/catalogue/brands` and `/catalogue/models?brand=...` — brand and model selectors.
- `GET /api/v1/repairs/devices/recent` — recent devices, conditional UI.
- `POST /api/v1/repairs` — request + multiple `problemCategories[]`, photos/media, address/location; guest login gate as needed.
- `GET /api/v1/repairs/:id/offers?sort=best|lowest_price|nearest|highest_rating` — offers list and supported sorts. **`fastest` is NOT documented**; hide this filter until supported.
- `POST /api/v1/repairs/:id/offers/:offerId/select` — selected quote, fulfilment (`PICKUP_DELIVERY` or `SHOP_VISIT`), address/slot/appointment fields.
- `GET /api/v1/repairs/:id/tracking` — done/current/time milestones without live courier tracking.
- `POST /api/v1/repairs/:id/approve-estimate` / `reject-estimate` — revised price decision.
- `POST /api/v1/repairs/:id/rate` and `/reopen` — rating and warranty workflow where eligible.
- Shop-side: service centre receives/inspects phone, confirms price, starts repair, logs progress, sends to quality check, marks ready/delivered and records payments.
- The server computes totals including GST. **Display server-calculated amounts as received; never calculate final totals client-side.**

### Integration blockers and honest fallbacks

1. **All shops / farther-away quotes:** only vendors inside configured `searchRadiusKm` or serving the pincode can quote. Do not display unavailable faraway offers as if real. If widening radius is unsupported, hide the action.
2. **Slot picker:** backend stores `appointmentAt` and optional pickup slot, but shop hours, closed dates and slot capacity are not established in the read documentation. Display a free choice plus shop confirmation rather than asserting guaranteed availability until a slot inventory source is ready.
3. **Pickup return choice:** `PICKUP_DELIVERY` supports delivery status, but `Deliver to Home` vs `Collect from shop` preference needs a verified field and fulfillment behavior. Show only if implemented.
4. **Pickup handover code:** 4-digit code in the sample confirmation is **illustrative**. Hide until there is an issuance/validation flow. Never show a random code in production.
5. **Courier partner + tracking ref:** display only if real payload contains name/link; no live map. Courier detail is optional.
6. **Quote validity, photo notes, device-part quality, average market price, shop hours, below-average badges, verified badges and warranty display:** only if corresponding fields are authoritative.
7. **Push notifications:** use client-visible active status and refresh first. New-quote push requires verified implementation.
8. **Payments:** shop records repair payments; there is no customer online-pay CTA in the visual pack. Payment summary must reflect authoritative records.
9. **No in-app vendor chat.** Customer may **Call shop** after choosing one. General Help/Support remains a top-level link.

## Usability and trust QA before shipping Flutter UI

- First-visit comprehension: identify repair CTA, compare prices, choose fulfilment in one glance.
- Price and warranty are visually comparable in the same position on every quote card.
- Do not show unverified seller status or fake rating counts. Empty values are omitted rather than rendered as zero.
- For a revision, clearly distinguish old quote, revised amount, changed component and reason. Display decline consequences/diagnostic fees only from policy.
- Before publish, privacy note tells customer exactly what gets disclosed before/after selecting a shop.
- Cancellation requires confirmation and actual allowed states; once handed over, the cancel action must disappear.
- Loading: skeletons sized like real content; Retry when failed; no infinite spinner-only screens.
- Keyboard/form: focus state, field validation, per-photo upload error with Retry, no massive nested forms.
- Journey screen action hierarchy: one filled CTA per decision area; quiet secondary action.
- Large font, TalkBack text, contrast >=4.5:1 for text, semantic labels, screen readers announce status changes.

## What is NOT included

No Flutter widgets were edited; no API was changed; no analyzer/tests were executed; these are design mockups only. Dynamic countdowns, calendar capacity, backend status wiring, consent and device data remain product implementation tasks.
