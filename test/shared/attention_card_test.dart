import 'package:dealker_app/shared/widgets/attention_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host({required bool highlight, VoidCallback? onTap}) => MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: RepaintBoundary(
              key: const ValueKey<String>('shot'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AttentionCard(
                  highlight: highlight,
                  icon: const Icon(Icons.phone_android, size: 44),
                  title: 'Full phone check (optional)',
                  subtitle: highlight
                      ? 'Screen, buttons, sound, network and more. The shop gets these details with your request.'
                      : '12 answered',
                  titleStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  subtitleStyle: const TextStyle(fontSize: 12.5),
                  onTap: onTap,
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('shows the tag + glow while unanswered and opens on tap', (tester) async {
    tester.view.physicalSize = const Size(402 * 3, 700 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    int taps = 0;
    await tester.pumpWidget(_host(highlight: true, onTap: () => taps++));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Full phone check (optional)'), findsOneWidget);
    await tester.tap(find.text('Full phone check (optional)'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goes calm once answered: no tag, animation stopped', (tester) async {
    await tester.pumpWidget(_host(highlight: false));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Recommended'), findsNothing);
    expect(find.text('12 answered'), findsOneWidget);
    // nothing is animating, so the test can settle
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('reduced motion: highlighted but not animating', (tester) async {
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _host(highlight: true),
    ));
    expect(find.text('Recommended'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });
}
