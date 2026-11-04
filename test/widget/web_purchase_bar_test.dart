import 'package:dealker_app/features/cart/presentation/widgets/web_purchase_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wide purchase bar is bounded and its action remains usable',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var pressed = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar: WebPurchaseBar(
          isWeb: true,
          child: SizedBox(
            key: const Key('purchase-content'),
            height: 80,
            child: FilledButton(
                onPressed: () => pressed = true, child: const Text('Continue')),
          )),
    )));
    expect(
        tester.getSize(find.byKey(const Key('purchase-content'))).width, 1200);
    await tester.tap(find.text('Continue'));
    expect(pressed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('native purchase bar retains full width', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
      bottomNavigationBar: WebPurchaseBar(
          isWeb: false,
          child: SizedBox(key: Key('purchase-content'), height: 80)),
    )));
    expect(
        tester.getSize(find.byKey(const Key('purchase-content'))).width, 1400);
  });
}
