import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/products/domain/entities/product_entity.dart';
import 'package:dealker_app/features/products/presentation/widgets/product_exchange_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _mobile = ExchangeType(
  key: 'Smartphone',
  label: 'Smartphone',
  icon: 'phone',
  needsImei: true,
  hasScreen: true,
  hasBattery: true,
  hasCamera: true,
  upTo: 63150,
);
const _tablet = ExchangeType(
  key: 'Tablet',
  label: 'Tablet',
  icon: 'tablet',
  needsImei: true,
  hasScreen: true,
  hasBattery: true,
  hasCamera: true,
  upTo: 30000,
);
const _laptop = ExchangeType(
  key: 'Laptop',
  label: 'Laptop',
  icon: 'laptop',
  needsImei: false,
  hasScreen: true,
  hasBattery: true,
  hasCamera: true,
  upTo: 42000,
);
const _product = ProductEntity(
  id: 'phone',
  name: 'iPhone',
  slug: 'iphone',
  categoryName: 'Mobiles & Tablets',
  price: 126621,
  stockQuantity: 1,
  unit: 'pc',
  images: [],
  tags: [],
  isFeatured: false,
  isActive: true,
  totalSold: 0,
);

Widget _page({
  ProductEntity product = _product,
  List<ExchangeType> types = const [_mobile, _tablet],
  double maxValue = 63150,
  bool eligible = true,
  double textScale = 1,
  ValueChanged<String?>? onCheck,
}) =>
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ProductExchangeCard(
              product: product,
              offer: ExchangeOffer(
                eligible: eligible,
                types: types,
                maxValue: maxValue,
              ),
              onCheckValue: onCheck ?? (_) {},
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('mobile/tablet selection updates real value and action',
      (tester) async {
    String? checked;
    await tester.pumpWidget(_page(onCheck: (key) => checked = key));
    expect(find.text('Mobile'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('₹63,150'), findsOneWidget);
    await tester.tap(find.text('Tablet'));
    await tester.pumpAndSettle();
    expect(find.text('₹30,000'), findsOneWidget);
    expect(find.text('₹63,150'), findsNothing);
    await tester.tap(find.text('Check My Exchange Value'));
    expect(checked, 'Tablet');
    await tester.tap(find.text('Mobile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check My Exchange Value'));
    expect(checked, 'Smartphone');
  });

  testWidgets('changing to laptop removes phone choices and stale selection',
      (tester) async {
    String? checked;
    await tester.pumpWidget(_page());
    await tester.tap(find.text('Tablet'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _page(
        product: _product.copyWith(
          id: 'laptop',
          name: 'Laptop',
          categoryName: 'Laptops',
        ),
        types: [_laptop],
        onCheck: (key) => checked = key,
      ),
    );
    expect(find.text('Mobile'), findsNothing);
    expect(find.text('Tablet'), findsNothing);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('₹42,000'), findsOneWidget);
    await tester.tap(find.text('Check My Exchange Value'));
    expect(checked, 'Laptop');
    expect(tester.takeException(), isNull);
  });

  testWidgets('other categories use the API type label and key',
      (tester) async {
    const camera = ExchangeType(
      key: 'Camera',
      label: 'Camera',
      icon: 'camera',
      needsImei: false,
      hasScreen: true,
      hasBattery: true,
      hasCamera: true,
      upTo: 12500,
    );
    String? checked;
    await tester
        .pumpWidget(_page(types: [camera], onCheck: (key) => checked = key));
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Mobile'), findsNothing);
    await tester.tap(find.text('Check My Exchange Value'));
    expect(checked, 'Camera');
  });

  testWidgets('unpriced device never borrows the offer maximum',
      (tester) async {
    const unpriced = ExchangeType(
      key: 'Laptop',
      label: 'Laptop',
      icon: 'laptop',
      needsImei: false,
      hasScreen: true,
      hasBattery: true,
      hasCamera: true,
    );
    await tester.pumpWidget(_page(types: [unpriced]));
    expect(find.textContaining('discover its value'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });

  testWidgets('ineligible products hide the exchange card', (tester) async {
    await tester.pumpWidget(_page(eligible: false));
    expect(find.text('Check My Exchange Value'), findsNothing);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('fits $width wide with enlarged text', (tester) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_page(textScale: 1.6));
      await tester.pumpAndSettle();
      expect(find.text('Safe & Secure'), findsOneWidget);
      expect(find.text('Instant Value'), findsOneWidget);
      expect(find.text('Hassle-Free'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
