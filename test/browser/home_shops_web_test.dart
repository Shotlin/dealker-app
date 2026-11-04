@TestOn('browser')
library;

import 'package:dealker_app/features/home/presentation/widgets/shops_nearby_section.dart';
import 'package:dealker_app/features/shops/data/shop_summary.dart';
import 'package:dealker_app/features/shops/presentation/providers/shops_provider.dart';
import 'package:dealker_app/shared/widgets/wide_storefront_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wide homepage shows shops without a horizontal carousel',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final shops = List.generate(
        8,
        (i) => ShopSummary(
              id: '$i',
              name: 'Shop $i',
              vendorName: '',
              city: '',
              rating: 0,
              ratingCount: 0,
              productCount: 0,
              followerCount: 0,
              isFollowing: false,
              isVerified: false,
            ));
    await tester.pumpWidget(ProviderScope(
      overrides: [nearbyShopsProvider(12).overrideWith((ref) async => shops)],
      child: const MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
        child: WideStorefrontScope(
            child: ShopsNearbySection(config: kShopsNearbyDefaults)),
      ))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Shop 0'), findsOneWidget);
    expect(find.text('Shop 7'), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(tester.getTopLeft(find.text('Shop 0')).dy,
        tester.getTopLeft(find.text('Shop 1')).dy);
    expect(tester.takeException(), isNull);

    // The real homepage narrows its content MediaQuery inside the shell.
    // At a 700px viewport this must still use the wide storefront layout.
    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpWidget(ProviderScope(
      overrides: [nearbyShopsProvider(12).overrideWith((ref) async => shops)],
      child: MaterialApp(
          home: Scaffold(
              body: Center(
                  child: SizedBox(
                      width: 652,
                      child: MediaQuery(
                          data: const MediaQueryData(size: Size(652, 900)),
                          child: const WideStorefrontScope(
                              child: SingleChildScrollView(
                                  child: ShopsNearbySection(
                                      config: kShopsNearbyDefaults)))))))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Shop 7'), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
