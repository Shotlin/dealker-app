import 'package:dealker_app/shared/widgets/web_storefront_shell.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wide storefront offers navigation and search', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = -1;
    String? query;
    String? destination;
    await tester.pumpWidget(MaterialApp(
        home: WebStorefrontShell(
      selectedIndex: 0,
      onSelect: (index) => selected = index,
      onSearch: (value) => query = value,
      onCart: () {},
      onNavigate: (value) => destination = value,
      child: const Text('Store content'),
    )));
    expect(find.text('Store content'), findsOneWidget);
    expect(find.text('Categories'), findsWidgets);
    await tester.tap(find.text('Categories').first);
    expect(selected, 2);
    await tester.tap(find.text('Shops'));
    expect(destination, '/shops');
    await tester.tap(find.text('Repair'));
    expect(destination, '/repair');
    await tester.enterText(find.byType(TextField), 'phones');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(query, 'phones');
    await tester.enterText(find.byType(TextField), 'laptops');
    await tester.tap(find.byTooltip('Search'));
    expect(query, 'laptops');
    expect(tester.takeException(), isNull);
  });
  testWidgets('tablet navigation keeps all destinations reachable',
      (tester) async {
    tester.view.physicalSize = const Size(700, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? destination;
    await tester.pumpWidget(MaterialApp(
        home: WebStorefrontShell(
      selectedIndex: 0,
      onSelect: (_) {},
      onSearch: (_) {},
      onCart: () {},
      onNavigate: (value) => destination = value,
      child: const Text('Content'),
    )));
    await tester.tap(find.byTooltip('Scroll navigation right'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell phone'));
    expect(destination, '/sell');
    expect(tester.takeException(), isNull);
  });
  testWidgets('iPad portrait navigation fits on one row', (tester) async {
    tester.view.physicalSize = const Size(768, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: WebStorefrontShell(
        selectedIndex: 0,
        onSelect: (_) {},
        onSearch: (_) {},
        onCart: () {},
        onNavigate: (_) {},
        child: const Text('Content'),
      ),
    ));
    expect(tester.getCenter(find.text('Sell phone')).dy,
        tester.getCenter(find.text('Home')).dy);
    expect(tester.takeException(), isNull);
  });
  testWidgets('desktop carousels can be dragged with a mouse', (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
        home: WebStorefrontShell(
      selectedIndex: 0,
      onSelect: (_) {},
      onSearch: (_) {},
      onCart: () {},
      onNavigate: (_) {},
      child: Center(
          child: SizedBox(
              width: 400,
              height: 80,
              child: ListView(
                  controller: scroll,
                  scrollDirection: Axis.horizontal,
                  children: List.generate(8,
                      (i) => SizedBox(width: 150, child: Text('Item $i')))))),
    )));
    await tester.drag(find.byType(ListView), const Offset(-250, 0),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
  });
}
