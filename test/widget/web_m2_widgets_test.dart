import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/web_service_tiles.dart';
import 'package:dealker_app/shared/widgets/web_product_card.dart';
import 'package:dealker_app/shared/widgets/web_deal_module.dart';
import 'package:dealker_app/shared/widgets/web_quad_cards.dart';
import 'package:dealker_app/shared/widgets/web_brands_row.dart';
import 'package:dealker_app/shared/widgets/web_product_sections.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';
import 'package:dealker_app/shared/widgets/web_manifest_sections.dart';
import 'package:dealker_app/features/home/presentation/widgets/shops_nearby_section.dart';
import 'package:dealker_app/features/shops/presentation/providers/shops_provider.dart';
import 'package:dealker_app/features/shops/data/shop_summary.dart';
import 'package:dealker_app/core/theme/remote_theme_model.dart';
import 'package:dealker_app/core/theme/remote_theme_provider.dart';
import 'package:dealker_app/features/categories/domain/entities/category_entity.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';

const product = ProductEntity(
    id: '1',
    name: 'Phone',
    slug: 'phone',
    price: 1000,
    stockQuantity: 2,
    unit: '',
    images: [],
    tags: [],
    isFeatured: false,
    isActive: true,
    totalSold: 0);

class TestFollowNotifier extends ShopFollowNotifier {
  static String? tapped;
  @override
  Future<void> toggle(BuildContext context, ShopSummary shop) async {
    tapped = shop.id;
  }
}

