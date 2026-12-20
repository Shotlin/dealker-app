import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/search/domain/search_filters.dart';
import 'package:dealker_app/features/search/presentation/widgets/listing_controls.dart';

ProductEntity _p(
  String id, {
  double price = 1000,
  double? sale,
  String? condition,
  String? seller,
  DateTime? added,
}) =>
    ProductEntity(
      id: id,
      name: 'Phone $id',
      slug: id,
      price: price,
      salePrice: sale,
      stockQuantity: 5,
      unit: 'pc',
      images: const <String>[],
      tags: const <String>[],
      isFeatured: false,
      isActive: true,
      totalSold: 0,
      condition: condition,
      soldBy: seller,
      createdAt: added,
    );

void main() {
  final List<ProductEntity> products = <ProductEntity>[
    _p('new', condition: 'NEW', seller: 'Shotlin', added: DateTime(2026)),
    _p('used', sale: 500, condition: 'USED_GOOD', seller: 'Gizmo'),
    _p('box', sale: 900, condition: 'OPEN_BOX', added: DateTime(2026, 6)),
    _p('unknown'),
  ];

  List<String> ids(SearchFilters f, [SearchSort s = SearchSort.relevance]) =>
      applySearch(products, f, s).map((ProductEntity p) => p.id).toList();

  test('condition groups every USED_ grade under Used', () {
    expect(ids(const SearchFilters(conditions: <String>{'Used'})), ['used']);
    expect(
      ids(const SearchFilters(conditions: <String>{'New', 'Open box'})),
      ['new', 'box'],
    );
  });

  test('seller and minimum discount', () {
    expect(ids(const SearchFilters(sellers: <String>{'Gizmo'})), ['used']);
    expect(ids(const SearchFilters(minDiscount: 25)), ['used']);
  });

  test('newest puts undated products last, discount biggest first', () {
    expect(
      ids(const SearchFilters(), SearchSort.newest),
      ['box', 'new', 'used', 'unknown'],
    );
    expect(ids(const SearchFilters(), SearchSort.discount).take(2), [
      'used',
      'box',
    ]);
  });

  test('sorts without data are not offered', () {
    final List<SearchSort> options = listingSortOptions(<ProductEntity>[
      _p('a'),
    ]);
    expect(options, [
      SearchSort.relevance,
      SearchSort.priceLow,
      SearchSort.priceHigh,
    ]);
  });

  test('every applied value has its own removable chip', () {
    const SearchFilters f = SearchFilters(
      brands: <String>{'Apple', 'Samsung'},
      maxPrice: 20000,
      conditions: <String>{'Used'},
    );
    final chips = appliedFilterChips(f);
    expect(chips.map((c) => c.label), [
      'Apple',
      'Samsung',
      'Used',
      'Under ₹20,000',
    ]);
    expect(chips.first.without.brands, <String>{'Samsung'});
    expect(chips.last.without.hasPrice, isFalse);
    expect(f.activeCount, 3);
  });

  test('count label', () {
    expect(
      listingCountLabel(shown: 3, loaded: 7, hasMore: false, filtered: true),
      '3 of 7 products',
    );
    expect(
      listingCountLabel(shown: 1, loaded: 1, hasMore: false, filtered: false),
      '1 product',
    );
  });
}
