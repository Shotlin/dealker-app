import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Map<String, dynamic> _journey(String next, {String? upi}) => <String, dynamic>{
      'stage': next == 'GET_PAID_AT_STORE' ? 'PAYOUT_PENDING' : 'PICKUP_REQUESTED',
      'status': 'IN_PROGRESS',
      'nextAction': next,
      'agreedPrice': 94000,
      'buyer': <String, dynamic>{'name': 'Shotlin Mobiles', 'address': '1 Main Rd, Kolkata, 700001'},
      'fulfilment': <String, dynamic>{'mode': 'DROP_OFF'},
      'vendorPayment': <String, dynamic>{'status': 'NONE'},
      'deal': <String, dynamic>{'mode': 'DROP_OFF', 'direct': true, 'store': true, 'sellerUpi': upi, 'amountDue': 94000},
      'steps': <Object?>[],
    };

class _FakeRepo implements SellRepository {
  _FakeRepo(this.next);
  final String next;
  String? upi;
  String? sent;

  @override
  Future<SellJourney> journey(String id) async => SellJourney.fromJson(_journey(next, upi: upi));

  @override
  Future<SellJourney> saveDealUpi(String id, String upiId) async {
    sent = upiId;
    upi = upiId;
    return SellJourney.fromJson(_journey(next, upi: upi));
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unused ${i.memberName}');
}

Future<void> _pump(WidgetTester tester, _FakeRepo repo, {Size size = const Size(800, 2400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    initialLocation: '/sell/r1',
    routes: <RouteBase>[
      GoRoute(path: '/sell/:id', builder: (_, __) => const SellStatusScreen(requestId: 'r1')),
    ],
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [sellRepositoryProvider.overrideWithValue(repo)],
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp.router(routerConfig: router),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  test('store-deal fields are read from the journey', () {
    final SellJourney j = SellJourney.fromJson(_journey('GET_PAID_AT_STORE', upi: 'me@okaxis'));
    expect(j.storeDeal, isTrue);
    expect(j.dealUpi, 'me@okaxis');
    expect(j.amountDue, 94000);
  });

  testWidgets('drop-off: no "buyer pays Dealkr" copy; the seller saves a UPI ID (bad one refused)', (WidgetTester tester) async {
    final _FakeRepo repo = _FakeRepo('DROP_OFF_DEVICE');
    await _pump(tester, repo);
    expect(find.text('Bring your phone to the store'), findsOneWidget);
    expect(find.textContaining('pays Dealkr'), findsNothing);
    expect(find.text('Get paid by UPI'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'not a upi');
    await tester.tap(find.text('Save UPI ID'));
    await tester.pump();
    expect(repo.sent, isNull);
    await tester.pump(const Duration(seconds: 4));

    await tester.enterText(find.byType(TextField), 'sayan@okaxis');
    await tester.tap(find.text('Save UPI ID'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.sent, 'sayan@okaxis');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('sayan@okaxis'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('final price agreed: get paid at the store, never the Dealkr payout form', (WidgetTester tester) async {
    await _pump(tester, _FakeRepo('GET_PAID_AT_STORE')..upi = 'sayan@okaxis');
    expect(find.text('Get paid ₹94,000 at the store'), findsOneWidget);
    expect(find.text('sayan@okaxis'), findsOneWidget);
    expect(find.text('Your phone is approved'), findsNothing); // the old payout form
  });

  testWidgets('fits a small 360 pt phone (no overflow)', (WidgetTester tester) async {
    await _pump(tester, _FakeRepo('GET_PAID_AT_STORE')..upi = 'a.very.long.upi.handle.name@okhdfcbank', size: const Size(720, 1280));
    expect(tester.takeException(), isNull);
    await _pump(tester, _FakeRepo('DROP_OFF_DEVICE'), size: const Size(720, 1280));
    expect(tester.takeException(), isNull);
  });
}
