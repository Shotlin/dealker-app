import 'package:dealker_app/features/cart/presentation/widgets/web_cart_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wide cart places order summary beside items', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: WebCartColumns(
                items: [Text('Cart items')],
                summary: [Text('Order summary')]))));
    expect(tester.getTopLeft(find.text('Order summary')).dx,
        greaterThan(tester.getTopLeft(find.text('Cart items')).dx));
    expect(tester.takeException(), isNull);
  });
}
