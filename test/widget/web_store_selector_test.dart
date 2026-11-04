import 'package:dealker_app/core/models/store_model.dart';
import 'package:dealker_app/shared/widgets/web_store_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('store selector shows API stores and reports selection',
      (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WebStoreSelector(
      stores: const [
        StoreModel(id: 'mobile', label: 'Mobile'),
        StoreModel(id: 'electronics', label: 'Electronics')
      ],
      selectedId: 'mobile',
      onSelect: (store) => selected = store.id,
    ))));
    expect(find.text('Mobile'), findsOneWidget);
    expect(find.byIcon(Icons.storefront_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.selected == true),
        findsOneWidget);
    expect(find.text('Electronics'), findsOneWidget);
    await tester.tap(find.text('Electronics'));
    expect(selected, 'electronics');
    expect(tester.takeException(), isNull);
  });
}
