import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/promo_tokens.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_gate_controller.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/promo/data/promo_products.dart';
import 'package:dealker_app/features/purchase_limits/presentation/providers/purchase_limits_provider.dart';
import 'package:dealker_app/shared/widgets/app_image.dart';
import 'package:dealker_app/shared/widgets/dealker_product_card.dart'
    show splitNameAndVariant;

/// Product tile of a promo page: square photo well, discount or condition tag,
/// add / stepper button, name + variant, price with struck MRP (only when the
/// listing really has a sale price), and one trust line.
class PromoProductCard extends StatelessWidget {
  const PromoProductCard({required this.item, required this.width, super.key});

  final PromoProduct item;
  final double width;

  /// Fixed height for a card of [width], so rails and grids need no layout pass.
  static double heightFor(double width) => width + 112;

  @override
  Widget build(BuildContext context) {
    final ProductEntity p = item.product;
    final ({String name, String? variant}) nv = splitNameAndVariant(p.name);
    final int off = p.discountPercent;
    final String? tag = off > 0 ? '$off% OFF' : item.conditionLabel;
    final String? image = ApiConstants.resolveMediaUrl(
        p.thumbnailUrl ?? (p.images.isEmpty ? null : p.images.first));

    return PromoPressable(
      onTap: () => context.push('/product/${p.id}'),
      child: Container(
        width: width,
        height: heightFor(width),
        decoration: BoxDecoration(
          color: PromoTokens.card,
          borderRadius: BorderRadius.circular(PromoTokens.rCard),
          border: Border.all(color: PromoTokens.border),
        ),
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: width - 14,
              height: width - 14,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: PromoTokens.imageWell,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: image == null
                          ? const Icon(Icons.phone_iphone_rounded,
                              color: PromoTokens.muted, size: 40)
                          : Opacity(
                              opacity: p.inStock ? 1 : 0.45,
                              child: AppImage(
                                imageUrl: image,
                                memCacheWidth: 400,
                                memCacheHeight: 400,
                                fit: BoxFit.contain,
                              ),
                            ),
                    ),
                  ),
                  if (tag != null)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: PromoTag(
                        text: tag,
                        hot: off > 0,
                      ),
                    ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: PromoAddButton(product: p),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Name + variant share one fixed slot so short names do not
                  // leave a gap before the variant line.
                  SizedBox(
                    height: 52,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          nv.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: PromoTokens.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: PromoTokens.ink,
                            height: 1.25,
                          ),
                        ),
                        if (nv.variant != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              nv.variant!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PromoTokens.small.copyWith(fontSize: 11.5),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 22,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            promoMoney(p.effectivePrice),
                            style: const TextStyle(
                              fontFamily: PromoTokens.display,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: PromoTokens.ink,
                              height: 1.1,
                            ),
                          ),
                          if (p.isOnSale && p.salePrice! < p.price) ...<Widget>[
                            const SizedBox(width: 5),
                            Text(
                              promoMoney(p.price),
                              maxLines: 1,
                              style: PromoTokens.small.copyWith(
                                fontSize: 11.5,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: PromoTokens.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _TrustLine(product: p),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustLine extends StatelessWidget {
  const _TrustLine({required this.product});

  final ProductEntity product;

  @override
  Widget build(BuildContext context) {
    if (!product.inStock) {
      return Text('Out of stock',
          style: PromoTokens.small.copyWith(
              color: PromoTokens.error,
              fontWeight: FontWeight.w700,
              fontSize: 11.5));
    }
    final String text = product.hasDeliveryTime
        ? 'Delivery ${product.formattedDeliveryTime}'
        : product.lowStock
            ? 'Only ${product.stockQuantity} left'
            : 'Dealkr Assured';
    final bool urgent = product.lowStock && !product.hasDeliveryTime;
    return Row(
      children: <Widget>[
        Icon(
          product.hasDeliveryTime
              ? Icons.bolt_rounded
              : urgent
                  ? Icons.local_fire_department_rounded
                  : Icons.verified_rounded,
          size: 13,
          color: urgent ? PromoTokens.rose : PromoTokens.success,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PromoTokens.small.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: urgent ? PromoTokens.rose : PromoTokens.success,
            ),
          ),
        ),
      ],
    );
  }
}

/// Small pill on a product photo: rose for a real discount, navy tint for a
/// listing condition.
class PromoTag extends StatelessWidget {
  const PromoTag({required this.text, this.hot = false, super.key});

  final String text;
  final bool hot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: hot ? PromoTokens.rose : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: hot ? null : Border.all(color: PromoTokens.navyTintBorder),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: PromoTokens.display,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
          color: hot ? Colors.white : PromoTokens.navy,
          height: 1.1,
        ),
      ),
    );
  }
}

