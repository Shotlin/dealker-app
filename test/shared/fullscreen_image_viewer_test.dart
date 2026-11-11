import 'package:dealker_app/shared/widgets/fullscreen_image_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opens full screen, shows counter, closes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => FullscreenImageViewer.open(
                  context,
                  images: const <String>['http://localhost/a.jpg', 'http://localhost/b.jpg'],
                  initialIndex: 1,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FullscreenImageViewer), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FullscreenImageViewer), findsNothing);
  });
}
