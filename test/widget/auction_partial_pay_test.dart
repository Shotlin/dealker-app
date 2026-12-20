import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_checkout_sheet.dart';

Response<dynamic> _ok(RequestOptions o, dynamic data) =>
    Response<dynamic>(requestOptions: o, statusCode: 200, data: data);

Future<Map<String, dynamic>?> _open(
  WidgetTester t, {
  required Map<String, dynamic> my,
  required List<RequestOptions> posts,
  double wallet = 20000,
}) async {
  final Dio dio = Dio()
    ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      if (o.method == 'POST') {
        posts.add(o);
        return h.resolve(_ok(o, <String, dynamic>{
          'data': <String, dynamic>{
            'order_id': 'o1',
            'order_number': 'DK-1',
            'partial': o.data['partial'] == true,
          }
        }));
      }
      if (o.path == '/addresses') {
        return h.resolve(_ok(o, <String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'ad1',
              'label': 'Home',
              'isDefault': true,
              'addressLine1': 'x'
            }
          ]
        }));
      }
      if (o.path == '/wallet') {
        return h.resolve(_ok(o, <String, dynamic>{
          'data': <String, dynamic>{'balance': wallet}
        }));
      }
      return h.resolve(_ok(o, <String, dynamic>{
        'data': <String, dynamic>{'my': my}
      }));
    }));
  t.view.physicalSize = const Size(390, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [dioClientProvider.overrideWithValue(dio)],
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (c, ref, _) => TextButton(
              onPressed: () => showAuctionCheckoutSheet(c, ref,
                  auctionId: 'a1', amountDue: 9990),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return null;
}

void main() {
  const Map<String, dynamic> partialMy = <String, dynamic>{
    'amount_due': 9990,
    'partial_advance': 1998,
    'partial_balance': 7992,
  };

  testWidgets('offers both options; partial sends partial:true + expectedAdvance',
      (t) async {
    final List<RequestOptions> posts = <RequestOptions>[];
    await _open(t, my: partialMy, posts: posts);
    expect(find.text('Pay in full ₹9,990'), findsOneWidget);
    expect(find.text('Pay partial ₹1,998 now · ₹7,992 on delivery'),
        findsOneWidget);
    expect(find.text('Pay ₹9,990'), findsOneWidget);

    await t.tap(find.byKey(const Key('auction-pay-partial')));
    await t.pumpAndSettle();
    expect(find.text('Pay partial ₹1,998'), findsOneWidget);

    // wallet is the default (₹20,000 covers it); confirm the body
    await t.tap(find.text('Pay partial ₹1,998'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 5));
    expect(posts, hasLength(1));
    final Map<dynamic, dynamic> b = posts.single.data as Map;
    expect(posts.single.path, '/auctions/a1/checkout');
    expect(b['paymentMethod'], 'WALLET');
    expect(b['partial'], true);
    expect(b['expectedAdvance'], 1998);
    expect(b['expectedAmount'], 9990);
  });

  testWidgets('pay in full (default) sends no partial flag', (t) async {
    final List<RequestOptions> posts = <RequestOptions>[];
    await _open(t, my: partialMy, posts: posts);
    await t.tap(find.text('Pay ₹9,990'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 5));
    final Map<dynamic, dynamic> b = posts.single.data as Map;
    expect(b.containsKey('partial'), isFalse);
    expect(b['expectedAmount'], 9990);
  });

  testWidgets('no partial offer when the server sends none', (t) async {
    final List<RequestOptions> posts = <RequestOptions>[];
    await _open(t, my: const <String, dynamic>{'amount_due': 9990}, posts: posts);
    expect(find.byKey(const Key('auction-pay-partial')), findsNothing);
    expect(find.text('Pay ₹9,990'), findsOneWidget);
  });

  test('AuctionView parses partial fields', () {
    final AuctionView v = AuctionView(<String, dynamic>{
      'id': 'a1',
      'status': 'AWAITING_PAYMENT',
      'my': partialMy,
    }, Duration.zero);
    expect(v.partialAvailable, isTrue);
    expect(v.partialAdvance, 1998);
    expect(v.partialBalance, 7992);
  });
}
