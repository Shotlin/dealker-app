# Prompt pack — Dealker "Repair Mobile" (customer app), the corrected flow

How to use: for **every screen below**, paste the **STYLE BLOCK** first, then that screen's prompt. Generate each screen on its own (390 × 844 px, Android phone frame, no device mock-up shadow). Keep the same sample customer / device / vendors across all screens so the set looks like one journey. Sample data below is only for the picture — the real app will fill every field from the server.

---

## 0. The flow (what we are designing)

Old (wrong) idea: admin assigns one service centre. **New (right) idea: a repair marketplace.**

```
Repair Mobile (home)
  → 1 Create request  (device → problems + photos → my location → PUBLISH)
  → 2 Request is live (nearby shops are notified, quotes arrive one by one)
  → 3 Compare quotes  (every shop, CLOSEST first, then farther shops; sort / filter)
  → 4 Choose a shop   (shop profile, price breakup, time, warranty, reviews)
  → 5 Book appointment — TWO TYPES
        A) STORE APPOINTMENT  — I go to the shop at a date & time I pick
        B) ONLINE APPOINTMENT — pickup & delivery: a courier collects my phone
           from my home, takes it to the shop; after repair it is delivered back
           to me, or I collect it from the shop (my choice)
  → 6 Shop receives & accepts the phone → inspection → price confirmed
        (if the shop finds extra damage it sends a REVISED price: I accept or decline)
  → 7 Repair in progress → quality check → ready
  → 8 Delivered back (or collected) → pay → warranty → rate the shop
```

Rules that apply to every screen:
- Status tracking only. **No live map, no rider location, no chat.** (After a shop is chosen the customer can **Call shop**.)
- **No EMI / instalments.** No "30-minute" promises. No invented numbers — if a value is unknown, the row is hidden.
- Before a shop is chosen it only sees first name, area, distance, device, problems and photos. Phone and full address are shared after the customer chooses (show this privacy note once, in the publish screen and in the quotes list).
- Prices are INR with Indian grouping (₹10,499). Totals come from the server; the app never calculates GST.

---

## STYLE BLOCK (paste before every screen prompt)

> Design a screen for **Dealker**, an Indian mobiles & electronics marketplace app. Section: **Repair Mobile**. Android, 390 × 844 px, portrait. Quality bar: **Flipkart + Urban Company + Zomato** — calm, trustworthy, dense but never cluttered, every screen has ONE obvious primary action.
>
> **Canvas & chrome.** Top app area is a **bright yellow** `#FFE04A` band (status bar + app bar: back arrow · title · small help/“Support” pill on the right). Content sits on a **white sheet** with a 24 px rounded top edge that overlaps the yellow band by ~16 px. Below the app bar, for the journey screens, a 5-dot **stepper**: Request · Quotes · Book · Repair · Done (current step filled indigo, finished steps indigo with a tick, upcoming grey).
> **Colour.** Primary indigo `#4F3FE0` (buttons, links, selected states, active step). Success green `#15803D` on `#DDF5E4`. Warning amber `#8A5A00` on `#FFF0C2`. Danger red `#E5232E` on `#FDECEE`. Text `#0B1033`, secondary `#6B7390`, muted `#8A93AB`. Cards white with 1 px `#E6E9F2` border, 16 px radius, very soft shadow (blur 12, 5 % black). Soft indigo tint `#F0EFFF` for info bands.
> **Type.** Plus Jakarta Sans (titles, prices, buttons — bold/extra-bold) and DM Sans (body). Title 20, section heading 16 bold, body 14, caption 12. Tabular numbers. 16 px side gutter, 12 px between cards, touch targets ≥ 44 px, primary button 52 px high, 14 px radius, full width, pinned to the bottom in a white bar with a top shadow when the screen scrolls.
> **Icons.** Phosphor outline icons, 1.75 px stroke. Photos are real-looking product/shop photography, not illustrations, except empty-state art (soft indigo + yellow flat illustration).
> **Language.** English, short sentences, no jargon. Sample customer: **Rahul Sharma, Kolkata 700091**. Sample device: **Apple iPhone 15 Pro, 128 GB, Natural Titanium**. Sample problem: **Cracked screen + battery drains fast**.
> **Do not draw** a map with a moving rider, a chat window, EMI, or any promo copy that promises a delivery time in minutes.

