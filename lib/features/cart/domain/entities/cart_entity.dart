import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:dealker_app/features/cart/domain/entities/cart_item_entity.dart';

part 'cart_entity.freezed.dart';

@freezed
abstract class CartEntity with _$CartEntity {
  const CartEntity._();

  const factory CartEntity({
    required List<CartItemEntity> items,
    required double subtotal,
    required int itemCount,
    @Default(0) double tipAmount,
    String? deliveryInstructions,

    /// Server cart version this cart reflects (0 = unknown / older server). The bill and the order
    /// request carry it so a bill priced for a different cart is never shown or charged.
    @Default(0) int cartVersion,
  }) = _CartEntity;

  factory CartEntity.empty() =>
      const CartEntity(items: <CartItemEntity>[], subtotal: 0, itemCount: 0);

  bool get isEmpty => items.isEmpty || itemCount == 0;

  double get totalSavings => items.fold<double>(
        0,
        (sum, item) => sum + item.totalSavings,
      );
}
