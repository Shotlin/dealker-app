import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_seller_id.dart';

Future<void> _pump(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: ScreenUtilInit(
      designSize: const Size(360, 800),
      child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  test('journey reads whether the seller ID is still needed', () {
    final SellJourney j = SellJourney.fromJson(<String, dynamic>{
      'stage': 'PICKUP_SCHEDULED',
      'status': 'IN_PROGRESS',
      'nextAction': 'WAIT_FOR_PICKUP',
      'steps': <Object>[],
      'sellerId': <String, Object?>{'required': true, 'submitted': true, 'type': 'PAN'},
    });
    expect(j.sellerIdRequired, isTrue);
    expect(j.sellerIdSubmitted, isTrue);
    expect(j.sellerIdType, 'PAN');
  });

  testWidgets('Aadhaar asks for front, back, a live selfie and the phone bill; send stays off until all are added', (WidgetTester t) async {
    await _pump(t, SellSellerIdCard(requestId: 'r1', submitted: false, type: null, onSaved: () {}));
    expect(find.text('Add your documents to get paid'), findsOneWidget);
    expect(find.text('Aadhaar'), findsOneWidget);
    expect(find.text('PAN card'), findsOneWidget);
    expect(find.text('2 · Front of your Aadhaar'), findsOneWidget);
    expect(find.text('3 · Back of your Aadhaar'), findsOneWidget);
    expect(find.text('4 · Live selfie'), findsOneWidget);
    expect(find.text('5 · Phone bill / invoice'), findsOneWidget);
    expect(find.text('Open camera'), findsOneWidget);   // the selfie is camera-only
    expect(find.text('Camera or gallery'), findsNWidgets(3));
    final ElevatedButton send = t.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(send.onPressed, isNull);
  });

  testWidgets('PAN and other IDs need only the front page', (WidgetTester t) async {
    await _pump(t, SellSellerIdCard(requestId: 'r1', submitted: false, type: null, onSaved: () {}));
    await t.tap(find.text('PAN card'));
    await t.pump();
    expect(find.text('2 · Front of your PAN card'), findsOneWidget);
    expect(find.textContaining('Back of your'), findsNothing);
    expect(find.text('3 · Live selfie'), findsOneWidget);
    expect(find.text('4 · Phone bill / invoice'), findsOneWidget);
    await t.tap(find.text('Voter ID'));
    await t.pump();
    expect(find.text('2 · Front of your Voter ID'), findsOneWidget);
    expect(find.textContaining('Back of your'), findsNothing);
    expect(sellerIdNeedsBack('AADHAAR'), isTrue);
    expect(sellerIdNeedsBack('PAN'), isFalse);
  });

  testWidgets('submitted: a short confirmation that can be changed', (WidgetTester t) async {
    await _pump(t, SellSellerIdCard(requestId: 'r1', submitted: true, type: 'AADHAAR', onSaved: () {}));
    expect(find.text('Documents added'), findsOneWidget);
    expect(find.textContaining('Aadhaar'), findsOneWidget);
    await t.tap(find.text('Change'));
    await t.pump();
    expect(find.text('Add your documents to get paid'), findsOneWidget);
  });
}
