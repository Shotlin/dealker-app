# Dealker Repair Mobile — visual design pack

**17 main screens, 28 mobile screenshots counting variants, 12 scrolled mobile screenshots, 3 reference boards.**

The exact 390×844 PNGs are in `screens_390x844/`.
The higher-resolution, 2× device screenshots (780×1688) are in `screens/`.
Extra files ending in `-scrolled` show the lower portion of long mobile views.
Boards live in `boards/`.

Open `index.html` in a browser to inspect conceptual layouts, for example with `?screen=06-compare-quotes`, `?screen=09b-online-pickup`, or `?board=components`. Buttons in the HTML are *visual references*, not wired production controls.

Read `DESIGN_SPEC.md` before implementing. Mock shops, prices, statuses, events and dates are illustrative. Verify the source-of-truth backend payload; hide fields unsupported by the live response.

Styling uses yellow #FFE04A, indigo #4F3FE0, restrained status tints, 16px card radius and a 5-step repair journey. Do not introduce chat, live courier tracking maps or EMI.
