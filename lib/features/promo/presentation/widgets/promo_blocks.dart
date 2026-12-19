import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/promo_tokens.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/promo/data/promo_products.dart';
import 'package:dealker_app/features/promo/domain/promo_page.dart';
import 'package:dealker_app/features/promo/presentation/widgets/promo_hero.dart';
import 'package:dealker_app/features/promo/presentation/widgets/promo_product_card.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/dealker_product_card.dart'
    show splitNameAndVariant;

/// Builds the sliver for one block. Every block type maps to exactly one
/// sliver, so the screen is just `blocks.map(buildPromoBlock)`.
Widget buildPromoBlock(
  PromoBlock block, {
  required void Function(String target) onLink,
  required GlobalKey Function(String id) anchorFor,
}) {
  return switch (block) {
    // The first hero becomes the collapsing app bar; a later one is inline.
    HeroBlock() => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _InlineHero(block: block, onLink: onLink),
        ),
      ),
    CountdownBlock(:final DateTime? endsAt, :final String label) =>
      SliverToBoxAdapter(
        child: endsAt == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.fromLTRB(
                    PromoTokens.side, 16, PromoTokens.side, 0),
                child:
                    Center(child: PromoCountdown(endsAt: endsAt, label: label)),
              ),
      ),
    OfferStripBlock() =>
      SliverToBoxAdapter(child: PromoOfferStrip(block: block, onLink: onLink)),
    TextBlock() => SliverToBoxAdapter(
        child: PromoSectionHeader(
          key: anchorFor(block.id),
          title: block.title,
          subtitle: block.subtitle,
          eyebrow: block.eyebrow,
        ),
      ),
    HeroDealBlock() => SliverToBoxAdapter(child: PromoHeroDeal(block: block)),
    RailBlock() => SliverToBoxAdapter(child: PromoRail(block: block)),
    GridBlock() => PromoGrid(
        block: block,
        anchor: anchorFor(block.id),
        onRefocus: () => onLink('#${block.id}'),
      ),
    UnknownBlock() => const SliverToBoxAdapter(child: SizedBox.shrink()),
  };
}

class _InlineHero extends StatelessWidget {
  const _InlineHero({required this.block, required this.onLink});

  final HeroBlock block;
  final void Function(String target) onLink;

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.sizeOf(context).width;
    return SizedBox(
      height: promoHeroHeight(w, 0, hasArt: block.imageUrl != null),
      child: PromoHero(block: block, onCta: onLink, topInset: 0),
    );
  }
}

// ── section header ──────────────────────────────────────────────────────────

class PromoSectionHeader extends StatelessWidget {
  const PromoSectionHeader({
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(PromoTokens.side, 26, PromoTokens.side, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (eyebrow != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(eyebrow!.toUpperCase(),
                        style: PromoTokens.small.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: PromoTokens.rose,
                            fontSize: 11)),
                  ),
                Text(title, style: PromoTokens.h2),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(subtitle!, style: PromoTokens.small),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ── offer strip ─────────────────────────────────────────────────────────────

class PromoOfferStrip extends StatelessWidget {
  const PromoOfferStrip({required this.block, required this.onLink, super.key});

  final OfferStripBlock block;
  final void Function(String target) onLink;

  @override
  Widget build(BuildContext context) {
    if (block.items.isEmpty) return const SizedBox.shrink();
    Widget tile(PromoOfferItem i) => PromoPressable(
          onTap: i.link == null ? null : () => onLink(i.link!),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(PromoTokens.rCard),
              border: Border.all(color: PromoTokens.border),
              boxShadow: PromoTokens.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(width: 36, height: 36, child: _Icon3d(src: i.icon)),
                const SizedBox(height: 8),
                Text(i.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: PromoTokens.display,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: PromoTokens.ink,
                      height: 1.2,
                      letterSpacing: -0.2,
                    )),
                if (i.subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(i.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PromoTokens.small.copyWith(fontSize: 11)),
                  ),
              ],
            ),
          ),
        );

    final bool fits = block.items.length <= 3;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: fits
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: PromoTokens.side),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int k = 0; k < block.items.length; k++) ...<Widget>[
                      if (k > 0) const SizedBox(width: 10),
                      Expanded(child: tile(block.items[k])),
                    ],
                  ],
                ),
              ),
            )
          : SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: PromoTokens.side),
                itemCount: block.items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, int k) =>
                    SizedBox(width: 120, child: tile(block.items[k])),
              ),
            ),
    );
  }
}

class _Icon3d extends StatelessWidget {
  const _Icon3d({required this.src});