---

## SCREEN 1 — Repair Mobile (first page)

Purpose: explain the service in 5 seconds, start a request, resume an active repair.

Layout, top to bottom:
1. Yellow app bar: back arrow · "Repair Mobile" · "Support" pill.
2. **Hero card** (white, over the yellow edge): headline "Get your phone repaired by trusted shops near you", sub "Post once. Compare quotes. Book in minutes." Right: photo of a technician repairing a phone. Big indigo button **"Repair my phone"** with a wrench icon; under it a small grey line "Free to post · No obligation".
3. **Active repair card** (only if one exists): thumbnail of the phone, "iPhone 15 Pro · **In repair**", a mini progress bar (4 of 8 steps), shop name, button **"Track repair"**. A second variant (not shown at the same time): "**3 quotes received** — compare now" with a green dot.
4. **How it works** — 4 horizontal steps with numbered icons: ① Post your problem ② Nearby shops send quotes ③ Pick the best shop & book ④ Get your phone back, with warranty.
5. **What needs fixing?** — 2 × 4 grid of tappable issue tiles with icons: Screen · Battery · Charging port · Water damage · Camera · Speaker/Mic · Software · Other. (Tapping one starts the request with that issue pre-selected.)
6. **Why Dealker Repair** — 3 compact trust cards: "Verified shops", "Upfront quotes", "Repair warranty" (use "up to 3 months" only as sample text).
7. **Nearby shops preview** — horizontal cards: shop photo, name ✔ verified, ★ 4.8 (1.2k), "1.2 km", chips for 2 services. Header "Shops near you" + "See all".
8. **Past repairs** link row: "My repairs" with a count badge → list.
9. Bottom nav is the normal app nav with the **Repair Mobile** yellow pill active.

States to show: first-time (no active repair, no history), with an active repair, with quotes waiting, location permission off (amber strip "Turn on location to find shops near you · Enable"), loading skeleton, offline.

---

## SCREEN 2 — New request, step 1 of 3: Device

Stepper line: "Step 1 of 3 · Your device" with a thin 3-segment progress bar.
- Title "Which phone needs repair?" and a search field "Search brand or model".
- **Recent devices** (only if the customer has some): 2 chips with phone thumbnails ("iPhone 15 Pro").
- **Brand grid**: 4 × 3 logo tiles (Apple, Samsung, OnePlus, Xiaomi, Redmi, Realme, Vivo, Oppo, Nokia, Motorola, Google, Other). Selected tile gets an indigo border + tick.
- After brand: **Model list** (searchable, grouped by series, each row with small phone image) and **storage / colour** chips.
- Optional fields (collapsed "Add more details"): IMEI / serial (with helper "Dial *#06# to see it"), "Is it under warranty?" Yes / No / Not sure, "Accessories you'll hand over" chips (Charger, Box, Cover, SIM tray).
- Sticky bottom: **"Next — describe the problem"** (disabled until a model is chosen).
- Variants to show: brand picked, model sheet open, IMEI helper, "Add another device" link (max shown from server config; B2C allows up to 3).

---

## SCREEN 3 — New request, step 2 of 3: Problems & photos

- Title "What's wrong?" · sub "Pick all that apply".
- **Issue chips** (multi-select, big, with icons): Cracked / broken screen · Touch not working · Battery drains / swelling · Won't charge · Water damage · Camera · Speaker / mic · Network / SIM · Software / hang · Other.
- **Describe it** (optional text area, 300 chars, counter) with example placeholder "e.g. Screen cracked after a fall, touch works at the top only".
- **Add photos & video** (important): a dashed upload box "Add up to 6 photos + 1 video — clear photos get better quotes". After upload: thumbnails with ✕, one marked "Cover". Tips row: "Show the damage · Show the back · Show the screen on".
- A small amber note: "Back up your data. Shops may need to reset the phone."
- Sticky bottom: **"Next — where are you?"**
- Variants: two issues selected + 3 photos uploaded; photo uploading (progress ring); upload failed (red retry).

