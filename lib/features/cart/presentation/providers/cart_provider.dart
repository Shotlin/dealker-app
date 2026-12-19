import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:dealker_app/core/analytics/analytics_service.dart';
import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/core/errors/failure.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_state.dart';
import 'package:dealker_app/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:dealker_app/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:dealker_app/features/cart/domain/entities/cart_entity.dart';
import 'package:dealker_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:dealker_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:dealker_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:dealker_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:dealker_app/features/cart/domain/usecases/get_cart.dart';
import 'package:dealker_app/features/cart/domain/usecases/remove_item.dart';
import 'package:dealker_app/features/cart/domain/usecases/update_item.dart';
import 'package:dealker_app/features/cart/domain/usecases/validate_cart.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';

part 'cart_provider.g.dart';

/// Surfaces cart-mutation failures (add/update/remove) that happen after
/// the widget that triggered them (e.g. a product card's +/- button) has
/// already been unmounted — navigated away from, or the screen popped —
/// so the normal `if (!context.mounted) return;` snackbar guard in the
/// calling widget silently swallows the error. `CartNotifier` is
/// `keepAlive` and outlives any single screen, so it publishes failures
/// here; [AppShell] (the always-mounted root shell) listens and shows
/// the toast regardless of which screen was on top when the request
/// actually completed. Without this, a quantity change that fails after
/// the user has already navigated away looks to them like it silently
/// "reset itself" on next launch — the optimistic UI reverted correctly,
/// but nothing ever told them why.
class CartMutationFailureNotifier extends ValueNotifier<Failure?> {
  CartMutationFailureNotifier() : super(null);

  void report(Failure failure) {
    value = failure;
  }
}

final cartMutationFailureNotifier = CartMutationFailureNotifier();

/// The cart could not be loaded because the phone has no connection (the cart screen shows "You're offline").
class CartOfflineError implements Exception {
  const CartOfflineError(this.message);
  final String message;
  @override
  String toString() => message;
}

final cartRemoteDataSourceProvider = Provider<CartRemoteDataSource>((Ref ref) {
  return CartRemoteDataSource(ref.watch(apiClientProvider));
});

final cartRepositoryProvider = Provider<CartRepository>((Ref ref) {
  return CartRepositoryImpl(
    remoteDataSource: ref.watch(cartRemoteDataSourceProvider),
  );
});

final getCartUseCaseProvider = Provider<GetCartUseCase>((Ref ref) {
  return GetCartUseCase(ref.watch(cartRepositoryProvider));
});

final addToCartUseCaseProvider = Provider<AddToCartUseCase>((Ref ref) {
  return AddToCartUseCase(ref.watch(cartRepositoryProvider));
});

final updateCartItemUseCaseProvider = Provider<UpdateItemUseCase>((Ref ref) {
  return UpdateItemUseCase(ref.watch(cartRepositoryProvider));
});

final removeCartItemUseCaseProvider = Provider<RemoveItemUseCase>((Ref ref) {
  return RemoveItemUseCase(ref.watch(cartRepositoryProvider));
});

final clearCartUseCaseProvider = Provider<ClearCartUseCase>((Ref ref) {
  return ClearCartUseCase(ref.watch(cartRepositoryProvider));
});

final validateCartUseCaseProvider = Provider<ValidateCartUseCase>((Ref ref) {
  return ValidateCartUseCase(ref.watch(cartRepositoryProvider));
});

class CartActionResult {
  const CartActionResult({
    this.failure,
  });

  final Failure? failure;

  bool get isSuccess => failure == null;
}

class CartValidationOutcome {
  const CartValidationOutcome({
    required this.valid,
    required this.warnings,
    this.failure,
  });

  final bool valid;
  final List<String> warnings;
  final Failure? failure;

  bool get hasFailure => failure != null;
}

