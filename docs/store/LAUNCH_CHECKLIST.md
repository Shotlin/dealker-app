# Launch checklist — Dealkr customer app (30 Nov 2026)

## A. Done / ready in the repo
- [x] Release upload keystore created: `~/dealkr-signing/dealkr-upload.jks` (+ `key.properties`, copied to `android/key.properties`, git-ignored). **Back both up offline now** (password manager + USB). Lost key = Play upload-key reset request.
  - SHA-1 `B4:69:D6:71:8B:CF:B7:8E:54:91:A8:1C:0F:78:49:0D:07:2F:E3:48`
  - SHA-256 `A1:29:C1:19:A8:D5:44:53:32:1F:4D:D5:45:E1:7D:2F:4A:96:A6:61:C7:AD:B0:1B:B1:7D:FB:29:8F:B5:BD:A3`
- [x] Permissions audit (PERMISSIONS_AUDIT.md), unused storage/phone/overlay permissions removed, AD_ID removed.
- [x] Backend account deletion (migration 247, `/auth/account`, public OTP deletion endpoints) + in-app delete screen + `/delete-account`, `/privacy`, `/terms`, `/refund-policy` pages in dashboard.
- [x] Store text: GOOGLE_PLAY_LISTING.md, APPLE_APP_STORE.md, REVIEWER_NOTES.md.

## B. Needs YOU (cannot be invented)
1. Legal entity name, registered address, grievance officer (name/email/phone), governing-law city → set `NEXT_PUBLIC_LEGAL_*` env on the dashboard host (build fails while placeholders remain — by design).
2. DNS: done. `dealkr.com` and `api.dealkr.com` resolve (checked 5 Dec 2026). Only `.com` is owned.
3. Play Console developer account ($25 one-time) and Apple Developer Program (₹8,900/yr; team HLXW9VXQR2 exists in the project).
4. Razorpay: live keys + webhook secret on server; KYC approved.
5. Firebase: add the SHA-1/SHA-256 above to the Android app `com.dealkr.app`; download fresh `google-services.json` if it changes.
6. Confirm retention periods with your CA/lawyer (proposal in `STORE_COMPLIANCE_PLAN.md`).

## C. Server steps before pressing publish
- [ ] Deploy backend (migrations 246, 247 + pending): push to GitHub `main`, then `ssh -i ~/Downloads/dealkr.pem ubuntu@52.63.86.195 /opt/dealker/deploy.sh`.
- [ ] `app.env`: `ALLOW_DEMO_OTP=false`, `DEMO_OTP_PHONES=9000000001` (not `*`), live Razorpay keys, real SMS provider verified.
- [ ] Redeploy dashboard to the public host with legal env vars; check `https://dealkr.com/privacy` and `/delete-account` return 200.
- [ ] Test deletion end-to-end with a throwaway number (never the demo account).

## D. Build + submit
1. `cp .env.production.example .env.production` (fill Ola key) → build with Flutter 3.50.1:
   `flutter build appbundle --release --dart-define-from-file=.env.production`
2. Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console → Internal testing first → install on a real phone, run through: login, browse, cart, COD order, sell, delete-account on a test number.
3. Fill listing/forms from GOOGLE_PLAY_LISTING.md, upload graphics from `docs/store/graphics/`, submit to Production.
4. iOS: needs full Xcode build on this Mac (`flutter build ipa`), upload via Transporter/Xcode, then App Store Connect from APPLE_APP_STORE.md.