---

## SCREEN 4 — New request, step 3 of 3: Location & publish

- Title "Where should shops find you?"
- **Address card**: pin icon · "Home — 12 Park Street, Kolkata 700091" · "Change". Below, a small static map thumbnail with the pin (no live tracking). Option "Use my current location".
- **Review card** (compact): device thumbnail + name, issue chips, photo strip, "Edit" links per row.
- **How you want to be served** is NOT chosen here (it comes after you pick a shop) — show a light info band: "You'll choose store visit or pickup & delivery after you pick a shop."
- **Privacy band** (green, shield): "Shops see only your first name, area and photos. Your phone number and full address are shared only with the shop you choose."
- Terms line: "By posting you agree to the Repair Terms".
- Sticky bottom: big **"Publish request"** with a megaphone icon; under it "Nearby shops will be notified".
- Variants: no address saved (empty state with "Add address"); outside service area (amber: "No repair shops serve this area yet" + "Try another address"); publishing (button spinner).

---

## SCREEN 5 — Request is live (waiting for quotes)

Stepper at step "Quotes".
- Success header: animated check, "Request published!" sub "We've told **12 shops** near you."
- **Live status card**: "Quotes received **3**" big number, small line "Shops have 24 h to quote · closes in **23:41:08**" (countdown), a progress bar of the window.
- **Quotes preview list** (compact rows as they arrive): shop avatar, name, "1.2 km", price "₹10,499", "NEW" tag on the latest. Row tap → compare screen.
- Primary button **"Compare all quotes (3)"** (disabled with grey text "Waiting for the first quote…" while there are none).
- Secondary: "Edit request" (only before any quote), text button red **"Cancel request"**.
- Tip card: "Quotes come in within a few hours. We'll notify you for every new quote."
- Variants: 0 quotes (friendly waiting illustration + animated dots), 3 quotes, quotes closed ("Window closed — pick a shop"), no shop in range (amber "No shops responded — we widened the search" with "Search wider").

---

## SCREEN 6 — Compare quotes (the most important screen)

Stepper "Quotes". App bar "Compare quotes (8)".
- Selected-device strip (thumbnail, "iPhone 15 Pro · Screen, Battery") — tap to expand the request.
- **Sort / filter row** (horizontal chips): **Best match** (selected) · Nearest · Lowest price · Highest rated · Fastest. A **Filter** button opens a sheet: price range slider, distance (≤ 3 / 5 / 10 / 25 km / Any), rating (4★+), service type (Store visit / Pickup & delivery / Both), warranty (3 / 6 months+).
- **Section header "Nearest to you"** (shops within 5 km), then **"More shops (farther away)"** with a lighter style — so the customer sees ALL shops, closest first, then the rest, never only the nearby ones.
- **Quote card** (the same card for every shop), left → right:
  - shop photo 64 px · name + ✔ Verified · ★ 4.8 (1.2k repairs done) · "1.2 km · Salt Lake";
  - chips: "Screen" "Battery" (the issues it quotes) and service chips "Store visit" / "Pickup & delivery" (icons);
  - price row: **₹10,499** (bold 20) with small grey "parts + labour, incl. GST" and, if lower than the average, a green "₹800 below average" pill;
  - facts row: ⏱ "1–2 days" · 🛡 "3 months warranty";
  - tags: "Best price" (green), "Closest" (indigo), "Top rated" (amber) — at most one or two per card;
  - buttons: **View details** (outlined) and **Choose shop** (filled indigo).
- Quotes that expired or were withdrawn appear greyed at the bottom ("Expired").
- A "Why these prices?" link opens a bottom sheet explaining quotes include parts, labour and GST.
- Variants: list with 3 cards (one tagged Best price, one Closest, one Top rated); filter sheet open; empty after filters ("No shops match — Clear filters"); loading skeleton cards; error + retry.

