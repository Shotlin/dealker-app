import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/sell_phone/data/qc_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_qc_widgets.dart';

List<QcSection> _sections() => <QcSection>[
      QcSection('Screen', <QcCheck>[
        for (final String k in <String>['green_lines', 'white_lines'])
          QcCheck(key: k, label: k, hint: '', icon: k, options: const <QcOption>[
            QcOption('PASS', 'No lines', ok: true),
            QcOption('FAIL', 'Lines seen', ok: false),
          ]),
      ]),
    ];

Future<void> _open(WidgetTester t, Map<String, String> answers, {required bool required, bool? allGood}) async {
  t.view.physicalSize = const Size(900, 1900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, __) => MaterialApp(
        home: SellSelfCheckScreen(sections: _sections(), answers: answers, required: required, allGood: allGood)),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('required: Done stays off until every question is answered; All good fills them in',
      (WidgetTester t) async {
    final Map<String, String> a = <String, String>{};
    await _open(t, a, required: true);
    expect(find.text('2 left to answer'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('self-check-all-good')));
    await t.pumpAndSettle();
    expect(a, <String, String>{'green_lines': 'PASS', 'white_lines': 'PASS'});
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('required: one problem can be changed after All good', (WidgetTester t) async {
    final Map<String, String> a = <String, String>{};
    await _open(t, a, required: true);
    await t.tap(find.byKey(const ValueKey<String>('self-check-all-good')));
    await t.pumpAndSettle();
    await t.tap(find.text('Lines seen').first);
    await t.pumpAndSettle();
    expect(a['green_lines'], 'FAIL');
    expect(a['white_lines'], 'PASS');
  });

  testWidgets('optional (repair form): no All good button and Done is always on', (WidgetTester t) async {
    await _open(t, <String, String>{}, required: false);
    expect(find.byKey(const ValueKey<String>('self-check-all-good')), findsNothing);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('repair form: optional but All good is offered and Done stays on', (WidgetTester t) async {
    final Map<String, String> a = <String, String>{};
    await _open(t, a, required: false, allGood: true);
    await t.tap(find.byKey(const ValueKey<String>('self-check-all-good')));
    await t.pumpAndSettle();
    expect(a, <String, String>{'green_lines': 'PASS', 'white_lines': 'PASS'});
    expect(find.text('Done'), findsOneWidget);
  });
}
