import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:dealker_app/core/errors/failure.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/search/domain/entities/search_result_entity.dart';
import 'package:dealker_app/features/search/domain/repositories/search_repository.dart';
import 'package:dealker_app/features/search/presentation/providers/popular_searches_provider.dart';
import 'package:dealker_app/features/search/presentation/providers/search_provider.dart';
import 'package:dealker_app/features/search/presentation/screens/search_screen.dart';
import 'package:dealker_app/features/wishlist/domain/entities/wishlist_entity.dart';
import 'package:dealker_app/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:dealker_app/shared/entities/pagination_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class SearchFixture implements SearchRepository {
  final requests = <String>[];
  final pending = <Completer<Either<Failure, SearchResultEntity>>>[];
  @override
  Future<Either<Failure, SearchResultEntity>> searchProducts(
      {required String query, int page = 1, int limit = 20}) {
    requests.add('$query:$page');
    if (page > 1) {
      final c = Completer<Either<Failure, SearchResultEntity>>();
      pending.add(c);
      return c.future;
    }
    final product = ProductEntity(
        id: query,
        name: '$query phone',
        slug: query,
        price: 1000,
        stockQuantity: 2,
        unit: 'pc',
        images: const [],
        tags: const [],
        isFeatured: false,
        isActive: true,
        totalSold: 0,
        soldBy: 'Shop',
        optionCount: 2);
    return Future.value(Right(SearchResultEntity(
        products: [product],
        total: 2,
        pagination: const PaginationEntity(
            page: 1, limit: 1, total: 2, totalPages: 2))));
  }

  @override
  Future<void> clearHistory() async {}
  @override
  Future<void> deleteHistory(String query) async {}
  @override
  List<String> getHistory() => [];
  @override
  Future<void> saveHistory(String query) async {}
}

class FakeWishlist extends WishlistNotifier {
  @override
  Future<WishlistEntity> build() async => const WishlistEntity();
}

void main() {
  testWidgets('new query loads more while an earlier page remains pending',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = SearchFixture();
    await tester.pumpWidget(ProviderScope(
        overrides: [
          searchRepositoryProvider.overrideWithValue(repo),
          categoryCollectionProvider.overrideWith((ref) async => []),
          popularSearchesProvider.overrideWith((ref) async => []),
          cartCountProvider.overrideWith((ref) => 0),
          wishlistProvider.overrideWith(FakeWishlist.new),
        ],
        child: ScreenUtilInit(
            designSize: const Size(923, 692),
            builder: (_, __) =>
                const MaterialApp(home: SearchScreen(initialQuery: 'alpha')))));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.requests, contains('alpha:2'));
    await tester.enterText(find.byType(TextField), 'beta');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.requests, contains('beta:2'));
    repo.pending.first.complete(const Right(SearchResultEntity(total: 99)));
    await tester.pump();
    expect(find.text('beta phone'), findsOneWidget);
    expect(find.text('alpha phone'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
