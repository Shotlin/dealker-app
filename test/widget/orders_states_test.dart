import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/orders/domain/entities/order_entity.dart';
import 'package:dealker_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:dealker_app/features/orders/domain/entities/order_timeline_entity.dart';
import 'package:dealker_app/features/orders/presentation/providers/my_orders_provider.dart';
import 'package:dealker_app/features/orders/presentation/providers/order_detail_provider.dart';
import 'package:dealker_app/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:dealker_app/features/orders/presentation/screens/orders_screen.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_card.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_ui.dart';
import 'package:dealker_app/features/refund_requests/data/return_policy_repository.dart';
import 'package:dealker_app/features/refund_requests/domain/entities/refund_request_status_entity.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/refund_request_provider.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/return_providers.dart';
import 'package:dealker_app/features/tracking/data/shipment_repository.dart';
import 'package:dealker_app/features/tracking/presentation/screens/order_tracking_screen.dart';
import 'package:dealker_app/routing/app_router.dart';

OrderEntity _order(String raw, {String pay = 'PAID', DateTime? delivered}) {
  final DateTime now = DateTime.now();
  return OrderEntity(
    id: 'o1',
    orderNumber: 'MK-20261015-00001',
    status: orderStatusFromRaw(raw),
    rawStatus: raw,
    items: const <OrderItemEntity>[
      OrderItemEntity(
        productId: 'p1',
        name: 'Apple iPhone 15 Pro (256GB, Natural Titanium)',
        price: 52999,
        quantity: 1,
        unit: 'pc',
        total: 52999,
        brand: 'Apple',
        originalPrice: 59999,
        discountPercent: 12,
      ),
    ],
    subtotal: 52999,
    discount: 0,
    deliveryFee: 0,
    platformFee: 5,
    total: 53004,
    deliveryAddress: const <String, dynamic>{
      'label': 'Home',
      'addressLine1': '12 Park Street',
      'city': 'Kolkata',
      'state': 'West Bengal',
      'pincode': '700016',
    },
    paymentMethod: 'ONLINE',
    paymentStatus: pay,
    createdAt: now.subtract(const Duration(days: 3)),
    deliveredAt: delivered,
    statusTimes: <String, DateTime>{
      'ORDER_PLACED': now.subtract(const Duration(days: 3)),
      'CONFIRMED': now.subtract(const Duration(days: 3, minutes: -20)),
      'PACKED': now.subtract(const Duration(days: 2)),
      'SHIPPED': now.subtract(const Duration(days: 1)),
    },
  );
}

RefundRequestStatusEntity _req(String status, {ReturnPickup? pickup}) =>
    RefundRequestStatusEntity(
      id: 'r1',
      itemScope: 'ALL',
      description: 'x',
      status: status,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      refundAmount: 53004,
      refundTo: 'wallet',
      refundReference: 'WLT123456',
      pickup: pickup,
    );

Widget _host(Widget child, List<Override> overrides) => ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: child),
      ),
    );

List<Override> _detailOverrides(
  OrderEntity o, {
  RefundRequestStatusEntity? request,
  List<OrderShipment> ships = const <OrderShipment>[],
}) =>
    <Override>[
      orderDetailProvider('o1').overrideWith((ref) async => o),
      refundRequestByOrderProvider('o1').overrideWith((ref) async => request),
      orderShipmentsProvider('o1').overrideWith((ref) async => ships),
      returnPolicyProvider.overrideWith(
        (ref) async => const ReturnPolicy(
          windowDays: 7,
          freePickup: true,
          points: <ReturnPolicyPoint>[],
        ),
      ),
      currentUserProvider.overrideWithValue(null),
    ];

