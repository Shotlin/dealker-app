import 'package:dealker_app/shared/widgets/web_storefront_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('footer links invoke the selected destination', (tester) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? destination;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: WebStorefrontFooter(onNavigate: (path) => destination = path)),
    ));
    await tester.tap(find.text('Categories'));
    expect(destination, '/categories');
    await tester.tap(find.text('Shops'));
    expect(destination, '/shops');
    await tester.tap(find.text('Contact support'));
    expect(destination, '/support/chat');
    expect(find.text('Dealker'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
