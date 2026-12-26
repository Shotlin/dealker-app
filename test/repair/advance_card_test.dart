import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/features/repair/presentation/widgets/repair_extras.dart';
import 'package:dealker_app/features/repair/presentation/widgets/repair_ui.dart';
import 'package:dealker_app/features/repair/repair_models.dart';

RepairRequest _r(num paid) => RepairRequest.fromJson(<String, dynamic>{
      'id': 'r1',
      'status': 'ESTIMATE_APPROVED',
      'money': <String, dynamic>{'approvedTotal': 4720, 'advanceRequired': 1416, 'amountPaid': paid, 'amountDue': 4720 - paid},
    });

void main() {
  testWidgets('advance due: red box; once paid the balance box is red too', (WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    Future<void> show(RepairRequest r) => t.pumpWidget(ProviderScope(
        child: MaterialApp(home: Scaffold(body: RepairPayNowCard(request: r)))));
    await show(_r(0));
    expect(find.text('Advance payment needed'), findsOneWidget);
    expect(find.text('₹1,416'), findsOneWidget);
    expect(t.widget<RCard>(find.byType(RCard)).borderColor, RT.red);
    await show(_r(1416));
    expect(find.text('Pay the balance'), findsOneWidget);
    expect(t.widget<RCard>(find.byType(RCard)).borderColor, RT.red);
  });
}
