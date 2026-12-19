# Reviewer notes (paste into Play "App access" + App Store "Notes")

Dealkr uses phone‑number OTP login (no password).

**Demo account:** phone `9000000001` · OTP `123456` (works without SMS).
Guest browsing works without login. Checkout, wallet, sell, repair and chat need login.

**Payments:** Razorpay hosted checkout. Reviewers can pay with Cash on Delivery, or use Razorpay test cards only if the live keys are in test mode. No real money is needed to review.

**Location:** optional; used to show nearby stores and fill the delivery address. Camera/photos/microphone: only when you attach photos/videos to a sale, repair or return, or use voice search.

**Account deletion:** Profile → Delete account (in app), or https://dealkr.com/delete-account. Do **not** delete the demo account — the delete screen refuses it by design; use any other number to test deletion.

**Support:** support@dealkr.com · +91 70117 49005.

> SERVER NOTE (owner): after launch set `ALLOW_DEMO_OTP=false` and `DEMO_OTP_PHONES=9000000001` only (remove `*`) so only the reviewer account keeps the fixed OTP.
