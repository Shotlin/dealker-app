import 'package:dealker_app/features/repair/presentation/screens/repair_recheck_view.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_recheck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const RepairDevice a = RepairDevice(
    id: 'a',
    brand: 'Apple',
    model: 'iPhone 14',
    issues: <String>[],
    imei: '356000001111',
  );
  const RepairDevice b = RepairDevice(
    id: 'b',
    brand: 'Apple',
    model: 'iPhone 14',
    issues: <String>[],
    imei: '2222',
  );
  RecheckLine line(String id) =>
      RecheckLine(label: 'Camera', icon: 'rear_camera', price: 1, itemId: id);

  test('new problems sit under their own phone', () {
    final one = groupByDevice(<RepairDevice>[a, b], <RecheckLine>[line('b')]);
    expect(one.map((g) => g.$1), <String>['2. Apple iPhone 14 · 2222']);
    final both = groupByDevice(
      <RepairDevice>[a, b],
      <RecheckLine>[line('b'), line('a')],
    );
    expect(both.map((g) => g.$1), <String>[
      '1. Apple iPhone 14 · 1111',
      '2. Apple iPhone 14 · 2222',
    ]);
    final single = groupByDevice(<RepairDevice>[a], <RecheckLine>[line('a')]);
    expect(single.single.$1, '');
  });
}