  final String? src;

  @override
  Widget build(BuildContext context) {
    final String? s = src;
    if (s == null) return const SizedBox.shrink();
    if (s.startsWith('asset:')) {
      return Image.asset(s.substring(6), fit: BoxFit.contain);
    }
    final String? url = ApiConstants.resolveMediaUrl(s);
    return url == null
        ? const SizedBox.shrink()
        : AppImage(
            imageUrl: url,
            memCacheWidth: 120,
            memCacheHeight: 120,
            fit: BoxFit.contain);
  }
}

// ── deal of the day ─────────────────────────────────────────────────────────

class PromoHeroDeal extends ConsumerWidget {
  const PromoHeroDeal({required this.block, super.key});

  final HeroDealBlock block;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PromoProduct>> async =
        ref.watch(promoSourceProvider(block.source));
    final PromoProduct? item = async.asData?.value
        .where((PromoProduct p) => p.product.id == block.productId)
        .firstOrNull;
    if (async.hasError || (async.hasValue && item == null)) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PromoSectionHeader(
          title: block.title,
          trailing: block.endsAt == null
              ? null
              : PromoCountdown(endsAt: block.endsAt!, compact: true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PromoTokens.side),
          child: item == null
              ? const PromoSkeleton(height: 200, radius: PromoTokens.rBig)
              : _DealCard(item: item, tagline: block.tagline),
        ),
      ],
    );
  }
}

class _DealCard extends StatelessWidget {
  const _DealCard({required this.item, this.tagline});

  final PromoProduct item;
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    final ProductEntity p = item.product;
    final ({String name, String? variant}) nv = splitNameAndVariant(p.name);
    final String? image = ApiConstants.resolveMediaUrl(
        p.thumbnailUrl ?? (p.images.isEmpty ? null : p.images.first));
    final int off = p.discountPercent;
    final String eyebrow = <String>[
      if ((p.brand ?? '').isNotEmpty) p.brand!,
      item.conditionLabel ?? 'Brand new',
    ].join(' · ');

    return PromoPressable(
      onTap: () => context.push('/product/${p.id}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(PromoTokens.rBig),
          border: Border.all(color: PromoTokens.border),
          boxShadow: PromoTokens.softShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 132,
              height: 204,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF0F2F7)),
              ),
              padding: const EdgeInsets.all(12),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: image == null
                        ? const SizedBox.shrink()
                        : Hero(
                            tag: 'promo-deal-${p.id}',
                            child: AppImage(
                              imageUrl: image,
                              memCacheWidth: 400,
                              memCacheHeight: 560,
                              fit: BoxFit.contain,
                            ),
                          ),
                  ),
                  if (off > 0)
                    Positioned(
                        left: 0,
                        top: 0,
                        child: PromoTag(text: '$off% OFF', hot: true)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 204,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: 4),
                    Text(eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PromoTokens.small.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: PromoTokens.navy,
                        )),
                    const SizedBox(height: 4),
                    Text(nv.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: PromoTokens.display,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: PromoTokens.ink,
                          height: 1.2,
                        )),
                    if (nv.variant != null)
                      Text(nv.variant!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PromoTokens.small),
                    if (tagline != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(tagline!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PromoTokens.small
                                .copyWith(color: PromoTokens.body)),
                      ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(promoMoney(p.effectivePrice),
                            style: const TextStyle(
                              fontFamily: PromoTokens.display,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: PromoTokens.ink,
                              height: 1,
                            )),
                        if (off > 0) ...<Widget>[
                          const SizedBox(width: 6),
                          Text(promoMoney(p.price),
                              style: PromoTokens.small.copyWith(
                                  decoration: TextDecoration.lineThrough)),
                        ],
                      ],
                    ),
                    if ((p.soldBy ?? p.vendorName ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Sold by ${p.soldBy ?? p.vendorName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PromoTokens.small.copyWith(fontSize: 11.5)),
                      ),
                    const SizedBox(height: 10),
                    PromoAddButton(product: p, big: true),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── rail ────────────────────────────────────────────────────────────────────

class PromoRail extends ConsumerWidget {
  const PromoRail({required this.block, super.key});

  final RailBlock block;

  static const double cardW = 156;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PromoProduct>> async =
        ref.watch(promoSourceProvider(block.source));
    final List<PromoProduct>? items = async.asData == null
        ? null
        : applyPromoFilter(async.asData!.value, block.filter)
            .take(block.limit)
            .toList();
    if (async.hasError || (items != null && items.isEmpty)) {
      return const SizedBox.shrink();
    }
    final double h = PromoProductCard.heightFor(cardW);

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PromoSectionHeader(
          title: block.title,
          subtitle: block.subtitle,
          trailing: items == null
              ? null
              : Text('${items.length} items',
                  style:
                      PromoTokens.small.copyWith(fontWeight: FontWeight.w600)),
        ),
        SizedBox(
          height: h,
          child: items == null
              ? ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: PromoTokens.side),
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => PromoSkeleton(
                      width: cardW, height: h, radius: PromoTokens.rCard),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: PromoTokens.side),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, int k) => _Entrance(
                    index: k,
                    child: PromoProductCard(item: items[k], width: cardW),
                  ),
                ),
        ),
      ],
    );

    if (block.tint == null) return body;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.only(bottom: 18),
      color: block.tint,
      child: body,
    );
  }
}

