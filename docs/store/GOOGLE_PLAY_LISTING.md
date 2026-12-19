# Google Play — listing + forms (Dealkr customer app, `com.dealkr.app`)

Everything below is copy-paste ready for Play Console. Items marked **OWNER** need a value only the business owner can give.

## Store listing
- **App name (30):** Dealkr: Phones & Electronics
- **Short description (80):** Buy, sell & repair phones and electronics. Trusted sellers, secure payments.
- **Category:** Shopping · **Tags:** Shopping, Marketplace, Electronics
- **Contact:** email support@dealkr.com · phone +91 70117 49005 · website https://dealkr.com
- **Privacy policy URL:** https://dealkr.com/privacy  (must return 200 before submission)
- **Account deletion URL (Data safety → "Delete account URL"):** https://dealkr.com/delete-account

### Full description (≤4000)
Dealkr is India's marketplace for phones and electronics — buy new and certified second‑hand devices from verified sellers, sell your old phone, get it repaired, and exchange it, all in one app.

BUY WITH CONFIDENCE
• Mobiles, tablets, headphones, smart watches, speakers, chargers, power banks and accessories
• Used, refurbished and open‑box devices with a quality‑check report for every device
• Clear condition grades, battery health and photos before you buy
• Live auctions on selected devices

SELL YOUR PHONE
• Get an offer or set your own asking price
• Chat with buyers inside the app and agree a price
• Doorstep pickup or store drop‑off, and get paid securely

REPAIR & EXCHANGE
• Request a repair quote from local repair shops and track the job
• Exchange your old device against a new purchase

SHOP SAFE
• Pay with UPI, cards, net banking or Cash on Delivery through Razorpay
• Wallet, offers and coupons
• Track every order, easy returns and refunds
• Delete your account any time from Profile → Delete account

Need help? support@dealkr.com · +91 70117 49005

Developed by Shotlin
Designed by sayanthecoder.in

## App content forms
- **Privacy policy:** https://dealkr.com/privacy
- **Ads:** **Yes, contains ads** (declared 30 Nov 2026) — vendor-sponsored product placements are shown in the app (`is_sponsored`). No third-party ad network; **Advertising ID: No** (`AD_ID` permission removed in the manifest).
- **Done in console 30 Nov 2026:** Ads, Content rating (ESRB Everyone / PEGI 3 / USK 16), Target audience 18+, Advertising ID No, Data safety (18 types, nothing shared, delete URL https://dealkr.com/delete-account), Category Shopping, contact details. **Known gap:** content-rating answers say no block/report/chat moderation — Google's UGC policy expects in-app report/block for chat.
- **App access:** Restricted — provide reviewer login: phone `9000000001`, OTP `123456` (see REVIEWER_NOTES.md; must stay enabled while in review).
- **Target audience:** 18+ only (not a children's app; no Families policy).
- **Content rating (IARC) answers:** Category *Shopping/Reference*. Violence: no. Sexual content: no. Profanity: no. Controlled substances: no. Gambling: no (auctions are for goods). User‑generated content: **yes** (chat messages, listing photos) — reporting/moderation exists via support. Shares location: yes (foreground, optional). Digital purchases: no (physical goods). Expected rating: Everyone / PEGI 3 (+ "Users interact").
- **Government / news / health / financial features:** Financial features = *none that provide loans or investment*; app has a wallet and Razorpay checkout for goods (declare "payments for physical goods").
- **Advertising ID:** declare "No".
- **Data deletion:** in‑app (Profile → Delete account) + web https://dealkr.com/delete-account.

## Data safety (declare exactly this)
Data is **encrypted in transit** (HTTPS, cert pinning). Users **can request deletion**. Nothing is sold. Sharing = only with service providers acting for us (Razorpay, Firebase, Cloudinary/uploads, SMS, Ola Maps), which Play does **not** count as "sharing".

| Data type | Collected | Shared | Purpose | Optional? |
|---|---|---|---|---|
| Phone number | Yes | No | Account, auth (OTP), order contact | Required |
| Name, email | Yes | No | Account, invoices, support | Optional |
| Address (delivery/pickup) | Yes | No | Fulfilment | Required to order |
| Approximate + precise location | Yes | No | Nearby stores, delivery address | Optional (foreground only) |
| Purchase history / orders | Yes | No | Fulfilment, support, legal records | Required |
| Payment info | **No** (handled by Razorpay hosted checkout; app never sees card/UPI details) — declare "Payments: processed by third party" | — | — | — |
| Photos & videos | Yes | No | Sell / repair / return evidence | Optional |
| Audio | Processed on device for voice search; video audio in sale/return clips | No | Search, evidence | Optional |
| Messages (in‑app chat) | Yes | No | Buyer/seller/support chat | Optional |
| Device or other IDs (FCM token, install ID) | Yes | No | Push notifications, fraud prevention | Required for push |
| App interactions, crash logs, diagnostics | Yes | No | Analytics + stability (Firebase Analytics/Crashlytics) | Required |
| Contacts / calendar / health / web history / SMS / call log | **No** | — | — | — |

## Release
- App signing: **Play App Signing ON**; upload `app-release.aab` signed with the upload key in `~/dealkr-signing/` (SHA‑1/SHA‑256 are in LAUNCH_CHECKLIST.md).
- Release notes (first release): "First release of Dealkr — shop phones & electronics, sell, repair and exchange."
- Countries: India. Pricing: Free.
- Declarations: `targetSdk 36` ✔; 16 KB page‑size compatible ✔ (rootbeer lib excluded).
