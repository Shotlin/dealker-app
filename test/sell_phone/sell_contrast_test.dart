import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

double _lum(Color c) {
  double f(double v) => v <= 0.03928 ? v / 12.92 : _pow((v + 0.055) / 1.055);
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _pow(double v) {
  // v ^ 2.4 without dart:math import noise
  double r = 1;
  final double lnv = _ln(v);
  r = _exp(2.4 * lnv);
  return r;
}

double _ln(double x) {
  // series around 1 is poor; use Newton on exp
  double y = 0;
  for (int i = 0; i < 40; i++) {
    final double e = _exp(y);
    y = y - (e - x) / e;
  }
  return y;
}

double _exp(double x) {
  double sum = 1, term = 1;
  for (int i = 1; i < 60; i++) {
    term *= x / i;
    sum += term;
  }
  return sum;
}

double ratio(Color a, Color b) {
  final double la = _lum(a), lb = _lum(b);
  final double hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const Color navy = Color(0xFF001F5F);

  test('text and icons on the navy guide card are readable (WCAG AA 4.5:1)', () {
    expect(ratio(Colors.white.withValues(alpha: 1), navy), greaterThan(4.5));
    expect(ratio(kSellGold, navy), greaterThan(4.5));
    // the old colours the checklist used were navy/ink on navy
    expect(ratio(ReturnColors.ink, navy), lessThan(2));
  });

  testWidgets('"Call the store" on the navy card is a white button with navy text', (WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 800),
      child: MaterialApp(
        home: Scaffold(
          body: SellButton('Call the store',
              icon: Icons.call_rounded, onDark: true, onPressed: () {}),
        ),
      ),
    ));
    final ElevatedButton b = t.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(b.style!.backgroundColor!.resolve(<WidgetState>{}), Colors.white);
    expect(b.style!.foregroundColor!.resolve(<WidgetState>{}), ReturnColors.indigo);
    expect(find.text('Call the store'), findsOneWidget);
  });
}
