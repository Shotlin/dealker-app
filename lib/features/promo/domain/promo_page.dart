import 'package:flutter/material.dart';

/// A brand / offer landing page ("Apple Days", "Vivo Week" …) described as an
/// ordered list of typed blocks. The same JSON will later come from the
/// dashboard theme builder; for now a local sample feeds it.
///
/// Schema (all keys optional unless noted):
/// ```json
/// {
///   "slug": "apple-days",            // required
///   "title": "Apple Days",           // app-bar title once the hero scrolls away
///   "accent": "#FFC400",
///   "blocks": [ { "type": "hero", ... }, { "type": "rail", ... } ]
/// }
/// ```
/// Unknown block types are kept as [UnknownBlock] and render nothing, so an
/// older app never breaks on a newer page.
@immutable
class PromoPage {
  const PromoPage({
    required this.slug,
    required this.title,
    required this.blocks,
    this.accent = const Color(0xFFFFC400),
  });

  final String slug;
  final String title;
  final Color accent;
  final List<PromoBlock> blocks;

  factory PromoPage.fromJson(Map<String, dynamic> json) => PromoPage(
        slug: _str(json['slug']) ?? '',
        title: _str(json['title']) ?? '',
        accent: parsePromoColor(json['accent'], const Color(0xFFFFC400)),
        blocks: <PromoBlock>[
          for (final dynamic b
              in (json['blocks'] as List? ?? const <dynamic>[]))
            if (b is Map) PromoBlock.fromJson(Map<String, dynamic>.from(b)),
        ],
      );
}

/// Where a block's products come from. Exactly one of [query], [categoryId]
/// or [ids] is used, in that order of preference for [ids] > [query] > category.
@immutable
class PromoSource {
  const PromoSource({this.query, this.categoryId, this.ids = const <String>[]});

  final String? query;
  final String? categoryId;
  final List<String> ids;

  factory PromoSource.fromJson(dynamic json) {
    if (json is! Map) return const PromoSource();
    return PromoSource(
      query: _str(json['query']),
      categoryId: _str(json['categoryId']),
      ids: _strList(json['ids']),
    );
  }

  /// Requests are cached per source, so equality matters.
  @override
  bool operator ==(Object other) =>
      other is PromoSource &&
      other.query == query &&
      other.categoryId == categoryId &&
      _listEq(other.ids, ids);

  @override
  int get hashCode => Object.hash(query, categoryId, Object.hashAll(ids));
}

/// Narrows a source's products for one block. Matching is case-insensitive on
/// the product name.
@immutable
class PromoFilter {
  const PromoFilter({
    this.match = const <String>[],
    this.exclude = const <String>[],
    this.conditions = const <String>[],
    this.minPrice,
    this.maxPrice,
    this.inStockOnly = false,
  });

  /// Product name must contain one of these (empty = any).
  final List<String> match;

  /// Product name must contain none of these.
  final List<String> exclude;

  /// Listing condition codes (NEW, REFURBISHED, OPEN_BOX, USED_LIKE_NEW,
  /// USED_GOOD, USED_FAIR). Prefix `USED` matches every USED_* grade.
  final List<String> conditions;
  final double? minPrice;
  final double? maxPrice;
  final bool inStockOnly;

  factory PromoFilter.fromJson(dynamic json) {
    if (json is! Map) return const PromoFilter();
    return PromoFilter(
      match: _strList(json['match']),
      exclude: _strList(json['exclude']),
      conditions: _strList(json['conditions'])
          .map((String c) => c.toUpperCase())
          .toList(),
      minPrice: _num(json['minPrice']),
      maxPrice: _num(json['maxPrice']),
      inStockOnly: json['inStockOnly'] == true,
    );
  }
}

/// A chip in the grid's sticky filter row ("iPhone", "AirPods" …).
@immutable
class PromoFilterChip {
  const PromoFilterChip({required this.label, required this.filter});

  final String label;
  final PromoFilter filter;

