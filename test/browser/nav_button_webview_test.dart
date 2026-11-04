@TestOn('browser')
library;

import 'package:dealker_app/features/nav_button/presentation/screens/nav_button_webview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('website link presents a browser handoff without native WebView',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
          home: NavButtonWebviewScreen(url: 'https://example.com/page')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Continue to example.com'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid website link cannot be opened', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child:
          MaterialApp(home: NavButtonWebviewScreen(url: 'javascript:alert(1)')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('This link is unavailable.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });
  testWidgets('identity handoff requires HTTPS', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
          home: NavButtonWebviewScreen(
              url: 'http://example.com', passIdentity: true)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('This link is unavailable.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(tester.takeException(), isNull);
  });
}
