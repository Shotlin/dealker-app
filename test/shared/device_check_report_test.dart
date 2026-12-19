import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/products/data/condition/product_condition.dart';
import 'package:dealker_app/shared/widgets/qc/device_check_report.dart';

const Map<String, dynamic> _report = <String, dynamic>{
  'passed': 1,
  'failed': 1,
  'sections': <Map<String, dynamic>>[
    <String, dynamic>{
      'key': 'screen',
      'title': 'Screen',
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'key': 'touch', 'label': 'Touch', 'icon': 'touch', 'value': 'Works', 'ok': true},
        <String, dynamic>{
          'key': 'x', 'label': 'Dead pixels', 'icon': 'no_such_icon', 'value': 'Few', 'ok': false},
      ],
    },
  ],
};

void main() {
  test('auction audience BOTH parses and old json without devices still works', () {
    final AuctionView v = AuctionView.fromJson(
        <String, dynamic>{'id': '1', 'status': 'LIVE', 'audience': 'BOTH', 'has_invoice': true},
        Duration.zero);
    expect(v.isForBoth, isTrue);
    expect(v.hasInvoice, isTrue);
    expect(AuctionView.fromJson(<String, dynamic>{'id': '2'}, Duration.zero).audience, 'B2C');
  });

  test('condition with checklist_report units fills deviceChecks; without keeps old', () {
    final ProductCondition c = ProductCondition.fromJson(<String, dynamic>{
      'has_invoice': true,
      'units': <Map<String, dynamic>>[
        <String, dynamic>{'imei_masked': '35******123', 'battery_health': 91, 'checklist_report': _report},
        <String, dynamic>{'imei_masked': 'x'},
      ],
    });
    expect(c.deviceChecks.length, 1);
    expect(c.deviceChecks.first.hasInvoice, isTrue);
    expect(ProductCondition.fromJson(<String, dynamic>{}).deviceChecks, isEmpty);
  });

  testWidgets('DeviceCheckSection renders battery, IMEI, invoice chip, sections',
      (WidgetTester t) async {
    final List<DeviceCheckInfo> devs = DeviceCheckInfo.listFrom(<Object?>[
      <String, dynamic>{
        'unitNo': 'U1', 'imeiMasked': '35******123', 'batteryHealth': 88,
        'hasInvoice': true, 'checklistReport': _report,
      }
    ]);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: DeviceCheckSection(devices: devs)))));
    expect(find.text('Device check'), findsOneWidget);
    expect(find.textContaining('Battery 88%'), findsOneWidget);
    expect(find.textContaining('35******123'), findsOneWidget);
    expect(find.text('Purchase invoice verified'), findsOneWidget);
    expect(find.text('Screen'), findsOneWidget);
    expect(find.text('Dead pixels'), findsOneWidget); // failing section opens, missing icon doesn't throw
  });
}