/// Fades and lifts a card in once, staggered by position.
class _Entrance extends StatefulWidget {
  const _Entrance({required this.index, required this.child, super.key});

  final int index;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  late final int _delay = 50 * widget.index.clamp(0, 6);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + _delay),
  )..forward();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double start = _delay / (420 + _delay);
    final Animation<double> a = CurvedAnimation(
        parent: _c, curve: Interval(start, 1, curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(a),
        child: widget.child,
      ),
    );
  }
}

// ── grid with sticky filter + sort ─────────────────────────────────────────

enum PromoSort { relevance, priceLow, priceHigh }

class PromoGrid extends ConsumerStatefulWidget {
  const PromoGrid({
    required this.block,
    required this.anchor,
    this.onRefocus,
    super.key,
  });

  final GridBlock block;
  final GlobalKey anchor;

  /// Brings the grid's header back into view (used after a filter change
  /// while the user is deep in the list).
  final VoidCallback? onRefocus;

  @override
  ConsumerState<PromoGrid> createState() => _PromoGridState();
}

class _PromoGridState extends ConsumerState<PromoGrid> {
  int _chip = 0;
  PromoSort _sort = PromoSort.relevance;

  @override
  Widget build(BuildContext context) {
    final GridBlock b = widget.block;
    final AsyncValue<List<PromoProduct>> async =
        ref.watch(promoSourceProvider(b.source));
    List<PromoProduct>? items;
    if (async.hasValue) {
      items = applyPromoFilter(async.value!, b.filter);
      if (b.chips.isNotEmpty && _chip < b.chips.length) {
        items = applyPromoFilter(items, b.chips[_chip].filter, dedupe: false);
      }
      if (_sort != PromoSort.relevance) {
        items = <PromoProduct>[...items]
          ..sort((PromoProduct x, PromoProduct y) {
            final int c =
                x.product.effectivePrice.compareTo(y.product.effectivePrice);
            return _sort == PromoSort.priceLow ? c : -c;
          });
      }
      // Sold-out listings sink to the end.
      items = <PromoProduct>[
        ...items.where((PromoProduct p) => p.product.inStock),
        ...items.where((PromoProduct p) => !p.product.inStock),
      ];
    }

    final double w = MediaQuery.sizeOf(context).width;
    final double cardW = (w - PromoTokens.side * 2 - 12) / 2;
    final double cardH = PromoProductCard.heightFor(cardW);

    return SliverMainAxisGroup(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: PromoSectionHeader(
            key: widget.anchor,
            title: b.title,
            trailing: items == null
                ? null
                : Text('${items.length} products',
                    style: PromoTokens.small
                        .copyWith(fontWeight: FontWeight.w600)),
          ),
        ),
        if (b.chips.isNotEmpty || b.showSort)
          SliverPersistentHeader(
            pinned: true,
            delegate: _ChipBarDelegate(
              chips: b.chips.map((PromoFilterChip c) => c.label).toList(),
              selected: _chip,
              sort: b.showSort ? _sort : null,
              onChip: (int k) {
                setState(() => _chip = k);
                _refocusIfScrolledPast();
              },
              onSort: _openSort,
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              PromoTokens.side, 12, PromoTokens.side, 28),
          sliver: items == null && async.hasError && !async.isLoading
              ? SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Column(
                      children: <Widget>[
                        Text("Couldn't load deals",
                            style: PromoTokens.h2.copyWith(fontSize: 16)),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () =>
                              ref.invalidate(promoSourceProvider(b.source)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: PromoTokens.navy,
                            side: const BorderSide(color: PromoTokens.navy),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : items == null
                  ? SliverGrid.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: cardW / cardH,
                      children: List<Widget>.generate(
                          4,
                          (_) =>
                              const PromoSkeleton(radius: PromoTokens.rCard)),
                    )
                  : items.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 36),
                            child: Column(
                              children: <Widget>[
                                Image.asset('assets/cart/empty_cart.png',
                                    width: 96, height: 96),
                                const SizedBox(height: 10),
                                Text('Nothing here right now',
                                    style:
                                        PromoTokens.h2.copyWith(fontSize: 16)),
                                const SizedBox(height: 4),
                                Text('Try another filter',
                                    style: PromoTokens.small),
                              ],
                            ),
                          ),
                        )
                      : SliverGrid.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: cardW / cardH,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, int k) => _Entrance(
                            key: ValueKey<String>(
                                '${_chip}_${_sort.name}_${items![k].product.id}'),
                            index: k % 4,
                            child:
                                PromoProductCard(item: items[k], width: cardW),
                          ),
                        ),
        ),
      ],
    );
  }

  void _refocusIfScrolledPast() {
    final RenderObject? box = widget.anchor.currentContext?.findRenderObject();
    final bool headerOffTop =
        box is! RenderBox || box.localToGlobal(Offset.zero).dy < 0;
    if (headerOffTop) widget.onRefocus?.call();
  }

  Future<void> _openSort() async {
    final PromoSort? picked = await showModalBottomSheet<PromoSort>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PromoTokens.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Sort by', style: PromoTokens.h2),
              const SizedBox(height: 8),
              for (final (PromoSort s, String label) in <(PromoSort, String)>[
                (PromoSort.relevance, 'Relevance'),
                (PromoSort.priceLow, 'Price: low to high'),
                (PromoSort.priceHigh, 'Price: high to low'),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label,
                      style: TextStyle(
                        fontFamily: PromoTokens.text,
                        fontWeight:
                            s == _sort ? FontWeight.w700 : FontWeight.w500,
                        color: PromoTokens.ink,
                      )),
                  trailing: s == _sort
                      ? const Icon(Icons.check_circle_rounded,
                          color: PromoTokens.navy)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(s),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _sort = picked);
      _refocusIfScrolledPast();
    }
  }
}

