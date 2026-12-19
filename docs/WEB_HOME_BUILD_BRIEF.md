# Web home — build brief for the implementation worker

Director: Claude (reviews every diff, runs analyze/tests, checks the browser against the references, re-prompts you).
Worker: you (Codex). You edit code only. Do NOT run `flutter`/`dart` commands, git, servers or network commands: the director runs them. After each task write a short report (files changed, what is done, what you deferred and why, anything you were unsure about).

## Goal
Rebuild the **web (wide browser) home page** of the Dealkr customer app so it matches the three approved reference images **exactly in structure, spacing, colour, radius and hierarchy**:
- `docs/web-home-reference/A-above-the-fold.png`
- `docs/web-home-reference/B-middle.png`
- `docs/web-home-reference/C-lower.png`
Open and study them (they are attached with -i). Pixel-faithful matters more than cleverness. Competitor research and rationale: `docs/WEB_HOME_ANALYSIS.md`.

## HARD RULES
1. **Mobile must not change.** Everything is gated behind the existing web gate: `kIsWeb && MediaQuery.sizeOf(context).width >= 700` (phone layout <700px stays byte-for-byte behaviourally identical). Tablet (700–1000) uses the same web layout with fewer columns. Do not edit mobile-only branches. If a shared widget must change, add a web-only variant/parameter whose default keeps today's behaviour.
2. **Real data only.** Products, prices, banners, shops, stores, categories and their images come from the existing Riverpod providers / section manifest / API. No hard-coded product names, prices, discounts, fees, delivery thresholds ("free delivery over ₹499" etc.), ratings or shop names. The reference images contain invented sample content: copy the *layout*, never the content. Static UI labels (section titles like "Deals of the day", "Shops near you", button text, service-tile labels that map to real routes) are fine. If a block has no real data source, hide it and list it as a gap in your report.
3. **Brand:** the user-visible name is **Dealkr** (never "Dealker", never "Bakaloo"). No EMI / instalment copy anywhere.
4. **Tokens:** use `lib/core/theme/web_tokens.dart` (WebTokens: navy #001F5F, yellow #FFC400, canvas #F5F7FC, border #E3E8F3, radii 20/14, one 1280 column with 32px gutter → 1216 content width, `PlusJakartaSans` headings, `DMSans` body). Add new web tokens there if needed; never change `AppColors`. No purple, no green primary buttons, no blue strips, no blobs/gradients as decoration.
5. **Every section must align** to the same left/right edges (1216px content column, 32px gutter at ≥1000px, 20px at 700–999px) and handle loading / empty / error states (hide when empty).
6. Keep architecture: feature folders, Riverpod, go_router. Extend; do not rewrite unrelated code. Keep existing tests meaningful: update tests you must break, and add widget tests for new web widgets (wide + tablet widths, plus "narrow width renders nothing new").
7. Navigation destinations that exist today must stay reachable: Home, Categories, Orders, Account/Sign in, Wishlist, Cart, Shops (`/shops`), Auctions (`/auctions`), Repair (`/repair`), Sell phone (`/sell`), Exchange (`/exchange`), Wallet (`/profile/wallet`), Support (`/support/chat`), search (`/search?q=`).
8. Code style: match the surrounding code; trailing commas; no dead code; comments only for non-obvious why.

## Where things are (verify yourself)
- Web shell/header: `lib/shared/widgets/web_storefront_shell.dart` (already redesigned: white header, mark + "Dealkr", pill search, wishlist/sign-in/cart; nav row below). Callers: `lib/shared/widgets/app_bottom_nav.dart` (wide branch around "WebStorefrontShell("), `lib/shared/widgets/adaptive_web_route.dart`.
- Web home screen wide branch: `lib/features/home/presentation/screens/home_screen.dart` (search "kIsWeb && MediaQuery.sizeOf(context).width >= 700").
- Dashboard-driven sections: `lib/features/home/presentation/widgets/dynamic_home_sections.dart`, `section_registry.dart` (hero carousel `_ManifestPromoCarousel`, `_ManifestBankOffersRow`, product grids/carousels, fee strip, shops), `shops_nearby_section.dart`, manifest model `lib/core/theme/section_manifest_model.dart` and `section_manifest_provider.dart`.
- Stores: `lib/core/providers/store_provider.dart` (`storesProvider`, `selectedStoreProvider`), existing `lib/shared/widgets/web_store_selector.dart` (the big cards to be replaced by the pills), category tabs `lib/shared/widgets/category_tabs_row.dart` + `selectedCategoryIdProvider`, categories `lib/features/categories/...` (`categoryCollectionProvider`).
- Footer: `lib/shared/widgets/web_storefront_footer.dart` (already navy; keep).
- Existing 3D icon / art assets: `assets/images/`, `assets/branding/`. New artwork may be added under `assets/web/` (register in pubspec) when no real image exists for a tile — prefer real API images.

## Milestones (the director will send them one at a time)
- **M1 (reference A):** top utility bar with the **store switcher pills** + service links + location, header, **sticky category icon rail**, **peeking hero carousel**, **one-line trust strip**.
- **M2 (reference B):** service quick-tiles, offer cards row, quad cards, tinted "Deals of the day" carousel.
- **M3 (reference C):** shops row, top brands, category quad cards, full-width sell-your-phone banner, "Recommended for you" carousel, footer polish.
