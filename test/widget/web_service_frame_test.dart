import 'package:dealker_app/shared/widgets/web_service_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (width, web, expected) in [
    (1440.0, true, 960.0),
    (800.0, true, 800.0),
    (390.0, true, 390.0),
    (1440.0, false, 1440.0),
  ]) {
    testWidgets('service frame at $width, web $web', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var pressed = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
        body: WebServiceFrame(
          isWeb: web,
          panelColor: Colors.amber,
          child: SizedBox.expand(
              key: const Key('service'),
              child: Column(children: [
                const Expanded(child: Text('Form')),
                FilledButton(
                    onPressed: () => pressed = true,
                    child: const Text('Continue')),
              ])),
        ),
      )));
      expect(tester.getSize(find.byKey(const Key('service'))).width, expected);
      await tester.tap(find.text('Continue'));
      expect(pressed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
