import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/repair/presentation/screens/repair_booking_screens.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_complete_view.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_home_screen.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_my_screen.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_quotes_screen.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_request_screen.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_revised_view.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_shop_screen.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_tracking_view.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_providers.dart';

// Sample payloads shaped exactly like the live API (see docs/REPAIRS.md). They
// exist only to render the screens without writing to the real server.

Future<void> _font(String family, List<String> files) async {
  final FontLoader l = FontLoader(family);
  for (final String f in files) {
    l.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await l.load();
}

Map<String, dynamic> _request({
  String status = 'REQUESTED',
  String? fulfilment,
  int offers = 0,
  String? center,
  Map<String, dynamic>? money,
  List<Map<String, dynamic>> quotes = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>> payments = const <Map<String, dynamic>>[],
  String? warranty,
  Map<String, dynamic>? rating,
}) =>
    <String, dynamic>{
      'id': 'r1',
      'code': 'RPR-20481',
      'status': status,
      'flow': 'MARKETPLACE',
      'fulfilment': fulfilment,
      'createdAt':
          DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      'offersCloseAt': DateTime.now()
          .add(const Duration(hours: 20, minutes: 41))
          .toIso8601String(),
      'offerCount': offers,
      'selectedOfferId': fulfilment == null ? null : 'o1',
      'appointmentAt': fulfilment == 'SHOP_VISIT'
          ? DateTime.now().add(const Duration(days: 1)).toIso8601String()
          : null,
      'pickupSlot': fulfilment == 'PICKUP_DELIVERY'
          ? DateTime.now().add(const Duration(days: 1)).toIso8601String()
          : null,
      'pickupAddress': 'Home, 12 Park Street, Kolkata, West Bengal, 700091',
      'location': <String, dynamic>{'pincode': '700091'},
      'serviceCenter': center,
      'warrantyUntil': warranty,
      'rating': rating,
      'money': money ??
          <String, dynamic>{
            'approvedTotal': 10499,
            'amountPaid': 1000,
            'amountDue': 9499
          },
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'brand': 'Apple',
          'model': 'iPhone 15 Pro',
          'category': 'Smartphone',
          'problemCategories': <String>['SCREEN', 'BATTERY'],
          'problemDescription': 'Cracked after a fall.',
        },
      ],
      'quotes': quotes,
      'payments': payments,
    };

Map<String, dynamic> _offer(String id, String shop, double total, double km,
        {double? rating,
        int rc = 0,
        bool store = true,
        bool pickup = true,
        int days = 90,
        String? tag,
        bool expired = false}) =>
    <String, dynamic>{
      'id': id,
      'status': 'OPEN',
      'expired': expired,
      'total': total,
      'taxAmount': 1000,
      'lines': <Map<String, dynamic>>[
        <String, dynamic>{
          'description': 'Display assembly (parts)',
          'qty': 1,
          'unitPrice': 7499
        },
        <String, dynamic>{
          'description': 'Battery replacement (parts)',
          'qty': 1,
          'unitPrice': 1800
        },
        <String, dynamic>{'description': 'Labour', 'qty': 1, 'unitPrice': 200},
      ],
      'estDaysMin': 1,
      'estDaysMax': 2,
      'warrantyDays': days,
      'pickupDelivery': pickup,
      'shopVisit': store,
      'distanceKm': km,
      'note':
          'We’ll inspect the phone before starting. We’ll ask before doing any extra work.',
      'validUntil':
          DateTime.now().add(const Duration(days: 2)).toIso8601String(),
      'badges': <String>[if (tag != null) tag],
      'vendor': <String, dynamic>{
        'id': 'v$id',
        'name': shop,
        'shopName': shop,
        'address': 'Sector V, Salt Lake, Kolkata, West Bengal, 700091',
        'rating': rating,
        'ratingCount': rc,
        'completedRepairs': rc
      },
    };

RepairOffers _offers() => RepairOffers.fromJson(<String, dynamic>{
      'requestId': 'r1',
      'status': 'REQUESTED',
      'offersCloseAt':
          DateTime.now().add(const Duration(hours: 20)).toIso8601String(),
      'offers': <Map<String, dynamic>>[
        _offer('o1', 'Mobile Care Point', 10499, 1.2, rating: 4.8, rc: 1240),
        _offer('o2', 'FixZone Mobile Service', 9999, 2.4,
            rating: 4.6, rc: 892, tag: 'LOWEST_PRICE', days: 90),
        _offer('o3', 'The Phone Clinic', 11299, 3.1,
            rating: 4.9, rc: 612, days: 180),
        _offer('o4', 'City Phone Lab', 10899, 8.4,
            rating: 4.2, rc: 140, store: true, pickup: false),
      ],
    });

