@TestOn('browser')
library;

import 'package:dealker_app/features/refund_requests/presentation/widgets/return_ui.dart';
import 'package:dealker_app/features/repair/presentation/widgets/repair_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('repair and return shells constrain wide browser content',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget app(Widget child) => ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => MaterialApp(home: child),
        );
    await tester.pumpWidget(app(RepairShell(
      title: 'Repair',
      showSupport: false,
      onBack: () {},
      body: const SizedBox.expand(key: Key('repair-body')),
      bottom: const Text('Continue repair'),
    )));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('repair-body'))).width, 960);
    expect(find.text('Continue repair'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(app(ReturnScaffold(
      title: 'Sell',
      onBack: () {},
      child: const SizedBox.expand(key: Key('return-body')),
      bottom: const Text('Continue selling'),
    )));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('return-body'))).width, 960);
    expect(find.text('Continue selling'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
