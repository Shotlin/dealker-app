# Prompt — Dealker "My Cart" page (customer app)

Copy everything below the line into your design tool / to the developer.

---

Design the **My Cart** page of **Dealker**, an Indian mobiles & electronics marketplace app (Android, 390 × 844 px, Flutter). It must feel like a professional e-commerce cart at the level of **Flipkart / Amazon**, with the clarity of **Zomato's** cart: every product easy to read, quantity easy to change, every rupee of the bill explained, and one obvious "Place order" action. **White background** (no yellow canvas). Same visual language as the new Auctions page.

## Look & feel
- Page `#FFFFFF`; cards white, 1 px `#E6E9F2` border, 16 px radius, soft shadow (blur 12, 5 % black). Section gaps 8–12 px, optional 8 px `#F7F8FD` bands between big sections.
- Brand indigo `#4F3FE0` (primary buttons, links, active states). Success green `#15803D` on `#DDF5E4` (savings, "You save"). Urgency/danger red `#E5232E`. Amber `#8A5A00` on `#FFF0C2` (warnings). Text `#0B1033`, secondary `#6B7390`, muted `#8A93AB`.
- Plus Jakarta Sans for headings, prices and buttons (bold); DM Sans for body. Indian grouping (₹1,19,999), tabular numbers. 16 px side gutter, touch targets ≥ 44 px, outline icons (Phosphor).

## Layout, top to bottom
1. **App bar (white, sticky):** back arrow · "My Cart" with a small grey "3 items" · right: wishlist heart.
2. **Delivery strip:** pin icon · "Deliver to **Rahul, Kolkata 700001**" · "Change" (indigo). Under it a one-line ETA only if the server provides one.
3. **Savings banner (green):** "You're saving ₹4,200 on this order" — shown only when `totalSavings > 0`.
4. **Items grouped by seller** (`shopGroups`): a small header per group — store icon, "Sold by **TechNest Retail** ✓", and the group's item count. Each **cart item row**:
   - square photo 84 px (contain, white), tap → product page;
   - title (2 lines, bold), variant line grey ("128GB | Blue"), seller grey if not already in the group header;
   - price row: **₹52,999** bold · ~~₹59,999~~ grey · "12% OFF" green pill;
   - **quantity stepper** (− 1 +) in an outlined pill, bold; at max shows the real limit message ("Max 2 per order"); − at 1 turns into a bin icon;
   - links: **Save for later** (heart) · **Remove** (grey). Swipe-left to remove with Undo snackbar;
   - line total on the right ("₹1,05,998") when quantity > 1;
   - stock/price warnings as an amber chip: "Only 2 left", "Price dropped ₹500", "No longer available — remove".
5. **Add more / You may also like:** horizontal strip of the same Dealker product card (small) with a "+" add button — real products only.
6. **Offers & coupons card:** tag icon · "Apply coupon" · chevron. When applied: green "SAVE20 applied · You save ₹300" with a "Remove" link. Tap opens the coupons list (real coupons from the server, each with min-order and expiry).
7. **Dealker Points card:** coin icon · "Use Dealker Points" · "You have **450 points** (= ₹450)" · switch. When on: "Using **200 points** — ₹200 off" with a stepper/slider limited by `maxPoints` ("You can use up to 200 points on this order — admin cap 20 %"). When balance is below the minimum: switch disabled with grey text "Earn 50 points to start using points". Always show "You'll earn **~120 points** on this order" (green) when the server tells you.
8. **Wallet card:** wallet icon · "Dealker Wallet" · "Balance **₹2,500**" · switch "Pay from wallet". When on: "₹2,500 will be used · Remaining ₹1,10,000 to pay". Zero balance: switch disabled + "Add money" link. Hide the whole card if the admin disabled wallet payments.
9. **Bill details** (expandable "View breakup"): Item total (MRP struck) · Product discount (green, −) · Coupon (green, −) · Points (green, −) · Delivery fee (or "FREE" green) · Platform / handling fee (only if > 0) · GST (only if charged) · **Grand total** (bold, large). A final green line "You saved ₹4,500 on this order". Every amount comes from the server quote — never recomputed in the app.
10. **Trust row:** three small icons — "Secure payments", "Genuine products", "Easy returns" (text only if the product/seller really supports it).
11. **Cancellation / policy note** in small grey text.
12. **Sticky bottom bar (white, top shadow):** left: "**₹1,10,000**" bold + "View bill" link; right: big indigo button **"Place order"** (48 px, full-radius 12). If a wallet/points amount is applied the left block shows "To pay ₹X after wallet". Disabled state (grey) with the reason above it when something blocks checkout (out of stock, address missing, below minimum order). Business (B2B) accounts see "Place order request" instead.

## States (design all of them)
- **Empty cart:** open-box illustration (same as Auctions), "Your cart is empty", "Add products you love and they'll show up here", indigo **Start shopping** button, and below it "From your wishlist" strip if any.
- **Loading:** skeleton rows (photo block, 3 text bars, stepper bar) and a skeleton bill card.
- **Error / offline:** cloud illustration, "Couldn't load your cart", **Retry**; offline: "You're offline".
- **Guest:** cart works without login; the bottom button says **Login to continue**.
- **Item updating:** the stepper shows a tiny spinner, the bill dims for a moment (no full-screen loader).
- **Out-of-stock item:** greyed photo, red "Out of stock", only "Remove" and "Move to wishlist".
- **Price/limit changed banner** at the top: amber "2 items changed. Review before you order."

## Data — real fields only (do not invent anything)
Cart: `items[]` (product name, image, variant/option label, unit price, MRP, quantity, stock, seller/shop), `shopGroups[]`, `subtotal`, `totalMrp`, `totalSavings`, `count`, `tipAmount`, `priceMode` (retail / B2B). Quote: coupon discount, points redeemed + value + max redeemable, GST, delivery fee, platform fee, grand total, payment methods enabled (wallet). Wallet: `balance`. Points: `points_balance`, point value, minimum redeemable, redemption cap %, points to be earned. Hide any row whose value is missing or zero. **No EMI, no tipping/rider copy, no 30-minute delivery promises.**

## Motion & accessibility
150 ms tap feedback, stepper number animates, bill totals count smoothly, savings banner slides in. Contrast ≥ 4.5:1, text scales to 130 %, every icon has a label, destructive actions are undoable.

## Deliver
1. The full cart (scrolled to top, mid, and bottom with the bill) with 3 items from 2 sellers.
2. The item row in its states (normal, quantity at limit, price dropped, low stock, unavailable).
3. Coupon applied, Points on, Wallet on — each as a card state plus the resulting bill.
4. Empty, loading, error/offline, guest and disabled-checkout states.
5. A spec sheet: colours, type scale, spacing, component sizes.
