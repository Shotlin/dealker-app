import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/features/repair/repair_providers.dart';

void main() {
  test('a device needs exactly the last 4 IMEI digits', () {
    for (final String bad in <String>['', '123', '12a4', '12345']) {
      expect(RepairDraft(imei: bad).hasImei, isFalse, reason: bad);
    }
    expect(const RepairDraft(imei: '1234').hasImei, isTrue);
  });
}
