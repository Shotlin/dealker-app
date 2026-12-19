import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/promo/data/promo_products.dart';
import 'package:dealker_app/features/promo/data/promo_samples.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';
import 'package:dealker_app/features/promo/presentation/screens/promo_page_screen.dart';
import 'package:dealker_app/features/promo/presentation/widgets/promo_hero.dart';
import 'package:dealker_app/features/promo/promo_links.dart';

const String _dealId = '5438a577-0eea-48c9-8223-b27c8d154424';

PromoProduct _p(
  String id,
  String name,
  double price, {
  double? sale,
  int stock = 10,
  String condition = 'NEW',
}) =>
    PromoProduct(
      ProductEntity(
        id: id,
        name: name,
        slug: id,
        price: price,
        salePrice: sale,
        stockQuantity: stock,
        unit: 'pc',
        images: const <String>[],
        tags: const <String>[],
        isFeatured: false,
        isActive: true,
        totalSold: 0,
        brand: 'Apple',
        soldBy: 'Dealkr Official',
      ),
      condition,
    );

// Shapes copied from the live /products/search?q=apple response (2026-12-19).
final List<PromoProduct> _fixture = <PromoProduct>[
  _p(_dealId, 'Apple iPhone 15 Pro (256GB, Natural Titanium)', 127900),
  _p('i16e', 'Apple iPhone 16e (128GB, Black)', 74900, sale: 69900),
  _p('i15a', 'Apple iPhone 15 (128GB, Blue)', 69900),
  _p('i15a2', 'Apple iPhone 15 (128GB, Blue)',
      72000), // same phone, pricier seller
  _p('i15b', 'Apple iPhone 15 (128GB, Blue)', 64000,
      condition: 'USED_LIKE_NEW', stock: 1),
  _p('i15c', 'Apple iPhone 15 (128GB, Blue)', 30000,
      condition: 'USED_GOOD', stock: 1),
  _p('pods', 'Apple AirPods Pro 3', 22900),
  _p('adapter',
      'Apple 20W USB-C Power Charging Adapter (iPhone, iPad, AirPods)', 1900),
  _p('watch', 'Apple Watch Series 9 GPS 45mm', 32999),
  _p('i13', 'Apple iPhone 13 mini (128GB, Blue)', 38500,
      condition: 'REFURBISHED', stock: 3),
  _p('i15sold', 'Apple iPhone 15 (128GB)', 35000,
      condition: 'USED_GOOD', stock: 0),
];

Future<void> _pumpPage(WidgetTester tester, PromoPage page) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(402, 874);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        promoSourceProvider
            .overrideWith((ref, PromoSource s) async => _fixture),
        cartItemQuantityProvider.overrideWith((ref, id) => 0),
      ],
      child: MaterialApp(home: PromoPageView(page: page)),
    ),
  );
  // Never pumpAndSettle: the hero loops forever.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

PromoPage get _apple => PromoPage.fromJson(kPromoSamplePages['apple-days']!);

