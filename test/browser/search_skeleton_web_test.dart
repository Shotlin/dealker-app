@TestOn('browser')
library;

import 'package:dealker_app/features/search/presentation/widgets/search_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wide search loading cards follow the desktop grid',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SearchSkeletonGrid())));
    await tester.pump();
    final wrap = tester.widget<Wrap>(find.byType(Wrap));
    expect(wrap.children.length, greaterThanOrEqualTo(4));
    final first = find.byWidget(wrap.children[0]);
    final fourth = find.byWidget(wrap.children[3]);
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(fourth).dy);
    expect(tester.takeException(), isNull);
  });
}
