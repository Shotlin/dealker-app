import 'package:flutter/material.dart';

import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/marketplace_product_box.dart';

/// Product information and purchasing controls arranged for a wide viewport.
class WebProductOverview extends StatefulWidget {
  const WebProductOverview(
      {required this.product,
      required this.onAdd,
      required this.onBuy,
      required this.onWishlist,
      this.onExchange,
      this.exchangeMaxValue = 0,
      this.isWishlisted = false,
      super.key});
  final ProductEntity product;
  final VoidCallback onAdd;
  final VoidCallback onBuy;
  final VoidCallback onWishlist;
  final VoidCallback? onExchange;
  final double exchangeMaxValue;
  final bool isWishlisted;

  @override
  State<WebProductOverview> createState() => _WebProductOverviewState();
}

class _WebProductOverviewState extends State<WebProductOverview> {
  int selected = 0;

  @override
  void didUpdateWidget(covariant WebProductOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) selected = 0;
  }

  static const TextStyle _heading = TextStyle(
    fontFamily: WebTokens.headingFont,
    color: WebTokens.navy,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final images = p.images.where((image) => image.trim().isNotEmpty).toList();
    if (images.isEmpty && (p.thumbnailUrl?.isNotEmpty ?? false)) {
      images.add(p.thumbnailUrl!);
    }
    final seller = p.soldBy ?? p.vendorName;
    return LayoutBuilder(builder: (context, constraints) {
      final stacked = constraints.maxWidth < 860;
      final gallery = _Gallery(
        images: images,
        selected: selected,
        stacked: stacked,
        onSelect: (index) => setState(() => selected = index),
      );
      final info = _BuyBox(
        product: p,
        seller: seller,
        onAdd: widget.onAdd,
        onBuy: widget.onBuy,
        onWishlist: widget.onWishlist,
        onExchange: widget.onExchange,
        exchangeMaxValue: widget.exchangeMaxValue,
        isWishlisted: widget.isWishlisted,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Breadcrumb(category: p.categoryName, name: p.name),
          const SizedBox(height: 16),
          if (stacked)
            Column(children: [gallery, const SizedBox(height: 16), info])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 6, child: gallery),
              const SizedBox(width: 32),
              Expanded(flex: 5, child: info),
            ]),
        ],
      );
    });
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.category, required this.name});
  final String? category;
  final String name;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 13, color: WebTokens.muted);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        const Text('Home', style: style),
        const Icon(Icons.chevron_right, size: 16, color: WebTokens.muted),
        if (category != null && category!.trim().isNotEmpty) ...[
          Text(category!, style: style),
          const Icon(Icons.chevron_right, size: 16, color: WebTokens.muted),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                  color: WebTokens.ink, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.images,
    required this.selected,
    required this.stacked,
    required this.onSelect,
  });

  final List<String> images;
  final int selected;
  final bool stacked;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final main = Container(
      height: stacked ? 340 : 540,
      width: double.infinity,
      decoration: BoxDecoration(
        color: WebTokens.surface,
        border: Border.all(color: WebTokens.border),
        borderRadius: BorderRadius.circular(WebTokens.radiusCard),
      ),
      padding: const EdgeInsets.all(32),
      child: images.isEmpty
          ? const Icon(Icons.image_outlined, size: 64, color: WebTokens.muted)
          : AppImage(
              imageUrl: images[selected.clamp(0, images.length - 1)],
              memCacheWidth: 1200,
              memCacheHeight: 1200,
              fit: BoxFit.contain),
    );
    if (images.length < 2) return main;
    Widget thumb(int index) => InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onSelect(index),
          child: Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: WebTokens.surface,
              border: Border.all(
                  color:
                      selected == index ? WebTokens.navy : WebTokens.border,
                  width: selected == index ? 2 : 1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: AppImage(
                imageUrl: images[index],
                memCacheWidth: 200,
                memCacheHeight: 200,
                fit: BoxFit.contain),
          ),
        );
    if (stacked) {
      return Column(children: [
        main,
        const SizedBox(height: 12),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) => thumb(index),
          ),
        ),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 72,
        height: 540,
        child: ListView.separated(
          itemCount: images.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, index) => thumb(index),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(child: main),
    ]);
  }
}

class _BuyBox extends StatelessWidget {
  const _BuyBox({
    required this.product,
    required this.seller,
    required this.onAdd,
    required this.onBuy,
    required this.onWishlist,
    required this.onExchange,
    required this.exchangeMaxValue,
    required this.isWishlisted,
  });

