# Web home redesign — competitor analysis (2026-11-30)

Observed live in the built-in browser at 1440px: Flipkart, Amazon.in, Croma. Screenshots: `../../vibe_images/web_home/refs/`.

## What each platform does well

### Flipkart (closest to our multi-store idea)
- **Vertical/store switcher at the very top-left** ("Flipkart | Travel" pills). The store changes the whole page; it is *not* a big card row inside the page.
- Location chip top-right ("Select delivery location") + one wide search + Login / More / Cart.
- **Category rail**: one row of icon + 12px label, active item underlined, sticky under the header (collapses to a compact bar on scroll). No coloured strip.
- **Hero**: rounded card carousel with the neighbouring banners peeking at both edges, arrows, dots.
- **Deal modules**: a soft tinted rounded container with a title, 3–4 big tiles (image + "Min 60% off" caption) and a next arrow.
- Brand-spotlight grids (3x2 image tiles with price caption), a utility icon strip (cards, pay later…), then a big footer.

### Amazon.in
- Dark navy header: logo, delivery location, department dropdown + search, account, cart; a second thin nav strip (All, Today's Deals, Mobiles…).
- Tall hero carousel that the first row of cards overlaps.
- **Quad-card grid**: white cards, bold title + "See all", 2x2 image tiles with captions. The page is almost entirely these, 4 across, identical gutters. Very scannable and dense.
- Price/deal chips ("14% off", "Ends in 12:10:33") sit inside small product cards.

### Croma (electronics specialist)
- Minimal header (menu, search, pincode, account, cart), then a **single row of rounded-square category icons with labels** and arrows.
- Bank-offer strip as 4 even white cards.
- Deal rows: title, then 4 equal cards with brand, name, image, price, a coloured bottom edge; arrows left/right.

## What is wrong with our current web home
1. "Shop by store" is a row of oversized mobile cards and the real category tabs are a saturated blue strip: two competing navigations, neither like a web store.
2. Sections have different widths/insets (mobile 22k padding, a 900px hero cap, a horizontal scroller that clips cards).
3. Mobile blocks (2-col product cards, arched sections, big fee strip) are just scaled up; they waste desktop space and use violet/blue outside the brand.
4. Shops, offers and categories look like four unrelated widgets rather than one system.

## Proposed web home structure (to be confirmed from the generated references)
1. **Utility bar**: store switcher pills (Mobile / Mobile Parts / Accessories / Electronics, 3D icon + label, active = yellow) on the left; Auctions, Repair, Sell your phone, Shops + delivery location on the right.
2. **Header**: logo, wide search, wishlist, sign in, cart (done in step 1).
3. **Category rail** for the active store: icon + label, yellow active underline, sticky. Data = the store's real categories.
4. **Hero**: peeking carousel (real dashboard banners), 1216 wide.
5. **Trust strip** (one line) instead of the big ₹0 fees block.
6. **Service quick-tiles**: Sell your phone, Repair, Exchange, Auctions, Shops, Wallet.
7. **Offer cards** row (real banner offers, even 4-up).
8. **Quad cards** (Amazon): categories/brands/collections with 2x2 tiles.
9. **Deal carousel** in a tinted container with countdown and arrows (real products / the dashboard sections).
10. **Shops** row (real shops, Follow), **brands** row, **sell-your-phone** banner, **Recommended** carousel, navy footer.

Everything remains driven by the dashboard's section manifest and the real API; only the web presentation changes. Mobile (<700px) is untouched.