  factory PromoFilterChip.fromJson(Map<String, dynamic> json) =>
      PromoFilterChip(
        label: _str(json['label']) ?? '',
        filter: PromoFilter.fromJson(json),
      );
}

@immutable
class PromoOfferItem {
  const PromoOfferItem({
    required this.title,
    this.subtitle,
    this.icon,
    this.link,
  });

  final String title;
  final String? subtitle;

  /// Asset path (`asset:assets/3d_icons/x.png`) or https URL of a 3D icon.
  final String? icon;
  final String? link;

  factory PromoOfferItem.fromJson(Map<String, dynamic> json) => PromoOfferItem(
        title: _str(json['title']) ?? '',
        subtitle: _str(json['subtitle']),
        icon: _str(json['icon']),
        link: _str(json['link']),
      );
}

/// Base of every block. [id] lets a CTA scroll to a block (`#grid`).
sealed class PromoBlock {
  const PromoBlock({required this.id});

  final String id;

  factory PromoBlock.fromJson(Map<String, dynamic> json) {
    final String id = _str(json['id']) ?? '';
    switch (_str(json['type'])) {
      case 'hero':
        return HeroBlock.fromJson(id, json);
      case 'countdown':
        return CountdownBlock(
          id: id,
          label: _str(json['label']) ?? 'Offer ends in',
          endsAt: _date(json['endsAt']),
        );
      case 'offerStrip':
        return OfferStripBlock(
          id: id,
          title: _str(json['title']),
          items: <PromoOfferItem>[
            for (final dynamic i
                in (json['items'] as List? ?? const <dynamic>[]))
              if (i is Map)
                PromoOfferItem.fromJson(Map<String, dynamic>.from(i)),
          ],
        );
      case 'text':
        return TextBlock(
          id: id,
          title: _str(json['title']) ?? '',
          subtitle: _str(json['subtitle']),
          eyebrow: _str(json['eyebrow']),
        );
      case 'heroDeal':
        return HeroDealBlock(
          id: id,
          title: _str(json['title']) ?? 'Deal of the day',
          productId: _str(json['productId']),
          source: PromoSource.fromJson(json['source']),
          tagline: _str(json['tagline']),
          endsAt: _date(json['endsAt']),
        );
      case 'rail':
        return RailBlock(
          id: id,
          title: _str(json['title']) ?? '',
          subtitle: _str(json['subtitle']),
          source: PromoSource.fromJson(json['source']),
          filter: PromoFilter.fromJson(json['filter']),
          limit: (_num(json['limit']) ?? 12).toInt(),
          tint: json['tint'] == null
              ? null
              : parsePromoColor(json['tint'], Colors.white),
        );
      case 'grid':
        return GridBlock(
          id: id,
          title: _str(json['title']) ?? '',
          source: PromoSource.fromJson(json['source']),
          filter: PromoFilter.fromJson(json['filter']),
          chips: <PromoFilterChip>[
            for (final dynamic c
                in (json['chips'] as List? ?? const <dynamic>[]))
              if (c is Map)
                PromoFilterChip.fromJson(Map<String, dynamic>.from(c)),
          ],
          showSort: json['showSort'] != false,
        );
      default:
        return UnknownBlock(id: id, type: _str(json['type']) ?? '');
    }
  }
}

/// Big campaign banner: photoreal art, display headline, offer line,
/// optional "ends in" timer and motion (shine sweep, floating art, glow).
final class HeroBlock extends PromoBlock {
  const HeroBlock({
    required super.id,
    required this.title,
    this.eyebrow,
    this.highlight,
    this.subtitle,
    this.imageUrl,
    this.gradient = const <Color>[Color(0xFF061B4A), Color(0xFF0B2A7A)],
    this.endsAt,
    this.ctaLabel,
    this.ctaTarget,
    this.shine = true,
    this.float = true,
  });

  final String? eyebrow;
  final String title;

