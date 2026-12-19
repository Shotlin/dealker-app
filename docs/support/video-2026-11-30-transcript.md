# Video 2026-11-30 (WhatsApp, 37 s) — local Whisper transcript

Transcribed locally with faster-whisper `small` (int8) in `~/whisper-env`; the video never left this Mac. Frames extracted with ffmpeg.

## Quality warning
The Hindi pass is mostly garbled (small model, noisy room). Only the English translation pass is usable. Treat the "what the user says" list as a best reading, not exact words.

## Raw output (auto-detect = Hindi 0.97, forced hi, and task=translate)
```
[2026-11-30 22:10:49.076] [ctranslate2] [thread 887393] [warning] Tip: experimental MPS backend is available and often 2x+ faster than CPU on Apple Silicon (varies by workload and hardware). Try device="mps".
  mel_spec = self.mel_filters @ magnitudes
  mel_spec = self.mel_filters @ magnitudes
  mel_spec = self.mel_filters @ magnitudes
== transcribe None hi 0.97
[0.0-30.0]  अद्याना नाँदित आप साचाना नहीं तो आआप �警़ाईना लगते पहले लिए लिए णुवाआए नहींग, तो ट्यागाआ ही अप शाचागा, ठिमेग घरे बलग मुदिनी किखा और लेए, चिवाआ नहींग भी बिडियो अच़ कराईख चोईगै लिए आपने साचा�
[30.0-33.0]  अब इस में दोई अप्षन आद़े हैं फिर्टियो का हैं
[35.0-37.0]  दिखने रहा है आप विछ
== transcribe hi hi 1
[0.0-4.0]  वह देश्याग मैए प्रच़ा करता तेंबाः प्रकटा आख्छ नदीखा आप प्रोट ataj아요.
[4.0-10.4]  ःमें नहीं गए हैसे लिए मी आद गर दिस करडी हैत गी वह देश्याखाग ती च्हुर ओर
[10.4-11.4]  एक वो
[16.2-17.4]  आईव्पून
[20.3-22.8]  आईव्पुन 17%- 256
[26.2-27.8]  ये लिएको ये आगया
[30.2-33.0]  आब इस में 2 उब्शन आए बिुल्ँ काई है
[35.5-37.3]  दिकनी राया अप वो कुछ
== translate None hi 0.97
[0.0-12.0]  I have added a new product in this video, but it is not showing in the customer app.
[13.0-23.0]  iPhone 17 Pro 256
[23.0-29.0]  now you can see the video
[29.0-33.0]  now you can see the video
[33.0-37.0]  now you can see the video
```

## What the user seems to say (best reading)
- "I added a new product (video shows vendor side), but it is not showing in the customer app."
- Then names the product: **iPhone 17 Pro 256**, and "now you can see the video" (repeated, probably the Whisper hallucinating at the end; the user may be saying the product video is/ isn't visible).

## Screens in the frames (in order)
1. Vendor app: product *Photos & Video* editor (3 photos + 1 video, Save Changes, notice "changing photos sends the product for review again").
2. Vendor product page: "Apple iPhone 17 PRO", ₹95,000, "Your product is live", Update Anytime list; Devices & QC; Product details show Model **iPhone 15**, Storage **128GB** (while title says 17 Pro 256GB).
3. Vendor "My Products": All(1) / Live(1) — Apple iPhone 17 PRO (256GB), ₹95,000.
4. Customer app (second phone UI): Account screen, then Home, search screen with voice-search mic permission prompt, "Browse by category", search box typing "iPhone 17" -> long skeleton/loading (~10 s) -> "iPhone 17 Pro 256" -> result card -> "Opening product…" -> product detail (3 photo thumbnails, ₹95,000, Add to Cart / Buy Now, exchange banner ₹63,150, QC report), full-screen gallery "3/3", Specifications (Model iPhone 15, 128GB), Similar Products.

## Live API check (read-only)
`/products/search?q=iPhone 17`, `iPhone 17 Pro`, `iPhone 17 Pro 256` each return the product now; the product detail has 3 images and **no video field**; `/products?search=iPhone 17 Pro 256` (the other list endpoint) returns 0.