---

## SCREEN 7 — Shop & quote details

App bar: shop name. Sticky bottom bar: price + **"Choose this shop"**.
- Header: cover photo of the shop, logo, name ✔ Verified, ★ 4.8 · 1,240 repairs, "1.2 km · Salt Lake, Kolkata", "Open today 10 AM – 8 PM" (green dot).
- **Quote breakup card**: Display assembly (original-quality) ₹8,499 · Battery ₹1,800 · Labour ₹1,200 · GST ₹… · **Total ₹10,499**, plus "Valid until 14 Oct, 6 PM".
- **What's included**: estimated time 1–2 days · warranty 3 months · parts quality (Original / Premium compatible) · "Free pickup & delivery" or "Pickup fee ₹150" shown only if the shop set one.
- **Shop's note** (quoted text from the shop).
- **Services & rating**: rating histogram, 3 recent reviews with photos, "See all reviews".
- **Photos of the shop / workshop** strip.
- **Fulfilment available**: two small tiles "Store visit ✔" and "Pickup & delivery ✔" (greyed if not offered).
- Trust band: "Pay only after the repair is confirmed" (only if true for the shop; otherwise hide).
- Variants: shop offers only store visit; quote expired (red banner, button disabled "Quote expired"); long reviews list.

---

## SCREEN 8 — Choose how to repair: the two appointment types

Stepper "Book". Title "How do you want to give your phone?" Selected shop strip at top (name, price, distance, "Change shop").

Two big selectable cards (radio):
1. **Store appointment** — icon calendar+store. "Visit the shop at a time you choose." bullets: "Pick date & time" · "Go to the shop with your phone" · "Collect it when ready". Right badge "No pickup fee".
2. **Online appointment — Pickup & delivery** — icon truck. "We collect your phone from home and bring it back." bullets: "Courier picks up from your address" · "Safe, insured handover" · "Delivered back to you, or collect from the shop" · fee line "Pickup & delivery ₹150" (only if present).

Sticky bottom: **Continue** (disabled until one is selected). Variants: store only (card 2 disabled with grey "This shop doesn't offer pickup"); pickup only; both with Store selected; both with Online selected.

---

## SCREEN 9A — Store appointment (date & time)

- Title "Book your visit". Shop card with address, "Open 10 AM – 8 PM", buttons **Call shop** and **Get directions** (opens the maps app; no in-app tracking).
- **Date picker**: horizontal day chips for the next 7 days (Today, Tomorrow, Wed 15…), closed days greyed "Closed".
- **Time slots grid** (3 columns): Morning 10:00 · 11:00 · 12:00 / Afternoon 2:00 · 3:00 · 4:00 / Evening 5:00 · 6:00 · 7:00; selected = indigo, unavailable = grey strikethrough.
- **Bring with you** checklist: phone, charger (optional), ID proof, "Remove screen lock or share the passcode only at the shop".
- **Summary card**: device, shop, quoted price ₹10,499, appointment "Wed 15 Oct · 11:00 AM".
- Sticky bottom: **"Confirm appointment"**.
- Variants: no slots left today; slot just taken (amber "Someone booked this time — pick another"); loading slots.

## SCREEN 9B — Online appointment (pickup & delivery)

- Title "Schedule pickup". Step chips: Pickup details · Return option.
- **Pickup address card** (editable, saved addresses list, phone to reach me), **Pickup slot**: day chips + time windows ("10 AM – 1 PM", "1 PM – 4 PM", "4 PM – 7 PM").
- **Who hands over the phone**: "Me" / "Someone else (name + phone)". Small note: "Keep the phone switched on and remove screen lock. Take a photo of the box and device before handing over."
- **Return option** (radio cards): **"Deliver to my address after repair"** (default, truck icon) · **"I'll collect from the shop"** (store icon). Explain under each in one line.
- **Safety card**: "Pickup agent will verify IMEI and take photos at handover. You get a pickup code — share it only at handover." (show a 4-digit code placeholder in the confirmation screen, not here).
- **Summary card**: device, shop, quote ₹10,499 + pickup/delivery ₹150 (if any), pickup "Wed 15 Oct · 10 AM – 1 PM", return "Delivered to Home".
- Sticky bottom: **"Confirm pickup"**.
- Variants: address missing; slot full; "Same as pickup address" toggle for return.