void main() {
  group('schema', () {
    test('Apple Days sample parses into typed blocks in order', () {
      expect(
        _apple.blocks.map((PromoBlock b) => b.runtimeType).toList(),
        <Type>[
          HeroBlock,
          OfferStripBlock,
          HeroDealBlock,
          RailBlock,
          RailBlock,
          RailBlock,
          GridBlock,
        ],
      );
      final HeroBlock hero = _apple.blocks.first as HeroBlock;
      expect(hero.title, 'Apple Days');
      expect(hero.highlight, 'Up to 50% off');
      expect(hero.endsAt, isNotNull);
      expect((_apple.blocks.last as GridBlock).chips.length, 7);
    });

    test('unknown block types are kept but inert', () {
      final PromoPage p = PromoPage.fromJson(<String, dynamic>{
        'slug': 'x',
        'title': 'X',
        'blocks': <Map<String, dynamic>>[
          <String, dynamic>{'type': 'spinWheel3000', 'id': 'a'},
          <String, dynamic>{'type': 'text', 'title': 'Hello'},
        ],
      });
      expect(p.blocks.first, isA<UnknownBlock>());
      expect((p.blocks[1] as TextBlock).title, 'Hello');
    });

    test('colours parse from #RRGGBB and fall back on junk', () {
      expect(parsePromoColor('#FFC400', Colors.black), const Color(0xFFFFC400));
      expect(parsePromoColor('nope', Colors.black), Colors.black);
    });
  });

  group('filter', () {
    test('dedupes one listing per name + condition, cheapest in stock', () {
      final List<PromoProduct> out = applyPromoFilter(
          _fixture, const PromoFilter(match: <String>['iphone 15 (']));
      // New blue, like-new blue, good blue, and the sold-out good 128GB.
      expect(out.map((PromoProduct p) => p.product.id),
          <String>['i15a', 'i15b', 'i15c', 'i15sold']);
    });

    test('USED matches every USED_* grade; NEW excludes pre-owned', () {
      final List<PromoProduct> used = applyPromoFilter(
          _fixture, const PromoFilter(conditions: <String>['USED']));
      expect(used.every((PromoProduct p) => p.condition.startsWith('USED_')),
          isTrue);
      final List<PromoProduct> fresh = applyPromoFilter(
          _fixture, const PromoFilter(conditions: <String>['NEW']));
      expect(fresh.every((PromoProduct p) => p.isNew), isTrue);
    });

    test('excludes keep accessories out of the AirPods / iPhone chips', () {
      final GridBlock grid = _apple.blocks.last as GridBlock;
      for (final PromoFilterChip chip in grid.chips.where(
          (PromoFilterChip c) => c.label == 'AirPods' || c.label == 'iPhone')) {
        final List<String> ids = applyPromoFilter(_fixture, chip.filter)
            .map((PromoProduct p) => p.product.id)
            .toList();
        expect(ids, isNot(contains('adapter')), reason: chip.label);
      }
    });

    test('price bounds and in-stock', () {
      final List<PromoProduct> out = applyPromoFilter(
        _fixture,
        const PromoFilter(maxPrice: 35000, inStockOnly: true),
      );
      expect(out.map((PromoProduct p) => p.product.id),
          <String>['i15c', 'pods', 'adapter', 'watch']);
    });
  });

  test('only the Apple chip is redirected to its promo page', () {
    expect(promoLinkForChip('chip_apple', '/categories/x/products'),
        '/promo/apple-days');
    expect(promoLinkForChip('chip_exchange', '/categories/x/products'),
        '/categories/x/products');
  });

  group('rendering', () {
    testWidgets(
        'hero, offers, deal and first rail render from real-shaped data',
        (WidgetTester tester) async {
      await _pumpPage(tester, _apple);

      expect(find.text('Apple Days'), findsWidgets);
      expect(find.text('Up to 50% off'), findsOneWidget);
      expect(find.text('APPLE STORE'), findsOneWidget);
      expect(find.text('Ends in'), findsOneWidget);
      expect(find.text('Shop all deals'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Sell your old phone'), findsOneWidget);
      expect(find.text('Deal of the day'), findsOneWidget);
      expect(find.text('Apple iPhone 15 Pro'), findsWidgets);
      expect(find.text('₹1,27,900'), findsWidgets);
      expect(find.text('Add to cart'), findsOneWidget);
    });

    testWidgets(
        'discount badge and struck MRP only when the listing has a sale price',
        (WidgetTester tester) async {
      await _pumpPage(tester, _apple);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Latest iPhones'), findsOneWidget);
      // iPhone 16e: 74,900 → 69,900 = 7% off, MRP struck through.
      expect(find.text('7% OFF'), findsOneWidget);
      expect(find.text('₹69,900'), findsWidgets);
      final Text mrp = tester.widget<Text>(find.text('₹74,900'));
      expect(mrp.style?.decoration, TextDecoration.lineThrough);
      // No invented discount for full-price items.
      expect(find.text('0% OFF'), findsNothing);
    });

    testWidgets('grid chips filter and pre-owned listings are labelled',
        (WidgetTester tester) async {
      await _pumpPage(tester, _apple);
      await tester.tap(find.text('Shop all deals'));
      // The CTA steps down frame by frame until the grid is built, then glides.
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('All Apple deals'), findsOneWidget);
      final Finder chipBar = find.ancestor(
        of: find.text('AirPods'),
        matching: find.byType(ListView),
      );
      expect(chipBar, findsOneWidget);

      await tester.tap(find.text('AirPods'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('1 products'), findsOneWidget);
      expect(find.text('Apple AirPods Pro 3'), findsWidgets);

      await tester.dragUntilVisible(
          find.text('Pre-owned'), chipBar, const Offset(-120, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Pre-owned'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('4 products'), findsOneWidget);
      expect(find.text('Refurbished'), findsWidgets);
      expect(find.text('Pre-owned · Like new'), findsWidgets);
    });

    testWidgets('countdown says the offer ended once past endsAt',
        (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PromoCountdown(
              endsAt: DateTime.now().subtract(const Duration(hours: 1))),
        ),
      ));
      expect(find.text('Offer ended'), findsOneWidget);
    });

    testWidgets('countdown ticks every second', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PromoCountdown(
              endsAt: DateTime.now().add(const Duration(hours: 2))),
        ),
      ));
      expect(find.text('01'), findsOneWidget); // hours
      expect(find.text('Ends in'), findsOneWidget);
    });
  });

  group('server page', () {
    Future<PromoPage?> load(
      String slug,
      void Function(RequestOptions, RequestInterceptorHandler) reply,
    ) async {
      final Dio dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: reply));
      final ProviderContainer c = ProviderContainer(
          overrides: [dioClientProvider.overrideWithValue(dio)]);
      addTearDown(c.dispose);
      final sub = c.listen(promoPageProvider(slug), (_, __) {});
      addTearDown(sub.close);
      return c.read(promoPageProvider(slug).future);
    }

    DioException fail(RequestOptions o, int status, [Object? body]) =>
        DioException(
          requestOptions: o,
          response: Response<dynamic>(
              requestOptions: o, statusCode: status, data: body),
        );

    test('the published page wins over the bundled copy', () async {
      final PromoPage? page = await load(
          'apple-days',
          (o, h) => h.resolve(Response<dynamic>(requestOptions: o, data: {
                'data': {'slug': 'apple-days', 'title': 'From server'}
              })));
      expect(page!.title, 'From server');
    });

    test('a taken-down page stays down', () async {
      final PromoPage? page = await load(
          'apple-days',
          (o, h) => h.reject(fail(o, 404, {'code': 'PROMO_NOT_LIVE'})));
      expect(page, isNull);
    });

    test('a server without the feature falls back to the bundled page',
        () async {
      final PromoPage? page =
          await load('apple-days', (o, h) => h.reject(fail(o, 404)));
      expect(page!.title, 'Apple Days');
    });

    test('a chip linked from the dashboard beats the built-in mapping', () {
      expect(promoLinkForChip('chip_apple', '/promo/vivo-week'),
          '/promo/vivo-week');
    });
  });
}
