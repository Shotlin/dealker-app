import 'package:dealker_app/features/payments/presentation/service/razorpay_gateway.dart';
import 'package:dealker_app/features/payments/presentation/service/razorpay_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class FakeGateway implements RazorpayGateway {
  Map<String, dynamic>? opened;
  void Function(PaymentSuccessResponse)? success;
  void Function(PaymentFailureResponse)? failure;
  void Function(ExternalWalletResponse)? wallet;
  bool disposed = false;
  @override
  bool get isAvailable => true;
  @override
  void open(Map<String, dynamic> options,
      {required void Function(PaymentSuccessResponse) onSuccess,
      required void Function(PaymentFailureResponse) onFailure,
      required void Function(ExternalWalletResponse) onWallet}) {
    opened = options;
    success = onSuccess;
    failure = onFailure;
    wallet = onWallet;
  }

  @override
  void dispose() => disposed = true;
}

void main() {
  test('native checkout is selected outside the browser', () {
    final service = RazorpayService();
    expect(service.isAvailable, isTrue);
    service.dispose();
  });
  test('gateway forwards order details and payment outcomes', () {
    final gateway = FakeGateway();
    final service = RazorpayService(gateway: gateway);
    expect(service.isAvailable, isTrue);
    PaymentSuccessResponse? success;
    PaymentFailureResponse? failure;
    service.onSuccess = (response) => success = response;
    service.onFailure = (response) => failure = response;
    service.open(const RazorpayOptions(
        key: 'public_key',
        amount: 12500,
        razorpayOrderId: 'order_1',
        name: 'Dealker',
        description: 'Order',
        themeColorHex: '#112233'));
    expect(gateway.opened!['order_id'], 'order_1');
    expect(gateway.opened!['amount'], 12500);
    gateway.success!(PaymentSuccessResponse('pay_1', 'order_1', 'sig', null));
    expect(success?.paymentId, 'pay_1');
    gateway.failure!(
        PaymentFailureResponse(Razorpay.PAYMENT_CANCELLED, 'Cancelled', null));
    expect(failure?.code, Razorpay.PAYMENT_CANCELLED);
    service.dispose();
    expect(gateway.disposed, isTrue);
  });
}
