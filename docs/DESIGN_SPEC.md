# Dealker App — Design Spec (derived from the reference images)

Source of truth = the images in `docs/design/`. **Open the image before touching any screen. Never design from memory.**
This file only *describes* them so work can be planned; if the text and the image disagree, the image wins.

| File | Size | Content |
|---|---|---|
| `01-home.jpg` | 914×1600 | Home screen (phone screenshot) |
| `02-return-flow.jpg` | 1214×1295 | Return/refund journey, 12 screens, numbered 1–12 |
| `03-repair-flow.jpg` | 1536×1024 | Repair Device journey, 5 screens |
| `04-similar-products.jpg` | 900×1600 | "Similar Products" list screen |
| `05-home-below-fold.jpg` | 1161×1536 | Home scrolled: everything below the deal mosaic, plus the footer |

## Scale rule (for pixel comparison)
Design px → device pt: `pt = designPx / designWidth * deviceWidth` (use width, never height — status bar/home indicator differ).
Compare by taking a simulator screenshot of the same screen and viewing it next to the reference (see CLAUDE.md "Visual verification").

## Global look
- Canvas: warm **yellow** (~`#F7DC4E`) with a soft lighter wash behind the header. Cards are white, large radius (≈16–20pt), soft shadows.
- Home accents: **hot pink** cart pill (~`#F0245F`), **dark navy** (~`#0F2340`) offer pill, orange Deal Zone tile, yellow chips.
- Returns / Repair / Similar-products screens use **indigo/violet** primary buttons (~`#4F3FE0`) and indigo step indicators on a white sheet over the yellow canvas; success = green, warning = amber.
  → Home and the post-purchase flows use different primaries in the images. Keep exactly as drawn; define both as tokens (`brandYellow`, `brandPink`, `brandNavy`, `actionIndigo`). Ask the user before "unifying" them.
- Font: rounded geometric sans, heavy weights for prices and titles (assets already contain Plus Jakarta Sans / Poppins / DM Sans / Inter — pick by overlaying against the image, record the pick in PROGRESS.md).
- Currency `₹`, Indian digit grouping (`₹1,19,999`).

## 01 — Home (top → bottom)
1. **Status/top row** — `⚡ 13 minutes` big bold (ETA text, dynamic from backend delivery estimate, never hard-coded), under it `Home - Pocket 5, Sector 3B, Rohini, D…` (ellipsised, tappable, chevron ⌄) → address sheet. Top-right: circular profile icon (black outline) → profile.
2. **Category quick-tile row** (horizontal, 5 visible): `Mobile` (selected/highlighted pink-tinted tile), `Mobile Part`, `Accerious`*, `Electronic`, `Repellents & Fresheners`. Each: rounded white card ≈ 1/5 width, 3D product icon on top, label under, bold. Last tile bleeds off the edge → scrollable. Data: top-level categories from API.
3. **Search row** — white pill search field with magnifier + animated placeholder `Search for “Festive Vibes”` (rotating suggestions) | yellow chip `Mobile Sell ›` with phone icon (→ Sell-request flow) | a promo card (`REPELLENTS & FRESHENERS`) partly visible at right edge (horizontal scroll of small promo cards).
4. **Theme tab strip** — `All` (active, black bold with thick underline), `Ramadan`, `Fashion`, `Beauty`, `Health`, `H…` (overflow, scrolls). Each has a small 3D icon above the label. Data: `GET /theme/tabs` (tab_key / tab_label / tab_icon_url).
5. **Hero banner carousel** — big rounded banner inside a phone-bezel frame: "LATEST MOBILES · BEST PRICES · UP TO 70% OFF", iPhone artwork, trust chips (Brand Warranty / Easy EMI / Fast Delivery), `Shop Now →` outline button, 4 pagination dots bottom-right. Images come from admin banners/theme; the text is baked into the image — do **not** re-render it in Flutter.
6. **₹0 FEES strip** — white rounded card: huge `₹0 FEES` left; right: ✓ ₹0 Handling Fee · ✓ ₹0 Delivery Fee* (small `*T&C Apply. Savings basis on item & location.`) · ✓ ₹0 Rain & Surge Fee. Driven by fee settings (show only the fees that really are ₹0).
7. **Deal mosaic** — grid: left tall orange `DEAL ZONE · BUY 1 GET 2` tile (black pill, product art "PUSH YOUR LIMITS"); right two columns of tiles `Home Furnishing — Starting at ₹199`, `Gardening & More — Starting at ₹99`, `Home Decor`, `Home Improvement` (+ `CLEANING ESSENTIALS` badge). Tiles = cream cards with product photo, title, black bottom bar "Starting at ₹N". Existing `seasonal_deal_mosaic.dart` is the starting point.
8. **Floating bottom stack (above the nav, sticky):**
   - dark-navy pill: gear/percent badge, `Unlock extra ₹50 OFF` (bold white) / `Shop for ₹520 more` (grey) `›` — cart-milestone progress (`/cart-milestones`).
   - pink pill: cart icon, `Cart` / `1 item` `›` → cart. Appears only when cart non-empty.
