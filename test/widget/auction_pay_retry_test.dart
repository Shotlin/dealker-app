import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/auctions/application/auction_browse.dart';
import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/screens/auction_detail_screen.dart';
import 'package:dealker_app/features/cart/presentation/widgets/auction_wins_banner.dart';
import 'package:dealker_app/features/home/presentation/widgets/dealer_blocks.dart'
    show LiveAuctionData;
import 'package:dealker_app/features/orders/domain/entities/order_entity.dart';
import 'package:dealker_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:dealker_app/features/orders/presentation/providers/order_detail_provider.dart';
import 'package:dealker_app/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:dealker_app/features/refund_requests/data/return_policy_repository.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/refund_request_provider.dart';
import 'package:dealker_app/features/refund_requests/presentation/providers/return_providers.dart';
import 'package:dealker_app/features/tracking/data/shipment_repository.dart';
import 'package:dealker_app/routing/app_router.dart';
import 'package:dealker_app/features/orders/domain/entities/order_timeline_entity.dart';
import 'package:dealker_app/features/tracking/presentation/screens/order_tracking_screen.dart';

Map<String, dynamic> _auction(Map<String, dynamic> my) => <String, dynamic>{
      'id': 'a1',
      'title': 'Apple iPhone 13 (128GB, Starlight)',
      'status': 'AWAITING_PAYMENT',
      'start_price': 5000,
      'current_price': 10000,
      'final_price': 10000,
      'bid_count': 4,
      'bidder_count': 2,
      'images': <String>[],
      'my': <String, dynamic>{
        'registered': true,
        'is_winner': true,
        'amount_due': 9990,
        'payment_deadline':
            DateTime.now().add(const Duration(hours: 5)).toUtc().toIso8601String(),
        ...my,
      },
    };

Widget _host(Widget child, List<Override> overrides) => ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: child),
      ),
    );

List<Override> _detail(Map<String, dynamic> my) => <Override>[
      auctionDetailProvider('a1').overrideWith(
        (ref) async => LiveAuctionData(_auction(my), Duration.zero),
      ),
      auctionBidsProvider('a1')
          .overrideWith((ref) async => const <Map<String, dynamic>>[]),
    ];

OrderEntity _failedOrder({String? auctionId}) => OrderEntity(
      id: 'o1',
      orderNumber: 'MK-1',
      status: orderStatusFromRaw('CANCELLED'),
      rawStatus: 'CANCELLED',
      items: const <OrderItemEntity>[
        OrderItemEntity(
          productId: 'p1',
          name: 'Apple iPhone 13 (128GB, Starlight)',
          price: 10000,
          quantity: 1,
          unit: 'pc',
          total: 10000,
          originalPrice: 79999,
        ),
      ],
      subtotal: 10000,
      discount: 10,
      deliveryFee: 0,
      platformFee: 0,
      total: 9990,
      deliveryAddress: const <String, dynamic>{'label': 'Home'},
      paymentMethod: 'ONLINE',
      paymentStatus: 'FAILED',
      createdAt: DateTime.now(),
      auctionId: auctionId,
    );

