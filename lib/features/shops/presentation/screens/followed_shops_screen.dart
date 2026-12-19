import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import 'package:dealker_app/features/cart/presentation/widgets/cart_art.dart';
import 'package:dealker_app/features/shops/data/shop_summary.dart';
import 'package:dealker_app/features/shops/presentation/providers/shops_provider.dart';
import 'package:dealker_app/features/shops/presentation/screens/shops_list_screen.dart';
import 'package:dealker_app/features/shops/presentation/widgets/shop_widgets.dart';

/// Account → Followed shops: every shop the customer follows, one tap to open it or unfollow.
class FollowedShopsScreen extends ConsumerWidget {
  const FollowedShopsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<ShopSummary>> async = ref.watch(followedShopsProvider);
    final Map<String, bool> local = ref.watch(shopFollowProvider);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 16, 8),
              child: Row(children: <Widget>[
                GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/profile'),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(color: Color(0xFFF2F4F8), shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: kShopInk),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Followed shops',
                    style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 21, fontWeight: FontWeight.w800, color: kShopInk)),
              ]),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => ref.refresh(followedShopsProvider.future),
                child: async.when(
                  loading: () => const _Skeleton(),
                  error: (Object e, _) => ListView(children: <Widget>[
                    const SizedBox(height: 120),
                    Center(
                      child: TextButton(
                        onPressed: () => ref.invalidate(followedShopsProvider),
                        child: const Text('Could not load your shops. Tap to retry'),
                      ),
                    ),
                  ]),
                  data: (List<ShopSummary> all) {
                    // A shop unfollowed from here disappears right away.
                    final List<ShopSummary> list =
                        all.where((ShopSummary s) => local[s.id] ?? s.isFollowing).toList();
                    if (list.isEmpty) return const _Empty();
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 32),
                      itemCount: list.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFF0F2F7)),
                      itemBuilder: (BuildContext c, int i) => ShopListRow(shop: list[i]),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return ListView(children: <Widget>[
      const SizedBox(height: 64),
      const Center(child: CartArtImage(CartArt.shopFollow, size: 120, float: true)),
      const SizedBox(height: 18),
      const Center(
        child: Text('No followed shops yet',
            style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 18, fontWeight: FontWeight.w800, color: kShopInk)),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(40, 8, 40, 0),
        child: Text('Tap Follow on any shop to keep it here and find it quickly.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 13.5, height: 1.4, color: kShopMuted)),
      ),
      const SizedBox(height: 22),
      Center(
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: kShopInk, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13), shape: const StadiumBorder()),
          onPressed: () => context.push('/shops'),
          child: const Text('Browse shops', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    ]);
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  Widget _b(double w, double h, {bool circle = false}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
          color: const Color(0xFFF0F2F6),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(8)));

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF0F2F6),
      highlightColor: Colors.white,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: <Widget>[
          for (int i = 0; i < 6; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: <Widget>[
                _b(52, 52, circle: true),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[_b(150, 14), const SizedBox(height: 8), _b(100, 11)])),
                _b(76, 32),
              ]),
            ),
        ],
      ),
    );
  }
}
