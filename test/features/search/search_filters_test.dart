import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/search/domain/search_filters.dart';

ProductEntity _p(
  String id,
  String name, {
  double price = 1000,
  double? sale,
  int stock = 5,
  String? brand,
  double rating = 0,
  int reviews = 0,
  int sold = 0,
}) =>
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
      totalSold: sold,
      brand: brand,
      avgRating: rating,
      ratingCount: reviews,
    );

void main() {
  final List<ProductEntity> products = <ProductEntity>[
    _p(
      '1',
      'Apple iPhone 15 (128GB, Blue)',
      price: 69900,
      sale: 62900,
      rating: 4.5,
      reviews: 20,
      sold: 5,
    ),
    _p('2', 'Apple iPhone 14 (128GB, Midnight)', price: 52999, sold: 9),
    _p(
      '3',
      'Spigen Ultra Hybrid Case for iPhone 15',
      price: 1199,
      rating: 4.4,
      reviews: 233,
      sold: 97,
    ),
    _p('4', 'Samsung Galaxy S24', price: 74999, stock: 0, brand: 'Samsung'),
  ];

  test('brandOf prefers the catalogue brand, else the first word', () {
    expect(brandOf(products[0]), 'Apple');
    expect(brandOf(products[3]), 'Samsung');
  });

  test('brandFacets counts brands, biggest first', () {
    final List<BrandFacet> f = brandFacets(products);
    expect(f.first.name, 'Apple');
    expect(f.first.count, 2);
    expect(
      f.map((BrandFacet b) => b.name),
      containsAll(<String>['Spigen', 'Samsung']),
    );
  });

  test('filters combine: brand + price + rating + stock', () {
    List<String> ids(SearchFilters f) =>
        applySearch(products, f, SearchSort.relevance)
            .map((ProductEntity p) => p.id)
            .toList();

    expect(
      ids(const SearchFilters(brands: <String>{'apple'})),
      <String>['1', '2'],
    );
    expect(ids(const SearchFilters(maxPrice: 20000)), <String>['3']);
    expect(
      ids(const SearchFilters(minPrice: 50000, maxPrice: 100000)),
      <String>['1', '2', '4'],
    );
    expect(ids(const SearchFilters(minRating: 4)), <String>['1', '3']);
    expect(
      ids(const SearchFilters(inStockOnly: true)),
      <String>['1', '2', '3'],
    );
    expect(
      ids(
        const SearchFilters(
          brands: <String>{'Apple'},
          minRating: 4,
          inStockOnly: true,
        ),
      ),
      <String>['1'],
    );
  });

  test('price filter uses the sale price', () {
    expect(
      applySearch(
        products,
        const SearchFilters(maxPrice: 63000),
        SearchSort.relevance,
      ).map((ProductEntity p) => p.id),
      contains('1'),
    );
  });

  test('sorting', () {
    List<String> order(SearchSort s) =>
        applySearch(products, const SearchFilters(), s)
            .map((ProductEntity p) => p.id)
            .toList();
    expect(order(SearchSort.relevance), <String>['1', '2', '3', '4']);
    expect(order(SearchSort.priceLow), <String>['3', '2', '1', '4']);
    expect(order(SearchSort.priceHigh), <String>['4', '1', '2', '3']);
    expect(order(SearchSort.popularity).first, '3');
    expect(order(SearchSort.rating).first, '1');
  });

  test('activeCount ignores nothing: each active group counts once', () {
    expect(const SearchFilters().isDefault, isTrue);
    expect(
      const SearchFilters(
        brands: <String>{'A', 'B'},
        minPrice: 1,
        minRating: 3,
        inStockOnly: true,
      ).activeCount,
      4,
    );
  });

  test('querySuggestions completes the typed words from real names', () {
    final List<String> s = querySuggestions('iphon', products);
    expect(s, containsAll(<String>['iphone', 'iphone 15', 'iphone 14']));
    expect(
      querySuggestions('iphone 1', products),
      containsAll(<String>['iphone 15', 'iphone 14']),
    );
    expect(querySuggestions('zzz', products), isEmpty);
    expect(querySuggestions('  ', products), isEmpty);
  });
}
