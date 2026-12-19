import 'package:dealker_app/features/location/presentation/widgets/location_permission_denied_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'browser location denial explains site settings without offering native settings',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () =>
                    LocationPermissionDeniedDialog.show(context, isWeb: true),
                child: const Text('Show')))));
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.textContaining('browser'), findsOneWidget);
    expect(find.text('Open Settings'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('browser'), findsNothing);
  });
}