RepairTracking _tracking(
    {required bool store,
    int done = 4,
    String status = 'IN_REPAIR',
    String? note}) {
  final List<(String, String)> defs = store
      ? const <(String, String)>[
          ('ACCEPTED', 'Request Accepted'),
          ('APPOINTMENT_BOOKED', 'Appointment Booked'),
          ('INSPECTION', 'Device Received at Shop'),
          ('IN_REPAIR', 'Repair in Progress'),
          ('QC_PENDING', 'Quality Check'),
          ('READY_FOR_DELIVERY', 'Ready for Pickup'),
          ('COMPLETED', 'Collected')
        ]
      : const <(String, String)>[
          ('ACCEPTED', 'Request Accepted'),
          ('PICKUP_SCHEDULED', 'Pickup Scheduled'),
          ('PICKED_UP', 'Device Picked Up'),
          ('INSPECTION', 'At Repair Shop'),
          ('IN_REPAIR', 'Repair in Progress'),
          ('QC_PENDING', 'Quality Check'),
          ('OUT_FOR_DELIVERY', 'Out for Delivery'),
          ('COMPLETED', 'Delivered')
        ];
  return RepairTracking.fromJson(<String, dynamic>{
    'code': 'RPR-20481',
    'status': status,
    'fulfilment': store ? 'SHOP_VISIT' : 'PICKUP_DELIVERY',
    'closed': false,
    'note': note,
    'serviceCenter': <String, dynamic>{
      'name': 'Mobile Care Point',
      'phone': '9000000000'
    },
    'steps': <Map<String, dynamic>>[
      for (int i = 0; i < defs.length; i++)
        <String, dynamic>{
          'key': defs[i].$1,
          'label': defs[i].$2,
          'done': i < done,
          'current': i == done,
          'at': i < done
              ? DateTime.now()
                  .subtract(Duration(hours: (done - i) * 5))
                  .toIso8601String()
              : null,
        },
    ],
  });
}

Future<void> _pump(WidgetTester t, Widget screen, List<Override> overrides,
    {ProviderContainer? container}) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = const Size(780, 1688);
  addTearDown(t.view.reset);
  final Widget app = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: screen);
  await t.pumpWidget(
    container == null
        ? ProviderScope(overrides: overrides, child: app)
        : UncontrolledProviderScope(container: container, child: app),
  );
  await t.pump(const Duration(milliseconds: 200));
  await t.pump(const Duration(milliseconds: 200));
}

/// Writes a PNG of the screen only when asked (`REPAIR_SHOTS=1 flutter test
/// --update-goldens ...`); a normal run just checks that every screen builds.
Future<void> _shot(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  if (Platform.environment['REPAIR_SHOTS'] == '1') {
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/repair/$name.png'));
  }
}