  /// Second headline line drawn in the accent colour ("Up to 50% off").
  final String? highlight;
  final String? subtitle;
  final String? imageUrl;
  final List<Color> gradient;
  final DateTime? endsAt;
  final String? ctaLabel;

  /// `#blockId` scrolls to that block; anything else is a route / URL.
  final String? ctaTarget;
  final bool shine;
  final bool float;

  factory HeroBlock.fromJson(String id, Map<String, dynamic> json) => HeroBlock(
        id: id,
        eyebrow: _str(json['eyebrow']),
        title: _str(json['title']) ?? '',
        highlight: _str(json['highlight']),
        subtitle: _str(json['subtitle']),
        imageUrl: _str(json['imageUrl']),
        gradient: <Color>[
          for (final dynamic c
              in (json['gradient'] as List? ?? const <dynamic>[]))
            parsePromoColor(c, const Color(0xFF061B4A)),
        ].let((List<Color> g) => g.length >= 2
            ? g
            : const <Color>[Color(0xFF061B4A), Color(0xFF0B2A7A)]),
        endsAt: _date(json['endsAt']),
        ctaLabel: _str(json['ctaLabel']),
        ctaTarget: _str(json['ctaTarget']),
        shine: json['shine'] != false,
        float: json['float'] != false,
      );
}

final class CountdownBlock extends PromoBlock {
  const CountdownBlock({required super.id, required this.label, this.endsAt});

  final String label;
  final DateTime? endsAt;
}

final class OfferStripBlock extends PromoBlock {
  const OfferStripBlock({required super.id, required this.items, this.title});

  final String? title;
  final List<PromoOfferItem> items;
}

final class TextBlock extends PromoBlock {
  const TextBlock({
    required super.id,
    required this.title,
    this.subtitle,
    this.eyebrow,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
}

final class HeroDealBlock extends PromoBlock {
  const HeroDealBlock({
    required super.id,
    required this.title,
    required this.source,
    this.productId,
    this.tagline,
    this.endsAt,
  });

  final String title;

  /// Pinned product (picked by an admin, never auto-chosen).
  final String? productId;
  final PromoSource source;
  final String? tagline;
  final DateTime? endsAt;
}

final class RailBlock extends PromoBlock {
  const RailBlock({
    required super.id,
    required this.title,
    required this.source,
    this.subtitle,
    this.filter = const PromoFilter(),
    this.limit = 12,
    this.tint,
  });

  final String title;
  final String? subtitle;
  final PromoSource source;
  final PromoFilter filter;
  final int limit;

  /// Soft background behind the whole rail section.
  final Color? tint;
}

final class GridBlock extends PromoBlock {
  const GridBlock({
    required super.id,
    required this.title,
    required this.source,
    this.filter = const PromoFilter(),
    this.chips = const <PromoFilterChip>[],
    this.showSort = true,
  });

  final String title;
  final PromoSource source;
  final PromoFilter filter;
  final List<PromoFilterChip> chips;
  final bool showSort;
}

final class UnknownBlock extends PromoBlock {
  const UnknownBlock({required super.id, required this.type});

  final String type;
}

// ── parsing helpers ─────────────────────────────────────────────────────────

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

String? _str(dynamic v) {
  if (v == null) return null;
  final String s = '$v'.trim();
  return s.isEmpty ? null : s;
}

double? _num(dynamic v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

List<String> _strList(dynamic v) => v is List
    ? <String>[
        for (final dynamic x in v)
          if (_str(x) != null) _str(x)!,
      ]
    : const <String>[];

DateTime? _date(dynamic v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// `#RRGGBB` or `#AARRGGBB`.
Color parsePromoColor(dynamic v, Color fallback) {
  final String? s = _str(v)?.replaceFirst('#', '');
  if (s == null) return fallback;
  final int? n = int.tryParse(s.length == 6 ? 'FF$s' : s, radix: 16);
  return n == null ? fallback : Color(n);
}
