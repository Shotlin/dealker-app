import 'package:dealker_app/features/repair/repair_recheck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ticked problems are priced with GST', () {
    final Recheck c = Recheck.fromJson(<String, dynamic>{
      'status': 'PENDING',
      'lines': <dynamic>[
        <String, dynamic>{'label': 'A', 'icon': 'a', 'price': 100, 'extra': 'x-1'},
        <String, dynamic>{'label': 'B', 'icon': 'b', 'price': 50.5, 'extra': 'x-2'},
      ],
      'totals': <String, dynamic>{'taxPct': 18, 'discountPct': 0},
    })!;
    expect(c.extraFor(c.lines), 177.59);
    expect(c.extraFor(c.lines.take(1)), 118);
    expect(c.lines.last.extra, 'x-2');
  });
}
