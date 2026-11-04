@TestOn('browser')
library;

import 'package:dealker_app/features/shops/data/shop_summary.dart';
import 'package:dealker_app/features/shops/presentation/providers/shops_provider.dart';
import 'package:dealker_app/features/shops/presentation/screens/shops_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('wide shop directory shows multiple shops per row and filters',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ShopSummary shop(String id, String name) => ShopSummary(
        id: id,
        name: name,
        vendorName: '',
        city: '',
        rating: 0,
        ratingCount: 0,
        productCount: 2,
        followerCount: 0,
        isFollowing: false,
        isVerified: false);
    final router = GoRouter(initialLocation: '/shops', routes: [
      GoRoute(path: '/shops', builder: (_, __) => const ShopsListScreen()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        nearbyShopsProvider(30).overrideWith((ref) async => [
              shop('1', 'Alpha Shop'),
              shop('2', 'Beta Shop'),
              shop('3', 'Gamma Shop')
            ])
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Alpha Shop')).dy,
        tester.getTopLeft(find.text('Beta Shop')).dy);
    expect(tester.getTopLeft(find.text('Alpha Shop')).dx,
        lessThan(tester.getTopLeft(find.text('Beta Shop')).dx));
    await tester.enterText(find.byType(TextField), 'beta');
    await tester.pumpAndSettle();
    expect(find.text('Alpha Shop'), findsNothing);
    expect(find.text('Beta Shop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
