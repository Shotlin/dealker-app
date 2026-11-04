import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/home/presentation/widgets/dealer_blocks.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final FontLoader loader = FontLoader(family);
  for (final String f in files) {
    loader.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await loader.load();
}

Map<String, dynamic> _auction(int i, {int bids = 0}) => <String, dynamic>{
      'id': 'a$i',
      'title': 'Sample auction $i',
      'current_price': 20000 + i * 5000,
      'increment': 500,
      'bid_count': bids,
      'starts_at': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
      'ends_at': DateTime.now().add(Duration(hours: 2 + i)).toIso8601String(),
      'reserve_status': 'NOT_MET',
      'seller': <String, dynamic>{'name': 'Dealker Official'},
    };

/// Layout check only (sample rows): five live auctions swipe sideways, one fills the width.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, int count) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(402 * 3, 420 * 3);
    addTearDown(tester.view.reset);
    await _loadFont('DMSans', <String>['DMSans-Regular.ttf', 'DMSans-Medium.ttf', 'DMSans-SemiBold.ttf', 'DMSans-Bold.ttf']);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveAuctionProvider.overrideWith(
            (Ref ref, int limit) async => <LiveAuctionData>[
              for (int i = 0; i < count; i++)
                LiveAuctionData(_auction(i + 1, bids: i), Duration.zero),
            ],
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (BuildContext c, Widget? _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'DMSans'),
            home: Scaffold(
              backgroundColor: const Color(0xFFF7DC4E),
              body: Align(
                alignment: Alignment.topCenter,
                child: RepaintBoundary(
                  child: LiveAuctionSection(config: Map<String, dynamic>.of(kLiveAuctionDefaults)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('five live auctions: swipeable strip + View All tile', (WidgetTester tester) async {
    await pump(tester, 5);
    expect(find.text('Sample auction 1'), findsOneWidget);
    await expectLater(find.byType(LiveAuctionSection), matchesGoldenFile('goldens/live_auction_five.png'));
  });

  testWidgets('strip end shows the View All tile', (WidgetTester tester) async {
    await pump(tester, 5);
    await tester.ensureVisible(find.text('View All'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('View All'), findsOneWidget);
    await expectLater(find.byType(LiveAuctionSection), matchesGoldenFile('goldens/live_auction_end.png'));
  });

  testWidgets('one live auction: full width card', (WidgetTester tester) async {
    await pump(tester, 1);
    expect(find.text('Sample auction 1'), findsOneWidget);
    await expectLater(find.byType(LiveAuctionSection), matchesGoldenFile('goldens/live_auction_one.png'));
  });
}
