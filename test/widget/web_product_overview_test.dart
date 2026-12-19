import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/products/presentation/widgets/web_product_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'product overview shows real details and invokes purchase actions',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var added = false;
    var bought = false;
    const product = ProductEntity(
        id: 'p',
        name: 'Sample device',
        slug: 'device',
        price: 2500,
        salePrice: 2000,
        stockQuantity: 5,
        unit: 'pc',
        images: [],
        tags: [],
        isFeatured: false,
        isActive: true,
        totalSold: 0,
        soldBy: 'A seller');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WebProductOverview(
                product: product,
                onAdd: () => added = true,
                onBuy: () => bought = true,
                onWishlist: () {}))));
    expect(find.byTooltip('Add to wishlist'), findsOneWidget);
    expect(find.text('Check exchange value'), findsNothing);
    expect(find.text('Sample device'), findsWidgets); // breadcrumb + title
    expect(find.textContaining('2,000'), findsOneWidget);
    expect(find.textContaining('A seller'), findsOneWidget);
    await tester.tap(find.text('Add to cart'));
    await tester.tap(find.text('Buy now'));
    expect(added, isTrue);
    expect(bought, isTrue);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WebProductOverview(
                product: product,
                isWishlisted: true,
                onAdd: () {},
                onBuy: () {},
                onWishlist: () {}))));
    expect(find.byTooltip('Remove from wishlist'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    var exchanged = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: WebProductOverview(
        product: product,
        onAdd: () {},
        onBuy: () {},
        onWishlist: () {},
        onExchange: () => exchanged = true,
        exchangeMaxValue: 10000,
      ))),
    ));
    expect(find.textContaining('10,000'), findsOneWidget);
    await tester.tap(find.text('Check exchange value'));
    expect(exchanged, isTrue);
    expect(tester.takeException(), isNull);
  });
}