List<Override> _base() => <Override>[
      repairConfigProvider.overrideWith((Ref ref) async => RepairConfig(
            issues: <RepairIssue>[
              for (final String k in <String>[
                'SCREEN',
                'BATTERY',
                'TOUCH',
                'CHARGING',
                'WATER_DAMAGE',
                'CAMERA',
                'AUDIO',
                'SOFTWARE',
                'OTHER'
              ])
                RepairIssue(k, k)
            ],
            maxImages: 6,
            maxVideos: 1,
            diagnosticFee: 199,
            marketplace: true,
          )),
      repairOffersProvider
          .overrideWith((Ref ref, String key) async => _offers()),
      repairAddressesProvider
          .overrideWith((Ref ref) async => const <SavedAddress>[
                SavedAddress(
                    id: 'a1',
                    label: 'Home',
                    line1: '12 Park Street',
                    city: 'Kolkata',
                    pincode: '700091',
                    isDefault: true),
              ]),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font('DMSans', <String>[
      'DMSans-Regular.ttf',
      'DMSans-Medium.ttf',
      'DMSans-SemiBold.ttf',
      'DMSans-Bold.ttf'
    ]);
    for (final (String family, String file) in <(String, String)>[
      ('PhosphorRegular', 'Phosphor.ttf'),
      ('PhosphorBold', 'Phosphor-Bold.ttf'),
      ('PhosphorFill', 'Phosphor-Fill.ttf'),
    ]) {
      final FontLoader l = FontLoader('packages/phosphoricons_flutter/$family');
      l.addFont(
          rootBundle.load('packages/phosphoricons_flutter/lib/fonts/$file'));
      await l.load();
    }
    await _font('PlusJakartaSans', <String>[
      'PlusJakartaSans-Regular.ttf',
      'PlusJakartaSans-Medium.ttf',
      'PlusJakartaSans-SemiBold.ttf',
      'PlusJakartaSans-Bold.ttf',
      'PlusJakartaSans-ExtraBold.ttf',
    ]);
  });

  testWidgets('01 home', (WidgetTester t) async {
    await _pump(t, const RepairHomeScreen(), <Override>[
      ..._base(),
      repairMineProvider
          .overrideWith((Ref ref) async => RepairList(<RepairRequest>[
                RepairRequest.fromJson(_request(
                    status: 'IN_REPAIR',
                    fulfilment: 'PICKUP_DELIVERY',
                    center: 'Mobile Care Point'))
              ])),
      repairTrackingProvider
          .overrideWith((Ref ref, String id) async => _tracking(store: false)),
    ]);
    await _shot(t, '01-home');
  });

  testWidgets('02-04 request steps', (WidgetTester t) async {
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      ..._base(),
      repairBrandsProvider.overrideWith((Ref ref) async => const <RepairBrand>[
            RepairBrand('Apple', null),
            RepairBrand('Samsung', null),
            RepairBrand('OnePlus', null),
            RepairBrand('Oppo', null),
            RepairBrand('Realme', null),
            RepairBrand('Vivo', null),
            RepairBrand('Xiaomi', null)
          ]),
      repairModelsProvider
          .overrideWith((Ref ref, String b) async => const <RepairModel>[
                RepairModel('iPhone 14', 'Smartphone', null),
                RepairModel('iPhone 15 Pro', 'Smartphone', null)
              ]),
      repairRecentDevicesProvider.overrideWith((Ref ref) async =>
          const <RecentDevice>[
            RecentDevice('Apple', 'iPhone 15 Pro'),
            RecentDevice('Apple', 'iPhone 14')
          ]),
    ]);
    addTearDown(c.dispose);
    c
        .read(repairDraftProvider.notifier)
        .setDevice('Apple', 'iPhone 15 Pro', null);
    c.read(repairDraftProvider.notifier).toggleIssue('SCREEN');
    c.read(repairDraftProvider.notifier).toggleIssue('BATTERY');
    c.read(repairDraftProvider.notifier).setNotes(
        'Screen cracked after a fall. Touch still works, but battery drains quickly.');
    await _pump(t, const RepairRequestScreen(), const <Override>[],
        container: c);
    await _shot(t, '02-device');
    await t.tap(find.text('Next'));
    await t.pump(const Duration(milliseconds: 300));
    await _shot(t, '03-problems');
    // Without the last 4 IMEI digits, Next does not move on.
    c.read(repairDraftProvider.notifier).setImei('12');
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('repair-imei'), skipOffstage: false), findsOneWidget);
    c.read(repairDraftProvider.notifier).setImei('1234');
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    await _shot(t, '04-location');
  });

  testWidgets('05 nearby shops', (WidgetTester t) async {
    await _pump(t, const RepairQuotesScreen(repairId: 'r1'), <Override>[
      ..._base(),
      repairRequestProvider.overrideWith((Ref ref, String id) async =>
          RepairRequest.fromJson(_request(offers: 4))),
    ]);
    await _shot(t, '06-quotes');
  });

  testWidgets('07 shop, 08 type, 09a store, 09b pickup',
      (WidgetTester t) async {
    final List<Override> o = <Override>[
      ..._base(),
      repairRequestProvider.overrideWith((Ref ref, String id) async =>
          RepairRequest.fromJson(_request(offers: 4))),
    ];
    await _pump(t, const RepairShopScreen(repairId: 'r1', offerId: 'o1'), o);
    await _shot(t, '07-shop');
    await _pump(
        t, const RepairAppointmentTypeScreen(repairId: 'r1', offerId: 'o1'), o);
    await _shot(t, '08-type');
    await _pump(
        t, const RepairStoreBookingScreen(repairId: 'r1', offerId: 'o1'), o);
    await _shot(t, '09a-store');
    await _pump(
        t, const RepairPickupBookingScreen(repairId: 'r1', offerId: 'o1'), o);
    await _shot(t, '09b-pickup');
  });

  testWidgets('10 confirmed', (WidgetTester t) async {
    await _pump(t, const RepairConfirmedScreen(repairId: 'r1'), <Override>[
      ..._base(),
      repairRequestProvider.overrideWith((Ref ref, String id) async =>
          RepairRequest.fromJson(_request(
              status: 'ACCEPTED',
              fulfilment: 'PICKUP_DELIVERY',
              center: 'Mobile Care Point'))),
    ]);
    await _shot(t, '10-confirmed');
  });

  testWidgets('11-12 tracking', (WidgetTester t) async {
    final RepairRequest pickup = RepairRequest.fromJson(_request(
        status: 'IN_REPAIR',
        fulfilment: 'PICKUP_DELIVERY',
        center: 'Mobile Care Point'));
    await _pump(
        t, RepairTrackingView(request: pickup, onRefresh: () {}), <Override>[
      ..._base(),
      repairTrackingProvider.overrideWith((Ref ref, String id) async =>
          _tracking(
              store: false,
              note: 'Display replaced. We’re testing battery performance.')),
    ]);
    await _shot(t, '11-track-pickup');
    final RepairRequest store = RepairRequest.fromJson(_request(
        status: 'READY_FOR_DELIVERY',
        fulfilment: 'SHOP_VISIT',
        center: 'Mobile Care Point'));
    await _pump(
        t, RepairTrackingView(request: store, onRefresh: () {}), <Override>[
      ..._base(),
      repairTrackingProvider.overrideWith((Ref ref, String id) async =>
          _tracking(store: true, done: 5, status: 'READY_FOR_DELIVERY')),
    ]);
    await _shot(t, '12-track-store');
  });

  testWidgets('13 revised price', (WidgetTester t) async {
    final RepairRequest r = RepairRequest.fromJson(_request(
        status: 'ESTIMATE_SENT',
        fulfilment: 'PICKUP_DELIVERY',
        center: 'Mobile Care Point',
        quotes: <Map<String, dynamic>>[
          <String, dynamic>{
            'version': 2,
            'status': 'SENT',
            'total': 12199,
            'note':
                'The shop found damaged back glass while checking the phone.',
            'validUntil':
                DateTime.now().add(const Duration(days: 1)).toIso8601String(),
            'lines': <Map<String, dynamic>>[
              <String, dynamic>{
                'description': 'Display assembly (parts)',
                'qty': 1,
                'unitPrice': 7499
              },
              <String, dynamic>{
                'description': 'Back glass replacement',
                'qty': 1,
                'unitPrice': 1700
              },
            ],
          },
        ]));
    await _pump(t, RepairRevisedView(request: r), _base());
    await _shot(t, '13-revised');
  });

  testWidgets('14 completed', (WidgetTester t) async {
    final RepairRequest r = RepairRequest.fromJson(_request(
      status: 'COMPLETED',
      fulfilment: 'PICKUP_DELIVERY',
      center: 'Mobile Care Point',
      warranty: '2027-01-18',
      money: <String, dynamic>{
        'approvedTotal': 10649,
        'amountPaid': 10649,
        'amountDue': 0
      },
      payments: <Map<String, dynamic>>[
        <String, dynamic>{'kind': 'ADVANCE', 'amount': 1000, 'method': 'UPI'},
        <String, dynamic>{'kind': 'BALANCE', 'amount': 9649, 'method': 'UPI'},
      ],
    ));
    await _pump(t, RepairCompleteView(request: r), <Override>[
      ..._base(),
      repairTrackingProvider.overrideWith((Ref ref, String id) async =>
          _tracking(store: false, done: 8, status: 'COMPLETED')),
    ]);
    await _shot(t, '14-complete');
  });

  testWidgets('15 my repairs', (WidgetTester t) async {
    await _pump(t, const RepairMyScreen(), <Override>[
      ..._base(),
      repairMineProvider
          .overrideWith((Ref ref) async => RepairList(<RepairRequest>[
                RepairRequest.fromJson(_request(
                    status: 'IN_REPAIR',
                    fulfilment: 'PICKUP_DELIVERY',
                    center: 'Mobile Care Point')),
                RepairRequest.fromJson(_request(offers: 3)),
                RepairRequest.fromJson(_request(
                    status: 'READY_FOR_DELIVERY',
                    fulfilment: 'SHOP_VISIT',
                    center: 'FixZone Mobile Service')),
              ])),
    ]);
    await _shot(t, '15-my');
  });

  testWidgets('manual model: typing a model and confirming does not crash',
      (WidgetTester t) async {
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      ..._base(),
      repairBrandsProvider.overrideWith((Ref ref) async => const <RepairBrand>[
            RepairBrand('Apple', null),
            RepairBrand('Samsung', null)
          ]),
      repairModelsProvider.overrideWith((Ref ref, String b) async =>
          const <RepairModel>[RepairModel('iPhone 14', 'Smartphone', null)]),
      repairRecentDevicesProvider
          .overrideWith((Ref ref) async => const <RecentDevice>[]),
    ]);
    addTearDown(c.dispose);
    await _pump(t, const RepairRequestScreen(), const <Override>[],
        container: c);
    await t.tap(find.text('Samsung'));
    for (int i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.ensureVisible(find.text('My model isn’t listed'));
    await t.tap(find.text('My model isn’t listed'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Galaxy A54');
    await t.tap(find.text('Use this'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(c.read(repairDraftProvider).model, 'Galaxy A54');
    expect(c.read(repairDraftProvider).brand, 'Samsung');
    expect(find.text('Galaxy A54'), findsOneWidget); // shown as the chosen model
    // Cancel path too.
    await t.ensureVisible(find.text('My model isn’t listed'));
    await t.tap(find.text('My model isn’t listed'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(c.read(repairDraftProvider).model, 'Galaxy A54');
  });
}
