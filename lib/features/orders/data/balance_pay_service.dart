import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/payments/presentation/service/razorpay_service.dart';

/// How a "pay the balance" attempt ended.
class BalancePayResult {
  const BalancePayResult._(this.status,
      {this.message, this.code, this.shortfall});

  const BalancePayResult.paid() : this._('paid');
  const BalancePayResult.cancelled() : this._('cancelled');
  const BalancePayResult.failed(String message,
      {String? code, double? shortfall})
      : this._('failed', message: message, code: code, shortfall: shortfall);

  final String status;
  final String? message;

  /// Server codes: NOTHING_DUE, INSUFFICIENT_WALLET, COURIER_COLLECTS.
  final String? code;
  final double? shortfall;

  bool get isPaid => status == 'paid';
  bool get isCancelled => status == 'cancelled';
  bool get courierCollects => code == 'COURIER_COLLECTS';
  bool get insufficientWallet => code == 'INSUFFICIENT_WALLET';
  bool get nothingDue => code == 'NOTHING_DUE';
}

/// Pays the remaining balance of a part-paid order from inside the app (Razorpay or the Dealkr wallet).
/// `POST /orders/:id/balance/razorpay/order|verify` and `POST /orders/:id/balance/wallet`.
class BalancePayService {
  BalancePayService(this._dio, {RazorpayService Function()? razorpay})
      : _newRazorpay = razorpay ?? RazorpayService.new;
  final Dio _dio;
  final RazorpayService Function() _newRazorpay;
  RazorpayService? _rzp;

  Future<double> walletBalance() async {
    final r = await _dio.get<dynamic>('/wallet');
    final d = r.data;
    return d is Map && d['data'] is Map
        ? ((d['data']['balance'] as num?) ?? 0).toDouble()
        : 0;
  }

  BalancePayResult _fail(Object e) {
    if (e is DioException && e.response?.data is Map) {
      final Map<dynamic, dynamic> b = e.response!.data as Map;
      final Map<dynamic, dynamic> extra =
          b['data'] is Map ? b['data'] as Map : b;
      final dynamic s = extra['shortfall'] ?? b['shortfall'];
      return BalancePayResult.failed(
        '${b['message'] ?? 'Something went wrong. Please try again.'}',
        code: b['code'] as String?,
        shortfall: s is num ? s.toDouble() : null,
      );
    }
    return const BalancePayResult.failed(
        'Network problem. Check your connection and retry.');
  }

  Future<BalancePayResult> payWithWallet(String orderId) async {
    try {
      await _dio.post<dynamic>('/orders/$orderId/balance/wallet',
          data: const <String, dynamic>{});
      return const BalancePayResult.paid();
    } catch (e) {
      return _fail(e);
    }
  }

  Future<BalancePayResult> payOnline(String orderId,
      {String? contact, String? email, String? name}) async {
    final Map<String, dynamic> g;
    try {
      final r =
          await _dio.post<dynamic>('/orders/$orderId/balance/razorpay/order',
          data: const <String, dynamic>{});
      final d = r.data is Map ? (r.data as Map)['data'] : null;
      if (d is! Map) {
        return const BalancePayResult.failed('Could not start the payment.');
      }
      g = Map<String, dynamic>.from(d);
    } catch (e) {
      return _fail(e);
    }
    final String rzpOrderId = '${g['razorpayOrderId']}';
    final done = Completer<BalancePayResult>();
    void finish(BalancePayResult r) {
      if (!done.isCompleted) done.complete(r);
    }

    _rzp?.dispose();
    final svc = _rzp = _newRazorpay();
    svc.onSuccess = (PaymentSuccessResponse r) async {
      try {
        await _dio.post<dynamic>('/orders/$orderId/balance/razorpay/verify',
            data: <String, dynamic>{
              'razorpayOrderId': r.orderId ?? rzpOrderId,
              'razorpayPaymentId': r.paymentId ?? '',
              'razorpaySignature': r.signature ?? '',
            });
        finish(const BalancePayResult.paid());
      } catch (e) {
        finish(_fail(e));
      }
    };
    svc.onFailure = (PaymentFailureResponse r) {
      finish(r.code == Razorpay.PAYMENT_CANCELLED
          ? const BalancePayResult.cancelled()
          : BalancePayResult.failed(r.message?.isNotEmpty == true
              ? r.message!
              : 'The payment did not go through. You have not been charged.'));
    };
    svc.onExternalWallet = (_) {};
    try {
      svc.open(RazorpayOptions(
        key: '${g['keyId']}',
        amount: ((g['amountPaise'] as num?) ?? 0).toInt(),
        razorpayOrderId: rzpOrderId,
        name: 'Dealkr',
        description: 'Balance for order ${g['orderNumber'] ?? ''}'.trim(),
        themeColorHex: '#0C831F',
        contact: contact,
        email: email,
        prefillName: name,
      ));
    } catch (_) {
      return const BalancePayResult.failed(
          'Unable to open Razorpay right now.');
    }
    return done.future;
  }

  void dispose() {
    _rzp?.dispose();
    _rzp = null;
  }
}

final balancePayServiceProvider =
    Provider.autoDispose<BalancePayService>((ref) {
  final s = BalancePayService(ref.watch(dioClientProvider));
  ref.onDispose(s.dispose);
  return s;
});

/// Orders where the server said the courier collects the balance on delivery (no in-app pay button).
class CourierCollectsOrders extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};
  void add(String id) => state = <String>{...state, id};
}

final courierCollectsOrdersProvider =
    NotifierProvider<CourierCollectsOrders, Set<String>>(
        CourierCollectsOrders.new);
