import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/features/auctions/application/auction_browse.dart';
import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_ui.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/pay_countdown.dart';

/// Auctions the customer has won and not paid for yet. They are not cart items (the cart is shop products), so
/// they get their own strip above the cart: title, amount due, live countdown, "Pay now" → that auction.
class AuctionWinsBanner extends ConsumerWidget {
  const AuctionWinsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<AuctionView> wins =
        ref.watch(auctionWinsToPayProvider).asData?.value ??
            const <AuctionView>[];
    if (wins.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AU.amberSoft,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AU.amberText.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Auctions you won — pay to claim',
              style: jakarta(13.5.sp)),
          for (final AuctionView a in wins) ...<Widget>[
            SizedBox(height: 10.h),
            Row(children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(a.shortTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: dm(13.sp, w: FontWeight.w700, color: AU.ink)),
                    if (a.amountDue != null)
                      Text('${inr(a.amountDue!)} due',
                          style: dm(12.5.sp, color: AU.ink)),
                    if (a.partialAvailable)
                      Text('Partial payment available',
                          style: dm(11.5.sp,
                              w: FontWeight.w700, color: AU.ink)),
                    PayDueLine(a,
                        onExpired: () =>
                            ref.invalidate(auctionWinsToPayProvider)),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AU.indigo,
                    padding:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                    minimumSize: Size.zero),
                onPressed: () async {
                  await context.push('/auctions/${a.id}');
                  ref.invalidate(auctionWinsToPayProvider);
                },
                child: const Text('Pay now'),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
