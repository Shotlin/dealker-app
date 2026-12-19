import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> json(Object? left) => <String, dynamic>{
    'requestId': 'r1',
    'code': 'S1',
    'estimate': <String, dynamic>{'min': 1000, 'max': 2000},
    'open': true,
    'refreshesLeft': left,
    'offers': <Object?>[],
  };

  test('refreshesLeft null (unlimited) stays null', () {
    expect(SellOffers.fromJson(json(null)).refreshesLeft, isNull);
  });

  test('a number from an older server still parses', () {
    expect(SellOffers.fromJson(json(2)).refreshesLeft, 2);
    expect(SellOffers.fromJson(json(0)).refreshesLeft, 0);
  });
}