/// What the cart screen / checkout need to know about the cart's sync state with the server.
///
/// [confirmedVersion] is the server cart version of the last SERVER-CONFIRMED cart, published only when no
/// cart change is in flight. The bill is fetched only for that — never for the optimistic on-screen cart.
/// [syncing] is true while any cart change is queued or in flight (Pay must stay disabled).
class CartSyncState {
  const CartSyncState({this.confirmedVersion = 0, this.syncing = false, this.revision = 0});

  final int confirmedVersion;
  final bool syncing;

  /// Bumped every time the confirmed cart changes, even by a server that does not send versions (version 0),
  /// so the bill is always refetched after a confirmed change.
  final int revision;

  CartSyncState copyWith({int? confirmedVersion, bool? syncing, int? revision}) => CartSyncState(
        confirmedVersion: confirmedVersion ?? this.confirmedVersion,
        syncing: syncing ?? this.syncing,
        revision: revision ?? this.revision,
      );
}

class CartSyncNotifier extends Notifier<CartSyncState> {
  @override
  CartSyncState build() => const CartSyncState();

  void setSyncing(bool value) {
    if (state.syncing != value) state = state.copyWith(syncing: value);
  }

  void publishConfirmed(int version) {
    state = state.copyWith(
      confirmedVersion: version,
      syncing: false,
      revision: state.revision + 1,
    );
  }
}

final cartSyncProvider =
    NotifierProvider<CartSyncNotifier, CartSyncState>(CartSyncNotifier.new);

enum _CartOpKind { add, update, remove }

/// One queued cart change. Changes run one at a time, in tap order.
class _CartOp {
  _CartOp({
    required this.kind,
    required this.productId,
    this.shopProductId,
    this.shopId,
    this.quantity = 0,
    this.product,
  });

  final _CartOpKind kind;
  final String productId;
  final String? shopProductId;
  final String? shopId;
  int quantity;
  final ProductEntity? product;
  bool started = false;
  final Completer<CartActionResult> completer = Completer<CartActionResult>();
}

@Riverpod(keepAlive: true)
class CartNotifier extends _$CartNotifier {
  /// The last cart the SERVER confirmed. Everything on screen is this plus the optimistic effect of [_pending].
  CartEntity? _confirmed;
  final List<_CartOp> _pending = <_CartOp>[];
  bool _draining = false;

  @override
  Future<CartEntity> build() async {
    final isAuthenticated = ref.watch(authStateProvider) is AuthAuthenticated;
    if (!isAuthenticated) {
      _confirmed = CartEntity.empty();
      return CartEntity.empty();
    }

    final result = await ref.read(getCartUseCaseProvider).call();
    return result.fold(
      (failure) => throw (failure is NetworkFailure
          ? CartOfflineError(failure.message)
          : StateError(failure.message)),
      (cart) {
        _confirmed = cart;
        // Every successful (re)load is a server-confirmed cart (first load, refresh(), NotFound recovery, the
        // invalidate after a 409, recovery from an offline error): publish so the bill is fetched for it.
        // If changes are queued, their own completion publishes instead. One extra GET on cold start is fine.
        if (_pending.isEmpty) {
          Future<void>.microtask(() => _publishConfirmed(cart));
        }
        return cart;
      },
    );
  }

  void _publishConfirmed(CartEntity cart) {
    try {
      ref.read(cartSyncProvider.notifier).publishConfirmed(cart.cartVersion);
    } catch (_) {
      // provider disposed (tests / sign-out)
    }
  }

  void _setSyncing(bool value) {
    try {
      ref.read(cartSyncProvider.notifier).setSyncing(value);
    } catch (_) {}
  }

  Future<CartActionResult> addItem(
    String productId,
    int quantity, {
    ProductEntity? product,
    String? shopProductId,
  }) async {
    if (!_isAuthenticated) {
      return const CartActionResult(
        failure: AuthFailure(message: 'Please log in to add items to cart.'),
      );
    }

    final op = _CartOp(
      kind: _CartOpKind.add,
      productId: productId,
      shopProductId: shopProductId ?? product?.shopProductId,
      shopId: product?.shopId,
      quantity: quantity.clamp(1, 50).toInt(),
      product: product,
    );
    return _enqueue(op);
  }

