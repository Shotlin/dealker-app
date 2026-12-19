import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/widgets/web_manifest_sections.dart';
import 'package:dealker_app/shared/widgets/web_section_header.dart';

void main() {
  testWidgets(
      'web product section switches real manifest tabs without theme decoration',
      (tester) async {
    tester.view.physicalSize = const Size(1216, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: WebProductSection(
      title: 'Offers',
      products: [],
      config: {
        'bg_color': '#FF00FF',
        'tabs': [
          {'label': 'First', 'products': []},
          {'label': 'Second', 'products': []},
        ],
      },
    ))));
    expect(find.byType(WebSectionHeader), findsOneWidget);
    expect(find.byType(WebManifestImage), findsNothing);
    await tester.tap(find.text('Second'));
    await tester.pump();
    final button = tester.widget<OutlinedButton>(find.ancestor(
        of: find.text('Second'), matching: find.byType(OutlinedButton)));
    expect(button.style!.backgroundColor!.resolve(<WidgetState>{}),
        WebTokens.navy);
    expect(
        find.byWidgetPredicate((widget) =>
            widget is ColoredBox && widget.color == const Color(0xFFFF00FF)),
        findsNothing);
  });

  testWidgets('web product section is absent at phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: WebProductSection(
      title: 'Offers',
      products: [],
      config: {
        'tabs': [
          {'label': 'First', 'products': []}
        ]
      },
    ))));
    expect(find.byType(WebSectionHeader), findsNothing);
    expect(find.text('First'), findsNothing);
  });
}