void main() {
  void phone(WidgetTester t, double w) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(w, 844);
    addTearDown(t.view.reset);
  }

  test('phase follows the server status and the return request', () {
    expect(orderPhase(_order('ORDER_PLACED')), OrderPhase.placed);
    expect(orderPhase(_order('SHIPPED')), OrderPhase.shipped);
    expect(orderPhase(_order('OUT_FOR_DELIVERY')), OrderPhase.outForDelivery);
    expect(orderPhase(_order('DELIVERED')), OrderPhase.delivered);
    expect(
      orderPhase(_order('DELIVERED'), request: _req('PENDING')),
      OrderPhase.returnInProgress,
    );
    expect(
      orderPhase(_order('DELIVERED'), request: _req('APPROVED')),
      OrderPhase.refunded,
    );
    expect(
      orderPhase(_order('DELIVERED'), request: _req('CANCELLED')),
      OrderPhase.delivered,
    );
    expect(
      orderPhase(_order('CANCELLED', pay: 'FAILED')),
      OrderPhase.paymentFailed,
    );
    expect(
      orderPhase(_order('CANCELLED', pay: 'REFUNDED')),
      OrderPhase.cancelled,
    );
  });

  test('tabs: counts group the phases', () {
    expect(OrdersTab.active.matches(OrderPhase.shipped), isTrue);
    expect(OrdersTab.active.matches(OrderPhase.delivered), isFalse);
    expect(OrdersTab.cancelled.matches(OrderPhase.paymentFailed), isTrue);
    expect(OrdersTab.returns.matches(OrderPhase.refunded), isTrue);
    expect(OrdersTab.returns.matches(OrderPhase.returnInProgress), isTrue);
  });

  test('MRP and percent only appear when every line has a real list price', () {
    final OrderEntity o = _order('DELIVERED');
    expect(orderMrp(o), 59999);
    expect(orderOffPercent(o), 12);
    final OrderEntity none = o.copyWith(
      items: <OrderItemEntity>[o.items.first.copyWith(originalPrice: null)],
    );
    expect(orderMrp(none), isNull);
    expect(orderOffPercent(none), isNull);
  });

  testWidgets('every detail state renders on 360 and 430 wide phones',
      (WidgetTester t) async {
    final DateTime now = DateTime.now();
    final Map<String, (OrderEntity, RefundRequestStatusEntity?)> cases =
        <String, (OrderEntity, RefundRequestStatusEntity?)>{
      'placed': (_order('ORDER_PLACED'), null),
      'shipped': (_order('SHIPPED'), null),
      'out': (_order('OUT_FOR_DELIVERY'), null),
      'delivered': (
        _order('DELIVERED', delivered: now.subtract(const Duration(days: 1))),
        null,
      ),
      'cancelled': (_order('CANCELLED', pay: 'REFUNDED'), null),
      'failed': (_order('CANCELLED', pay: 'FAILED'), null),
      'return': (
        _order('DELIVERED', delivered: now.subtract(const Duration(days: 2))),
        _req(
          'PENDING',
          pickup: ReturnPickup(
            status: 'PICKED_UP',
            courierName: 'Ekart Logistics',
            awb: 'EKRT123456789',
            pickedUpAt: now,
          ),
        ),
      ),
      'refunded': (
        _order('DELIVERED', delivered: now.subtract(const Duration(days: 2))),
        _req('APPROVED'),
      ),
    };
    for (final double w in <double>[360, 430]) {
      for (final MapEntry<String, (OrderEntity, RefundRequestStatusEntity?)> e
          in cases.entries) {
        phone(t, w);
        await t.pumpWidget(
          _host(
            const OrderDetailScreen(id: 'o1'),
            _detailOverrides(e.value.$1, request: e.value.$2),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '${e.key} @ $w');
        expect(find.text('Order Details'), findsOneWidget);
        // scroll to the bottom to lay out every section
        await t.drag(find.byType(ListView).first, const Offset(0, -4000));
        await t.pump();
        expect(t.takeException(), isNull, reason: '${e.key} (bottom) @ $w');
      }
    }
  });

  testWidgets('list card shows pill, MRP and the right button',
      (WidgetTester t) async {
    phone(t, 390);
    Future<void> show(OrderEntity o, RefundRequestStatusEntity? r) async {
      await t.pumpWidget(
        _host(
          Scaffold(
            body: OrderCard(
              row: OrderRow(o, r, orderPhase(o, request: r)),
              isReordering: false,
              onOpen: () {},
              onTrack: () {},
              onReorder: () {},
              onReturn: () {},
            ),
          ),
          const <Override>[],
        ),
      );
      await t.pump();
    }

    await show(_order('SHIPPED'), null);
    expect(find.text('On the way'), findsOneWidget);
    expect(find.text('Track Order'), findsOneWidget);
    expect(find.text('12% OFF'), findsOneWidget);
    expect(find.text('₹59,999'), findsOneWidget);
    await show(_order('DELIVERED'), null);
    expect(find.text('Delivered'), findsWidgets);
    expect(find.text('Reorder'), findsOneWidget);
    await show(_order('DELIVERED'), _req('PENDING'));
    expect(find.text('Return in progress'), findsOneWidget);
    expect(find.text('Track Return'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('My Orders: empty and error states', (WidgetTester t) async {
    phone(t, 390);
    await t.pumpWidget(
      _host(
        const OrdersScreen(),
        <Override>[
          myOrdersProvider.overrideWith((ref) async => <OrderRow>[]),
        ],
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);
    expect(find.text('Start shopping'), findsOneWidget);

    await t.pumpWidget(
      _host(
        const OrdersScreen(),
        <Override>[
          myOrdersProvider.overrideWith(
            (ref) async => throw const OrdersLoadError(
              offline: true,
              message: 'x',
            ),
          ),
        ],
      ),
    );
    await t.pumpAndSettle();
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await t.pumpWidget(
      _host(
        const OrdersScreen(),
        <Override>[
          myOrdersProvider.overrideWith(
            (ref) async => throw const OrdersLoadError(
              offline: false,
              message: 'x',
            ),
          ),
        ],
      ),
    );
    await t.pumpAndSettle();
    expect(find.text("Couldn't load your orders"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
