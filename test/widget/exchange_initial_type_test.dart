import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_providers.dart';
import 'package:dealker_app/features/exchange/presentation/exchange_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

const _types = [
  ExchangeType(
    key: 'Smartphone',
    label: 'Smartphone',
    icon: 'phone',
    needsImei: true,
    hasScreen: true,
    hasBattery: true,
    hasCamera: true,
  ),
  ExchangeType(
    key: 'Tablet',
    label: 'Tablet',
    icon: 'tablet',
    needsImei: true,
    hasScreen: true,
    hasBattery: true,
    hasCamera: true,
  ),
];

Widget _page(String? selected) => ProviderScope(
      overrides: [
        exchangeOptionsProvider('p').overrideWith(
          (ref) async => const ExchangeOptions(
            types: _types,
            models: [],
            maxValue: 30000,
          ),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, child) => MaterialApp(
          home: ExchangeScreen(
            target: const ExchangeTarget(
                productId: 'p', name: 'Phone', price: 60000),
            initialTypeKey: selected,
          ),
        ),
      ),
    );

void main() {
  testWidgets('selected tablet opens its models and remains changeable',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_page('Tablet'));
    await tester.pumpAndSettle();
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the kind of device you want to trade in.'),
        findsOneWidget);
    expect(find.text('Smartphone'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('stale or unsupported type falls back to accepted choices',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_page('Laptop'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the kind of device you want to trade in.'),
        findsOneWidget);
    expect(find.text('Smartphone'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Laptop'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  });
}
