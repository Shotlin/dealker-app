# Web pages UI guide — login/OTP, cart, orders, account, categories (2026-11-30)

Same system as the approved web home (see `WEB_HOME_ANALYSIS.md`, `WEB_HOME_BUILD_BRIEF.md`, `web-home-reference/`). Wide/tablet web only (>= 700px, gate `kIsWeb && width >= 700`); phone UI untouched. Tokens: `lib/core/theme/web_tokens.dart`. Real data only; no EMI; user-visible name **Dealkr**.

## Principles (from Flipkart / Amazon / Croma)
- Content lives in the 1216px column (1280 max, 32px gutter; 20px at 700-999px) under the global header (utility bar + header). Never full-bleed mobile blocks.
- Pages open with a **breadcrumb + page title row** (not a phone back-arrow): `Home › Cart`, title Plus Jakarta Sans 800 28px navy, count/subtitle muted.
- Checkout-type pages are **two columns**: main content (left, flexible) + sticky **summary card** (right, 380px). The primary CTA lives inside the summary card, never a full-width bottom bar.
- Sheets become **centred dialogs** (radius 24, max 480px, dimmed barrier) on wide web.
- Cards: white, 1px #E3E8F3, radius 16-20, soft shadow only on hover; canvas #F5F7FC. Navy primary buttons (54px, radius 14); outlined navy secondary; yellow only as accent.
- Status colours as text + tint pairs (success #15803D/#E7F6EC, warning #EA8C00, error #E5232E).
- Product images always `BoxFit.contain` on white/tint tiles; ratings use `Icons.star_rounded` (never the ★ character: font tofu).

## Pages
1. **Login (phone) + OTP** — split screen at >= 1000px: left brand panel (canvas, logo mark + "Dealkr", the existing hero art `assets/images/dealker-login-hero-illustration.png`, three trust points with 3D icons: Genuine products / Secure payments / Easy returns; no numbers), right white form card (max 440px, vertically centred): "Welcome to Dealkr" + existing subtitle, phone field (+91), Continue, terms/privacy, Skip link. OTP step in the same card: back link, "Verify your number", masked phone with "Edit", 6 boxes 52px (auto-advance, paste fills all, backspace goes back), resend timer, Verify button, helper text. < 1000px: single centred card, no left panel. Existing auth logic/providers unchanged.
2. **Cart** — breadcrumb + "My Cart (N items)"; left: delivery-address card, savings banner, items grouped by seller in white cards (image tile, name, price, qty stepper, save for later, remove), "You may also like" carousel of `WebProductCard`; right sticky summary: coupon row, points, wallet, full bill details (always expanded), total, **Place order** (navy) inside the card. Payment-method sheet ("How would you like to pay?") becomes a centred dialog. Empty cart: centred illustration + "Start shopping" button (max 320px wide, not full width) + wishlist carousel.
3. **Orders** — breadcrumb + "My Orders", filter chips row (All / Active / Delivered / Cancelled / Returns & Refunds with counts), order cards in a single column max 960px: status pill, date, product thumbs, item count, total, primary action (Track / Reorder / Track return) on the right. **Order detail** two columns: left timeline + items; right summary card (delivery address, payment, bill, help/support, Buy again).
4. **Account** — breadcrumb + "Account"; left 320px sidebar card (avatar, name, phone, Edit profile, grouped menu: Orders, Wishlist, Wallet, Addresses, Auction bids, Sell your phone, Repair, Settings, Logout), right content panel with quick tiles (Orders / Wishlist / Wallet / Addresses) and the existing menu sections as lists.
5. **Categories** — breadcrumb + title; left category rail as a white card, right chip row + `WebProductCard` grid (5/4/3 columns), content aligned to the 1216 column.

## Verification (director)
Demo developer login on the real API: phone `9000000001`, OTP `123456`. The director may add a product to the demo cart but must NEVER choose a payment method / place an order. Check 1440, 1280, 1024, 768 and the phone width (390) after each page.