  Future<CartActionResult> updateItem(
    String productId,
    int quantity, {
    String? shopProductId,
    String? shopId,
  }) async {
    if (!_isAuthenticated) {
      return const CartActionResult(
        failure: AuthFailure(message: 'Please log in to update your cart.'),
      );
    }

    final sanitizedQuantity = quantity.clamp(1, 50).toInt();

    // Rapid taps: a change for this line that has not been sent yet is simply
    // replaced by the newest quantity — only the final quantity is ever sent.
    for (final queued in _pending) {
      if (!queued.started &&
          queued.kind == _CartOpKind.update &&
          _sameLine(queued, productId, shopProductId, shopId)) {
        queued.quantity = sanitizedQuantity;
        _emitDisplay();
        return queued.completer.future;
      }
    }

    return _enqueue(
      _CartOp(
        kind: _CartOpKind.update,
        productId: productId,
        shopProductId: shopProductId,
        shopId: shopId,
        quantity: sanitizedQuantity,
      ),
    );
  }

  Future<CartActionResult> removeItem(
    String productId, {
    String? shopProductId,
    String? shopId,
  }) async {
    if (!_isAuthenticated) {
      return const CartActionResult(
        failure: AuthFailure(message: 'Please log in to update your cart.'),
      );
    }

    return _enqueue(
      _CartOp(
        kind: _CartOpKind.remove,
        productId: productId,
        shopProductId: shopProductId,
        shopId: shopId,
      ),
    );
  }

  Future<CartActionResult> clearCart() async {
    if (!_isAuthenticated) {
      return const CartActionResult(
        failure: AuthFailure(message: 'Please log in to update your cart.'),
      );
    }

    // Let queued changes settle first so the clear is the last word on the server.
    while (_pending.isNotEmpty) {
      await _pending.last.completer.future;
    }
    final previous = _confirmed ?? _currentCart;
    state = AsyncData(CartEntity.empty());
    _setSyncing(true);

    final result = await ref.read(clearCartUseCaseProvider).call();
    return result.fold(
      (failure) {
        _confirmed = previous;
        state = AsyncData(_display());
        _setSyncing(_pending.isNotEmpty);
        return CartActionResult(failure: failure);
      },
      (_) {
        // The server version moved (a clear bumps it); refetch the real cart + version.
        _confirmed = CartEntity.empty();
        state = AsyncData(CartEntity.empty());
        ref.invalidateSelf();
        return const CartActionResult();
      },
    );
  }

  Future<CartValidationOutcome> validateAndProceed() async {
    if (!_isAuthenticated) {
      return const CartValidationOutcome(
        valid: false,
        warnings: <String>[],
        failure: AuthFailure(message: 'Please log in to continue.'),
      );
    }

    while (_pending.isNotEmpty) {
      await _pending.last.completer.future;
    }

    final result = await ref.read(validateCartUseCaseProvider).call();
    return result.fold(
      (failure) => CartValidationOutcome(
        valid: false,
        warnings: const <String>[],
        failure: failure,
      ),
      (validation) {
        // validate only returns the lines; keep the tip / instructions the customer already set.
        final current = _confirmed ?? _currentCart;
        final merged = validation.cart.copyWith(
          tipAmount: current.tipAmount,
          deliveryInstructions: current.deliveryInstructions,
        );
        _confirmed = merged;
        state = AsyncData(merged);
        _publishConfirmed(merged);
        return CartValidationOutcome(
          valid: validation.valid,
          warnings: validation.warnings,
        );
      },
    );
  }

  void refresh() {
    ref.invalidateSelf();
  }

  // ── Queue ──────────────────────────────────────────────────────────────

