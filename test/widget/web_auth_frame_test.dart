import 'package:dealker_app/features/auth/presentation/widgets/web_auth_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('desktop sign in has bounded width and phone stays full width', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(1400, 900);
    await tester.pumpWidget(const MaterialApp(home: WebAuthFrame(isWeb: true, child: ColoredBox(key: Key('auth'), color: Colors.white))));
    expect(tester.getSize(find.byKey(const Key('auth'))).width, lessThanOrEqualTo(480));
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('auth'))).width, 390);
  });
}