---

## SCREEN 10 — Booking confirmed

- Big success check animation, "You're booked!" and the shop name.
- **Booking card** (ticket style, dashed divider): booking ID "RPR-20481", type chip (Store appointment / Pickup & delivery), date & time, shop, address. For pickup: **pickup code 4 7 2 9** in large boxed digits with "Share with the pickup agent only". For store: **QR-style code** or the booking ID + "Show this at the shop".
- **What happens next** — 4-step vertical mini timeline (store: Visit shop → Shop checks & confirms price → Repair → Collect; pickup: Pickup → Shop checks & confirms price → Repair → Delivery).
- Buttons: **Track repair** (primary), **Add to calendar** (secondary), text links **Reschedule** · **Cancel** (cancel only before the device is handed over; opens a reason sheet).
- **Call shop** icon button.

---

## SCREEN 11 — Tracking: online appointment (pickup & delivery)

Stepper "Repair". App bar "Track repair" with booking ID. Top card: device thumbnail, "iPhone 15 Pro", status pill (e.g. **At repair shop**), shop name + **Call shop**.

**Vertical timeline** (done = green check with time, current = indigo pulsing dot, upcoming = grey):
1. Request accepted
2. Pickup scheduled — "Wed 15 Oct, 10 AM – 1 PM"
3. Device picked up — "12:20 PM · Agent Arun"
4. **At repair shop — shop accepted your phone** ✔ (the shop confirms receipt and checks the phone)
5. Price confirmed ₹10,499 (or "Revised price awaiting your approval", see Screen 13)
6. Repair in progress — shop's update with a photo ("Display replaced, testing battery")
7. Quality check
8. Out for delivery
9. Delivered

Cards under the timeline:
- **Courier card** (only when a courier exists): partner name (e.g. Porter), tracking ID with copy icon, "Track on courier site" link. **No map.**
- **Shop updates**: feed of notes/photos from the shop with timestamps.
- **Payment summary** (collapsed): quote, pickup/delivery fee, advance paid (if any), balance due.
- **Return option** reminder: "Delivering to Home" with "Change to collect from shop" link while still allowed.
- Help row: Call shop · Support.
- Variants: right after booking (pickup not yet done), device at shop, in repair with update photos, out for delivery, delivered.

## SCREEN 12 — Tracking: store appointment

Same layout; timeline is: Request accepted · **Appointment booked** (date/time) · **Device received at shop** (shop accepts the phone, "Ticket #…") · Price confirmed · Repair in progress · Quality check · **Ready for pickup** · **Collected**.
Extras: appointment card at the top with **Get directions**, **Call shop**, **Reschedule**; at "Ready for pickup" a green card "Your phone is ready — collect it before 8 PM" with pickup code and balance due amount.

---

## SCREEN 13 — Revised price (shop found extra damage)

Used when the shop inspected the phone and the price changes.
- Amber banner "The shop updated the price after checking your phone".
- **Compare card**: Original quote ₹10,499 → **New price ₹12,199** (+₹1,700 in red), with each changed line (e.g. "Back glass replacement ₹1,700") and the shop's reason + inspection photos.
- Buttons: **Accept new price** (primary), **Decline & take phone back** (outline red) with a note "A diagnostic fee of ₹… may apply" (only if configured), text link **Call shop**.
- Expiry line "Reply by 15 Oct, 6 PM".
- Variants: accepted (green confirmation), declined (device return arranged).

## SCREEN 14 — Repair completed

