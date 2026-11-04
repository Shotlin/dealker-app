# Prompt — Dealker "Auctions" page (customer app)

Copy everything below the line into your design tool / to the developer.

---

Design the **Auctions page** of **Dealker**, an Indian mobiles & electronics marketplace app (Android, 390 × 844 px, Flutter). It must look and feel like a professional e-commerce app at the level of **Flipkart / Amazon**: clean, trustworthy, fast to scan, every action obvious. **White background everywhere** (no yellow canvas, no coloured page background).

## Look & feel
- Page background `#FFFFFF`; cards white with a 1 px `#E6E9F2` border or a very soft shadow (blur 12, 6 % black). Section dividers are 8 px `#F4F6FB` bands.
- Brand colour: Dealker indigo `#4F3FE0` (primary CTA, links, active tab). Accents: urgency red `#E5232E` (countdown under 1 hour), success green `#16A34A` ("You're winning"), amber `#F59E0B` ("Outbid"), text `#0B1033`, secondary text `#5B6478`, muted `#8A94A6`.
- Font: Plus Jakarta Sans for headings and prices, DM Sans for body. Prices bold, tabular numbers, Indian grouping (₹1,19,999).
- Radius 14 px cards, 12 px buttons, 999 px chips. 16 px side gutter, 12 px gaps. Touch targets ≥ 44 px.
- One idea per row. No decorative clutter, no emoji, outline icons (Phosphor style).

## Layout, top to bottom
1. **App bar (white, sticky):** back arrow · title "Auctions" · search icon · heart icon "Watching" (with count badge) · bell.
2. **Hero banner:** ONE full-width image banner (16:7, 12 px radius, 16 px margin), image-only (no text drawn by the app), auto-slides every 4 s with dot indicators; uploaded from the admin dashboard. Skeleton while loading; hidden if none uploaded.
3. **Segmented tabs (sticky under the app bar):** **Live** · **Upcoming** · **Ended** · **My Bids**. Active tab has an indigo underline and bold label; each shows a small count.
4. **Filter row (horizontal chips):** Sort ▾ (Ending soon · Newly listed · Price low→high · Price high→low · Most bids) · Brand ▾ · Price ▾ · "Registration open". Selected chips are filled indigo-tint with an × to clear.
5. **"Ending soon" strip** (Live tab only): horizontal cards, ~60 % screen width, each with a red countdown pill.
6. **"How auctions work" (compact, dismissible):** three icon tiles in a row — *Register* · *Place your highest bid* · *Win & pay*. Each has an icon and a 4-word caption. Link "Read the rules".
7. **Result header:** "128 auctions" left, view toggle (grid / list) right.
8. **Auction grid (2 columns, vertical scroll, infinite):** the main content. See card below.
9. **Footer of list:** "You've seen all auctions" + "Back to top".
10. **Sticky bottom bar** (only when the user has active bids): "2 active bids · 1 outbid" with a "View my bids" button.

## Auction card (the key component)
Top to bottom, 2-column width ≈ 175 px:
- **Image area** (square, white background, product photo `contain`): top-left status pill (**LIVE** red dot / **STARTS IN 2h** / **ENDED**), top-right heart (watch toggle), bottom-left **countdown pill** (`02h 14m 08s`, turns red < 1 h).
- **Title** (2 lines, bold). Under it, small grey "Sold by TechNest Retail ✓".
- **Current bid** label + big price (₹30,800). Beside it, grey "Start ₹30,800" struck only if the bid has moved.
- **Meta row:** "12 bids · 5 bidders" with a small gavel icon; "+₹500 min raise".
- **State line:** green **You're winning**, amber **You're outbid — bid ₹31,500 to lead**, or nothing.
- **CTA button (full width, 44 px):**
  - not registered → **Register & Bid** (indigo, filled) with the fee in small text "₹500 refundable fee";
  - registered → **Bid ₹31,300** (indigo, filled, shows the real next minimum bid);
  - upcoming → **Remind me** (outline);
  - ended → **View result** (outline) and a "Sold for ₹X" line.
Tapping anywhere else on the card opens the auction detail.

## Every state must be designed
Loading (skeleton cards, shimmer), empty per tab ("No live auctions right now — turn on reminders" with a Remind-me CTA), error ("Couldn't load auctions" + Retry), offline, pull-to-refresh, countdown reaching zero (card flips to Ended without reload), long titles, very large prices, 1-image vs many-image products.

## Data — real fields only (do not invent anything)
`title, image_url / images, status, current_price, start_price, min_next_bid, increment, bid_count, bidder_count, starts_at, ends_at, server_time (for the countdown), seller.name, registration_fee, fee_policy, watching, my.is_leading, my.registered, buy_now_price (show a "Buy now ₹X" link only when present), winner_alias / final_price (ended)`. Bidders are shown only as aliases ("Bidder #1"). Hide any row whose value is missing.

## Trust & clarity
- A one-line trust strip under the filters: "Verified sellers · Registration fee is deducted from the price if you win" — link "Fee policy" opens the real `fee_policy` text from the server (never hard-code the wording).
- Always show how much the next bid must be, what the fee is, and when it ends — never make the user guess.

## Motion & accessibility
Subtle: 150 ms tap feedback, countdown ticks without layout shift, heart pop on watch. Respect reduced-motion. Contrast ≥ 4.5:1, text scales to 130 %, every icon has a label.

## Deliver
1. The full page (Live tab, scrolled to top and scrolled mid-list) and the My Bids tab.
2. The auction card in all 5 states (not registered, registered, winning, outbid, ended) and its skeleton.
3. Empty, error and offline states.
4. A spec sheet: colours, type scale, spacing, component sizes.
