import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/wishlist/domain/entities/wishlist_entity.dart';
import 'package:dealker_app/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:dealker_app/shared/widgets/dealker_product_card.dart';

class _EmptyWishlist extends WishlistNotifier {
  @override
  Future<WishlistEntity> build() async => const WishlistEntity();
}

ProductEntity _p(
  String name, {
  double rating = 0,
  int reviews = 0,
  String? seller,
}) =>
    ProductEntity(
      id: name,
      name: name,
      slug: name,
      price: 1000,
      stockQuantity: 5,
      unit: 'pc',
      images: const <String>[],
      tags: const <String>[],
      isFeatured: false,
      isActive: true,
      totalSold: 0,
      avgRating: rating,
      ratingCount: reviews,
      soldBy: seller,
    );

void main() {
  test('rows nobody has data for are dropped and the card gets shorter', () {
    final List<ProductEntity> none = <ProductEntity>[_p('A'), _p('B')];
    final DealkerCardSlots slots = DealkerCardSlots.forProducts(none, 180);
    expect(slots.showRating, isFalse);
    expect(slots.showSold, isFalse);
    expect(slots.nameLines, 1);
    expect(slots.heightFor(180), lessThan(DealkerProductCard.heightFor(180)));
  });

  test('one rated product keeps the rating row for the whole list', () {
    final List<ProductEntity> mixed = <ProductEntity>[
      _p('A'),
      _p('B', rating: 4.4, reviews: 233, seller: 'CityMobiles'),
    ];
    final DealkerCardSlots slots = DealkerCardSlots.forProducts(mixed, 180);
    expect(slots.showRating, isTrue);
    expect(slots.showSold, isTrue);
    // Both rows kept; only the (short) names let the name block shrink to 1 line.
    expect(
      slots.heightFor(180),
      DealkerProductCard.heightFor(180, nameLines: 1),
    );
  });

  test('long names reserve two lines', () {
    final DealkerCardSlots slots = DealkerCardSlots.forProducts(
      <ProductEntity>[_p('Apple iPhone 15 Pro Max (256GB, Natural Titanium)')],
      160,
    );
    expect(slots.nameLines, 2);
  });

  testWidgets('a collapsed card renders at exactly its computed height',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 800);
    addTearDown(t.view.reset);
    final ProductEntity p = _p('Plain');
    final DealkerCardSlots slots =
        DealkerCardSlots.forProducts(<ProductEntity>[p], 180);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          wishlistProvider.overrideWith(_EmptyWishlist.new),
          cartItemQuantityProvider.overrideWith((ref, id) => 0),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: DealkerProductCard(
                  product: p,
                  width: 180,
                  nameLines: slots.nameLines,
                  showSoldRow: slots.showSold,
                  showRatingRow: slots.showRating,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(
      t.getSize(find.byType(DealkerProductCard)).height,
      slots.heightFor(180),
    );
  });
}
