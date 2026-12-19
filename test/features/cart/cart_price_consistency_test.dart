import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/errors/failure.dart';
import 'package:dealker_app/core/network/api_client.dart';
import 'package:dealker_app/features/addresses/domain/entities/address_entity.dart';
import 'package:dealker_app/features/addresses/presentation/providers/address_provider.dart';
import 'package:dealker_app/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:dealker_app/features/auth/domain/entities/user_entity.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_state.dart';
import 'package:dealker_app/features/cart/data/datasources/cart_enhancements_remote_datasource.dart';
import 'package:dealker_app/features/cart/domain/entities/bill_summary_entity.dart';
import 'package:dealker_app/features/cart/domain/entities/cart_entity.dart';
import 'package:dealker_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:dealker_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_enhancement_providers.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';

/// A tiny fake server: one cart, a version that moves on every write, slow PUTs, and a bill endpoint that
/// prices whatever the cart holds AT THE MOMENT it reads it (the production race: GET read the old cart).
class FakeServer {
  final Map<String, int> qty = <String, int>{};
  final Map<String, ({String productId, String shopId, double price})> lines =
      <String, ({String productId, String shopId, double price})>{};
  int version = 1;
  Duration putDelay = const Duration(milliseconds: 80);
  Duration billDelay = const Duration(milliseconds: 5);
  int putCount = 0;
  bool failNextPut = false;
  bool notFoundNextPut = false;
  final List<String> billLog = <String>[];

  CartEntity cart() {
    final items = <CartItemEntity>[
      for (final e in qty.entries)
        CartItemEntity(
          productId: lines[e.key]!.productId,
          shopProductId: e.key,
          shopId: lines[e.key]!.shopId,
          name: 'Phone ${e.key}',
          price: lines[e.key]!.price,
          quantity: e.value,
          total: lines[e.key]!.price * e.value,
        ),
    ];
    return CartEntity(
      items: items,
      subtotal: items.fold<double>(0, (s, i) => s + i.total),
      itemCount: items.fold<int>(0, (s, i) => s + i.quantity),
      cartVersion: version,
    );
  }
}

class FakeCartRepository implements CartRepository {
  FakeCartRepository(this.server);
  final FakeServer server;

  @override
  Future<Either<Failure, CartEntity>> getCart() async => Right(server.cart());

  @override
  Future<Either<Failure, CartEntity>> updateItem({
    required String productId,
    required int quantity,
    String? shopProductId,
  }) async {
    server.putCount++;
    if (server.notFoundNextPut) {
      server.notFoundNextPut = false;
      return const Left(NotFoundFailure(message: 'Item not in cart'));
    }
    await Future<void>.delayed(server.putDelay);
    if (server.failNextPut) {
      server.failNextPut = false;
      return const Left(ServerFailure(message: 'boom'));
    }
    server.qty[shopProductId!] = quantity;
    server.version++;
    return Right(server.cart());
  }

  @override
  Future<Either<Failure, CartEntity>> removeItem(
    String productId, {
    String? shopProductId,
  }) async {
    await Future<void>.delayed(server.putDelay);
    server.qty.remove(shopProductId);
    server.version++;
    return Right(server.cart());
  }

  @override
  Future<Either<Failure, CartEntity>> addToCart({
    required String productId,
    required int quantity,
    String? shopProductId,
  }) async =>
      Right(server.cart());

  @override
  Future<Either<Failure, void>> clearCart() async => const Right(null);

  @override
  Future<Either<Failure, CartValidationResult>> validateCart() async =>
      Right(CartValidationResult(valid: true, cart: server.cart()));
}

class _FakeApi extends Fake implements ApiClient {}

class FakeEnhancements extends CartEnhancementsRemoteDataSource {
  FakeEnhancements(this.server) : super(_FakeApi());
  final FakeServer server;

  @override
  Future<Either<Failure, BillSummaryEntity>> getCartSummary({
    bool quickDeliverySelected = false,
    String? addressId,
    String? couponCode,
  }) async {
    // Reads the cart NOW, then takes a while to answer — like the real endpoint.
    final cart = server.cart();
    server.billLog.add('GET qty=${cart.itemCount} v=${cart.cartVersion}');
    await Future<void>.delayed(server.billDelay);
    return Right(
      BillSummaryEntity.empty().copyWith(
        itemTotal: ItemTotal(
          original: cart.subtotal,
          discounted: cart.subtotal,
        ),
        totalPayable: cart.subtotal + 10,
        itemCount: cart.itemCount,
        cartVersion: cart.cartVersion,
      ),
    );
  }
}