void main() {
  void size(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('service tiles navigate and use three tablet columns',
      (tester) async {
    size(tester, 800);
    final routes = <String>[];
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            home: Scaffold(body: WebServiceTiles(onNavigate: routes.add)))));
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(6));
    expect(tester.getCenter(find.text('Auctions')).dy,
        greaterThan(tester.getCenter(find.text('Repair')).dy));
    for (final service in WebServiceTiles.services) {
      await tester.tap(find.text(service.$1));
    }
    expect(routes, WebServiceTiles.services.map((s) => s.$2).toList());
  });
  testWidgets('product card uses only real rating and discounts',
      (tester) async {
    size(tester, 1200);
    Future<void> show(ProductEntity p) => tester.pumpWidget(MaterialApp(
        home: Scaffold(body: WebProductCard(product: p, onTap: () {}))));
    await show(product);
    expect(find.text('₹1,000'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    await show(
        product.copyWith(salePrice: 750, avgRating: 4.5, ratingCount: 12));
    expect(find.text('-25%'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.text('₹750'), findsOneWidget);
  });
  testWidgets('price chips show both label parts and scroll', (tester) async {
    size(tester, 768);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WebProductSection(
                title: 'Shop by price',
                products: const [],
                config: {
          'tabs': List.generate(
              10,
              (i) => {
                    'label': 'Under',
                    'sub_label': '₹${i + 1},999',
                  }),
        }))));
    expect(find.text('Under ₹1,999'), findsOneWidget);
    expect(
        tester
            .getSize(find.ancestor(
                of: find.text('Under ₹1,999'),
                matching: find.byType(OutlinedButton)))
            .height,
        40);
    await tester.ensureVisible(find.text('Under ₹10,999'));
    await tester.pumpAndSettle();
    expect(find.text('Under ₹10,999'), findsOneWidget);
    await tester.tap(find.text('Under ₹10,999'));
    await tester.pump();
    final button = tester.widget<OutlinedButton>(find.ancestor(
        of: find.text('Under ₹10,999'), matching: find.byType(OutlinedButton)));
    expect(button.style!.backgroundColor!.resolve({}), const Color(0xFF001F5F));
  });
  testWidgets('deal countdown requires an end time', (tester) async {
    size(tester, 1200);
    Widget module(DateTime? end) => MaterialApp(
        home: Scaffold(
            body: WebDealModule(
                title: 'Deals',
                products: const [product],
                viewAllRoute: '/categories',
                endsAt: end)));
    await tester.pumpWidget(module(null));
    expect(find.textContaining('Ends in'), findsNothing);
    await tester
        .pumpWidget(module(DateTime.now().add(const Duration(hours: 1))));
    expect(find.textContaining('Ends in'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('quad card hides a category with fewer than two image tiles',
      (tester) async {
    size(tester, 1200);
    final tab = TabThemeEntry(
        storeKey: 'mobile',
        tabId: 'parent',
        themeId: null,
        tabKey: 'parent',
        tabLabel: 'Parent',
        tabIconUrl: null,
        tabTextColor: Colors.black,
        tabOrder: 0,
        variant: 'A',
        themeData: RemoteTheme.defaults());
    await tester.pumpWidget(ProviderScope(overrides: [
      categoryCollectionProvider.overrideWith((ref) async => [
            const CategoryEntity(
                id: 'parent',
                name: 'Parent',
                sortOrder: 0,
                isActive: true,
                productCount: 0),
            const CategoryEntity(
                id: 'child',
                name: 'Child',
                sortOrder: 0,
                isActive: true,
                productCount: 0,
                parentId: 'parent',
                imageUrl: 'https://example.test/image.png'),
          ]),
      categoryProductShelfProvider.overrideWith((ref, request) async => []),
      tabThemesSnapshotProvider.overrideWith((ref) => null),
      tabThemesProvider.overrideWith((ref) async => TabThemesResponse(
          storeKey: 'mobile', etag: null, tabs: [tab], tabMap: const {})),
    ], child: const MaterialApp(home: Scaffold(body: WebQuadCards()))));
    await tester.pump();
    expect(find.text('Parent'), findsNothing);
  });
  testWidgets(
      'shops show six cards, three per tablet row, and use follow notifier',
      (tester) async {
    size(tester, 800);
    final shops = List.generate(
        6,
        (i) => ShopSummary(
            id: '$i',
            name: 'Shop $i',
            vendorName: '',
            city: 'Delhi',
            rating: 4.6,
            ratingCount: 12,
            productCount: 2,
            followerCount: 0,
            isFollowing: false,
            isVerified: false));
    await tester.pumpWidget(ProviderScope(
        overrides: [
          nearbyShopsProvider.overrideWith((ref, limit) async => shops),
          shopFollowProvider.overrideWith(TestFollowNotifier.new),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: WebHomeViewport(
                    width: 800,
                    child:
                        ShopsNearbySection(config: kShopsNearbyDefaults))))));
    await tester.pump();
    expect(find.text('Follow'), findsNWidgets(6));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(6));
    expect(find.text('4.6'), findsNWidgets(6));
    expect(find.textContaining('★'), findsNothing);
    expect(tester.getTopLeft(find.text('Shop 3')).dy,
        greaterThan(tester.getTopLeft(find.text('Shop 0')).dy));
    await tester.tap(find.text('Follow').first);
    expect(TestFollowNotifier.tapped, '0');
  });
  testWidgets('compact product card only shows real discounts', (tester) async {
    size(tester, 1200);
    Future<void> show(ProductEntity p) => tester.pumpWidget(MaterialApp(
        home:
            Scaffold(body: WebProductCard.compact(product: p, onTap: () {}))));
    await show(product);
    expect(find.textContaining('% off'), findsNothing);
    await show(product.copyWith(salePrice: 750));
    expect(find.text('25% off'), findsOneWidget);
  });
  testWidgets('brand tiles use section data and wrap on tablet',
      (tester) async {
    size(tester, 800);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: WebBrandsRow(config: {
      'cards': [
        {'logo_url': 'assets/web/service/shop.png', 'caption': 'Offer'},
        {'logo_url': 'assets/web/service/shop.png'},
        {'logo_url': 'assets/web/service/shop.png'},
        {'logo_url': 'assets/web/service/shop.png'},
        {'logo_url': 'assets/web/service/shop.png'},
      ]
    }))));
    expect(find.text('Top brands'), findsOneWidget);
    expect(find.text('Offer'), findsOneWidget);
    final tiles = tester.widgetList<InkWell>(find.byType(InkWell)).toList();
    expect(tiles.length, 5);
  });
  testWidgets('phone hides new widgets before reading providers',
      (tester) async {
    size(tester, 390);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            home: Scaffold(
                body: Column(children: [
      const WebServiceTiles(),
      WebProductCard(product: product, onTap: () {}),
      const WebQuadCards(),
      const WebBrandsRow(config: {
        'cards': [
          {'logo_url': 'x'}
        ]
      }),
      const WebProductCarousel(
          title: 'Recommendations', products: [product], route: '/categories'),
      const WebProductGrid(
          title: 'Products', products: [product], route: '/categories'),
      const WebDealModule(
          title: 'Deals', products: [product], viewAllRoute: '/categories'),
    ])))));
    expect(find.text('Wallet'), findsNothing);
    expect(find.text('Phone'), findsNothing);
    expect(find.text('Deals'), findsNothing);
    expect(find.text('Top brands'), findsNothing);
    expect(find.text('Recommendations'), findsNothing);
  });
}
