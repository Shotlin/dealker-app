import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/features/auctions/data/auction_view.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_cards.dart';
import 'package:dealker_app/features/auctions/presentation/widgets/auction_ui.dart';

AuctionView _a(Map<String, dynamic> m) => AuctionView(<String, dynamic>{
      'id': 'a1', 'title': 'Apple iPhone 13 (128GB, Starlight)', 'status': 'LIVE', 'start_price': 20000, 'current_price': 25600,
      'min_next_bid': 26100, 'increment': 500, 'bid_count': 18, 'bidder_count': 7, 'registration_fee': 500,
      'starts_at': DateTime.now().subtract(const Duration(hours: 1)).toUtc().toIso8601String(),
      'ends_at': DateTime.now().add(const Duration(hours: 2, minutes: 14, seconds: 8)).toUtc().toIso8601String(),
      'seller': <String, dynamic>{'name': 'MobileKart'}, 'my': null, ...m,
    }, Duration.zero);

class _Spy extends AuctionActions {
  _Spy() : super(open: (_) {}, watch: (_) {}, register: (_) {}, bid: (_) {}, expired: () {});
}

Widget _host(Widget child) => ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16), child: child)))),
      ),
    );

void main() {
  void phone(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
  }

  testWidgets('card states: CTA and state line follow the data', (WidgetTester t) async {
    phone(t);
    final Map<String, AuctionView> cases = <String, AuctionView>{
      'Place Bid': _a(<String, dynamic>{}),
      'Place Bid ': _a(<String, dynamic>{'my': <String, dynamic>{'registered': true, 'is_leading': false}, 'view_count': 124, 'badge': 'TOP_BID', 'category_name': 'iPhone'}),
      "You're winning": _a(<String, dynamic>{'my': <String, dynamic>{'registered': true, 'is_leading': true, 'my_max': 25600}}),
      'outbid': _a(<String, dynamic>{'my': <String, dynamic>{'registered': true, 'is_leading': false, 'my_max': 25000}}),
      'Remind me': _a(<String, dynamic>{'status': 'SCHEDULED', 'starts_at': DateTime.now().add(const Duration(hours: 2)).toUtc().toIso8601String()}),
      'View details': _a(<String, dynamic>{'status': 'SOLD', 'final_price': 27300, 'winner_alias': 'Bidder #4'}),
    };
    for (final MapEntry<String, AuctionView> e in cases.entries) {
      await t.pumpWidget(_host(SizedBox(width: 175, height: 420, child: AuctionCard(a: e.value, actions: _Spy()))));
      await t.pump();
      expect(find.textContaining(e.key.trim(), findRichText: true), findsWidgets, reason: e.key);
    }
  });

  testWidgets('live card shows tag, category chip, views and a gavel Place Bid button', (WidgetTester t) async {
    phone(t);
    await t.pumpWidget(_host(SizedBox(width: 175, height: 420, child: AuctionCard(a: _a(<String, dynamic>{'view_count': 124, 'badge': 'HOT', 'category_name': 'iPhone'}), actions: _Spy()))));
    await t.pump();
    expect(find.text('Hot Auction'), findsOneWidget);
    expect(find.text('iPhone'), findsOneWidget);
    expect(find.text('124'), findsOneWidget);
    expect(find.text('Place Bid'), findsOneWidget);
  });

  testWidgets('sold card shows price and winner, skeleton and state views build', (WidgetTester t) async {
    phone(t);
    await t.pumpWidget(_host(SizedBox(width: 175, height: 420, child: AuctionCard(a: _a(<String, dynamic>{'status': 'SOLD', 'final_price': 27300, 'winner_alias': 'Bidder #4'}), actions: _Spy()))));
    expect(find.text('Sold for'), findsOneWidget);
    expect(find.text('₹27,300'), findsOneWidget);
    expect(find.text('Won by Bidder #4'), findsOneWidget);
    await t.pumpWidget(_host(const SizedBox(width: 175, height: 300, child: AuctionCardSkeleton())));
    await t.pump();
    for (final (Widget art, String title) in <(Widget, String)>[
      (const EmptyBoxArt(), 'No live auctions right now'),
      (const CloudArt(offline: false), "Couldn't load auctions"),
      (const CloudArt(offline: true), "You're offline"),
    ]) {
      await t.pumpWidget(_host(SizedBox(height: 700, child: StateView(art: art, title: title, body: 'b', button: StateButton(label: 'Go', onTap: () {})))));
      await t.pump();
      expect(find.text(title), findsOneWidget);
    }
  });

  test('name split keeps memory only; labels', () {
    expect(_a(<String, dynamic>{}).nameParts, (name: 'Apple iPhone 13', variant: '128GB'));
    expect(_a(<String, dynamic>{'title': 'Samsung S22 (8GB/128GB, Black)'}).nameParts, (name: 'Samsung S22', variant: '8GB + 128GB'));
    expect(startsInLabel(const Duration(hours: 2, minutes: 5)), 'STARTS IN 2h');
    expect(clockHms(const Duration(hours: 2, minutes: 14, seconds: 8)), '02h 14m 08s');
    expect(clockShort(const Duration(minutes: 28, seconds: 14)), '28m 14s');
  });
}
