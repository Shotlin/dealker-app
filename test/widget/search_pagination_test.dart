import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/search/domain/search_filters.dart';
import 'package:dealker_app/features/search/presentation/widgets/search_results_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('short initial results request the next page', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var requests = 0;
    const product = ProductEntity(
      id: 'p',
      name: 'Phone',
      slug: 'phone',
      price: 1000,
      stockQuantity: 2,
      unit: 'pc',
      images: [],
      tags: [],
      isFeatured: false,
      isActive: true,
      totalSold: 0,
      soldBy: 'Store',
    );
    await tester.pumpWidget(ProviderScope(
        child: ScreenUtilInit(
      designSize: const Size(923, 692),
      builder: (_, __) => MaterialApp(
          home: Scaffold(
              body: SearchResultsView(
        query: 'phone',
        products: const [product],
        count: 20,
        sort: SearchSort.relevance,
        filters: const SearchFilters(),
        hasMore: true,
        loadingMore: false,
        loadMoreFailed: false,
        onLoadMore: () => requests++,
        onSort: () {},
        onFilter: () {},
        onToggleInStock: () {},
      ))),
    )));
    await tester.pump();
    expect(requests, 1);
    expect(tester.takeException(), isNull);
  });
}
