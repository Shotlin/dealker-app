import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/dealker_product_card.dart';

/// How the results are ordered. The server returns "relevance"; the rest is
/// applied on the products loaded so far.
enum SearchSort {
  relevance('Relevance', 'Relevance'),
  priceLow('Price: Low to High', 'Price: Low'),
  priceHigh('Price: High to Low', 'Price: High'),
  rating('Customer rating', 'Rating'),
  popularity('Popularity', 'Popularity'),
  newest('Newest first', 'Newest'),
  discount('Biggest discount', 'Discount');

  const SearchSort(this.label, this.pillLabel);

  /// In the sort sheet.
  final String label;

  /// On the results page's sort pill (kept short so the chips stay on one line).
  final String pillLabel;
}

/// A price band shown as a quick chip under the price slider.
class PriceBand {
  const PriceBand(this.label, this.min, this.max);

  final String label;
  final double? min;
  final double? max;
}

/// The brand a product belongs to: the catalogue brand, else the first word of
/// the name (store names read "Apple iPhone 15", "boAt Rockerz 450").
String brandOf(ProductEntity p) {
  final String brand = (p.brand ?? '').trim();
  if (brand.isNotEmpty) return brand;
  final String first = p.name.trim().split(RegExp(r'\s+')).first;
  return first.length > 1 ? first : '';
}

/// How the sort sheet of the search screen reads.
const List<SearchSort> kSearchSortOptions = <SearchSort>[
  SearchSort.relevance,
  SearchSort.priceLow,
  SearchSort.priceHigh,
  SearchSort.rating,
  SearchSort.popularity,
];

/// Condition groups in the order the filter sheet lists them.
const List<String> kConditionGroups = <String>[
  'New',
  'Open box',
  'Refurbished',
  'Used',
];

/// The condition group of [p]; empty when the API did not say.
String conditionOf(ProductEntity p) {
  final String code = (p.condition ?? '').trim().toUpperCase();
  if (code.startsWith('USED')) return 'Used';
  return switch (code) {
    'NEW' => 'New',
    'OPEN_BOX' => 'Open box',
    'REFURBISHED' => 'Refurbished',
    _ => '',
  };
}

/// Who sells [p]; empty when unknown.
String sellerOf(ProductEntity p) => (p.soldBy ?? p.vendorName ?? '').trim();

/// Percent off the list price (0 when not on sale).
double discountOf(ProductEntity p) =>
    p.isOnSale ? (p.price - p.salePrice!) / p.price * 100 : 0;

/// The sorts that would change something for [products].
List<SearchSort> listingSortOptions(List<ProductEntity> products) =>
    <SearchSort>[
      SearchSort.relevance,
      SearchSort.priceLow,
      SearchSort.priceHigh,
      if (products.any((ProductEntity p) => p.createdAt != null))
        SearchSort.newest,
      if (products.any((ProductEntity p) => p.isOnSale)) SearchSort.discount,
      if (products.any((ProductEntity p) => p.hasRating)) SearchSort.rating,
      if (products.any((ProductEntity p) => p.totalSold > 0))
        SearchSort.popularity,
    ];

class SearchFilters {
  const SearchFilters({
    this.brands = const <String>{},
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.inStockOnly = false,
    this.conditions = const <String>{},
    this.sellers = const <String>{},
    this.minDiscount,
  });

  /// Selected brand names (compared case-insensitively).
  final Set<String> brands;
  final double? minPrice;
  final double? maxPrice;

  /// 4 → "4★ & above".
  final double? minRating;
  final bool inStockOnly;

  /// Names from [kConditionGroups].
  final Set<String> conditions;
  final Set<String> sellers;

  /// 25 → "25% off or more".
  final double? minDiscount;

  bool get hasPrice => minPrice != null || maxPrice != null;

  /// Number shown on the Filter button's badge (in stock has its own chip).
  int get activeCount =>
      (brands.isNotEmpty ? 1 : 0) +
      (hasPrice ? 1 : 0) +
      (minRating != null ? 1 : 0) +
      (inStockOnly ? 1 : 0) +
      (conditions.isNotEmpty ? 1 : 0) +
      (sellers.isNotEmpty ? 1 : 0) +
      (minDiscount != null ? 1 : 0);

  bool get isDefault => activeCount == 0;

  SearchFilters copyWith({
    Set<String>? brands,
    Object? minPrice = _keep,
    Object? maxPrice = _keep,
    Object? minRating = _keep,
    bool? inStockOnly,
    Set<String>? conditions,
    Set<String>? sellers,
    Object? minDiscount = _keep,
  }) {
    return SearchFilters(
      brands: brands ?? this.brands,
      minPrice:
          identical(minPrice, _keep) ? this.minPrice : minPrice as double?,
      maxPrice:
          identical(maxPrice, _keep) ? this.maxPrice : maxPrice as double?,
      minRating:
          identical(minRating, _keep) ? this.minRating : minRating as double?,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      conditions: conditions ?? this.conditions,
      sellers: sellers ?? this.sellers,
      minDiscount: identical(minDiscount, _keep)
          ? this.minDiscount
          : minDiscount as double?,
    );
  }

