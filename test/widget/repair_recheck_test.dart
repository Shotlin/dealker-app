import 'package:dealker_app/features/repair/presentation/screens/repair_recheck_view.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('customer sees the new problems, prices and totals', (t) async {
    t.view.physicalSize = const Size(900, 1900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final RepairRequest r = RepairRequest.fromJson(<String, dynamic>{
      'id': 'r1',
      'code': 'REP-1',
      'status': 'QC_PENDING',
      'money': <String, dynamic>{'approvedTotal': 59, 'amountPaid': 18},
      'recheck': <String, dynamic>{
        'id': 7,
        'status': 'PENDING',
        'lines': <Map<String, dynamic>>[
          <String, dynamic>{
            'label': 'Back cameras',
            'icon': 'rear_camera',
            'price': 100,
          },
        ],
        'totals': <String, dynamic>{
          'previousTotal': 59,
          'extraTotal': 118,
          'newTotal': 177,
        },
      },
    });
    expect(r.recheckPending, isTrue);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: RepairRecheckView(request: r)),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Back cameras'), findsOneWidget);
    expect(find.textContaining('177'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });
}
