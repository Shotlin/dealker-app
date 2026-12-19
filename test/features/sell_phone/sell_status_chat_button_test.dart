import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeRepo implements SellRepository {
  _FakeRepo(this.stage, this.threadList, [this.fail = false]);
  final String stage;
  final List<SellThreadSummary> threadList;
  final bool fail;

  @override
  Future<SellJourney> journey(String id) async =>
      SellJourney.fromJson(<String, dynamic>{
        'stage': stage,
        'status': 'IN_PROGRESS',
        'nextAction': 'WAIT',
        'steps': <Object?>[],
      });

  @override
  Future<List<SellThreadSummary>> threads(String id) async {
    if (fail) throw StateError('offline');
    return threadList;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unused ${i.memberName}');
}

SellThreadSummary _t(String v, [String? status]) => SellThreadSummary.fromJson(
    <String, dynamic>{'vendorId': v, 'vendorName': v, 'offerStatus': status});

Future<GoRouter> _pump(WidgetTester tester, _FakeRepo repo) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    initialLocation: '/sell/r1',
    routes: <RouteBase>[
      GoRoute(
        path: '/sell/:id',
        builder: (_, GoRouterState s) => const SellStatusScreen(requestId: 'r1'),
        routes: <RouteBase>[
          GoRoute(path: 'offers', builder: (_, __) => const Text('OFFERS')),
          GoRoute(
            path: 'chat/:vendorId',
            builder: (_, GoRouterState s) =>
                Text('CHAT ${s.pathParameters['vendorId']}'),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sellRepositoryProvider.overrideWithValue(repo)],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 200));
  return router;
}

void main() {
  final Finder btn = find.byTooltip('Message the buyer');

  testWidgets('before accept: button shown; one buyer -> that chat',
      (WidgetTester tester) async {
    await _pump(tester, _FakeRepo('LISTED', <SellThreadSummary>[_t('v1', 'OPEN')]));
    expect(find.text('Your sale'), findsOneWidget);
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.text('CHAT v1'), findsOneWidget);
  });

  testWidgets('after accept: button shown; accepted buyer chat among many',
      (WidgetTester tester) async {
    await _pump(
      tester,
      _FakeRepo('OFFER_ACCEPTED',
          <SellThreadSummary>[_t('v1', 'DECLINED'), _t('v2', 'ACCEPTED')]),
    );
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.text('CHAT v2'), findsOneWidget);
  });

  testWidgets('no buyers -> offers screen; error -> stays, no crash',
      (WidgetTester tester) async {
    await _pump(tester, _FakeRepo('LISTED', <SellThreadSummary>[]));
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.text('OFFERS'), findsOneWidget);
  });

  testWidgets('threads call fails -> toast path, stays on screen',
      (WidgetTester tester) async {
    await _pump(tester, _FakeRepo('LISTED', <SellThreadSummary>[], true));
    await tester.tap(btn);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Your sale'), findsOneWidget);
    expect(find.textContaining('CHAT'), findsNothing);
    await tester.pump(const Duration(seconds: 10)); // let the toast timer end
  });
}
