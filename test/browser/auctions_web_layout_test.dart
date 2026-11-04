@TestOn('browser')
library;

import 'package:dealker_app/features/auctions/application/auction_browse.dart';
import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/screens/auctions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBrowse extends AuctionBrowse {
  @override
  BrowseState build() {
    final items = List.generate(
        4,
        (i) => AuctionView({
              'id': 'lot-$i',
              'title': 'Test lot $i',
              'status': 'LIVE',
              'current_price': 1000,
              'bid_count': 1,
              'ends_at': DateTime.now()
                  .add(const Duration(hours: 2))
                  .toIso8601String(),
            }, Duration.zero));
    return BrowseState(loading: false, items: items, total: items.length);
  }
}

void main() {
  testWidgets('desktop auction cards appear in four columns', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [auctionBrowseProvider.overrideWith(FakeBrowse.new)],
      child: ScreenUtilInit(
        designSize: const Size(923, 692),
        minTextAdapt: true,
        builder: (_, __) => const MaterialApp(home: AuctionsScreen()),
      ),
    ));
    await tester.pump();
    final first = find.byKey(const ValueKey<String>('lot-0'));
    final last = find.byKey(const ValueKey<String>('lot-3'));
    expect(first, findsOneWidget);
    expect(last, findsOneWidget);
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(last).dy);
    expect(tester.getTopLeft(first).dx, lessThan(tester.getTopLeft(last).dx));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
