import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/shared/widgets/waiting_for_vendor.dart';

void main() {
  testWidgets('waiting page: only the message and a way out', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: WaitingForVendorPage(
            repair: true,
            onRefresh: () {},
            onBack: () {},
            onCancel: () async => null)));
    expect(find.text('Offer accepted. Please wait'), findsOneWidget);
    expect(find.textContaining('Your technician will connect'), findsOneWidget);
    expect(find.text('Cancel request'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsNothing);
  });

  test('the server flags are read, and default to open for old data', () {
    final SellJourney old = SellJourney.fromJson(const <String, dynamic>{});
    expect(old.awaitingVendor, isFalse);
    expect(old.chatOpen, isTrue);
    final SellJourney locked = SellJourney.fromJson(const <String, dynamic>{
      'awaitingVendor': true,
      'chatOpen': false,
    });
    expect(locked.awaitingVendor, isTrue);
    expect(locked.chatOpen, isFalse);
  });
}
