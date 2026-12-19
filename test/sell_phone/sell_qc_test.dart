import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/sell_phone/data/qc_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_qc_widgets.dart';

void main() {
  test('self-check keeps only the seller questions not asked elsewhere', () {
    final List<QcSection> s = QcSection.selfCheckFrom(<String, dynamic>{
      'sections': <Object>[
        <String, Object>{
          'title': 'Screen',
          'checks': <Object>[
            for (final (String key, bool self) in <(String, bool)>[
              ('green_lines', true),
              ('screen_glass', true),
              ('proximity_sensor', false),
            ])
              <String, Object>{
                'key': key,
                'label': key,
                'hint': '',
                'icon': key,
                'self': self,
                'options': <Object>[],
              },
          ],
        },
      ],
    });
    expect(s.single.checks.map((QcCheck c) => c.key), <String>['green_lines']);
  });

  testWidgets('report shows problems, what the seller said and why the price fell',
      (WidgetTester t) async {
    expect(QcResult.fromQc(<String, dynamic>{'status': 'NOT_STARTED'}), isNull);
    final QcResult r = QcResult.fromQc(<String, dynamic>{
      'imeiVerified': true,
      'autoDeductions': <Object>[
        <String, Object>{'label': 'Major screen scratches', 'pct': 45},
      ],
      'report': <String, Object>{
        'passed': 1,
        'failed': 1,
        'sections': <Object>[
          <String, Object>{
            'title': 'Screen and display',
            'items': <Object>[
              <String, Object>{
                'label': 'Green lines',
                'value': 'Coloured lines seen',
                'icon': 'green_lines',
                'ok': false,
                'sellerSaid': 'No lines',
              },
            ],
          },
        ],
      },
    })!;
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 800),
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: SellQcResultCard(r)),
        ),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.text('Coloured lines seen · you said “No lines”'),
        findsOneWidget);
    expect(find.text('• Major screen scratches'), findsOneWidget);
    expect(find.textContaining('IMEI verified'), findsOneWidget);
  });
}
