// Back-button behaviour. Mirrors app_router.dart's structure (root-level
// Search/Product, StatefulShellRoute with Home/Profile/Categories branches and
// root-pinned sub-screens) without auth/Hive/riverpod, and drives the SYSTEM
// back gesture (handlePopRoute) so it exercises exactly what Android does.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _page(String title, [List<Widget> actions = const <Widget>[]]) =>
    Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(children: actions),
    );

Widget _btn(BuildContext c, String label, String route) =>
    TextButton(onPressed: () => c.push(route), child: Text(label));

GoRouter _router({required bool pinned}) {
  final root = GlobalKey<NavigatorState>(debugLabel: 'root');
  final home = GlobalKey<NavigatorState>(debugLabel: 'home');
  final profile = GlobalKey<NavigatorState>(debugLabel: 'profile');
  final cats = GlobalKey<NavigatorState>(debugLabel: 'cats');
  GlobalKey<NavigatorState>? pin() => pinned ? root : null;

  return GoRouter(
    navigatorKey: root,
    initialLocation: '/home',
    routes: <RouteBase>[
      GoRoute(
        path: '/search',
        builder: (c, s) => _page('Search results', <Widget>[
          _btn(c, 'open p1', '/product/1'),
        ]),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (c, s) {
          final int n = int.parse(s.pathParameters['id']!);
          return _page('Product $n', <Widget>[
            _btn(c, 'similar ${n + 1}', '/product/${n + 1}'),
            _btn(c, 'add to cart', '/cart'),
          ]);
        },
      ),
      GoRoute(path: '/cart', builder: (c, s) => _page('Cart')),
      StatefulShellRoute.indexedStack(
        // Same back handling as AppShell in app_bottom_nav.dart.
        builder: (c, s, shell) {
          final List<GlobalKey<NavigatorState>> keys =
              <GlobalKey<NavigatorState>>[home, cats, profile];
          final bool branchCanPop =
              keys[shell.currentIndex].currentState?.canPop() ?? false;
          return PopScope(
            canPop: shell.currentIndex == 0 && !branchCanPop,
            onPopInvokedWithResult: (bool didPop, _) async {
              if (didPop) return;
              final NavigatorState? n = keys[shell.currentIndex].currentState;
              if (n?.canPop() ?? false) {
                await n!.maybePop();
                return;
              }
              if (shell.currentIndex != 0) shell.goBranch(0);
            },
            child: Scaffold(body: shell),
          );
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(navigatorKey: home, routes: <RouteBase>[
            GoRoute(
              path: '/home',
              builder: (c, s) => _page('Home', <Widget>[
                _btn(c, 'search', '/search'),
                _btn(c, 'wallet', '/profile/wallet'),
                _btn(c, 'category', '/categories/9/products'),
                TextButton(
                  onPressed: () => c.go('/profile'),
                  child: const Text('profile tab'),
                ),
              ]),
            ),
          ]),
          StatefulShellBranch(navigatorKey: cats, routes: <RouteBase>[
            GoRoute(
              path: '/categories',
              builder: (c, s) => _page('Categories'),
              routes: <RouteBase>[
                GoRoute(
                  parentNavigatorKey: pin(),
                  path: ':id/products',
                  builder: (c, s) => _page('Category products'),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(navigatorKey: profile, routes: <RouteBase>[
            GoRoute(
              path: '/profile',
              builder: (c, s) => _page('Profile', <Widget>[
                _btn(c, 'wallet', '/profile/wallet'),
              ]),
              routes: <RouteBase>[
                GoRoute(
                  parentNavigatorKey: pin(),
                  path: 'wallet',
                  builder: (c, s) => _page('Wallet', <Widget>[
                    _btn(c, 'send', '/profile/wallet/send'),
                    _btn(c, 'topup', '/profile/wallet/topup'),
                  ]),
                  routes: <RouteBase>[
                    GoRoute(
                      parentNavigatorKey: pin(),
                      path: 'send',
                      builder: (c, s) => _page('Send money'),
                    ),
                    GoRoute(
                      parentNavigatorKey: pin(),
                      path: 'topup',
                      builder: (c, s) => _page('Add money'),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
}

Future<void> _tap(WidgetTester t, String label) async {
  await t.tap(find.text(label));
  await t.pumpAndSettle();
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

/// The visible page is the one whose AppBar title is hit-testable.
void _expectOn(String title) {
  expect(find.widgetWithText(AppBar, title), findsOneWidget,
      reason: 'expected to be on "$title"');
}

Future<GoRouter> _start(WidgetTester t) async {
  final GoRouter r = _router(pinned: true);
  await t.pumpWidget(MaterialApp.router(routerConfig: r));
  await t.pumpAndSettle();
  return r;
}

void main() {
  testWidgets(
      'Search -> p1 -> p2 -> p3 -> Add to cart -> Back x5 retraces '
      'every screen in order', (WidgetTester t) async {
    await _start(t);
    await _tap(t, 'search');
    await _tap(t, 'open p1');
    await _tap(t, 'similar 2');
    await _tap(t, 'similar 3');
    await _tap(t, 'add to cart');
    _expectOn('Cart');
    await _back(t);
    _expectOn('Product 3');
    await _back(t);
    _expectOn('Product 2');
    await _back(t);
    _expectOn('Product 1');
    await _back(t);
    _expectOn('Search results');
    await _back(t);
    _expectOn('Home');
  });

  testWidgets('Home -> Wallet -> Send -> Back x2 returns to Home (not Profile)',
      (WidgetTester t) async {
    await _start(t);
    await _tap(t, 'wallet');
    _expectOn('Wallet');
    await _tap(t, 'send');
    _expectOn('Send money');
    await _back(t);
    _expectOn('Wallet');
    await _back(t);
    _expectOn('Home');
  });

  testWidgets('Profile -> Wallet -> Add money -> Back x2 returns to Profile',
      (WidgetTester t) async {
    await _start(t);
    await _tap(t, 'profile tab');
    _expectOn('Profile');
    await _tap(t, 'wallet');
    await _tap(t, 'topup');
    _expectOn('Add money');
    await _back(t);
    _expectOn('Wallet');
    await _back(t);
    _expectOn('Profile');
  });

  testWidgets('Home -> Category products -> Back returns to Home',
      (WidgetTester t) async {
    await _start(t);
    await _tap(t, 'category');
    _expectOn('Category products');
    await _back(t);
    _expectOn('Home');
  });

  test(
      'app_router.dart pins every Profile/Categories/track sub-route to the '
      'root navigator', () {
    final String src = File('lib/routing/app_router.dart').readAsStringSync();
    for (final String path in <String>[
      'wallet',
      'send',
      'wishlist',
      'notifications',
      'preferences',
      'reviews',
      'business-account',
      'settings',
      'track',
      ':categoryId/products',
    ]) {
      final RegExp re = RegExp(
          "parentNavigatorKey: _rootNavigatorKey,\\s*path: '${RegExp.escape(path)}'");
      expect(re.hasMatch(src), isTrue, reason: '$path must be root-pinned');
    }
  });
}
