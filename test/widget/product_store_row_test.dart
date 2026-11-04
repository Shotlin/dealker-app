import 'package:dealker_app/features/products/presentation/providers/product_store_info_provider.dart';
import 'package:dealker_app/features/products/presentation/widgets/product_store_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('store row shows actual delivery availability', (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          productStoreInfoProvider('p')
              .overrideWith((ref) async => const ProductStoreInfo(
                    shopName: 'Example shop',
                    isAvailableAtSelectedLocation: false,
                    availabilityReason: 'OUTSIDE_DELIVERY_AREA',
                    selectedPincode: '700001',
                    stockStatus: 'in_stock',
                  )),
        ],
        child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, __) => const MaterialApp(
                home: Scaffold(body: ProductStoreRow(productId: 'p'))))));
    await tester.pumpAndSettle();
    expect(find.text('Example shop'), findsOneWidget);
    expect(find.text('Not available for delivery to 700001'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