/// "+" that becomes "− 1 +" once in the cart. Same rules as the home card:
/// login gate, purchase limits, options sheet → product page.
class PromoAddButton extends ConsumerWidget {
  const PromoAddButton({required this.product, this.big = false, super.key});

  final ProductEntity product;
  final bool big;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int qty = product.hasMultipleOptions
        ? 0
        : ref.watch(cartItemQuantityProvider(product.id));
    final double h = big ? 44 : 34;
    final BorderRadius br = BorderRadius.circular(big ? 14 : 11);

    Future<void> add() async {
      if (product.hasMultipleOptions) {
        context.push('/product/${product.id}');
        return;
      }
      if (ref.read(purchaseLimitStatusProvider(product.id))?.isAtLimit ??
          false) {
        AppToast.show(context, 'Maximum product order complete');
        return;
      }
      final bool allowed = await ref
          .read(authGateControllerProvider)
          .protectAddToCart(context, product);
      if (!allowed || !context.mounted) return;
      final result = await ref.read(cartProvider.notifier).addItem(
            product.id,
            1,
            product: product,
            shopProductId: product.shopProductId,
          );
      if (context.mounted && !result.isSuccess) {
        showCartSnackBar(context, result.failure!.message);
      }
    }

    Future<void> step(int delta) async {
      if (delta > 0 &&
          (ref.read(purchaseLimitStatusProvider(product.id))?.isAtLimit ??
              false)) {
        AppToast.show(context, 'Maximum product order complete');
        return;
      }
      final cart = ref.read(cartProvider.notifier);
      final result = qty + delta <= 0
          ? await cart.removeItem(product.id,
              shopProductId: product.shopProductId)
          : await cart.updateItem(product.id, qty + delta,
              shopProductId: product.shopProductId);
      if (context.mounted && !result.isSuccess) {
        showCartSnackBar(context, result.failure!.message);
      }
    }

    if (!product.inStock) {
      return big
          ? _shell(
              h: h,
              br: br,
              fill: const Color(0xFFE9ECF3),
              child: const Text('Sold out',
                  style: TextStyle(
                      fontFamily: PromoTokens.display,
                      fontWeight: FontWeight.w800,
                      color: PromoTokens.muted)),
            )
          : const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (Widget c, Animation<double> a) => ScaleTransition(
          scale: a, child: FadeTransition(opacity: a, child: c)),
      child: qty > 0
          ? _shell(
              key: const ValueKey<String>('stepper'),
              h: h,
              br: br,
              fill: PromoTokens.navy,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _tap(Icons.remove_rounded, h, () => step(-1)),
                  SizedBox(
                    width: big ? 28 : 18,
                    child: Text('$qty',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: PromoTokens.display,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Colors.white,
                        )),
                  ),
                  _tap(Icons.add_rounded, h, () => step(1)),
                ],
              ),
            )
          : Material(
              key: const ValueKey<String>('add'),
              color: big ? PromoTokens.navy : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: br,
                side: const BorderSide(color: PromoTokens.navy, width: 1.6),
              ),
              elevation: 0,
              child: InkWell(
                borderRadius: br,
                onTap: add,
                child: SizedBox(
                  height: h,
                  width: big ? double.infinity : null,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: big ? 18 : 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.add_rounded,
                              size: 20,
                              color: big ? Colors.white : PromoTokens.navy),
                          if (big) ...<Widget>[
                            const SizedBox(width: 6),
                            const Text('Add to cart',
                                style: TextStyle(
                                  fontFamily: PromoTokens.display,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: Colors.white,
                                )),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _shell({
    required double h,
    required BorderRadius br,
    required Color fill,
    required Widget child,
    Key? key,
  }) =>
      Container(
        key: key,
        height: h,
        width: big ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(color: fill, borderRadius: br),
        child: Center(widthFactor: 1, child: child),
      );

  Widget _tap(IconData icon, double h, VoidCallback onTap) => InkResponse(
        onTap: onTap,
        radius: 18,
        child: SizedBox(
          width: 26,
          height: h,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      );
}

/// Scales down slightly while pressed (Zepto-style tap feedback).
class PromoPressable extends StatefulWidget {
  const PromoPressable({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<PromoPressable> createState() => _PromoPressableState();
}

class _PromoPressableState extends State<PromoPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
