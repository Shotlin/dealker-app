import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/orders/data/balance_pay_service.dart';
import 'package:dealker_app/features/orders/domain/entities/order_entity.dart';
import 'package:dealker_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:dealker_app/features/orders/domain/entities/order_timeline_entity.dart';
import 'package:dealker_app/features/orders/presentation/providers/my_orders_provider.dart';
import 'package:dealker_app/features/orders/presentation/providers/order_detail_provider.dart';
import 'package:dealker_app/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_card.dart';
import 'package:dealker_app/features/orders/presentation/widgets/order_ui.dart';
import 'package:dealker_app/features/refund_requests/data/return_policy_repository.dart';
import 'package:dealker_app/features/refund_requests/domain/entities/refund_request_status_entity.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/refund_request_provider.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/return_providers.dart';
import 'package:dealker_app/features/tracking/data/shipment_repository.dart';
import 'package:dealker_app/features/tracking/presentation/screens/order_tracking_screen.dart';
import 'package:dealker_app/routing/app_router.dart';

OrderEntity _order({bool partial = true, String raw = 'ORDER_PLACED'}) {
  final DateTime now = DateTime.now();
  return OrderEntity(
    id: 'o1',
    orderNumber: 'MK-20261015-00001',
    status: orderStatusFromRaw(raw),
    rawStatus: raw,
    items: const <OrderItemEntity>[
      OrderItemEntity(
        productId: 'p1',
        name: 'Apple iPhone 15 Pro',
        price: 52999,
        quantity: 1,
        unit: 'pc',
        total: 52999,
      ),
    ],
    subtotal: 52999,
    discount: 0,
    deliveryFee: 0,
    platformFee: 5,
    total: 53004,
    deliveryAddress: const <String, dynamic>{'label': 'Home', 'city': 'Kolkata'},
    paymentMethod: 'ONLINE',
    paymentStatus: partial ? 'PARTIALLY_PAID' : 'PAID',
    paymentPlan: partial ? 'PARTIAL' : '',
    amountPaid: partial ? 10000 : 53004,
    amountDue: partial ? 43004 : 0,
    createdAt: now.subtract(const Duration(days: 3)),
    statusTimes: <String, DateTime>{
      'ORDER_PLACED': now.subtract(const Duration(days: 3)),
    },
  );
}

class _Svc extends BalancePayService {
  _Svc({this.result = const BalancePayResult.paid()})
      : super(Dio());
  final BalancePayResult result;
  final calls = <String>[];

  @override
  Future<double> walletBalance() async => 100000;

  @override
  Future<BalancePayResult> payWithWallet(String orderId) async {
    calls.add('wallet:$orderId');
    return result;
  }

  @override
  Future<BalancePayResult> payOnline(String orderId,
      {String? contact, String? email, String? name}) async {
    calls.add('online:$orderId');
    return result;
  }
}

Widget _host(Widget child, List<Override> overrides) => ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: child),
      ),
    );

List<Override> _detail(OrderEntity o, _Svc svc) => <Override>[
      orderDetailProvider('o1').overrideWith((ref) async => o),
      refundRequestByOrderProvider('o1')
          .overrideWith((ref) async => null as RefundRequestStatusEntity?),
      orderShipmentsProvider('o1')
          .overrideWith((ref) async => const <OrderShipment>[]),
      returnPolicyProvider.overrideWith(
        (ref) async => const ReturnPolicy(
            windowDays: 7, freePickup: true, points: <ReturnPolicyPoint>[]),
      ),
      currentUserProvider.overrideWithValue(null),
      balancePayServiceProvider.overrideWithValue(svc),
    ];

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  void phone(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 1600);
    addTearDown(t.view.reset);
  }

  const label = 'Pay balance ₹43,004 now';

  testWidgets('detail: owed shows the button; paid in full does not',
      (WidgetTester t) async {
    phone(t);
    final svc = _Svc();
    await t.pumpWidget(_host(const OrderDetailScreen(id: 'o1'), _detail(_order(), svc)));
    await _settle(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -4000));
    await t.pump();
    expect(find.text(label), findsOneWidget);

    await t.pumpWidget(_host(
        const OrderDetailScreen(id: 'o1'), _detail(_order(partial: false), svc)));
    await _settle(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -4000));
    await t.pump();
    expect(find.textContaining('Pay balance'), findsNothing);
  });

  testWidgets('wallet payment calls the balance endpoint and says Paid in full',
      (WidgetTester t) async {
    phone(t);
    final svc = _Svc();
    await t.pumpWidget(_host(const OrderDetailScreen(id: 'o1'), _detail(_order(), svc)));
    await _settle(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -4000));
    await t.pump();
    await t.tap(find.text(label));
    await _settle(t);
    expect(find.text('Razorpay'), findsOneWidget);
    await t.tap(find.textContaining('Dealkr wallet'));
    await t.pump();
    await t.tap(find.text('Pay ₹43,004'));
    await _settle(t);
    expect(svc.calls, ['wallet:o1']);
    expect(find.text('Paid in full'), findsOneWidget);
    await t.pump(const Duration(seconds: 5)); // let the toast time out
    await t.pump(const Duration(seconds: 1));
      });

  testWidgets('COURIER_COLLECTS shows the server message and hides the button',
      (WidgetTester t) async {
    phone(t);
    final svc = _Svc(
        result: const BalancePayResult.failed(
            'The courier will collect ₹43,004 on delivery',
            code: 'COURIER_COLLECTS'));
    await t.pumpWidget(_host(const OrderDetailScreen(id: 'o1'), _detail(_order(), svc)));
    await _settle(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -4000));
    await t.pump();
    await t.tap(find.text(label));
    await _settle(t);
    await t.tap(find.text('Pay ₹43,004'));
    await _settle(t);
    expect(find.text('The courier will collect ₹43,004 on delivery'),
        findsOneWidget);
    expect(find.text('Pay ₹43,004'), findsNothing); // sheet's pay button is gone
    await t.tapAt(const Offset(10, 10)); // dismiss the sheet
    await _settle(t);
    expect(find.text(label), findsNothing);
  });

  testWidgets('list card shows the button only while a balance is owed',
      (WidgetTester t) async {
    phone(t);
    Future<void> show(OrderEntity o) async {
      await t.pumpWidget(_host(
        Scaffold(
          body: SingleChildScrollView(
            child: OrderCard(
              row: OrderRow(o, null, orderPhase(o)),
              isReordering: false,
              onOpen: () {},
              onTrack: () {},
              onReorder: () {},
              onReturn: () {},
            ),
          ),
        ),
        <Override>[balancePayServiceProvider.overrideWithValue(_Svc())],
      ));
      await t.pump();
    }

    await show(_order());
    expect(find.text(label), findsOneWidget);
    await show(_order(partial: false));
    expect(find.textContaining('Pay balance'), findsNothing);
  });
}
