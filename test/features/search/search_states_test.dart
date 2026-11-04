import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/search/presentation/widgets/search_states.dart';

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
    );

void _phone(WidgetTester t) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('no results: query, popular chips, browse button', (t) async {
    _phone(t);
    String? picked;
    var browsed = false;
    await t.pumpWidget(
      _host(
        SearchNoResultsView(
          query: 'xyzabc',
          popular: const <String>['boAt', 'Apple'],
          onPick: (String q) => picked = q,
          onBrowse: () => browsed = true,
        ),
      ),
    );
    expect(find.text('No results for “xyzabc”'), findsOneWidget);
    expect(find.text('Popular searches'), findsOneWidget);
    await t.tap(find.text('Apple'));
    expect(picked, 'Apple');
    await t.tap(find.text('Browse categories'));
    expect(browsed, isTrue);
  });

  testWidgets('filters hide everything: offers Clear filters', (t) async {
    _phone(t);
    var cleared = false;
    await t.pumpWidget(
      _host(
        SearchNoResultsView(
          query: 'iphone',
          popular: const <String>[],
          filtered: true,
          onPick: (_) {},
          onBrowse: () {},
          onClearFilters: () => cleared = true,
        ),
      ),
    );
    expect(find.text('No products match your filters'), findsOneWidget);
    await t.tap(find.text('Clear filters'));
    expect(cleared, isTrue);
  });

  testWidgets('error vs offline copy and retry', (t) async {
    _phone(t);
    var retried = 0;
    await t.pumpWidget(
      _host(SearchErrorView(offline: false, onRetry: () => retried++)),
    );
    expect(find.text('Couldn’t load results'), findsOneWidget);
    await t.tap(find.text('Retry'));
    await t.pumpWidget(
      _host(SearchErrorView(offline: true, onRetry: () => retried++)),
    );
    expect(find.text('You’re offline'), findsOneWidget);
    await t.tap(find.text('Try again'));
    expect(retried, 2);
  });

  testWidgets('skeleton grid renders without overflow', (t) async {
    _phone(t);
    await t.pumpWidget(_host(const SearchSkeletonGrid()));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
  });
}