class _ChipBarDelegate extends SliverPersistentHeaderDelegate {
  _ChipBarDelegate({
    required this.chips,
    required this.selected,
    required this.sort,
    required this.onChip,
    required this.onSort,
  });

  final List<String> chips;
  final int selected;
  final PromoSort? sort;
  final ValueChanged<int> onChip;
  final VoidCallback onSort;

  static const double h = 56;

  @override
  double get minExtent => h;

  @override
  double get maxExtent => h;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: PromoTokens.canvas,
        boxShadow: overlapsContent || shrinkOffset > 0
            ? const <BoxShadow>[
                BoxShadow(
                    color: Color(0x140A1B4D),
                    blurRadius: 10,
                    offset: Offset(0, 3)),
              ]
            : null,
      ),
      child: Row(
        children: <Widget>[
          if (sort != null)
            Padding(
              padding: const EdgeInsets.only(left: PromoTokens.side),
              child: _Chip(
                label: sort == PromoSort.relevance
                    ? 'Sort'
                    : sort == PromoSort.priceLow
                        ? 'Price ↑'
                        : 'Price ↓',
                icon: Icons.swap_vert_rounded,
                selected: sort != PromoSort.relevance,
                onTap: onSort,
              ),
            ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(sort != null ? 8 : PromoTokens.side,
                  10, PromoTokens.side, 10),
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, int k) => _Chip(
                label: chips[k],
                selected: k == selected,
                onTap: () => onChip(k),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_ChipBarDelegate old) =>
      old.selected != selected ||
      old.sort != sort ||
      old.chips.length != chips.length;
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? PromoTokens.navy : Colors.white,
          borderRadius: BorderRadius.circular(PromoTokens.rChip),
          border: Border.all(
              color: selected ? PromoTokens.navy : PromoTokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon,
                  size: 16, color: selected ? Colors.white : PromoTokens.ink),
              const SizedBox(width: 4),
            ],
            Text(label,
                style: TextStyle(
                  fontFamily: PromoTokens.display,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : PromoTokens.ink,
                )),
          ],
        ),
      ),
    );
  }
}

// ── skeleton ────────────────────────────────────────────────────────────────

class PromoSkeleton extends StatelessWidget {
  const PromoSkeleton({this.width, this.height, this.radius = 16, super.key});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE9EDF5),
      highlightColor: const Color(0xFFF7F9FD),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