- Confetti-light success header "Your phone is repaired!" with device photo.
- **Handover card**: delivered to Home on 16 Oct, 5:10 PM / collected from the shop.
- **Bill card**: items from the final quote, pickup & delivery fee, advance paid, **Balance paid ₹…**, "Paid via UPI/Cash" shown only as recorded by the shop.
- **Warranty card**: shield icon "3 months warranty — valid till 16 Jan 2026", **Claim warranty** button (opens the request form pre-filled).
- **Rate the shop**: 5 tappable stars, quick tags (Good service · On time · Fair price · Clean work), optional review box, **Submit review**; after submission it turns into a thank-you with the stars filled.
- Links: **Download receipt** (only if one exists), **Repair again**.

## SCREEN 15 — My repairs

- Tabs: **Active (2)** · **Completed** · **Cancelled**.
- Card per request: device thumbnail, name, issues, status pill with colour (Quotes received = indigo, In repair = amber, Ready = green, Cancelled = grey), shop name or "3 quotes", date, and one action (Compare quotes / Track / Rate / Repair again).
- Search by device or booking ID. Pull-to-refresh hint.
- Empty states per tab with illustration and **Repair my phone**.

## SCREEN 16 — States & sheets (one board)

Design these small screens together:
1. **Cancel request / booking sheet** — reason radio list (Changed my mind · Found a better price · Booked by mistake · Other) + confirm; warning "You can't cancel after the phone is handed over."
2. **Reschedule sheet** — same date/time pickers in a bottom sheet.
3. **No shops in your area** — illustration, "We're not in your area yet", **Try another address**, **Notify me when available**.
4. **Quote window closed with no quotes** — "No shop replied", **Search wider** / **Post again**.
5. **Offline** and **Couldn't load** with Retry.
6. **Loading skeletons** for list, details and tracking.
7. **Phone-number / OTP gate** when a guest taps Publish request ("Log in to publish your request").
8. **Permission sheets**: location, camera/gallery for photos.

---

## Deliverables checklist for the designer
1. 16 screens above (variants in the same frame or as small side frames).
2. One spec sheet: colours, type scale, spacing, card/button sizes, chip styles, timeline component (done/current/upcoming), quote card anatomy.
3. Component sheet: stepper, status pills, quote card (normal / best price / expired), slot chip (normal / selected / unavailable), timeline row states, rating stars.

---

## BUILD NOTES (for the developer session — not part of the design prompt)

What the server already supports (`dealker-backend/docs/REPAIRS.md`): request creation with several issues per device and photos; automatic + manual quotes from in-range shops; compare with sort `best | lowest_price | nearest | highest_rating`; select offer with fulfilment `PICKUP_DELIVERY` or `SHOP_VISIT` (+ appointment time); status tracking steps for both flows; cancel / approve or reject revised estimate; rating; warranty reopen.

Gaps to resolve before building (tell the user, don't fake):
1. **"All shops, closest first, then farther ones"** — the server only creates quotes from shops inside `search_radius_km` (or serving the pincode). Showing farther shops needs a larger radius setting or a "shops near you" list that is not quote-based.
2. **Store-appointment slots** — the server stores one `appointmentAt`; there is no shop opening hours / slot capacity / blocked days. The slot grid needs a backend table (or the app shows a free time picker and the shop confirms).
3. **Return option for pickup & delivery** ("deliver to me" vs "I'll collect from the shop") — the server only has the out-for-delivery step; the choice needs a field on the request.
4. **Revised price on the customer's side** — exists as estimate approval; confirm the exact endpoint/fields (`approve-estimate`, `reject-estimate`) and the diagnostic-fee wording.
5. **Pickup code / handover verification, shop updates feed with photos, shop opening status, "₹ below average" pill, quote validity time, parts-quality field** — check each against the real payload; hide the element if the field is missing.
6. **Online payment** is not wired (payments are recorded by the shop) — the bill card shows what the shop recorded; no pay button.
7. **No chat** and **no vendor push** yet — "Call shop" only.
8. Existing customer screens (`features/repair/presentation/screens/*`) follow the old admin-assigned flow and should be replaced, not extended.