  Future<CartActionResult> _enqueue(_CartOp op) {
    _pending.add(op);
    _setSyncing(true);
    _emitDisplay();
    unawaited(_drain());
    return op.completer.future;
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_pending.isNotEmpty) {
        final op = _pending.first;
        op.started = true;
        CartActionResult outcome;
        try {
          outcome = await _execute(op);
        } catch (_) {
          outcome = const CartActionResult(
            failure: UnknownFailure(message: 'Unable to update your cart right now.'),
          );
        }
        _pending.remove(op);
        // Roll back = just drop the failed op: the display is rebuilt from the last
        // SERVER-CONFIRMED cart plus whatever is still queued.
        _emitDisplay();
        if (!op.completer.isCompleted) op.completer.complete(outcome);
      }
    } finally {
      _draining = false;
    }
    // Queue is empty: what is on screen IS the server's cart. Now (and only now) the bill may be fetched.
    final confirmed = _confirmed;
    if (confirmed != null && _pending.isEmpty) {
      state = AsyncData(confirmed);
      _publishConfirmed(confirmed);
    }
  }

  Future<CartActionResult> _execute(_CartOp op) async {
    switch (op.kind) {
      case _CartOpKind.add:
        final result = await ref.read(addToCartUseCaseProvider).call(
              productId: op.productId,
              quantity: op.quantity,
              shopProductId: op.shopProductId,
            );
        return result.fold(
          (failure) => CartActionResult(failure: failure),
          (cart) {
            _acceptConfirmed(cart);
            final price = _priceForLine(
              cart,
              op.productId,
              op.shopProductId,
              fallback: op.product?.effectivePrice ?? 0,
            );
            unawaited(
              ref.read(analyticsServiceProvider).logAddToCart(
                    op.productId,
                    op.quantity,
                    price,
                  ),
            );
            return const CartActionResult();
          },
        );
      case _CartOpKind.update:
        final result = await ref.read(updateCartItemUseCaseProvider).call(
              productId: op.productId,
              quantity: op.quantity,
              shopProductId: op.shopProductId,
            );
        return result.fold(
          (failure) {
            // If item is no longer in the backend cart (e.g. stale after
            // validateCart stripped it), refresh from backend so the UI
            // re-syncs rather than staying in a broken optimistic state.
            if (failure is NotFoundFailure ||
                failure.message.contains('not in cart') ||
                failure.message.contains('CART_ITEM_NOT_FOUND')) {
              ref.invalidateSelf();
              const notFound = NotFoundFailure(
                message: 'Item no longer in cart. Cart has been refreshed.',
              );
              cartMutationFailureNotifier.report(notFound);
              return const CartActionResult(failure: notFound);
            }
            cartMutationFailureNotifier.report(failure);
            return CartActionResult(failure: failure);
          },
          (cart) {
            _acceptConfirmed(cart);
            return const CartActionResult();
          },
        );
      case _CartOpKind.remove:
        final result = await ref
            .read(removeCartItemUseCaseProvider)
            .call(op.productId, shopProductId: op.shopProductId);
        return result.fold(
          (failure) {
            // If item is not found on backend, keep the optimistic removal
            // (it's already gone from UI) and refresh cart to fully sync.
            if (failure is NotFoundFailure ||
                failure.message.contains('not in cart') ||
                failure.message.contains('CART_ITEM_NOT_FOUND')) {
              ref.invalidateSelf();
              return const CartActionResult(); // treat as success — item is gone
            }
            cartMutationFailureNotifier.report(failure);
            return CartActionResult(failure: failure);
          },
          (cart) {
            _acceptConfirmed(cart);
            return const CartActionResult();
          },
        );
    }
  }

  /// Remember a server cart as the confirmed one — unless it is OLDER than what we already confirmed
  /// (a slow response overtaken by a newer one must never roll the cart back).
  void _acceptConfirmed(CartEntity cart) {
    final current = _confirmed;
    if (current != null &&
        cart.cartVersion > 0 &&
        current.cartVersion > cart.cartVersion) {
      return;
    }
    _confirmed = cart;
  }

  void _emitDisplay() {
    state = AsyncData(_display());
  }

  /// Last server-confirmed cart + the optimistic effect of every change still queued.
  CartEntity _display() {
    var cart = _confirmed ?? _currentCart;
    for (final op in _pending) {
      cart = _applyOptimistic(cart, op);
    }
    return cart;
  }

  CartEntity _applyOptimistic(CartEntity cart, _CartOp op) {
    switch (op.kind) {
      case _CartOpKind.add:
        return _optimisticAdd(
          cart,
          productId: op.productId,
          quantity: op.quantity,
          product: op.product,
          shopProductId: op.shopProductId,
        );
      case _CartOpKind.update:
        return _optimisticUpdate(
          cart,
          productId: op.productId,
          shopProductId: op.shopProductId,
          shopId: op.shopId,
          quantity: op.quantity,
        );
      case _CartOpKind.remove:
        return _rebuildCart(
          cart,
          cart.items
              .where((item) =>
                  !_lineMatches(item, op.productId, op.shopProductId, op.shopId))
              .toList(growable: false),
        );
    }
  }

  bool get _isAuthenticated => ref.read(authStateProvider) is AuthAuthenticated;

  CartEntity get _currentCart => switch (state) {
        AsyncData(:final value) => value,
        _ => CartEntity.empty(),
      };

  /// A cart line is identified by its shop listing (shopProductId); only when that is unknown do we
  /// fall back to product + shop — never productId alone when a shop is known, so the same product
  /// sold by two shops stays two independent lines.
  bool _lineMatches(
    CartItemEntity item,
    String productId,
    String? shopProductId,
    String? shopId,
  ) {
    if (shopProductId != null && item.shopProductId != null) {
      return item.shopProductId == shopProductId;
    }
    if (item.productId != productId) return false;
    if (shopId != null && item.shopId != null) return item.shopId == shopId;
    return true;
  }

  bool _sameLine(
    _CartOp op,
    String productId,
    String? shopProductId,
    String? shopId,
  ) {
    if (op.shopProductId != null && shopProductId != null) {
      return op.shopProductId == shopProductId;
    }
    if (op.productId != productId) return false;
    if (op.shopId != null && shopId != null) return op.shopId == shopId;
    return true;
  }

  CartEntity _optimisticAdd(
    CartEntity cart, {
    required String productId,
    required int quantity,
    ProductEntity? product,
    String? shopProductId,
  }) {
    final items = cart.items.toList(growable: true);
    final index = items.indexWhere(
      (item) => _lineMatches(item, productId, shopProductId, product?.shopId),
    );

    if (index >= 0) {
      final existing = items[index];
      final nextQuantity = (existing.quantity + quantity).clamp(1, 50);
      items[index] = existing.copyWith(
        quantity: nextQuantity,
        total: existing.effectivePrice * nextQuantity,
      );
      return _rebuildCart(cart, items);
    }

    final optimisticItem = CartItemEntity(
      productId: productId,
      name: product?.name ?? 'Updating item...',
      price: product?.price ?? 0,
      salePrice: product?.salePrice,
      quantity: quantity.clamp(1, 50),
      total: (product?.effectivePrice ?? 0) * quantity.clamp(1, 50),
      unit: product?.unit,
      netQuantity: product?.netQuantity,
      optionLabel: product?.optionLabel,
      thumbnailUrl: product?.thumbnailUrl ??
          (product?.images.isNotEmpty == true ? product!.images.first : null),
      // Carry the seller so the cart groups this line under its vendor
      // immediately, instead of a blank "Seller" header until the server
      // response replaces it.
      shopProductId: shopProductId ?? product?.shopProductId,
      shopId: product?.shopId,
      shopName: product?.vendorName,
    );
    items.add(optimisticItem);
    return _rebuildCart(cart, items);
  }

  CartEntity _optimisticUpdate(
    CartEntity cart, {
    required String productId,
    String? shopProductId,
    String? shopId,
    required int quantity,
  }) {
    final items = cart.items.map((item) {
      if (!_lineMatches(item, productId, shopProductId, shopId)) {
        return item;
      }
      return item.copyWith(
        quantity: quantity,
        total: item.effectivePrice * quantity,
      );
    }).toList(growable: false);

    return _rebuildCart(cart, items);
  }

  /// Rebuilds totals for [items], keeping everything else about [base] (tip, instructions, version).
  CartEntity _rebuildCart(CartEntity base, List<CartItemEntity> items) {
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    final itemCount = items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return base.copyWith(
      items: items,
      subtotal: subtotal,
      itemCount: itemCount,
    );
  }

  double _priceForLine(
    CartEntity cart,
    String productId,
    String? shopProductId, {
    required double fallback,
  }) {
    for (final item in cart.items) {
      if (_lineMatches(item, productId, shopProductId, null)) {
        return item.effectivePrice;
      }
    }
    return fallback;
  }
}