  final ProductEntity product;
  final String? seller;
  final VoidCallback onAdd;
  final VoidCallback onBuy;
  final VoidCallback onWishlist;
  final VoidCallback? onExchange;
  final double exchangeMaxValue;
  final bool isWishlisted;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final brand = p.brand?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: WebTokens.surface,
        borderRadius: BorderRadius.circular(WebTokens.radiusCard),
        border: Border.all(color: WebTokens.border),
        boxShadow: WebTokens.softShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (brand.isNotEmpty) ...[
          Text(brand.toUpperCase(),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: WebTokens.muted)),
          const SizedBox(height: 8),
        ],
        Text(p.name, style: _WebProductOverviewState._heading.copyWith(fontSize: 28, height: 1.2)),
        if (p.hasRating) ...[
          const SizedBox(height: 14),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: WebTokens.navyTint,
                  borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded,
                    size: 16, color: Color(0xFFEA8C00)),
                const SizedBox(width: 4),
                Text(p.avgRating.toStringAsFixed(1),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: WebTokens.navy)),
              ]),
            ),
            const SizedBox(width: 10),
            Text('${p.ratingCount} reviews',
                style: const TextStyle(color: WebTokens.body, fontSize: 14)),
          ]),
        ],
        const SizedBox(height: 24),
        Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(MarketplaceProductBox.inr(p.effectivePrice),
                  style: _WebProductOverviewState._heading
                      .copyWith(fontSize: 38, letterSpacing: -1)),
              if (p.isOnSale) ...[
                Text(MarketplaceProductBox.inr(p.price),
                    style: const TextStyle(
                        fontSize: 18,
                        color: WebTokens.muted,
                        decoration: TextDecoration.lineThrough)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: WebTokens.successTint,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text('${p.discountPercent}% off',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: WebTokens.success)),
                ),
              ],
            ]),
        const SizedBox(height: 20),
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.inStock ? WebTokens.successTint : const Color(0xFFFDECEC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(p.inStock ? 'In stock' : 'Out of stock',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.inStock
                        ? WebTokens.success
                        : const Color(0xFFE5232E))),
          ),
          if (seller != null && seller!.trim().isNotEmpty) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text('Sold by $seller',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: WebTokens.body, fontSize: 14)),
            ),
          ],
        ]),
        const SizedBox(height: 28),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                onPressed: p.inStock ? onAdd : null,
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Add to cart'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: WebTokens.navy,
                  side: const BorderSide(color: WebTokens.navy, width: 1.5),
                  textStyle: const TextStyle(
                      fontFamily: WebTokens.headingFont,
                      fontWeight: FontWeight.w800,
                      fontSize: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(WebTokens.radiusControl)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: p.inStock ? onBuy : null,
                style: FilledButton.styleFrom(
                  backgroundColor: WebTokens.navy,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                      fontFamily: WebTokens.headingFont,
                      fontWeight: FontWeight.w800,
                      fontSize: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(WebTokens.radiusControl)),
                ),
                child: const Text('Buy now'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 54,
            height: 54,
            child: OutlinedButton(
              onPressed: onWishlist,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: WebTokens.border, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(WebTokens.radiusControl)),
              ),
              child: Tooltip(
                message: isWishlisted
                    ? 'Remove from wishlist'
                    : 'Add to wishlist',
                child: Icon(
                    isWishlisted
                        ? Icons.favorite
                        : Icons.favorite_border_rounded,
                    color: isWishlisted ? WebTokens.rose : WebTokens.navy),
              ),
            ),
          ),
        ]),
        if (onExchange != null) ...[
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: WebTokens.navyTint,
              border: Border.all(color: WebTokens.navyTintBorder),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Exchange your old device',
                          style: TextStyle(
                              fontFamily: WebTokens.headingFont,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: WebTokens.navy)),
                      const SizedBox(height: 4),
                      Text(
                          exchangeMaxValue > 0
                              ? 'Estimated value up to ${MarketplaceProductBox.inr(exchangeMaxValue)}'
                              : 'Get an estimate for your old phone',
                          style: const TextStyle(
                              color: WebTokens.body, fontSize: 14)),
                    ]),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: onExchange,
                style: OutlinedButton.styleFrom(
                  foregroundColor: WebTokens.navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: WebTokens.navyTintBorder),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Check exchange value'),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}
