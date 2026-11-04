@TestOn('browser')
library;

import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/categories/domain/entities/category_entity.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';
import 'package:dealker_app/features/categories/presentation/screens/categories_screen.dart';
import 'package:dealker_app/features/products/presentation/providers/product_list_provider.dart';
import 'package:dealker_app/shared/widgets/wide_storefront_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeProducts extends ProductListNotifier {
  @override
  Future<ProductListViewState> build(ProductListParams params) async =>
      const ProductListViewState(items: [], page: 1, hasMore: false);
}

void main() {
  testWidgets('wide category rail shows readable choices and switches feed',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          cartCountProvider.overrideWith((ref) => 0),
          categoryCollectionProvider.overrideWith((ref) async => const [
                CategoryEntity(
                    id: 'phones',
                    name: 'Phones',
                    sortOrder: 0,
                    isActive: true,
                    productCount: 0),
                CategoryEntity(
                    id: 'laptops',
                    name: 'Laptops',
                    sortOrder: 1,
                    isActive: true,
                    productCount: 0),
              ]),
          productListProvider(const ProductListParams(
                  categoryId: 'phones', title: 'Phones'))
              .overrideWith(FakeProducts.new),
          productListProvider(const ProductListParams(
                  categoryId: 'laptops', title: 'Laptops'))
              .overrideWith(FakeProducts.new),
        ],
        child: ScreenUtilInit(
            designSize: const Size(769, 692),
            minTextAdapt: true,
            builder: (_, __) => const MaterialApp(
                home: WideStorefrontScope(child: CategoriesScreen())))));
    await tester.pumpAndSettle();
    final rail = find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxWidth == 220);
    expect(rail, findsOneWidget);
    await tester.tap(find.text('Laptops'));
    await tester.pumpAndSettle();
    expect(find.text('Laptops'), findsWidgets);
    expect(find.text('No products in this aisle yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