@riverpod
int cartCount(Ref ref) {
  final cartAsync = ref.watch(cartProvider);
  return switch (cartAsync) {
    AsyncData(:final value) => value.itemCount,
    _ => 0,
  };
}

final _cartItemQuantitiesProvider = Provider<Map<String, int>>((Ref ref) {
  return ref.watch(
    cartProvider.select((cartAsync) {
      final cart = switch (cartAsync) {
        AsyncData(:final value) => value,
        _ => null,
      };

      if (cart == null || cart.items.isEmpty) {
        return const <String, int>{};
      }

      return Map<String, int>.unmodifiable(
        <String, int>{
          for (final item in cart.items) item.productId: item.quantity,
        },
      );
    }),
  );
});

@riverpod
int cartItemQuantity(Ref ref, String productId) {
  return ref.watch(
    _cartItemQuantitiesProvider
        .select((quantities) => quantities[productId] ?? 0),
  );
}

/// Derived provider: cart subtotal as a plain double (0.0 when cart is loading/empty).
/// Used by DeliveryPromoBar to compute remaining amount for free delivery.
final cartTotalProvider = Provider<double>((Ref ref) {
  final cartAsync = ref.watch(cartProvider);
  return cartAsync.asData?.value.subtotal ?? 0.0;
});

void showCartSnackBar(
  BuildContext context,
  String message, {
  bool isError = true, // kept for API compatibility, type now auto-detected
}) {
  final displayMessage = _mapCartErrorMessage(message);
  AppToast.show(context, displayMessage);
}

