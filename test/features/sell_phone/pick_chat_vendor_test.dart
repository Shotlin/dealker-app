import 'package:dealker_app/features/sell_phone/data/sell_models.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_status_screen.dart';
import 'package:flutter_test/flutter_test.dart';

SellThreadSummary _t(String v, [String? status]) => SellThreadSummary.fromJson(
    <String, dynamic>{'vendorId': v, 'vendorName': v, 'offerStatus': status});

void main() {
  test('accepted buyer wins', () {
    expect(pickSellChatVendor([_t('a', 'DECLINED'), _t('b', 'ACCEPTED')]), 'b');
  });
  test('single buyer', () => expect(pickSellChatVendor([_t('a')]), 'a'));
  test('none or many, no accepted -> null', () {
    expect(pickSellChatVendor([]), isNull);
    expect(pickSellChatVendor([_t('a', 'OPEN'), _t('b', 'OPEN')]), isNull);
  });
}
