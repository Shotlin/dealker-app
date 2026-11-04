import 'package:dealker_app/shared/widgets/adaptive_web_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('root page keeps web navigation on wide screens', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(initialLocation: '/product/1', routes: [
      GoRoute(
          path: '/product/:id',
          builder: (_, __) =>
              const AdaptiveWebRoute(isWeb: true, child: Text('Product page'))),
      GoRoute(
          path: '/categories', builder: (_, __) => const Text('Category page')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Product page'), findsOneWidget);
    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Category page'), findsOneWidget);
  });
  testWidgets('narrow page remains unchanged', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
        home: AdaptiveWebRoute(isWeb: true, child: Text('Phone page'))));
    expect(find.text('Phone page'), findsOneWidget);
    expect(find.text('Categories'), findsNothing);
  });
}