/// Maps technical backend error messages to user-friendly copy.
/// Prevents raw strings like "Invalid or expired refresh token" reaching users.
String _mapCartErrorMessage(String raw) {
  final lower = raw.toLowerCase();
  if (lower.contains('refresh token') ||
      lower.contains('expired') && lower.contains('token') ||
      lower.contains('invalid token') ||
      lower.contains('unauthorized') ||
      lower.contains('not authenticated') ||
      lower.contains('session has expired')) {
    return 'Your session has expired. Please sign in again.';
  }
  if (lower.contains('jwt') || lower.contains('signature')) {
    return 'Your session has expired. Please sign in again.';
  }
  if (lower.contains('uuid') || lower.contains('syntax error')) {
    return 'Something went wrong. Please try again.';
  }
  if (lower.contains('validation error') && lower.length < 20) {
    return 'Something went wrong. Please try again.';
  }
  // FIX: Real users with no allocation get a clear action message.
  if (lower.contains('shop_allocation_required') ||
      lower.contains('please set your delivery address') ||
      lower.contains('allocation_required')) {
    return 'Please set your delivery address to add items to cart.';
  }
  if (lower.contains('not available in any of your shops') ||
      lower.contains('not available in your delivery area')) {
    return 'This product is not available at your location.';
  }
  return raw;
}
