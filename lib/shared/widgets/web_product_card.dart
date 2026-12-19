import 'package:flutter/material.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/core/utils/extensions/double_extensions.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/web_home_viewport.dart';

class WebProductCard extends StatelessWidget {
  const WebProductCard({required this.product, required this.onTap, super.key})
      : compact = false;
  const WebProductCard.compact(
      {required this.product, required this.onTap, super.key})
      : compact = true;
  final bool compact;
  final ProductEntity product;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    if ((WebHomeViewport.widthOf(context) ?? MediaQuery.sizeOf(context).width) <
        700) return const SizedBox.shrink();
    final image = product.thumbnailUrl ??
        (product.images.isEmpty ? '' : product.images.first);
    if (compact) {
      return Container(
          width: 292,
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: WebTokens.border),
              borderRadius: BorderRadius.circular(14)),
          child: Material(
              color: Colors.transparent,
              child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(children: [
                    Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(children: [
                          SizedBox(
                              width: 130,
                              height: 120,
                              child: image.isEmpty
                                  ? const SizedBox.shrink()
                                  : AppImage(
                                      imageUrl: image,
                                      memCacheWidth: 300,
                                      memCacheHeight: 300,
                                      fit: BoxFit.contain)),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(product.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Text(product.effectivePrice.toInrCurrency,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: WebTokens.navy)),
                              ])),
                        ])),
                    if (product.isOnSale && product.discountPercent > 0)
                      Positioned(
                          left: 6,
                          top: 6,
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFF43F5E),
                                  borderRadius: BorderRadius.circular(5)),
                              child: Text('${product.discountPercent}% off',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700)))),
                  ]))));
    }
    return MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler:
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2)),
        child: Container(
            width: 280,
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: WebTokens.border)),
            child: Material(
                color: Colors.transparent,
                child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                  height: 210,
                                  width: double.infinity,
                                  child: image.isEmpty
                                      ? const SizedBox.shrink()
                                      : AppImage(
                                          imageUrl: image,
                                          memCacheWidth: 560,
                                          memCacheHeight: 400,
                                          fit: BoxFit.contain)),
                              const SizedBox(height: 8),
                              Expanded(
                                  child: Text(product.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: WebTokens.ink))),
                              const SizedBox(height: 6),
                              if (product.hasRating)
                                Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: WebTokens.navyTint,
                                        borderRadius: BorderRadius.circular(8)),
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              size: 14,
                                              color: WebTokens.yellow),
                                          Text(
                                              ' ${product.avgRating.toStringAsFixed(1)} (${product.ratingCount})',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: WebTokens.navy))
                                        ])),
                              const SizedBox(height: 6),
                              FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Wrap(
                                      spacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                            product
                                                .effectivePrice.toInrCurrency,
                                            style: const TextStyle(
                                                fontFamily:
                                                    WebTokens.headingFont,
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800,
                                                color: WebTokens.navy)),
                                        if (product.isOnSale)
                                          Text(product.price.toInrCurrency,
                                              style: const TextStyle(
                                                  color: WebTokens.muted,
                                                  decoration: TextDecoration
                                                      .lineThrough)),
                                        if (product.isOnSale &&
                                            product.discountPercent > 0)
                                          Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                  color: WebTokens.successTint,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          10)),
                                              child: Text(
                                                  '-${product.discountPercent}%',
                                                  style: const TextStyle(
                                                      color: WebTokens.success,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 12))),
                                      ])),
                            ]))))));
  }
}