  bool matches(ProductEntity p) {
    if (inStockOnly && !p.inStock) return false;
    if (brands.isNotEmpty &&
        !brands
            .any((String b) => b.toLowerCase() == brandOf(p).toLowerCase())) {
      return false;
    }
    final double price = p.effectivePrice;
    if (minPrice != null && price < minPrice!) return false;
    if (maxPrice != null && price > maxPrice!) return false;
    if (minRating != null && !(p.hasRating && p.avgRating >= minRating!)) {
      return false;
    }
    if (conditions.isNotEmpty && !conditions.contains(conditionOf(p))) {
      return false;
    }
    if (sellers.isNotEmpty && !sellers.contains(sellerOf(p))) return false;
    if (minDiscount != null && discountOf(p) < minDiscount!) return false;
    return true;
  }

  static const Object _keep = Object();
}

/// Filters then orders [all]; the server order is kept for [SearchSort.relevance].
List<ProductEntity> applySearch(
  List<ProductEntity> all,
  SearchFilters filters,
  SearchSort sort,
) {
  final List<ProductEntity> out =
      all.where(filters.matches).toList(growable: true);
  switch (sort) {
    case SearchSort.relevance:
      break;
    case SearchSort.priceLow:
      out.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
    case SearchSort.priceHigh:
      out.sort((a, b) => b.effectivePrice.compareTo(a.effectivePrice));
    case SearchSort.rating:
      out.sort((a, b) => b.avgRating.compareTo(a.avgRating));
    case SearchSort.popularity:
      out.sort((a, b) => b.totalSold.compareTo(a.totalSold));
    case SearchSort.newest:
      // Products without a date keep the server order, after the dated ones.
      final DateTime none = DateTime.fromMillisecondsSinceEpoch(0);
      out.sort(
        (a, b) => (b.createdAt ?? none).compareTo(a.createdAt ?? none),
      );
    case SearchSort.discount:
      out.sort((a, b) => discountOf(b).compareTo(discountOf(a)));
  }
  return out;
}

class BrandFacet {
  const BrandFacet(this.name, this.count);

  final String name;
  final int count;
}

/// Brands of [products] with how many products each has, biggest first.
List<BrandFacet> brandFacets(List<ProductEntity> products) {
  final Map<String, ({String name, int count})> byKey =
      <String, ({String name, int count})>{};
  for (final ProductEntity p in products) {
    final String name = brandOf(p);
    if (name.isEmpty) continue;
    final String key = name.toLowerCase();
    final prev = byKey[key];
    byKey[key] = (name: prev?.name ?? name, count: (prev?.count ?? 0) + 1);
  }
  final List<BrandFacet> out = byKey.values
      .map((v) => BrandFacet(v.name, v.count))
      .toList()
    ..sort((a, b) {
      final int c = b.count.compareTo(a.count);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  return out;
}

/// Sellers of [products] with how many products each has, biggest first.
List<BrandFacet> sellerFacets(List<ProductEntity> products) {
  final Map<String, int> counts = <String, int>{};
  for (final ProductEntity p in products) {
    final String name = sellerOf(p);
    if (name.isNotEmpty) counts[name] = (counts[name] ?? 0) + 1;
  }
  return counts.entries.map((e) => BrandFacet(e.key, e.value)).toList()
    ..sort((a, b) {
      final int c = b.count.compareTo(a.count);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
}

/// "iphone 15" typed → short phrases to complete it, made from real product
/// names: the typed words completed to whole words, then one word further.
List<String> querySuggestions(String query, List<ProductEntity> products) {
  final List<String> typed = query
      .toLowerCase()
      .trim()
      .split(RegExp(r'\s+'))
      .where((String w) => w.isNotEmpty)
      .toList();
  if (typed.isEmpty) return const <String>[];

  final List<String> exact = <String>[];
  final List<String> longer = <String>[];
  for (final ProductEntity p in products) {
    final List<String> words = splitNameAndVariant(p.name)
        .name
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    for (int s = 0; s + typed.length <= words.length; s++) {
      bool ok = true;
      for (int k = 0; k < typed.length; k++) {
        if (!words[s + k].startsWith(typed[k])) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      final int end = s + typed.length;
      exact.add(words.sublist(s, end).join(' '));
      if (end < words.length) {
        longer.add(words.sublist(s, end + 1).join(' '));
      }
      break;
    }
  }
  final List<String> out = <String>[];
  for (final String phrase in <String>[...exact, ...longer]) {
    if (!out.contains(phrase)) out.add(phrase);
    if (out.length >= 6) break;
  }
  return out;
}
