import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/repair/presentation/widgets/repair_courier.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_providers.dart';

class _Api extends RepairApi {
  _Api() : super(Dio());
  int asked = 0;
  @override
  Future<List<int>> pickupLabelPdf(String id) async {
    asked++;
    throw StateError('offline');
  }
}

RepairRequest _request({Map<String, dynamic>? label, Map<String, dynamic>? charges, Map<String, dynamic>? money}) =>
    RepairRequest.fromJson(<String, dynamic>{
      'id': 'r1',
      'code': 'REP-1',
      'status': 'ACCEPTED',
      'fulfilment': 'PICKUP_DELIVERY',
      'pickupLabel': label,
      'courierCharges': charges,
      'money': money,
    });

Widget _host(Widget child, _Api api) => ProviderScope(
      overrides: [repairApiProvider.overrideWithValue(api)],
      child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))),
    );

void main() {
  setUp(resetPickupLabelPopups);

  test('an older server without the new fields still parses', () {
    final RepairRequest r = _request(money: <String, dynamic>{'approvedTotal': 900, 'amountDue': 900});
    expect(r.pickupLabel, isNull);
    expect(r.courierPickup, isNull);
    expect(r.money.billTotal, 900);
    expect(repairCourierRows(r), isEmpty);
  });

  testWidgets('the pop-up opens once per booking and shows why a download failed', (WidgetTester tester) async {
    final _Api api = _Api();
    RepairRequest r = _request(label: <String, dynamic>{'ref': '7', 'courier': 'Delhivery', 'downloaded': false});
    await tester.pumpWidget(_host(
        Builder(builder: (BuildContext c) => TextButton(onPressed: () => maybeShowPickupLabelPopup(c, r), child: const Text('open'))), api));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Your pickup label is ready'), findsOneWidget);
    await tester.ensureVisible(find.text('Download label'));
    await tester.tap(find.text('Download label'));
    await tester.pumpAndSettle();
    expect(api.asked, 1);
    expect(find.textContaining('Could not load the label'), findsOneWidget);
    await tester.ensureVisible(find.text('Later'));
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Your pickup label is ready'), findsNothing); // same booking: not again
    r = _request(label: <String, dynamic>{'ref': '9', 'downloaded': false});
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Your pickup label is ready'), findsOneWidget); // another courier was booked
  });

  testWidgets('card and charges: downloaded state, free leg, total', (WidgetTester tester) async {
    final RepairRequest r = _request(
      label: <String, dynamic>{'ref': '7', 'downloaded': true},
      charges: <String, dynamic>{
        'pickup': <String, dynamic>{'payer': 'CUSTOMER', 'amount': 80},
        'delivery': <String, dynamic>{'payer': 'COMPANY', 'amount': 0},
      },
    );
    await tester.pumpWidget(_host(
        Column(children: <Widget>[
          RepairPickupLabelCard(request: r),
          RepairCourierQuoteCard(
              quote: const RepairCourierQuote(
                pickup: RepairCourierLeg(payer: 'CUSTOMER', amount: 80),
                delivery: RepairCourierLeg(payer: 'COMPANY'),
                customerTotal: 80,
              ),
              repairPrice: 1000),
          ...repairCourierRows(r),
        ]),
        _Api()));
    expect(find.text('Open label again'), findsOneWidget);
    expect(find.text('Free'), findsNWidgets(2));
    expect(find.text('₹1,080'), findsOneWidget);
  });
}
