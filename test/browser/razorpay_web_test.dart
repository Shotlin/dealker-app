@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:dealker_app/features/payments/presentation/service/razorpay_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

@JS('eval')
external JSAny? evaluate(JSString source);
@JS('testCheckoutOptions')
external JSObject get options;
@JS('testPaymentFailure')
external JSFunction get failureCallback;
@JS('testCheckoutOpened')
external JSBoolean get opened;

void main() {
  setUp(() {
    evaluate(r'''window.Razorpay = function(opts) {
      window.testCheckoutOptions = opts;
      this.on = function(name, callback) { window.testPaymentFailure = callback; };
      this.open = function() { window.testCheckoutOpened = true; };
    };'''
        .toJS);
  });
  test('checkout receives order and a retry can succeed after a failure', () {
    final service = RazorpayService();
    PaymentSuccessResponse? success;
    PaymentFailureResponse? failure;
    service.onSuccess = (value) => success = value;
    service.onFailure = (value) => failure = value;
    expect(service.isAvailable, isTrue);
    service.open(const RazorpayOptions(
        key: 'rzp_test',
        amount: 5000,
        razorpayOrderId: 'order_test',
        name: 'Dealker',
        description: 'Test',
        themeColorHex: '#123456'));
    expect(
        (options.getProperty<JSString>('order_id'.toJS)).toDart, 'order_test');
    expect(opened.toDart, isTrue);
    failureCallback.callAsFunction(
        null,
        {
          'error': {'description': 'declined'}
        }.jsify());
    expect(failure, isNull);
    options.callMethod<JSAny?>(
        'handler'.toJS,
        {
          'razorpay_payment_id': 'pay_test',
          'razorpay_order_id': 'order_test',
          'razorpay_signature': 'signature_test'
        }.jsify());
    expect(success?.paymentId, 'pay_test');
    final modal = options.getProperty<JSObject>('modal'.toJS);
    modal.callMethod<JSAny?>('ondismiss'.toJS);
    expect(failure, isNull);
    service.dispose();
  });
  test('closing checkout reports cancellation once', () {
    final service = RazorpayService();
    var calls = 0;
    service.onFailure = (response) {
      calls++;
      expect(response.code, Razorpay.PAYMENT_CANCELLED);
    };
    service.open(const RazorpayOptions(
        key: 'rzp_test',
        amount: 5000,
        razorpayOrderId: 'order_test',
        name: 'Dealker',
        description: 'Test',
        themeColorHex: '#123456'));
    final modal = options.getProperty<JSObject>('modal'.toJS);
    modal.callMethod<JSAny?>('ondismiss'.toJS);
    modal.callMethod<JSAny?>('ondismiss'.toJS);
    expect(calls, 1);
    service.dispose();
  });
  test('failure then dismissal remains an ambiguous outcome', () {
    final service = RazorpayService();
    PaymentFailureResponse? failure;
    service.onFailure = (response) => failure = response;
    service.open(const RazorpayOptions(
        key: 'rzp_test',
        amount: 5000,
        razorpayOrderId: 'order_test',
        name: 'Dealker',
        description: 'Test',
        themeColorHex: '#123456'));
    failureCallback.callAsFunction(
        null,
        {
          'error': {'description': 'declined'}
        }.jsify());
    final modal = options.getProperty<JSObject>('modal'.toJS);
    modal.callMethod<JSAny?>('ondismiss'.toJS);
    expect(failure?.code, Razorpay.UNKNOWN_ERROR);
    service.dispose();
  });
  test('missing checkout script is reported before opening', () {
    evaluate('delete window.Razorpay'.toJS);
    final service = RazorpayService();
    expect(service.isAvailable, isFalse);
    expect(
        () => service.open(const RazorpayOptions(
            key: 'rzp_test',
            amount: 5000,
            razorpayOrderId: 'order_test',
            name: 'Dealker',
            description: 'Test',
            themeColorHex: '#123456')),
        throwsStateError);
    service.dispose();
  });
}
