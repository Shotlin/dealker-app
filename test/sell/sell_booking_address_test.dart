import 'package:dealker_app/features/addresses/domain/entities/address_entity.dart';
import 'package:dealker_app/features/addresses/presentation/providers/address_provider.dart';
import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_booking_screen.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

AddressEntity _address(String id, String label, {bool isDefault = false}) =>
    AddressEntity(
      id: id,
      label: label,
      name: 'Buyer',
      phone: '9000000001',
      addressLine1: '$label street',
      city: 'Kolkata',
      state: 'West Bengal',
      pincode: '700001',
      latitude: 22.57,
      longitude: 88.36,
      isDefault: isDefault,
    );

class _Addresses extends AddressNotifier {
  _Addresses(this.start);
  final List<AddressEntity> start;

  @override
  Future<List<AddressEntity>> build() async => start;

  void add(AddressEntity a) =>
      state = AsyncData(<AddressEntity>[...state.requireValue, a]);
}

void main() {
  Future<void> pump(WidgetTester t, _Addresses notifier) async {
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, __) => const SellBookingScreen(requestId: 'r1'),
        ),
        GoRoute(
          path: '/profile/addresses/add',
          builder: (BuildContext c, __) => Scaffold(
            body: TextButton(
              onPressed: () {
                notifier.add(_address('new', 'Office'));
                Navigator.of(c).pop(true);
              },
              child: const Text('SAVE'),
            ),
          ),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          addressProvider.overrideWith(() => notifier),
          sellConfigProvider.overrideWith(
            (_) async => const SellConfig(
              enabled: true,
              offerWindowMinutes: 60,
              pickupEnabled: true,
              dropoffEnabled: true,
              pickupWindows: <String>['10:00 - 13:00'],
              maxImages: 6,
            ),
          ),
          sellJourneyProvider('r1').overrideWith(
            (_) => throw StateError('not needed here'),
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(400, 860),
          builder: (_, __) => MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder radioOf(String label, IconData icon) => find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
        matching: find.byIcon(icon),
      );

  testWidgets('saved addresses: the add button is there and the new address is chosen',
      (WidgetTester t) async {
    await pump(t, _Addresses(<AddressEntity>[_address('a', 'Home', isDefault: true)]));
    expect(radioOf('Home', Icons.radio_button_checked_rounded), findsOneWidget);
    await t.tap(find.text('Add new address'));
    await t.pumpAndSettle();
    await t.tap(find.text('SAVE'));
    await t.pumpAndSettle();
    expect(radioOf('Office', Icons.radio_button_checked_rounded), findsOneWidget);
    expect(radioOf('Home', Icons.radio_button_off_rounded), findsOneWidget);
    expect(find.text('Add new address'), findsOneWidget);
  });

  testWidgets('no address yet: the first one can still be added',
      (WidgetTester t) async {
    await pump(t, _Addresses(<AddressEntity>[]));
    await t.tap(find.text('Add an address'));
    await t.pumpAndSettle();
    await t.tap(find.text('SAVE'));
    await t.pumpAndSettle();
    expect(radioOf('Office', Icons.radio_button_checked_rounded), findsOneWidget);
  });
}
