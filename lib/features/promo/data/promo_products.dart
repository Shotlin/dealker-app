import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/products/data/models/product_model.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';

/// A product plus its listing condition. [ProductEntity] drops `condition`, but a
/// promo page must never sell a used phone as new, so the raw value is kept.
@immutable
class PromoProduct {
  const PromoProduct(this.product, this.condition);

  final ProductEntity product;

  /// NEW, REFURBISHED, OPEN_BOX, USED_LIKE_NEW, USED_GOOD, USED_FAIR, or ''
  /// when the source does not send it.
  final String condition;

  bool get isNew => condition.isEmpty || condition == 'NEW';

  /// Short tag for non-new listings ("Refurbished", "Like new" …).
  String? get conditionLabel => switch (condition) {
        'REFURBISHED' => 'Refurbished',
        'OPEN_BOX' => 'Open box',
        'USED_LIKE_NEW' => 'Pre-owned · Like new',
        'USED_GOOD' => 'Pre-owned · Good',
        'USED_FAIR' => 'Pre-owned · Fair',
        _ => null,
      };
}

/// The API rejects `limit` above 50.
const int _maxLimit = 50;

/// Products of one [PromoSource], fetched from the real API.
final promoSourceProvider = FutureProvider.autoDispose
    .family<List<PromoProduct>, PromoSource>(
        (Ref ref, PromoSource source) async {
  if (source.ids.isNotEmpty) {
    final List<PromoProduct> out = <PromoProduct>[];
    for (final String id in source.ids) {
      try {
        final response = await ref.read(apiClientProvider).getProductDetail(id);
        final dynamic body = response.data;
        if (body is Map) {
          out.addAll(parsePromoProducts(<dynamic>[body['data']]));
        }
      } catch (_) {
        // A pinned product that was removed just drops out of the block.
      }
    }
    return out;
  }
  final String? query = source.query;
  if (query != null) {
    final response =
        await ref.read(apiClientProvider).searchProducts(query, 1, _maxLimit);
    return parsePromoProducts(response.data);
  }
  final String? categoryId = source.categoryId;
  if (categoryId != null) {
    // Read raw, like search: the entity drops `condition`.
    final response = await ref
        .read(apiClientProvider)
        .getCategoryProducts(categoryId, 1, _maxLimit);
    return parsePromoProducts(response.data);
  }
  return const <PromoProduct>[];
});

/// Parses a `/products/search` payload (data = list, or data.products/items).
List<PromoProduct> parsePromoProducts(dynamic payload) {
  dynamic list = payload is Map ? payload['data'] : payload;
  if (list is Map) list = list['products'] ?? list['items'] ?? list['data'];
  if (list is! List) return const <PromoProduct>[];
  final List<PromoProduct> out = <PromoProduct>[];
  for (final dynamic raw in list) {
    if (raw is! Map) continue;
    final Map<String, dynamic> json = Map<String, dynamic>.from(raw);
    try {
      out.add(PromoProduct(
        ProductModel.fromJson(json).toEntity(),
        '${json['condition'] ?? ''}'.toUpperCase(),
      ));
    } catch (_) {
      // One malformed row must not blank the whole page.
    }
  }
  return out;
}

/// Applies a block filter, then keeps one listing per name+condition (the
/// cheapest in-stock one), so a rail never shows the same phone six times.
List<PromoProduct> applyPromoFilter(
  List<PromoProduct> items,
  PromoFilter filter, {
  bool dedupe = true,
}) {
  bool matches(PromoProduct p) {
    final String name = p.product.name.toLowerCase();
    if (filter.match.isNotEmpty &&
        !filter.match.any((String m) => name.contains(m.toLowerCase()))) {
      return false;
    }
    if (filter.exclude.any((String m) => name.contains(m.toLowerCase()))) {
      return false;
    }
    if (filter.conditions.isNotEmpty) {
      final String c = p.condition.isEmpty ? 'NEW' : p.condition;
      if (!filter.conditions
          .any((String f) => c == f || c.startsWith('${f}_'))) {
        return false;
      }
    }
    final double price = p.product.effectivePrice;
    if (filter.minPrice != null && price < filter.minPrice!) return false;
    if (filter.maxPrice != null && price > filter.maxPrice!) return false;
    if (filter.inStockOnly && !p.product.inStock) return false;
    return true;
  }

  final List<PromoProduct> kept = items.where(matches).toList();
  if (!dedupe) return kept;

  final Map<String, PromoProduct> best = <String, PromoProduct>{};
  final List<String> order = <String>[];
  for (final PromoProduct p in kept) {
    final String key =
        '${p.product.name.trim().toLowerCase()}|${p.isNew ? 'NEW' : p.condition}';
    final PromoProduct? current = best[key];
    if (current == null) {
      best[key] = p;
      order.add(key);
      continue;
    }
    final bool better = (p.product.inStock && !current.product.inStock) ||
        (p.product.inStock == current.product.inStock &&
            p.product.effectivePrice < current.product.effectivePrice);
    if (better) best[key] = p;
  }
  return <PromoProduct>[for (final String k in order) best[k]!];
}
