import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/repair/presentation/screens/repair_request_screen.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_providers.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_new_screen.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

Future<void> _pump(WidgetTester t, Widget screen, List<Override> o) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = const Size(780, 2200);
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: o,
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: screen),
    ),
  ));
  for (int i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

bool _onScreen(WidgetTester t, Finder f) {
  final Rect r = t.getRect(f);
  final Size s = t.view.physicalSize / t.view.devicePixelRatio;
  return r.top >= 0 && r.bottom <= s.height;
}

void main() {
  testWidgets('repair: picking a brand scrolls the model list into view',
      (WidgetTester t) async {
    final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      if (d.exceptionAsString().contains('overflowed')) return;
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await _pump(t, const RepairRequestScreen(), <Override>[
      repairBrandsProvider.overrideWith((Ref ref) async => <RepairBrand>[
            for (int i = 0; i < 30; i++) RepairBrand('Brand$i', null),
          ]),
      repairModelsProvider.overrideWith((Ref ref, String b) async =>
          const <RepairModel>[RepairModel('Model One', 'Smartphone', null)]),
      repairRecentDevicesProvider
          .overrideWith((Ref ref) async => const <RecentDevice>[]),
    ]);
    await t.ensureVisible(find.text('Brand0'));
    await t.tap(find.text('Brand0'));
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('Model One'), findsOneWidget);
    expect(_onScreen(t, find.text('Choose model')), isTrue);
    expect(_onScreen(t, find.text('Model One')), isTrue);
  });

  testWidgets(
      'sell: brand reveals models, model reveals storage and colour (single option is auto-selected)',
      (WidgetTester t) async {
    final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      if (d.exceptionAsString().contains('overflowed')) return;
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    ExchangeModel m(String id, String name, List<String> v, List<String> c) =>
        ExchangeModel(
            id: id,
            name: name,
            category: 'Smartphone',
            variants: v,
            colors: c,
            basePrice: 10000,
            brand: 'Apple');
    await _pump(t, const SellNewScreen(), <Override>[
      sellCatalogProvider.overrideWith((Ref ref) async => <ExchangeModel>[
            for (int i = 0; i < 12; i++)
              ExchangeModel(
                  id: 'b$i',
                  name: 'Filler$i',
                  category: 'Smartphone',
                  variants: const <String>['64 GB'],
                  colors: const <String>['Black'],
                  basePrice: 1000,
                  brand: 'Brand$i'),
            m('1', 'Solo 1', <String>['128 GB'], <String>['Blue']),
            m('2', 'Duo 2', <String>['128 GB', '256 GB'],
                <String>['Black', 'Gold']),
          ]),
    ]);
    await t.tap(find.text('Apple'));
    await t.pump();
    await _settle(t);
    expect(find.text('Model'), findsOneWidget);
    expect(_onScreen(t, find.text('Solo 1')), isTrue);

    await t.tap(find.text('Solo 1'));
    await t.pump();
    await _settle(t);
    // storage and colour chips are on screen; the only option of each is already chosen
    expect(_onScreen(t, find.text('128 GB')), isTrue);
    expect(find.text('Blue'), findsOneWidget);
    bool chosen(String label) => t
        .widget<SellChoice>(find.widgetWithText(SellChoice, label))
        .selected;
    expect(chosen('128 GB'), isTrue);
    expect(chosen('Blue'), isTrue);

    await t.tap(find.text('Duo 2'));
    await _settle(t);
    expect(find.text('256 GB'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
  });
}
