import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/features/categories/domain/entities/category_entity.dart';
import 'package:dealker_app/features/categories/presentation/providers/category_provider.dart';
import 'package:dealker_app/features/categories/presentation/screens/categories_screen.dart';
import 'package:dealker_app/shared/widgets/wide_storefront_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('category header avoids duplicate controls in the web shell',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        cartCountProvider.overrideWith((ref) => 0),
        categoryCollectionProvider.overrideWith((ref) async => []),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => const MaterialApp(
          home: WideStorefrontScope(child: CategoriesScreen()),
        ),
      ),
    ));
    await tester.pump();
    expect(find.bySemanticsLabel('Search'), kIsWeb ? findsNothing : findsOneWidget);
    expect(find.bySemanticsLabel('Cart'), kIsWeb ? findsNothing : findsOneWidget);
    semantics.dispose();
  });
  testWidgets('inactive and promotional categories show an empty state',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        cartCountProvider.overrideWith((ref) => 0),
        categoryCollectionProvider.overrideWith((ref) async => const [
              CategoryEntity(
                  id: 'inactive',
                  name: 'Inactive',
                  sortOrder: 0,
                  isActive: false,
                  productCount: 0),
              CategoryEntity(
                  id: 'bundle',
                  name: 'Bundle',
                  sortOrder: 1,
                  isActive: true,
                  productCount: 0,
                  categoryType: 'BUNDLE'),
            ]),
      ],
      child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => const MaterialApp(home: CategoriesScreen())),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('No categories available'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