void main() {
  void phone(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
  }

  group('auctionShowsPay', () {
    Map<String, dynamic> my(Map<String, dynamic> m) =>
        <String, dynamic>{'is_winner': true, ...m};
    test('no order yet, retry flag, dead order, pending order → pay', () {
      expect(auctionShowsPay(my(<String, dynamic>{}), 'AWAITING_PAYMENT'), isTrue);
      expect(
        auctionShowsPay(
          my(<String, dynamic>{'order_id': 'o', 'can_retry_payment': true}),
          'AWAITING_PAYMENT',
        ),
        isTrue,
      );
      expect(
        auctionShowsPay(
          my(<String, dynamic>{'order_id': 'o', 'order_status': 'CANCELLED'}),
          'AWAITING_PAYMENT',
        ),
        isTrue,
      );
      expect(
        auctionShowsPay(
          my(<String, dynamic>{'order_id': 'o', 'order_status': 'PENDING'}),
          'AWAITING_PAYMENT',
        ),
        isTrue,
      );
    });
    test('paid order or not the winner → no pay', () {
      expect(
        auctionShowsPay(
          my(<String, dynamic>{'order_id': 'o', 'order_status': 'ORDER_PLACED'}),
          'AWAITING_PAYMENT',
        ),
        isFalse,
      );
      expect(
        auctionShowsPay(<String, dynamic>{'is_winner': false}, 'AWAITING_PAYMENT'),
        isFalse,
      );
      expect(auctionShowsPay(my(<String, dynamic>{}), 'SOLD'), isFalse);
    });
  });

  testWidgets('payment-failed auction order: "Pay for this auction", no reorder',
      (WidgetTester t) async {
    phone(t);
    await t.pumpWidget(_host(
      const OrderDetailScreen(id: 'o1'),
      <Override>[
        orderDetailProvider('o1')
            .overrideWith((ref) async => _failedOrder(auctionId: 'a1')),
        refundRequestByOrderProvider('o1').overrideWith((ref) async => null),
        orderShipmentsProvider('o1')
            .overrideWith((ref) async => const <OrderShipment>[]),
        returnPolicyProvider.overrideWith(
          (ref) async => const ReturnPolicy(
            windowDays: 7,
            freePickup: true,
            points: <ReturnPolicyPoint>[],
          ),
        ),
        currentUserProvider.overrideWithValue(null),
      ],
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Pay for this auction'), findsOneWidget);
    expect(find.text('Try payment again'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('payment-failed normal order keeps "Try payment again"',
      (WidgetTester t) async {
    phone(t);
    await t.pumpWidget(_host(
      const OrderDetailScreen(id: 'o1'),
      <Override>[
        orderDetailProvider('o1').overrideWith((ref) async => _failedOrder()),
        refundRequestByOrderProvider('o1').overrideWith((ref) async => null),
        orderShipmentsProvider('o1')
            .overrideWith((ref) async => const <OrderShipment>[]),
        returnPolicyProvider.overrideWith(
          (ref) async => const ReturnPolicy(
            windowDays: 7,
            freePickup: true,
            points: <ReturnPolicyPoint>[],
          ),
        ),
        currentUserProvider.overrideWithValue(null),
      ],
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Try payment again'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  Future<void> pumpDetail(WidgetTester t, Map<String, dynamic> my) async {
    phone(t);
    await t.pumpWidget(
        _host(const AuctionDetailScreen(auctionId: 'a1'), _detail(my)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('auction detail: Pay shows with can_retry_payment',
      (WidgetTester t) async {
    await pumpDetail(t, <String, dynamic>{
      'order_id': null,
      'order_status': null,
      'can_retry_payment': true,
    });
    expect(find.textContaining('Pay ₹9,990'), findsWidgets);
    expect(find.text('View my order'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('auction detail: Pay shows when the linked order is cancelled',
      (WidgetTester t) async {
    await pumpDetail(t, <String, dynamic>{
      'order_id': 'o1',
      'order_status': 'CANCELLED',
    });
    expect(find.textContaining('Pay ₹9,990'), findsWidgets);
    expect(find.text('View my order'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('auction detail: a pending unpaid order says Complete payment',
      (WidgetTester t) async {
    await pumpDetail(t, <String, dynamic>{
      'order_id': 'o1',
      'order_status': 'PENDING',
    });
    expect(find.textContaining('Complete payment'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('cart banner lists a can_retry_payment win with its amount due',
      (WidgetTester t) async {
    phone(t);
    final AuctionView win = AuctionView(
      _auction(<String, dynamic>{'order_id': null, 'can_retry_payment': true}),
      Duration.zero,
    );
    expect(win.awaitingMyPayment, isTrue);
    expect(win.canRetryPayment, isTrue);
    await t.pumpWidget(_host(
      const Scaffold(body: AuctionWinsBanner()),
      <Override>[
        auctionWinsToPayProvider.overrideWith((ref) async => <AuctionView>[win]),
      ],
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('9,990'), findsWidgets);
    expect(find.text('Pay now'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