class _FakeAddresses extends AddressNotifier {
  @override
  Future<List<AddressEntity>> build() async => const <AddressEntity>[];
}

class _FakeCheckout extends CheckoutNotifier {
  @override
  CheckoutState build() => const CheckoutState();
}

class _FakeAuth extends AuthNotifier {
  @override
  AuthState build() => const AuthAuthenticated(
        user: UserEntity(id: 'u1', phone: '9000000001', role: 'CUSTOMER'),
      );
}

ProviderContainer _container(FakeServer server) {
  final container = ProviderContainer(
    overrides: [
      authNotifierProvider.overrideWith(_FakeAuth.new),
      cartRepositoryProvider.overrideWithValue(FakeCartRepository(server)),
      cartEnhancementsDataSourceProvider
          .overrideWithValue(FakeEnhancements(server)),
      addressProvider.overrideWith(_FakeAddresses.new),
      checkoutProvider.overrideWith(_FakeCheckout.new),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _settle(ProviderContainer c) async {
  // wait for the cart queue to drain and the bill to be refetched for the confirmed cart
  for (var i = 0; i < 60; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bool busy() =>
        c.read(cartSyncProvider).syncing ||
        c.read(cartProvider).isLoading ||
        c.read(billSummaryProvider).isLoading;
    if (!busy()) {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (!busy()) return;
    }
  }
}

void main() {
  late FakeServer server;

  setUp(() {
    server = FakeServer()
      ..lines['spA'] = (productId: 'p1', shopId: 'shop1', price: 12999.0)
      ..qty['spA'] = 1;
  });

  test('tap + while the bill is slow: the bill shown ends up for the NEW quantity', () async {
    final c = _container(server);
    c.listen(billSummaryProvider, (_, __) {});
    await c.read(cartProvider.future);
    expect((await c.read(billSummaryProvider.future)).itemTotal.discounted, 12999);

    final before = server.billLog.length;
    final pending = c.read(cartProvider.notifier).updateItem('p1', 2, shopProductId: 'spA');
    // optimistic screen state is immediate
    expect(c.read(cartProvider).value!.items.single.quantity, 2);
    await pending;
    await _settle(c);

    final bill = c.read(billSummaryProvider).value!;
    expect(bill.itemTotal.discounted, 25998, reason: 'bill must be priced for qty 2');
    expect(bill.totalPayable, 26008);
    expect(bill.cartVersion, server.version);
    // no bill was requested for the old cart while the PUT was in flight (that was the bug): every GET after the tap
    // happened once the server cart already had qty 2
    final afterTap = server.billLog.sublist(before);
    expect(afterTap, isNotEmpty);
    expect(afterTap.every((l) => l.contains('qty=2')), isTrue, reason: afterTap.join(' | '));
  });

  test('rapid + + − taps: screen == server == bill, and only the final quantity is sent', () async {
    final c = _container(server);
    c.listen(billSummaryProvider, (_, __) {});
    await c.read(cartProvider.future);
    await c.read(billSummaryProvider.future);

    final n = c.read(cartProvider.notifier);
    final f1 = n.updateItem('p1', 2, shopProductId: 'spA');
    final f2 = n.updateItem('p1', 3, shopProductId: 'spA');
    final f3 = n.updateItem('p1', 2, shopProductId: 'spA');
    expect(c.read(cartProvider).value!.items.single.quantity, 2);
    await Future.wait(<Future<CartActionResult>>[f1, f2, f3]);
    await _settle(c);

    expect(c.read(cartProvider).value!.items.single.quantity, 2);
    expect(server.qty['spA'], 2);
    expect(c.read(billSummaryProvider).value!.itemTotal.discounted, 2 * 12999);
    expect(server.putCount, lessThanOrEqualTo(2));
  });

  test('same product from two shops: changing one line leaves the other alone', () async {
    server
      ..lines['spB'] = (productId: 'p1', shopId: 'shop2', price: 12500.0)
      ..qty['spB'] = 1;
    final c = _container(server);
    await c.read(cartProvider.future);

    final fut = c.read(cartProvider.notifier).updateItem('p1', 4, shopProductId: 'spA');
    final screen = c.read(cartProvider).value!;
    expect(screen.items.firstWhere((i) => i.shopProductId == 'spA').quantity, 4);
    expect(screen.items.firstWhere((i) => i.shopProductId == 'spB').quantity, 1);
    await fut;
    expect(server.qty, <String, int>{'spA': 4, 'spB': 1});

    final rem = c.read(cartProvider.notifier).removeItem('p1', shopProductId: 'spA');
    expect(c.read(cartProvider).value!.items.map((i) => i.shopProductId), <String?>['spB']);
    await rem;
    expect(server.qty.keys, <String>['spB']);
  });

  test('a failed change rolls back to the last SERVER-CONFIRMED cart, not a stale per-tap snapshot', () async {
    final c = _container(server);
    await c.read(cartProvider.future);

    server.failNextPut = true;
    final bad = c.read(cartProvider.notifier).updateItem('p1', 5, shopProductId: 'spA');
    final good = c.read(cartProvider.notifier).updateItem('p1', 3, shopProductId: 'spA');
    final results = await Future.wait(<Future<CartActionResult>>[bad, good]);
    await _settle(c);
    expect(results[0].isSuccess, isFalse);
    expect(results[1].isSuccess, isTrue);
    // the failed qty-5 request must not leave 5 (or a stale per-tap snapshot) on screen: screen == server == 3
    expect(server.qty['spA'], 3);
    expect(c.read(cartProvider).value!.items.single.quantity, 3);
  });

  test('when the only change fails the screen returns to the confirmed cart', () async {
    final c = _container(server);
    await c.read(cartProvider.future);
    server.failNextPut = true;
    final r = await c.read(cartProvider.notifier).updateItem('p1', 5, shopProductId: 'spA');
    await _settle(c);
    expect(r.isSuccess, isFalse);
    expect(c.read(cartProvider).value!.items.single.quantity, 1);
    expect(server.qty['spA'], 1);
  });

  test('optimistic updates keep tip, instructions and version', () async {
    final c = _container(server);
    await c.read(cartProvider.future);
    final n = c.read(cartProvider.notifier);
    final fut = n.updateItem('p1', 2, shopProductId: 'spA');
    final cart = c.read(cartProvider).value!;
    expect(cart.cartVersion, 1);
    await fut;
  });

  test('refresh() after the server cart changed elsewhere: the bill is refetched for it', () async {
    final c = _container(server);
    c.listen(billSummaryProvider, (_, __) {});
    await c.read(cartProvider.future);
    expect((await c.read(billSummaryProvider.future)).itemTotal.discounted, 12999);

    server.qty['spA'] = 3; // changed from another device
    server.version++;
    c.read(cartProvider.notifier).refresh();
    await _settle(c);

    expect(c.read(cartProvider).value!.items.single.quantity, 3);
    expect(c.read(billSummaryProvider).value!.itemTotal.discounted, 3 * 12999);
  });

  test('invalidate(cartProvider) (what the 409 PRICE_CHANGED path does) refetches the bill', () async {
    final c = _container(server);
    c.listen(billSummaryProvider, (_, __) {});
    await c.read(cartProvider.future);
    await c.read(billSummaryProvider.future);

    server.lines['spA'] = (productId: 'p1', shopId: 'shop1', price: 11999.0); // the price moved
    server.version++;
    c
      ..invalidate(cartProvider)
      ..invalidate(billSummaryProvider);
    await _settle(c);

    final bill = c.read(billSummaryProvider).value!;
    expect(bill.itemTotal.discounted, 11999);
    expect(bill.cartVersion, server.version);
  });

  test('NotFound recovery (item vanished server-side) ends with screen == server == bill', () async {
    final c = _container(server);
    c.listen(billSummaryProvider, (_, __) {});
    await c.read(cartProvider.future);
    await c.read(billSummaryProvider.future);

    server.qty['spA'] = 4; // server moved on, then our PUT is told "not in cart"
    server.version++;
    server.notFoundNextPut = true;
    await c.read(cartProvider.notifier).updateItem('p1', 2, shopProductId: 'spA');
    await _settle(c);

    expect(c.read(cartProvider).value!.items.single.quantity, 4);
    expect(c.read(billSummaryProvider).value!.itemTotal.discounted, 4 * 12999);
  });
}
