import 'package:dealker_app/features/promo/data/promo_samples.dart';

/// Where a home promo chip should go: its promo page when one is registered
/// for the chip id, otherwise the chip's own link. The server can also point a
/// chip straight at `/promo/<slug>`.
String promoLinkForChip(String chipId, String link) {
  if (link.startsWith('/promo/')) return link;
  final String? slug = kPromoChipPages[chipId];
  return slug == null ? link : '/promo/$slug';
}
