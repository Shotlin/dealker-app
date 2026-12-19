// The seller's product video (API field `video_url`) must reach the product
// page: parsed into the entity and shown as the last gallery page.
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_providers.dart';
import 'package:dealker_app/features/products/data/models/product_model.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/products/presentation/providers/product_store_info_provider.dart';
import 'package:dealker_app/features/products/presentation/widgets/product_detail_marketplace.dart';
import 'package:dealker_app/features/wishlist/presentation/providers/wishlist_ids_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({String? video}) => <String, dynamic>{
      'id': 'p1',
      'name': 'Apple iPhone 17 PRO (256GB)',
      'slug': 'apple-iphone-17-pro',
      'price': 95000,
      'stock_quantity': 1,
      'unit': 'pc',
      'images': <String>[
        'https://example.com/a.jpg',
        'https://example.com/b.jpg',
      ],
      'tags': <String>[],
      'is_featured': false,
      'is_active': true,
      'total_sold': 0,
      if (video != null) 'video_url': video,
    };

void main() {
  test('video_url is mapped to the entity (and absent when not sent)', () {
    final ProductEntity with_ = ProductModel.fromJson(
            _json(video: 'https://example.com/v.mp4'))
        .toEntity();
    expect(with_.videoUrl, 'https://example.com/v.mp4');
    expect(ProductModel.fromJson(_json()).toEntity().videoUrl, isNull);
  });

  Future<void> pump(WidgetTester t, ProductEntity p) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          wishlistIdsProvider.overrideWithValue(<String>{}),
          cartCountProvider.overrideWithValue(0),
          productStoreInfoProvider.overrideWith((ref, id) async => null),
          exchangeForProductProvider
              .overrideWith((ref, id) async => ExchangeOffer.none),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PdpHead(
                  product: p,
                  onBack: () {},
                  onWishlist: () {},
                  onCart: () {},
                  onExchange: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump();
  }

  testWidgets('gallery counts the video as an extra page and marks it',
      (WidgetTester t) async {
    await pump(
        t,
        ProductModel.fromJson(_json(video: 'https://example.com/v.mp4'))
            .toEntity());
    expect(find.text('1/3'), findsOneWidget);
    await t.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await t.pumpAndSettle();
    await t.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pdp-video-play')),
        findsOneWidget);
  });

  testWidgets('without a video the gallery is unchanged',
      (WidgetTester t) async {
    await pump(t, ProductModel.fromJson(_json()).toEntity());
    expect(find.text('1/2'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pdp-video-play')), findsNothing);
  });
}