9. **Bottom nav** — `Home` (pink, active), `Categories`, `Auction`, `Order`, then a thin divider and a yellow rounded pill **`Repair Mobile etc.`** (phone+wrench icon, arrow) → Repair flow. (Replaces Bakaloo's admin-configurable 5th button.)

\* Text in the image reads "Accerious" — almost certainly a typo for "Accessories". Confirm with the user; the label comes from category data anyway.

## 05 — Home, below the fold (top → bottom)
All blocks are theme-builder sections (reorderable by drag in the builder).
1. **Live Auction** card: header `LIVE AUCTION` + red LIVE pill + gavel icon, "Real Bids · Genuine Buyers · Best Deals", `View All →`; body: product image, `LIVE` tag, name + variant, `Highest Bid ₹68,400`, `You are Winning` green chip (own bid is highest), `Bid Increment ₹500`, `12m 36s left` (red clock), indigo `Bid Now →`, `42 bids`, progress bar `78%` toward reserve, `Reserve Price ₹90,000`. Data: `/auctions` (customer API — login required; hide for guests). NEW section type.
2. **Banner** (`Diwali Mega Savings`, full-width rounded) — existing `custom_banner`/promo carousel (image made by marketing).
3. **NEW STOCK JUST ARRIVED** + `View All →`: row of product boxes — existing `product_carousel` with card style `DEALKER_MARKETPLACE_BOX` (green `NEW` badge from product `custom_badges`, heart, image, name bold, variant line, price bold + struck MRP, ★ rating (reviews), `● In Stock`).
4. **DEAL OF THE DAY** + `⏱ 10:29:45 Left Today` countdown + page dots: one wide card (image, name, variant, price + MRP, red `34% OFF` pill, black `Grab Deal →`). NEW section type (countdown to admin-set end time; product from merch binding).
5. **CLEARANCE DEALS** + `View All →`: product boxes with red `Last Pieces` tag — `product_carousel` (box style).
6. **MEGA SALE** strip: big title `MEGA SALE · UP TO 80% OFF ›` with category chips (Mobile / Laptop / Accessories / Electronic), `View All →`. NEW section type (or category icons variant).
7. **TOP DEALS FOR YOU** + `View All →`: boxes with `Verified Seller` blue badge — `product_carousel` (box style).
8. **EXCHANGE & SELL YOUR DEVICE** strip: phone icon, "Get the best value for your old phone", navy `Get Estimate →`; below a 4-up trust row (Quality Checked / Battery Tested / Secure Payments / Warranty Options). NEW section type (copy + routes editable).
9. **Recently Viewed** and **Recommended for You**: two side-by-side cards each with 3 mini products (image, name, price), `View All →`. NEW section type.
10. **Footer**: same as block 9 of `01-home` (Home / Categories / Auction / Order + Repair Mobile etc. pill) — built.

## 02 — Return flow (12 screens)
Order of screens in the image: (1) My Orders → Delivered order with `Return` button + "Return available within 7 days (last date …)" strip; (2) Return Request step 1 *Select Return Reason* (radio cards: Product Not Working, Screen/Display Issue, Battery Issue, Camera Issue, Wrong Product, Defective/Damaged, Other) ; (3) step 2 *Upload Evidence* (Front Photo, Back Photo, Video ≤30 s, thumbnails with ✕); (4) step 3 *Review Your Return Request* → `Submit Return Request`; (6) *Return Tracking* "Under Review" with vendor response card (TechZone Mobile ✔ Verified); (7) *Pickup Completed* with tracking ID + `Track Live Location`; (8) *QC & Price Confirmation* (QC report OK/Minor Issue per part, Original vs After-inspection price, `Accept New Price` / `Request Clarification`); (9) *Refund Summary* "Refund Approved" → DM Wallet credit; (10) *Return Completed Successfully!* confetti; (11) *Return Journey* vertical timeline; (12) *Return Policy* (7 days, original condition, credited to wallet, free pickup, some items not eligible, `Need Help? Contact Support`).
Stepper labels: Reason · Photos & Video · Review · Submit. Tracking stepper: Requested · Approved · Picked Up · In Transit · Received.
(The image has no "5" — numbering jumps 4→6; treat as one flow of 12 screens.)

**Implementation map (session 9):** 2 → `ReturnRequestScreen` step 1; 3 → step 2; 4 → step 3 (Submit Return Request); 6 → `ReturnTrackingScreen` (pending); 9 + 10 → the same screen once APPROVED (title "Refund Summary", "Return Completed Successfully!" + refund details + credited-to card); 11 → "Return Journey" card (server timeline). Chat = `ReturnChatScreen` (not in the picture; asked for by the user). Session 10: 7 → pickup card + 5-step tracker (Requested, Approved, Picked Up, In Transit, Received) — **"Track Live Location" is deliberately NOT built: shipping is Shiprocket/Porter, status + courier link only**; 8 → `ReturnQcCard` (QC Report rows, Price Update, Accept New Price / Request Clarification); 12 → `ReturnPolicyScreen` (rules + window days from the dashboard). Not built: 1 (My Orders restyle — only the Return / Track Return / Refund Summary buttons and the window strip are done).

## 03 — Repair flow (5 screens)
(1) *Inspection Completed (Analysis Report)* — device card, diagnosed issue, inspection photos, parts & labour breakdown, key notes, `View Vendor Quote`; (2) *Vendor Quote (waiting for approval)* — QuickFix Mobile Care ✔, final price `₹10,499` incl. parts+labour, duration, parts, warranty, `Accept Price` / `Request Clarification`; (3) *Customer Approved & Choose Repair Partner* — list sorted by distance with Best Rated tag, `Choose Repairer`; (4) *Service Fulfilment* — Book Appointment vs Doorstep Pickup/Delivery via Porter, pickup & drop addresses, courier tracking ID, `Continue`; (5) *Tracking & Completion* — timeline, "Repair Completed Successfully!", 5-star rating + review, `Submit Review`.
Header stepper: Inspection · Analysis · Quote · Repair · Delivered.

## 04 — Similar Products
Header `Similar Products` / "Best deals • Top sellers • Near you"; `Sort ⌄` and `Filter` (badge 3) buttons; 4 coloured quick-filter chips (Near You within 5 km, Top Sell, Low Stock only 3 left!, Verified Sellers); "Showing 5 similar products" + grid/list toggle (list active). Row card: image with ribbon (TOP SELL / NEARBY / BEST SELLER / LOW STOCK), heart, model + `128GB | Blue`, tag chips (Top Seller, Low Stock, Best Value, Near You, Popular, Top Rated, Budget Pick), vendor name ✔, `2.3 km • 4.8 ★ (8.2k reviews)`, right side: price bold, struck MRP, `14% OFF` green chip, stock note (`Only 2 left!` red / `In Stock` green), indigo `Add to Cart →`. Bottom trust bar: Fast Delivery (1–3 days) · 100% Genuine · Easy Returns (7 days) · 24/7 Support.

## Known gaps between the images and the backend (decide with the user before building)
- Returns: backend has `refund-requests` only. The images need pickup scheduling, vendor review, QC with price revision, "Accept New Price" and wallet credit → check `dealker-backend/src/modules/refund-requests` + `order-stages` + `wallet`; likely needs new backend work.
- Similar products: need ranking inputs (distance, sold count, rating, stock) — `marketplace-catalog` has these; verify the response carries vendor name/distance/rating/stock.
- "Repair Mobile etc." → `/repairs` exists (customer + manage); check which statuses/fields the 5 screens need.
- "Mobile Sell" → `/sell-requests` exists.
- Auction tab → `/auctions` exists.

## Search (designs `11-search-flow-a.webp`, `12-search-flow-b.webp`)
1. **Entry** — back arrow + bordered field (🔍, hint, mic) · *Recent searches* (clock, text, ↖) with Clear all · *Popular right now* chips (first one blue) · *Browse by category* 4-column tiles.
2. **Typing** — ✕ in the field · phrase rows (🔍 text ↖) · *Products* (thumb, name, variant, ★ rating, price, MRP, % OFF) with View all · *Categories* (`<query> in <category>` ›).
3. **Results** — "N results for “q”" · chips: Sort (blue), Filter (badge), In stock, Brand, Price · 2-column grid of the **Home product card** · cart icon with badge.
4. **Filters sheet** — X · Filters · Clear all; Brand (search + checkboxes with counts, Show more), Price range (slider + bands), Ratings (4★/3★/2★ & above), bottom "Show N results".
5–9. Loading skeleton grid · No results (+ popular searches, Browse categories) · Error (Retry) · Offline (Try again) · Long query (single-line ellipsis).
Not built: Condition filter (no data). See PROGRESS.md 2026-10-16 for the data mapping.
