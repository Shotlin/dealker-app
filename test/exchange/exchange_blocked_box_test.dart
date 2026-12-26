import 'package:dealker_app/core/utils/resilient_location.dart';
import 'package:dealker_app/features/addresses/presentation/screens/add_edit_address_screen.dart';
import 'package:dealker_app/features/cart/domain/entities/bill_summary_entity.dart';
import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/exchange/data/exchange_repository.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_providers.dart';
import 'package:dealker_app/features/exchange/presentation/widgets/exchange_blocked_box.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _Repo extends ExchangeRepository {
  _Repo() : super(Dio());
  final List<String> removed = <String>[];

  @override
  Future<List<AppliedExchange>> remove(String productId) async {
    removed.add(productId);
    return const <AppliedExchange>[];
  }
}

Position _fix({required Duration age, required double accuracy}) => Position(
      latitude: 22.57,
      longitude: 88.36,
      timestamp: DateTime(2026, 12, 26, 12).subtract(age),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

void main() {
  const ExchangeBlocked far = ExchangeBlocked(
    requestId: 'r1',
    productId: 'p1',
    deviceName: 'iPhone 13 128GB',
    title: 'Exchange not available for this address',
    message:
        'The seller is 7.1 km from this address. Exchange works within 5 km of the seller.',
    addressIssue: true,
  );

  Future<({_Repo repo, List<int> taps})> pump(
      WidgetTester t, ExchangeBlocked x) async {
    final _Repo repo = _Repo();
    final List<int> taps = <int>[];
    await t.pumpWidget(ProviderScope(
      overrides: [exchangeRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ExchangeBlockedBox(
              blocked: <ExchangeBlocked>[x],
              onChangeAddress: () => taps.add(1),
            ),
          ),
        ),
      ),
    ));
    return (repo: repo, taps: taps);
  }

  testWidgets('white box says why and offers another address', (t) async {
    final r = await pump(t, far);
    expect(find.text(far.title), findsOneWidget);
    expect(find.text(far.message), findsOneWidget);
    expect(find.textContaining('iPhone 13 128GB'), findsOneWidget);
    final Container box = t.widget<Container>(find
        .descendant(
            of: find.byType(ExchangeBlockedBox),
            matching: find.byType(Container))
        .first);
    expect((box.decoration! as BoxDecoration).color, Colors.white);
    await t.tap(find.text('Change address'));
    expect(r.taps, hasLength(1));
    await t.tap(find.text('Remove exchange'));
    await t.pump();
    expect(r.repo.removed, <String>['p1']);
    expect(t.takeException(), isNull);
  });

  testWidgets('switched off: no address button', (t) async {
    await pump(
        t,
        const ExchangeBlocked(
            productId: 'p1', title: 'Exchange not available now'));
    expect(find.text('Change address'), findsNothing);
    expect(find.text('Remove exchange'), findsOneWidget);
  });

  test('bill parsing: blocked exchange, and an older server without the field', () {
    // the seven blocks every server sends
    final Map<String, dynamic> base = <String, dynamic>{
      for (final String k in <String>[
        'itemTotal', 'deliveryFee', 'handlingFee', 'lateNightFee', 'toPay', 'savings', 'deliveryEstimate', //
      ])
        k: <String, dynamic>{},
    };
    final BillSummaryEntity b = BillSummaryEntity.fromJson(<String, dynamic>{
      ...base,
      'exchange': null,
      'exchangeBlocked': <Map<String, dynamic>>[
        <String, dynamic>{
          'productId': 'p1',
          'title': 'T',
          'message': 'M',
          'reason': 'TOO_FAR',
          'nearestKm': 7.1,
          'radiusKm': 5,
          'addressIssue': true,
        },
      ],
    });
    expect(b.exchange, isNull);
    expect(b.exchangeBlocked.single.addressIssue, isTrue);
    expect(BillSummaryEntity.fromJson(base).exchangeBlocked, isEmpty);
  });

  test('a typed PIN that is not the pin\'s own PIN asks to check the map', () {
    expect(pinMayNotMatch('700001', '110001'), isTrue);
    expect(pinMayNotMatch('700001', ' 700001 '), isFalse);
    expect(pinMayNotMatch(null, '700001'), isFalse);
  });

  test('an old or rough cached position is not used as the address pin', () {
    final DateTime now = DateTime(2026, 12, 26, 12);
    bool ok(Duration age, double accuracy) =>
        isUsableCachedFix(_fix(age: age, accuracy: accuracy), now);
    expect(ok(const Duration(minutes: 1), 20), isTrue);
    expect(ok(const Duration(hours: 2), 20), isFalse);
    expect(ok(const Duration(minutes: 1), 2000), isFalse);
  });
}
