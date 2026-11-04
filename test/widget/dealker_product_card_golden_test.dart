import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/wishlist/domain/entities/wishlist_entity.dart';
import 'package:dealker_app/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/shared/widgets/dealker_product_card.dart';

class _EmptyWishlist extends WishlistNotifier {
  @override
  Future<WishlistEntity> build() async => const WishlistEntity();
}

Future<void> _loadFont(String family, List<String> files) async {
  final FontLoader loader = FontLoader(family);
  for (final String f in files) {
    loader.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await loader.load();
}

ProductEntity _product({
  double price = 139999,
  double? salePrice = 119999,
  double rating = 4.8,
  int ratings = 2300,
  String? soldBy = 'TechHub Store',
  String? option = '256GB | Natural Titanium',
  List<String> badges = const <String>['NEW'],
  int stock = 12,
}) =>
    ProductEntity(
      id: 'p1',
      name: 'iPhone 15 Pro',
      slug: 'iphone-15-pro',
      price: price,
      salePrice: salePrice,
      stockQuantity: stock,
      unit: 'pc',
      images: const <String>[],
      tags: const <String>[],
      isFeatured: false,
      isActive: true,
      totalSold: 0,
      avgRating: rating,
      ratingCount: ratings,
      soldBy: soldBy,
      optionLabel: option,
      customBadges: badges,
    );

Future<void> _pump(WidgetTester tester, ProductEntity p, double width, {double dpr = 4}) async {
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = Size((width + 40) * dpr, (DealkerProductCard.heightFor(width) + 40) * dpr);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        wishlistProvider.overrideWith(_EmptyWishlist.new),
        cartItemQuantityProvider.overrideWith((ref, id) => 0),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF3F4F8),
          body: Center(child: RepaintBoundary(child: DealkerProductCard(product: p, width: width))),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('splitNameAndVariant', () {
    test('storage + colour', () {
      final r = splitNameAndVariant('Apple iPhone 15 (128GB, Blue)');
      expect(r.name, 'Apple iPhone 15');
      expect(r.variant, '128GB | Blue');
    });
    test('RAM / storage with a slash', () {
      final r = splitNameAndVariant('Redmi 12 5G (8GB/256GB)');
      expect(r.name, 'Redmi 12 5G');
      expect(r.variant, '8GB | 256GB');
    });
    test('pack size', () {
      final r = splitNameAndVariant('Pampers Pants Diapers M (76 count)');
      expect(r.variant, '76 count');
    });
    test('no parenthetical, or not a variant: untouched', () {
      expect(splitNameAndVariant('Atomic Habits - James Clear').variant, isNull);
      expect(splitNameAndVariant('Soap (a very long description that is clearly not a variant at all)').variant, isNull);
      expect(splitNameAndVariant('(Only brackets)').variant, isNull);
    });
  });

  setUpAll(() async {
    // Icon fonts (so icons render instead of boxes in the golden images).
    final FontLoader material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await material.load();
    for (final String f in <String>['Phosphor', 'Phosphor-Fill']) {
      final String family = f == 'Phosphor' ? 'PhosphorRegular' : 'PhosphorFill';
      final FontLoader l = FontLoader('packages/phosphoricons_flutter/$family')
        ..addFont(rootBundle.load('packages/phosphoricons_flutter/lib/fonts/$f.ttf'));
      await l.load();
    }
    await _loadFont('PlusJakartaSans', <String>[
      'PlusJakartaSans-Regular.ttf',
      'PlusJakartaSans-Medium.ttf',
      'PlusJakartaSans-SemiBold.ttf',
      'PlusJakartaSans-Bold.ttf',
      'PlusJakartaSans-ExtraBold.ttf',
    ]);
    await _loadFont('DMSans', <String>[
      'DMSans-Regular.ttf',
      'DMSans-Medium.ttf',
      'DMSans-SemiBold.ttf',
      'DMSans-Bold.ttf',
    ]);
  });

  testWidgets('full data card (240 wide)', (WidgetTester tester) async {
    await _pump(tester, _product(), 240);
    await expectLater(find.byType(DealkerProductCard), matchesGoldenFile('goldens/dealker_card_full.png'));
  });

  testWidgets('reference scale (484 logical x2 = 968 px, same as the design picture)', (WidgetTester tester) async {
    await _pump(tester, _product(), 484, dpr: 2);
    await expectLater(find.byType(DealkerProductCard), matchesGoldenFile('goldens/dealker_card_reference_scale.png'));
  });

  testWidgets('narrow grid card (176 wide)', (WidgetTester tester) async {
    await _pump(tester, _product(), 176);
    await expectLater(find.byType(DealkerProductCard), matchesGoldenFile('goldens/dealker_card_narrow.png'));
  });

  testWidgets('real-data shape: no seller / no rating / no MRP', (WidgetTester tester) async {
    await _pump(tester, _product(salePrice: null, rating: 0, ratings: 0, soldBy: null, option: null, badges: const <String>[]), 240);
    await expectLater(find.byType(DealkerProductCard), matchesGoldenFile('goldens/dealker_card_minimal.png'));
  });
}
